#!/usr/bin/env bash
# 공유 헬퍼: 릴리즈된 버전이 설치된 버전보다 높으면 새 버전으로 옮기고, 새 지침을 복사하고,
# /reload-plugins 를 입력하라고 알린다.
# 소비자는 hooks/update_check_sessionstart.sh 다.
#
# 버전은 marketplace.json 의 플러그인 항목에만 적고, 배포는 release 브랜치를 옮기는 push 다. main 에
# 병합한 변경은 PC 에 가지 않는다. 릴리즈 절차는 CONTRIBUTING.md, 이렇게 정한 이유는
# docs/superpowers/decisions/2026-12-14-version-release.md 가 소유한다.
#
# 자동 갱신 플래그만으로는 모자라다. Claude Code 의 마켓플레이스 새로고침은 세션 시작 훅보다
# 2~4분 뒤에 비동기로 도착하므로, 훅이 실행되는 시점에는 로컬 사본도 옛 커밋이다. 그래서 두 가지를 본다.
# - 로컬 사본의 커밋이 원격 브랜치의 커밋과 다른가 → 사본을 원격에 맞춘다.
# - 사본의 marketplace.json 버전이 설치된 버전보다 높은가 → 설치본을 옮긴다. 낮으면 옮기지 않는다.
#   `claude plugin update` 는 더 낮은 버전으로도 내리므로 "다르면"으로 비교하지 않는다. 설치된 버전이
#   숫자 형식이 아니면(버전을 적기 전에 설치해 커밋 번호로 기록된 PC) 옮길 대상으로 본다.
#
# - 원격 커밋은 curl 로 git smart HTTP 의 info/refs 를 2초 제한으로 읽는다. 실측 0.2초로
#   git ls-remote(0.6초)보다 빠르고 GitHub API 의 시간당 호출 한도가 없다. 원격을 못 읽으면 사본의
#   버전만 비교한다.
# - 마켓플레이스 등록에 ref 가 없으면 기본 브랜치 main 을 받는다. 우리 저장소의 등록이고 원격에
#   release 브랜치가 있을 때만 ref 를 release 로 채운다. 사용자가 적어 둔 ref 와 포크 등록은 고치지 않는다.
# - 갱신에 실패하면 그날은 다시 시도하지 않고 알림만 한다. 날짜가 바뀐 뒤 첫 세션에서 다시
#   시도한다. 기록은 update.stuck 이고 실패한 날짜(YYYY-MM-DD)를 적는다.
# - VS Code 같은 프로그램이 사본 폴더를 잡고 있으면 `claude plugin marketplace update` 가 기존 폴더
#   이름을 바꾸지 못해 "because it is in use" 로 실패한다. 폴더 안 파일 쓰기는 되므로, 그
#   문구가 나오면 사본 폴더 안에서 git fetch 로 받고, 받은 커밋의 marketplace.json 이 JSON 으로
#   읽힐 때만 reset --hard 로 옮긴다. 사본은 손으로 고치는 폴더가 아니므로 사본의 수정은 보호하지
#   않는다. 원인 확인과 임시 복제본 측정은 kw-plugins 세션(2026-10-12)이 했다.
# - 세션 사이에 자동 갱신이 설치본을 옮겼으면 알린다. 지난 세션에 본 버전은 update.seen 이다.
#   이 세션이 새 버전으로 실행되는지는 실행 중인 CLAUDE_PLUGIN_ROOT 의 폴더 이름으로 판정한다.
# - 배포처나 설정에서 autoUpdate 를 false 로 두었으면 아무것도 하지 않는다.
# - 두 갱신 명령에는 60초 상한과 잠금을 둔다. 폴더 안 git fetch 는 20초 상한이고, 셋을 더한 140초가
#   훅 제한 150초(hooks.json) 안에 든다. 시간 초과도 다른 실패와 같이 update.stuck 에 적는다 —
#   늘 멈추는 망에서 startup 마다 최대 120초를 기다리지 않게 한다.
#
# - 설치 기록의 버전이 바뀐 것을 확인한 뒤에만 새 버전 폴더의 scaffold.sh 를 실행해 지침을 복사한다. 이
#   세션의 scaffold.sh 는 이전 버전 폴더에서 실행되기 때문이다. 이전 버전이 나중에 되돌려 쓰지 않게 하는
#   장치는 scaffold.sh 의 [newer-install] 이다. 복사 실패는 갱신 실패로 적지 않는다. 다음 세션이 복사한다.
#   8초 상한을 더해도 훅 제한 150초 안에 든다.
#
# 옮긴 뒤에는 /reload-plugins 를 입력하라고 말한다. 스킬과 훅은 그 명령으로, CLAUDE.md 로 싣는 지침은
# /compact 나 /clear 뒤에 새 버전이 된다(2026-12-14 사용자 지시). 실패했으면 실패 사실과 직접 실행할 명령을
# 낸다. 첫 줄 형식은 kw-control-tower 와 같아, 두 플러그인이 한 세션에 함께 안내해도 같은 종류로
# 읽힌다. 알릴 것이 없으면 아무것도 출력하지 않는다.
. "${BASH_SOURCE[0]%/*}/_json_valid.sh"   # 파이썬 인터프리터 고르기
. "${BASH_SOURCE[0]%/*}/_scaffold_common.sh"   # 설치 기록의 플러그인 폴더 읽기

