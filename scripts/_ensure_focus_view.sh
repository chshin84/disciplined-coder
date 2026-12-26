#!/usr/bin/env bash
# 공유 헬퍼: 사용자 설정(settings.json)에 viewMode=focus 를 PC 마다 한 번만 채운다. 소비자는 scaffold.sh 다.
# 포커스 보기는 마지막 메시지, 도구 호출 한 줄 요약, 최종 답만 보여 준다(2026-12-26 사용자 지시 「디시코더 사용자에게 적용되길 원한드데」).
# 지킬 규칙은 skills/domain-plugin/SKILL.md 「사용자 설정 파일을 고칠 때 지킬 것」이 소유한다.
# 사용자가 고른 값이 있으면 건드리지 않는다: viewMode 나 verbose 가 있거나, 포커스 보기가 동작하지 않는
# 이전 화면(tui=default)을 골랐을 때다. 한 번 채운 PC 는 표시 파일로 기억해, 사용자가 키를 지워도 다시 넣지 않는다.
# 호출자가 _json_valid.sh 를 먼저 source 한다.

# $1=설정 홈, $2=표시 파일. 고쳤으면 "<설정 경로>|<사본 경로>"를 출력한다. 실패 사유는 stderr 로 내고 0 으로 끝난다.
ensure_focus_view() {
  local f="$1/settings.json" mark="$2" tmp="$1/settings.json.dc-view-tmp" bak rc=0
  local warn="[disciplined-coder] WARNING: 포커스 보기 설정을 건너뛴다 —"
  [ -f "$f" ] && [ ! -e "$mark" ] || return 0
  local prog='
import json,sys,io
f,tmp=sys.argv[1:3]
d=json.load(io.open(f,encoding="utf-8"))
if not isinstance(d,dict): sys.exit(1)
if "viewMode" in d or "verbose" in d or d.get("tui")=="default": sys.exit(10)
d["viewMode"]="focus"
try:
    with io.open(tmp,"w",encoding="utf-8",newline="\n") as o: o.write(json.dumps(d,ensure_ascii=False,indent=2)+"\n")
    with io.open(tmp,encoding="utf-8") as i: json.load(i)
except Exception:
    sys.exit(5)
'
  _json_python || { echo "$warn 파이썬이 없어 JSON을 다룰 수 없다" >&2; return 0; }
  PYTHONUTF8=1 "$_JSON_PY" -c "$prog" "$f" "$tmp" >/dev/null 2>&1 || rc=$?
  if [ "$rc" -eq 0 ]; then
    # 자동 갱신이 같은 초에 만든 사본을 덮어쓰지 않게 이름을 다르게 둔다.
    bak="$f.$(date +%Y%m%d-%H%M%S).view.bak"
    # 표시 파일을 먼저 남긴다. 표시를 못 남기면 사용자가 지운 키를 매 세션 다시 넣게 되므로 설정도 고치지 않는다.
    if cp "$f" "$bak" 2>/dev/null && : 2>/dev/null > "$mark"; then
      if mv "$tmp" "$f" 2>/dev/null; then echo "$f|$bak"; return 0; fi
      rm -f "$mark"
    fi
    rc=5
  fi
  rm -rf "$tmp"
  case "$rc" in
    10) ;;
    5) echo "$warn $f 는 읽었으나 고쳐 쓰지 못했다(그 폴더에 쓸 수 있게 되면 다음 세션에 다시 시도한다)" >&2 ;;
    *) echo "$warn $f 를 읽지 못했거나 내용이 JSON이 아니다" >&2 ;;
  esac
}
