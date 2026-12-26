#!/usr/bin/env bash
# scaffold.sh에서 분리한 관리 디렉터리 정책 — 원본은 이 파일이다.

# 관리 디렉터리에 두는 파일. 스캐폴드가 복사하고 주입하는 것이 이 목록이다.
SCAFFOLD_FILES="agent-principles.md korean-banned-words.md"
# 스킬 managing-docs 의 사본. Skill 도구가 없는 에이전트도 에이전트원칙의 포인터가 적은 이 경로를 Read 로
# 읽는다. "원본(플러그인 루트 기준)=사본(관리 디렉터리 기준)" 쌍이다. @import 와 첫 세션 보강에는 넣지 않는다.
# lens-review 의 문체 공격 항목은 다른 프로젝트에서 독자 렌즈에 기준 파일로 넘기는 사본이다(플러그인 캐시 경로는
# 버전마다 바뀌어 렌즈에 넘기기 어렵다).
SCAFFOLD_REFS="skills/managing-docs/SKILL.md=managing-docs/SKILL.md skills/managing-docs/references/reading-docs.md=managing-docs/reading-docs.md skills/lens-review/references/style-attacks.md=lens-review/style-attacks.md"
# 화이트리스트는 이 파일들에 backups 디렉터리와 사용자가 쓰는 파일을 더한 것이다. 위생 검사가 이
# 목록 밖을 훑는다. 파일 이름을 다른 곳에 다시 적지 않는다 — 여기만 고친다.
# plugin-notice.skip 은 함께 쓰는 플러그인 알림을 끄려고 사용자가 이름을 적는 파일이라, 스캐폴드가
# 만들지도 지우지도 않지만 잔존 경고를 내서도 안 된다.
# focus-view.applied 는 포커스 보기를 이 PC 에 한 번 채웠다는 표시다(_ensure_focus_view.sh).
# reviews 는 lens-review 가 다른 프로젝트의 전달 문서를 검진한 기록을 두는 폴더다(managing-docs 「기록 파일 이름 규칙」).
SCAFFOLD_WHITELIST="$SCAFFOLD_FILES managing-docs lens-review reviews backups plugin-notice.skip focus-view.applied"
# $1=설정 홈. 설치 기록(installed_plugins.json)이 가리키는 우리 플러그인 폴더를 낸다. 호출자가 _json_valid.sh 를 source 한다.
installed_path() {
  json_run '
import json,sys,io
for k,v in json.load(io.open(sys.argv[1],encoding="utf-8")).get("plugins",{}).items():
    if k.startswith("disciplined-coder@") and v:
        sys.stdout.write(str(v[0].get("installPath") or "").replace(chr(92),"/")); break
' "$1/plugins/installed_plugins.json" 2>/dev/null
}
# $1=설정 홈, $2=실행 중인 플러그인 폴더. 설치 기록이 같은 캐시의 다른 버전 폴더를 가리키면 그 폴더를 낸다.
# --plugin-dir 로 실행한 저장소는 캐시의 버전 폴더가 아니므로 아무것도 내지 않는다.
# 대부분의 세션은 기록과 실행 폴더가 같으므로, 파이썬을 실행하기 전에 글자 비교로 먼저 끝낸다.
newer_installed_root() {
  local root="${2//\\//}" rec new
  root="${root%/}"
  case "${root%/*}" in */disciplined-coder) ;; *) return 0 ;; esac
  [ -f "$1/plugins/installed_plugins.json" ] || return 0
  rec="$(<"$1/plugins/installed_plugins.json")"; rec="${rec//\\\\//}"
  case "$rec" in *"/disciplined-coder/${root##*/}\""*) return 0 ;; esac
  new="$(installed_path "$1")" || return 0
  [ -f "$new/scripts/scaffold.sh" ] && [ "$new/.." -ef "$root/.." ] && [ ! "$new" -ef "$root" ] || return 0
  printf '%s' "$new"
}
# $1=새 버전 폴더. 그 폴더의 scaffold.sh 를 실행해 지침을 복사한다. 복사하지 못했으면 1 로 끝난다.
# 새 버전의 scaffold.sh 가 사용자 파일을 고쳤다고 낸 줄과 오류 줄만 낸다. 나머지 알림은 이 세션의 scaffold.sh 가 이미 냈다.
copy_rules_from() {
  local out rc=0 tmo=""
  [ -f "$1/scripts/scaffold.sh" ] || return 1
  timeout --version >/dev/null 2>&1 && tmo="timeout 8"
  out="$(CLAUDE_PLUGIN_ROOT="$1" $tmo bash "$1/scripts/scaffold.sh" 2>/dev/null)" || rc=1
  case "$out" in *"[disciplined-coder] ERROR"*|*"[disciplined-coder] WARNING: source not found"*) rc=1 ;; esac
  printf '%s\n' "$out" | grep -E '^\[disciplined-coder\] ERROR|^🔵.*사본|^  .*\(사본: ' || true
  return "$rc"
}
# $1=설정 홈. 설치되고 전역 설정에서 활성화된 kw-control-tower 폴더에 scripts/plugin-updates.ps1 이 있으면 0 이다.
# 그 파일이 있는 컨트롤 타워는 이 플러그인의 업데이트와 알림을 맡는다. 이 플러그인은 스스로 업데이트하지 않는다.
tower_updates_us() {
  local f="$1/plugins/installed_plugins.json"
  [ -f "$f" ] && case "$(<"$f")" in *'"kw-control-tower@'*) ;; *) false ;; esac || return 1
  json_run '
import json,sys,io,os
load=lambda f: json.load(io.open(f,encoding="utf-8"))
on=load(sys.argv[2]).get("enabledPlugins") or {}
for k,v in load(sys.argv[1]).get("plugins",{}).items():
    if k.startswith("kw-control-tower@") and on.get(k) is True:
        for e in v:
            if e.get("installPath") and os.path.isfile(os.path.join(e["installPath"],"scripts","plugin-updates.ps1")): sys.exit(0)
sys.exit(1)
' "$f" "$1/settings.json" 2>/dev/null
}
scaffold_hygiene() {  # $1=KDIR
  local kdir="$1" f b w keep
  # 0.1.0 까지 있던 업데이트 확인 훅이 남긴 기록을 지운다.
  rm -f "$kdir/update.seen" "$kdir/update.stuck" 2>/dev/null || true
  rmdir "$kdir/update.lock" 2>/dev/null || true
  for f in "$kdir"/*; do
    [ -e "$f" ] || continue
    b="${f##*/}"
    keep=0; for w in $SCAFFOLD_WHITELIST; do [ "$b" = "$w" ] && { keep=1; break; }; done
    [ "$keep" = 1 ] && continue
    if [ -d "$f" ]; then
      echo "[disciplined-coder] note: 비관리 디렉터리 '$b' 잔존(자동삭제 안 함, 확인 요)" >&2
      continue
    fi
    if [ -s "$f" ]; then
      echo "[disciplined-coder] note: 비관리 파일 '$b' 잔존(내용 있음 — 자동삭제 안 함, 확인 요)" >&2
    else
      rm -f "$f" || echo "[disciplined-coder] WARNING: 빈 고아 '$b' 삭제 실패(권한·잠금?) — 계속 진행" >&2
    fi
  done
}