# $1=설정 홈. "설치 키|설치된 버전|원격 주소|ref|autoUpdate 끔|등록에 ref 를 채울지|사본의 버전|옮길지" 한 줄을 낸다.
# 배포처 이름은 PC 마다 다를 수 있으므로 이름을 박지 않고 접두사로 찾는다.
_uc_record() {
  local prog='
import json,sys,io,os,re
home=sys.argv[1]
def load(*p):
    f=os.path.join(home,*p)
    if not os.path.isfile(f): return {}
    d=json.load(io.open(f,encoding="utf-8"))
    return d if isinstance(d,dict) else {}
def num(v):
    return tuple(map(int,v.split("."))) if re.match(r"^[0-9]+\.[0-9]+\.[0-9]+$",v) else None
OURS="chshin84/disciplined-coder"
for k,v in load("plugins","installed_plugins.json").get("plugins",{}).items():
    if not (k.startswith("disciplined-coder@") and v): continue
    mk=k.split("@",1)[1]
    ver=str(v[0].get("version") or "")
    known=load("plugins","known_marketplaces.json").get(mk)
    extra=(load("settings.json").get("extraKnownMarketplaces") or {}).get(mk)
    ents=[e for e in (known,extra) if isinstance(e,dict)]
    au="off" if any(e.get("autoUpdate") is False for e in ents) else ""
    srcs=[e["source"] for e in ents if isinstance(e.get("source"),dict)]
    url=""
    for s in srcs:
        if s.get("source")=="github" and s.get("repo"): url="https://github.com/"+s["repo"]+".git"
        elif str(s.get("url","")).startswith("https://"): url=s["url"]
        if url: break
    refs=[s.get("ref") or "" for s in srcs]
    ref=next((r for r in refs if r),"")
    ours=bool(srcs) and all(s.get("source")=="github" and str(s.get("repo","")).lower()==OURS for s in srcs)
    fix="1" if ours and "" in refs and ref in ("","release") else ""
    rel=""
    try:
        for p in load("plugins","marketplaces",mk,".claude-plugin","marketplace.json").get("plugins",[]):
            if p.get("name")=="disciplined-coder": rel=str(p.get("version") or "")
    except Exception: pass
    r,i=num(rel),num(ver)
    behind="1" if r and (i is None or r>i) else ""
    sys.stdout.write("|".join([k,ver,url,ref,au,fix,rel,behind])); sys.exit(0)
sys.exit(1)
'
  json_run "$prog" "$1" 2>/dev/null
}

# $1=설정 홈, $2=배포처 이름. 두 등록 파일에서 우리 항목의 source 에 ref 가 없으면 release 를 채운다.
# 지킬 규칙은 skills/domain-plugin/SKILL.md 「사용자 설정 파일을 고칠 때 지킬 것」이 소유한다.
# 고친 파일마다 "<경로> (사본 <경로>)"를 한 줄씩 낸다. 하나라도 못 고치면 0 이 아닌 값으로 끝난다.
_uc_pin_release() {
  local prog='
import json,sys,io,os,shutil,time
home,mk=sys.argv[1:3]; bad=0
for f,key in ((os.path.join(home,"plugins","known_marketplaces.json"),None),(os.path.join(home,"settings.json"),"extraKnownMarketplaces")):
    if not os.path.isfile(f): continue
    tmp=f+".dc-ref-tmp"
    try:
        d=json.load(io.open(f,encoding="utf-8"))
        e=((d.get(key) or {}) if key else d).get(mk)
        if not isinstance(e,dict) or not isinstance(e.get("source"),dict) or e["source"].get("ref"): continue
        e["source"]["ref"]="release"
        with io.open(tmp,"w",encoding="utf-8",newline="\n") as o: o.write(json.dumps(d,ensure_ascii=False,indent=2)+"\n")
        json.load(io.open(tmp,encoding="utf-8"))
        bak=f+"."+time.strftime("%Y%m%d-%H%M%S")+".bak"
        shutil.copy2(f,bak); os.replace(tmp,f)
        sys.stdout.write(f+" (사본 "+bak+")\n")
    except Exception:
        bad=5
        try: os.remove(tmp)
        except OSError: pass
sys.exit(bad)
'
  json_run "$prog" "$1" "$2" 2>/dev/null | tr -d '\r'
  return "${PIPESTATUS[0]}"
}

# $1=info/refs 응답(NUL 을 줄바꿈으로 바꾼 글), $2=브랜치 이름(비면 HEAD). 그 브랜치의 커밋을 낸다.
# 줄 앞에는 길이 접두사가 붙으므로 첫 칸의 마지막 40자만 커밋이다.
_uc_remote_head() {
  printf '%s\n' "$1" | awk -v r="${2:+refs/heads/$2}" 'BEGIN{if(r=="")r="HEAD"} $2==r && length($1)>=40 {print substr($1,length($1)-39); exit}'
}

# $1=설정 홈(~/.claude). 사용자에게 보일 줄을 stdout 으로 낸다. 어느 분기에서도 0 으로 끝난다 —
# 갱신 확인이 세션 시작을 막지 않는다.
ensure_install_current() {
  local home="$1" rec id ver url ref au fix rel behind name dir refs="" head="" clone rc bin kdir seen root restart=0 notes="" lock tmo got today err late=0 step="" pinned="" old cmd new out crc
  local later="원칙과 금지 표현 목록은 /compact 나 /clear 뒤, 또는 다음 세션에서 적용된다."
  [ -f "$home/plugins/installed_plugins.json" ] || return 0
  rec="$(_uc_record "$home")" || return 0
  IFS='|' read -r id ver url ref au fix rel behind <<< "$rec"
  [ -n "$id" ] || return 0
  # 사용자가 자동 갱신을 꺼 두었으면 확인도 알림도 하지 않는다(2026-09-30 사용자 결정).
  [ "$au" = "off" ] && return 0
  name="${id#*@}"
  dir="$home/plugins/marketplaces/$name"
  kdir="$home/disciplined-coder"; mkdir -p "$kdir"
  # 시험에서 실제 명령을 실행하지 않도록 주입한다.
  bin="${DISCIPLINED_CODER_CLAUDE_BIN:-claude}"
  cmd="$bin plugin marketplace update $name && $bin plugin update $id"

  # 세션 사이의 자동 갱신. 처음 보는 PC 이거나 옛 기록이 커밋 번호면 기록만 하고 알리지 않는다.
  seen="$(cat "$kdir/update.seen" 2>/dev/null || true)"
  if [ -n "$ver" ] && [ "$seen" != "$ver" ] && case "$seen" in *.*.*) true ;; *) false ;; esac; then
    root="${CLAUDE_PLUGIN_ROOT:-}"; root="${root%/}"; root="${root##*/}"; root="${root##*\\}"
    notes="자동 갱신이 설치본을 옮겼다($seen → $ver). 이 세션에 새 버전이 적용되어 있다."
    # --plugin-dir 로 실행한 세션은 폴더 이름이 버전이 아니므로 /reload-plugins 를 안내하지 않는다.
    case "$root" in
      "$ver") ;;
      *.*.*) restart=1; notes="자동 갱신이 설치본을 옮겼다($seen → $ver). 이 세션은 아직 옛 버전으로 실행된다. $later" ;;
    esac
  fi
  [ -z "$ver" ] || printf '%s\n' "$ver" > "$kdir/update.seen"

  # 원격의 브랜치 목록. 시험에서 네트워크에 나가지 않도록 curl 을 주입한다.
  [ -z "$url" ] || refs="$("${DISCIPLINED_CODER_CURL_BIN:-curl}" -s -f -m 2 "$url/info/refs?service=git-upload-pack" 2>/dev/null | tr '\0' '\n')"
  # release 브랜치가 원격에 없으면 등록을 바꾸지 않는다. 없는 브랜치로 바꾸면 갱신이 계속 실패한다.
  if [ -n "$fix" ]; then
    if [ -n "$(_uc_remote_head "$refs" release)" ]; then ref=release; else fix=""; fi
  fi
  head="$(_uc_remote_head "$refs" "$ref")"
  clone="$(git -C "$dir" rev-parse HEAD 2>/dev/null || true)"
  [ -z "$head" ] || [ "$head" = "$clone" ] || late=1

  today="$(date +%F)"
  if [ -z "$fix$behind" ] && [ "$late" -eq 0 ]; then
    rm -f "$kdir/update.stuck"
  elif [ "$(cat "$kdir/update.stuck" 2>/dev/null || true)" = "$today" ]; then
    notes="${notes:+$notes
}새 릴리즈를 확인해야 하지만 오늘 이미 갱신에 실패해 다시 시도하지 않았다. 내일 첫 세션에서 다시 시도한다. 직접 실행하라: $cmd"
  else
    # 창 둘이 동시에 열리면 한 창만 옮긴다. 잠금은 폴더 만들기로 잡는다. 10분이 지난 잠금은 끊긴 창이
    # 남긴 것으로 보고 치우되, 치운 창은 그 실행에서 물러난다. 치우고 곧바로 잡으면 그 사이에 다른 창이
    # 끼어들어 둘 다 잡을 수 있다(_managed_block.sh 71-73행과 같은 이유). 다음 세션이 잡는다.
    # 잠금 때문에 갱신을 건너뛰어도 함수를 끝내지 않는다. 앞에서 모은 자동 갱신 알림을 아래에서 낸다.
    lock="$kdir/update.lock"; got=0
    if [ -d "$lock" ] && [ -n "$(find "$lock" -maxdepth 0 -mmin +10 2>/dev/null)" ]; then
      rmdir "$lock" 2>/dev/null || true
    elif mkdir "$lock" 2>/dev/null; then
      got=1
    fi
    if [ "$got" -eq 1 ]; then
      # 두 명령에 60초 상한을 둔다. GNU timeout 만 쓴다 — 윈도우 System32 의 timeout.exe 는 뜻이 다른
      # 명령이고 --version 을 모른다. GNU timeout 이 없으면(맥 기본) 상한 없이 실행한다.
      tmo=""; timeout --version >/dev/null 2>&1 && tmo="timeout 60"
      rc=0; old="$ver"
      if [ -n "$fix" ]; then
        pinned="$(_uc_pin_release "$home" "$name")" || { rc=$?; step=pin; }
        [ -z "$pinned" ] || notes="${notes:+$notes
}플러그인을 main 대신 release 브랜치에서 받도록 마켓플레이스 등록에 ref 를 넣었다. 파일 서식이 바뀌었을 수 있다. 고친 파일:
$pinned"
      fi
      # 오류 문구를 보고 폴더 안 git 갱신으로 넘어가야 하므로 출력을 임시 파일에 받는다.
      if [ "$rc" -eq 0 ] && { [ -n "$fix" ] || [ "$late" -eq 1 ]; }; then
        err="$(mktemp)"
        $tmo "$bin" plugin marketplace update "$name" >"$err" 2>&1 || rc=$?
        if [ "$rc" -ne 0 ] && grep -qF 'because it is in use' "$err"; then
          rc=0
          ${tmo:+timeout 20} git -C "$dir" fetch -q origin "${ref:-HEAD}" >/dev/null 2>&1 || rc=$?
          [ "$rc" -eq 0 ] && { git -C "$dir" show FETCH_HEAD:.claude-plugin/marketplace.json 2>/dev/null \
            | json_valid_stdin >/dev/null 2>&1 || rc=65; }
          [ "$rc" -eq 0 ] && { git -C "$dir" reset -q --hard FETCH_HEAD >/dev/null 2>&1 || rc=$?; }
        fi
        rm -f "$err"
        # 명령이 0 으로 끝나도 사본이 원격 커밋이어야 받은 것이다.
        [ "$rc" -ne 0 ] || [ "$(git -C "$dir" rev-parse HEAD 2>/dev/null || true)" = "$head" ] || rc=66
        [ "$rc" -eq 0 ] || step=market
      fi
      if [ "$rc" -eq 0 ]; then
        rec="$(_uc_record "$home" || true)"
        IFS='|' read -r _ _ _ _ _ _ rel behind <<< "$rec"
        if [ -n "$behind" ]; then
          step=plugin
          $tmo "$bin" plugin update "$id" >/dev/null 2>&1 || rc=$?
          # 명령이 0 으로 끝나도 설치 기록의 버전이 바뀌어야 옮긴 것이다.
          if [ "$rc" -eq 0 ]; then
            rec="$(_uc_record "$home" || true)"
            IFS='|' read -r _ ver _ <<< "$rec"
            [ "$ver" = "$rel" ] || rc=67
          fi
        fi
      fi
      rmdir "$lock" 2>/dev/null || true
      case "$old" in *.*.*) ;; *) old="이전 버전" ;; esac
      if [ "$rc" -eq 0 ]; then
        rm -f "$kdir/update.stuck"
        # 버전이 그대로인 채 브랜치만 움직였으면 설치본은 바뀌지 않으므로 알리지 않는다.
        if [ "$step" = plugin ]; then
          restart=1
          printf '%s\n' "$ver" > "$kdir/update.seen"
          notes="${notes:+$notes
}새 버전으로 옮겼다($old → $ver)."
          new="$(installed_path "$home" || true)"; out=""; crc=0
          if [ -f "$new/scripts/scaffold.sh" ]; then
            out="$(CLAUDE_PLUGIN_ROOT="$new" ${tmo:+timeout 8} bash "$new/scripts/scaffold.sh" 2>/dev/null)" || crc=$?
          else crc=1; fi
          case "$out" in *"[disciplined-coder] ERROR"*|*"[disciplined-coder] WARNING: source not found"*) crc=1 ;; esac
          if [ "$crc" -eq 0 ]; then notes="$notes $later"
          else notes="$notes 새 원칙과 금지 표현 목록은 복사하지 못했다. 다음 세션에서 다시 복사한다."; fi
          # 새 버전의 scaffold.sh 가 사용자 파일을 고쳤다고 낸 줄과 오류 줄만 옮긴다. 나머지 알림은 이 세션의 scaffold.sh 가 이미 냈다.
          out="$(printf '%s\n' "$out" | grep -E '^\[disciplined-coder\] ERROR|^🔵.*사본|^  .*\(사본: ' || true)"
          [ -z "$out" ] || notes="$notes
$out"
        fi
      else
        printf '%s\n' "$today" > "$kdir/update.stuck"
        case "$step" in
          pin)    err="마켓플레이스 등록을 release 브랜치로 바꾸지 못했다. $home/settings.json 과 $home/plugins/known_marketplaces.json 을 읽고 쓸 수 있는지 확인하라" ;;
          market) err="GitHub 에 새 커밋이 있지만 받지 못했다" ;;
          *)      err="새 버전으로 옮기지 못했다($old → $rel)" ;;
        esac
        case "$rc" in
          124) err="$err. 명령이 60초 안에 끝나지 않아 멈췄다" ;;
          67)  err="$err. 명령은 끝났지만 설치 기록의 버전이 그대로다" ;;
          66)  err="$err. 명령은 끝났지만 내려받은 폴더의 커밋이 원격과 다르다" ;;
          *)   [ "$step" = pin ] || err="$err. 종료 코드 $rc" ;;
        esac
        notes="${notes:+$notes
}$err. 내일 첫 세션에서 다시 시도한다."
        [ "$step" = pin ] || notes="$notes 직접 실행하라: $cmd"
      fi
    fi
  fi

  [ -n "$notes" ] || return 0
  if [ "$restart" -eq 1 ]; then echo "disciplined-coder: /reload-plugins 를 입력하면 새 버전이 적용됩니다. 다시 켜지 않아도 됩니다."
  else echo "disciplined-coder: 플러그인 버전 알림"; fi
  printf '%s\n' "$notes"
  return 0
}
