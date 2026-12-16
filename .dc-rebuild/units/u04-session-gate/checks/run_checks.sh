#!/usr/bin/env bash
# u04-session-gate 판정용 독립 검사. 워커가 쓴 scripts/test_hooks.sh 와 별개로 훅을 픽스처 입력으로 직접 실행한다.
# Claude API 를 부르지 않는다. 임시 폴더(TMPDIR)만 쓰고 끝나면 지운다. bash 3.2 구문만 쓴다.
# Windows 절대 경로 픽스처에 cygpath 가 필요하다(이 PC 의 Git Bash 에 있다).
# 실행: 워크트리 루트에서 `bash .dc-rebuild/units/u04-session-gate/checks/run_checks.sh`
# 합격: 마지막 줄이 `PASS=<n> FAIL=0`.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
PTU="$ROOT/hooks/spec_review_posttooluse.sh"
STOP="$ROOT/hooks/stop_gates.sh"
HJ="$ROOT/hooks/hooks.json"
BASE=d18c73e9   # u04 시작 시점 HEAD

WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
export TMPDIR="$WORK"
MK="$WORK/disciplined-coder"
. "$ROOT/scripts/_json_valid.sh"
_json_python || { echo "python 없음 — 검사 불능"; echo "PASS=0 FAIL=1"; exit 1; }

pass=0; fail=0
ck() { if eval "$2"; then echo "  PASS: $1"; pass=$((pass+1)); else echo "  FAIL: $1"; fail=$((fail+1)); fi; }

SA=aaaaaaaa-1111-2222-3333-444444444444
SB=bbbbbbbb-1111-2222-3333-444444444444
SC=cccccccc-1111-2222-3333-444444444444

BAD_RC=""; BAD_JSON=""
note() {  # 종료 코드와 JSON 유효성을 모은다. $1=무엇
  [ "$RC" -eq 0 ] || BAD_RC="$BAD_RC [$RC] $1"$'\n'
  if [ -n "$OUT" ]; then printf '%s' "$OUT" | json_valid_stdin >/dev/null 2>&1 || BAD_JSON="$BAD_JSON $1"$'\n'; fi
}
# PostToolUse 실행. 훅 프로세스의 현재 폴더는 픽스처 저장소 밖($WORK)이다 — 뿌리는 파일의 폴더로 구해야 한다.
ptu_raw() { OUT="$( cd "$WORK" && printf '%s' "$1" | CLAUDE_PROJECT_DIR="$2" bash "$PTU" 2>"$WORK/err" )"; RC=$?; note "ptu $1"; }
stop_raw() { OUT="$( cd "$WORK" && printf '%s' "$1" | bash "$STOP" 2>"$WORK/err" )"; RC=$?; note "stop $1"; }
win() { cygpath -w "$1"; }
jesc() { local s="$1"; s="${s//\\/\\\\}"; printf '%s' "$s"; }   # JSON 문자열 안의 역슬래시
# $1=sid(빈 값이면 필드 생략) $2=cwd $3=도구 $4=file_path
JP() {
  local sidf=""
  [ -n "$1" ] && sidf="\"session_id\":\"$1\","
  if [ "$3" = Edit ]; then
    printf '{%s"transcript_path":"x","cwd":"%s","hook_event_name":"PostToolUse","tool_name":"Edit","tool_input":{"file_path":"%s","old_string":"a","new_string":"b"},"tool_response":{"success":true}}' "$sidf" "$(jesc "$2")" "$(jesc "$4")"
  else
    printf '{%s"transcript_path":"x","cwd":"%s","hook_event_name":"PostToolUse","tool_name":"Write","tool_input":{"file_path":"%s","content":"draft"},"tool_response":{"success":true}}' "$sidf" "$(jesc "$2")" "$(jesc "$4")"
  fi
}
# $1=sid 필드 원문(예: "\"session_id\":\"x\",") $2=cwd(Windows 형식) $3=추가 필드
JS() { printf '{%s"transcript_path":"x","cwd":"%s","hook_event_name":"Stop"%s}' "$1" "$(jesc "$2")" "${3:-}"; }
sidf() { printf '"session_id":"%s",' "$1"; }
# 출력이 Stop 차단이고 사유에 주어진 경로가 모두 있는가.
is_block() {
  [ -n "$OUT" ] || return 1
  printf '%s' "$OUT" | json_run 'import json,sys
d=json.load(sys.stdin); r=str(d.get("reason") or "")
sys.exit(0 if d.get("decision")=="block" and all(p in r for p in sys.argv[1:]) else 1)' "$@"
}
is_review() {  # PostToolUse 리뷰 지시가 나왔는가
  [ -n "$OUT" ] || return 1
  printf '%s' "$OUT" | json_run 'import json,sys
h=(json.load(sys.stdin).get("hookSpecificOutput") or {})
sys.exit(0 if h.get("hookEventName")=="PostToolUse" and "lens-review" in str(h.get("additionalContext") or "") else 1)'
}
newrepo() { local g; g="$(mktemp -d)"; ( cd "$g" && git init -q && git config user.email t@t && git config user.name t && git config core.autocrlf false && printf 'seed\n' > README.md && git add -A && git commit -qm seed ); mkdir -p "$g/docs/superpowers/specs" "$g/docs/superpowers/plans" "$g/src"; printf '%s' "$g"; }
WL() { printf '%s' "$MK/spec-writes-$1"; }
inlist() { [ -f "$(WL "$1")" ] && grep -qxF "$2" "$(WL "$1")"; }
MARK='<!-- spec-review: passed -->'

echo "[파일과 연결]"
ck "hooks/spec_gate_sessionstart.sh 가 없다" "[ ! -e '$ROOT/hooks/spec_gate_sessionstart.sh' ]"
ck "hooks.json 이 올바른 JSON 이고 spec_gate_sessionstart 가 없다" "json_valid_stdin < '$HJ' && ! grep -qF spec_gate_sessionstart '$HJ'"
ck "hooks.json 에 scaffold·copy_rules(SessionStart), spec_review_posttooluse(PostToolUse Write|Edit), stop_gates(Stop) 연결이 남는다" \
  "json_run 'import json,sys
h=json.load(open(sys.argv[1],encoding=\"utf-8\"))[\"hooks\"]
def cmds(ev, m=None): return [x[\"command\"] for g in h.get(ev,[]) if m is None or g.get(\"matcher\")==m for x in g[\"hooks\"]]
ok = any(\"scaffold.sh\" in c for c in cmds(\"SessionStart\")) and any(\"copy_rules_sessionstart.sh\" in c for c in cmds(\"SessionStart\")) \
 and any(\"spec_review_posttooluse.sh\" in c for c in cmds(\"PostToolUse\",\"Write|Edit\")) and any(\"stop_gates.sh\" in c for c in cmds(\"Stop\"))
sys.exit(0 if ok else 1)' '$HJ'"
LIVE="$(git -C "$ROOT" grep -n --untracked -e spec_gate_sessionstart -- . ':!docs/superpowers/' ':!.dc-rebuild/' 2>/dev/null)"
ck "spec_gate_sessionstart 를 가리키는 살아 있는 참조가 0건(docs/superpowers/·.dc-rebuild/ 제외)" "[ -z \"\$LIVE\" ]"
[ -z "$LIVE" ] || printf '%s\n' "$LIVE" | sed 's/^/    /'
ck "원칙 파일이 ec61d338 과 같다(작업 트리 포함)" "git -C '$ROOT' diff --quiet ec61d338 -- agent-principles.md"

echo "[쓰기 목록 — Windows 절대 경로 정규화]"
G="$(newrepo)"; WG="$(win "$G")"
printf 'draft\n' > "$G/docs/superpowers/plans/x.md"
[ -e "$MK" ] && rm -rf "$MK"
ptu_raw "$(JP "$SA" "$WG" Write "$WG\\docs\\superpowers\\plans\\x.md")" "$G"
ck "마커 없는 plan 의 Write → 리뷰 지시는 지금처럼 나온다" "is_review"
ck "쓰기 목록 파일이 생긴다(표식 폴더가 없던 상태에서)" "[ -f '$(WL "$SA")' ]"
ck "쓰기 목록이 정확히 'docs/superpowers/plans/x.md' 한 줄이다" "[ \"\$(cat '$(WL "$SA")' 2>/dev/null)\" = 'docs/superpowers/plans/x.md' ]"
ptu_raw "$(JP "$SA" "$WG" Write "$G/docs/superpowers/plans/x.md")" "$G"
ptu_raw "$(JP "$SA" "$WG" Write "$WG\\docs\\superpowers\\plans\\x.md")" "$G"
ck "같은 파일을 POSIX 경로·Windows 경로로 다시 써도 한 줄이다(중복 없음)" "[ \"\$(grep -c . '$(WL "$SA")')\" = 1 ]"

echo "[쓰기 목록 — 대상과 마커]"
G3="$(newrepo)"; WG3="$(win "$G3")"
printf 'body\n%s\n' "$MARK" > "$G3/docs/superpowers/specs/m3.md"
ptu_raw "$(JP "$SC" "$WG3" Write "$WG3\\docs\\superpowers\\specs\\m3.md")" "$G3"
ck "마커 있는 spec → 리뷰 지시 출력 없음" "[ -z \"\$OUT\" ]"
ck "마커 있는 spec 도 쓰기 목록에 남는다(마커와 무관)" "inlist '$SC' 'docs/superpowers/specs/m3.md'"
printf 'draft\n' > "$G3/docs/superpowers/specs/e3.md"
ptu_raw "$(JP "$SC" "$WG3" Edit "$WG3\\docs\\superpowers\\specs\\e3.md")" "$G3"
ck "Edit 도 쓰기 목록에 남는다" "inlist '$SC' 'docs/superpowers/specs/e3.md'"
printf 'x\n' > "$G3/src/a.md"
ptu_raw "$(JP "$SC" "$WG3" Write "$WG3\\src\\a.md")" "$G3"
ck "spec·plan 이 아닌 경로는 쓰기 목록에 없다" "! grep -qF 'src/a.md' '$(WL "$SC")'"
printf 'draft\n' > "$G3/docs/superpowers/plans/n3.md"
ptu_raw "$(JP "" "$WG3" Write "$WG3\\docs\\superpowers\\plans\\n3.md")" "$G3"
ck "session_id 없는 Write → 리뷰 지시는 나온다" "is_review"
ck "session_id 없는 Write → 이름 없는 쓰기 목록(spec-writes-)을 만들지 않는다" "[ ! -e '$MK/spec-writes-' ]"

echo "[Stop — 세션 A 차단, 세션 B 통과]"
stop_raw "$(JS "$(sidf "$SA")" "$WG")"
ck "세션 A 의 Stop → 차단, 사유에 docs/superpowers/plans/x.md" "is_block docs/superpowers/plans/x.md"
stop_raw "$(JS "$(sidf "$SB")" "$WG")"
ck "세션 B 의 Stop → 출력 없음" "[ -z \"\$OUT\" ]"
mkdir -p "$MK"; printf 'docs/superpowers/plans/x.md\n' > "$MK/session-start-$SA"
stop_raw "$(JS "$(sidf "$SA")" "$WG")"
ck "세션 A 의 두 번째 Stop(stop_hook_active 없음)도 차단(남아 있는 옛 session-start 표시에 x.md 가 있어도)" "is_block docs/superpowers/plans/x.md"
stop_raw "$(JS "$(sidf "$SA")" "$WG" ',"stop_hook_active":true')"
ck "stop_hook_active:true → 출력 없음(루프가드)" "[ -z \"\$OUT\" ]"
stop_raw "$(JS "" "$WG")"
ck "session_id 없음 → 차단" "is_block docs/superpowers/plans/x.md"
stop_raw "$(JS '"session_id":"",' "$WG")"
ck "session_id 빈 값 → 차단" "is_block docs/superpowers/plans/x.md"
printf 'draft\n%s\n' "$MARK" > "$G/docs/superpowers/plans/x.md"
stop_raw "$(JS "$(sidf "$SA")" "$WG")"
ck "마커를 단 뒤 세션 A 의 Stop → 출력 없음" "[ -z \"\$OUT\" ]"

echo "[Stop — 세션 A 가 쓰고 커밋한 plan(HEAD 추가)]"
G2="$(newrepo)"; WG2="$(win "$G2")"
printf 'draft\n' > "$G2/docs/superpowers/plans/y2.md"
ptu_raw "$(JP "$SA" "$WG2" Write "$WG2\\docs\\superpowers\\plans\\y2.md")" "$G2"
( cd "$G2" && git add -A && git commit -qm 'add plan' )
ck "커밋 뒤 작업 트리에 spec·plan 변경이 없다(픽스처 확인)" "[ -z \"\$(git -C '$G2' status --porcelain)\" ]"
stop_raw "$(JS "$(sidf "$SA")" "$WG2")"
ck "세션 A → 차단, 사유에 docs/superpowers/plans/y2.md" "is_block docs/superpowers/plans/y2.md"
stop_raw "$(JS "$(sidf "$SB")" "$WG2")"
ck "세션 B → 출력 없음" "[ -z \"\$OUT\" ]"
stop_raw "$(JS "" "$WG2")"
ck "session_id 없음 → 차단(HEAD 추가)" "is_block docs/superpowers/plans/y2.md"

echo "[Stop — session_id 없음은 신규 마커 없는 spec·plan 전부]"
G4="$(newrepo)"; WG4="$(win "$G4")"
printf 'a\n' > "$G4/docs/superpowers/specs/a4.md"
printf 'b\n' > "$G4/docs/superpowers/plans/b4.md"
( cd "$G4" && git add docs/superpowers/plans/b4.md )
stop_raw "$(JS "" "$WG4")"
ck "쓰기 목록에 없는 미추적 spec 과 추가(A) plan 을 모두 차단 사유에 넣는다" "is_block docs/superpowers/specs/a4.md docs/superpowers/plans/b4.md"
stop_raw "$(JS "$(sidf "$SB")" "$WG4")"
ck "같은 저장소에서 쓰기 목록이 없는 세션 → 출력 없음" "[ -z \"\$OUT\" ]"

echo "[Stop — 기존 문서 수정은 차단하지 않는다]"
G5="$(newrepo)"; WG5="$(win "$G5")"
printf 'old\n' > "$G5/docs/superpowers/plans/o5.md"
( cd "$G5" && git add -A && git commit -qm old && printf 'seed2\n' >> README.md && git commit -qam seed2 )
printf 'old edited\n' > "$G5/docs/superpowers/plans/o5.md"
ptu_raw "$(JP "$SA" "$WG5" Edit "$WG5\\docs\\superpowers\\plans\\o5.md")" "$G5"
ck "추적 중인 plan 의 Edit 도 쓰기 목록에 남는다" "inlist '$SA' 'docs/superpowers/plans/o5.md'"
stop_raw "$(JS "$(sidf "$SA")" "$WG5")"
ck "HEAD 이전에 커밋된 plan 을 고친 세션 A → 출력 없음" "[ -z \"\$OUT\" ]"

echo "[7일 지난 표시 정리]"
mkdir -p "$MK"
: > "$MK/spec-writes-old"; touch -d '2000-01-01' "$MK/spec-writes-old"
: > "$MK/session-start-old"; touch -d '2000-01-01' "$MK/session-start-old"
: > "$MK/spec-writes-recent"; touch -d '6 days ago' "$MK/spec-writes-recent"
: > "$MK/delegated-old"; touch -d '2000-01-01' "$MK/delegated-old"
G6="$(newrepo)"; WG6="$(win "$G6")"
printf 'draft\n' > "$G6/docs/superpowers/specs/s6.md"
ptu_raw "$(JP "$SC" "$WG6" Write "$WG6\\docs\\superpowers\\specs\\s6.md")" "$G6"
ck "7일 지난 spec-writes-* 를 PostToolUse 훅이 지운다" "[ ! -e '$MK/spec-writes-old' ]"
ck "7일 지난 session-start-* 를 PostToolUse 훅이 지운다" "[ ! -e '$MK/session-start-old' ]"
ck "6일 된 spec-writes-* 는 남긴다" "[ -e '$MK/spec-writes-recent' ]"
ck "다른 훅의 표식(delegated-*)은 지우지 않는다" "[ -e '$MK/delegated-old' ]"
ck "정리 뒤에도 이번 Write 는 기록된다" "inlist '$SC' 'docs/superpowers/specs/s6.md'"

echo "[모든 실행]"
ck "모든 훅 실행의 종료 코드가 0" "[ -z \"\$BAD_RC\" ]"
[ -z "$BAD_RC" ] || printf '%s' "$BAD_RC" | sed 's/^/    /'
ck "출력이 있으면 모두 올바른 JSON" "[ -z \"\$BAD_JSON\" ]"
[ -z "$BAD_JSON" ] || printf '%s' "$BAD_JSON" | sed 's/^/    /'

echo "[참조 문구 — plan Step 4]"
sect() { awk -v h="$2" '$0==h{f=1;next} f&&/^## /{exit} f' "$1"; }
HEADC="$(awk 'NR==1{next} /^#/{print;next} {exit}' "$STOP")"
ck "stop_gates.sh 의 주석·코드 어디에도 spec_gate_sessionstart·session-start·세션 시작 표시가 없다" "! grep -qE 'spec_gate_sessionstart|session-start|세션 시작 표시' '$STOP'"
ck "stop_gates.sh 머리 주석이 쓰기 목록(spec-writes)을 가리킨다" "printf '%s' \"\$HEADC\" | grep -qE 'spec-writes|쓰기 목록'"
ck "저장소 CLAUDE.md 「훅과 봉인」에 이 세션이 쓴 문서만 본다는 문장이 있다" "sect '$ROOT/CLAUDE.md' '## 훅과 봉인' | grep -qF '이 세션이 쓴'"
ck "lens-review 「실행」에 포그라운드 실행 문장이 있다" "sect '$ROOT/skills/lens-review/SKILL.md' '## 실행' | grep -qF '설계 문서 리뷰의 렌즈는 결과를 기다리는 방식(포그라운드)으로 실행하라'"
ck "lens-review 「설계 문서」에서 옛 문장이 빠졌다" "! grep -qF 'Stop 훅은 마커 유무만 보고 턴당 1회만 차단하므로' '$ROOT/skills/lens-review/SKILL.md'"
ck "lens-review 「설계 문서」에 새 문장이 있다" "sect '$ROOT/skills/lens-review/SKILL.md' '## 설계 문서' | grep -qF 'Stop 훅은 이 세션이 쓴 문서의 마커만 보므로'"

echo "[워커의 시험]"
ck "test_hooks.sh 가 쓰기 목록(spec-writes)을 시험한다" "grep -qF 'spec-writes' '$ROOT/scripts/test_hooks.sh'"
ck "test_hooks.sh 에 Windows 형식 경로 픽스처가 있다(cygpath 또는 드라이브 문자 경로)" "grep -qE 'cygpath|[A-Za-z]:\\\\\\\\' '$ROOT/scripts/test_hooks.sh'"

echo "[bash 3.2 호환 — 정적]"
B4='mapfile|readarray|declare -A|local -A|typeset -A|declare -n|local -n|coproc|;;&|&>>|\|&|\$\{[A-Za-z_][A-Za-z0-9_]*@[QEPAa]\}|\$\{[A-Za-z_][A-Za-z0-9_]*(,,|\^\^|,|\^)\}'
ck "spec_review_posttooluse.sh·stop_gates.sh·_hook_input.sh·_spec_marker.sh 에 bash 4 전용 구문이 없다" \
  "! grep -nE '$B4' '$PTU' '$STOP' '$ROOT/hooks/_hook_input.sh' '$ROOT/hooks/_spec_marker.sh' | grep -vE ':[0-9]+:[[:space:]]*#'"

echo "[커밋과 변경 범위]"
ck "커밋 제목 'Stop 게이트가 이 세션이 쓴 spec·plan 만 보게 한다' 가 있다" "git -C '$ROOT' log $BASE..HEAD --format=%s | grep -qxF 'Stop 게이트가 이 세션이 쓴 spec·plan 만 보게 한다'"
ck "그 커밋 본문에 session_id 확인 결과가 있다(낱말 session_id 포함)" "git -C '$ROOT' log $BASE..HEAD --format='%s%n%b%n--END--' | awk '/^Stop 게이트가 이 세션이 쓴 spec·plan 만 보게 한다\$/{f=1} f&&/^--END--\$/{exit} f' | grep -qF session_id"
ck "hooks·scripts·skills·CLAUDE.md·.claude 에 커밋하지 않은 변경이 없다" "[ -z \"\$(git -C '$ROOT' status --porcelain -- hooks scripts skills CLAUDE.md .claude)\" ]"
FORBID="$(git -C "$ROOT" diff --name-only $BASE HEAD | grep -E '^(agent-principles\.md|skills/nested-orchestration/|HANDOFF-nested-orchestration-first-run\.md|docs/superpowers/reviews/|docs/superpowers/decisions/)' || true)"
ck "손대지 않을 파일(원칙, nested-orchestration, 봉인 기록)이 바뀌지 않았다" "[ -z \"\$FORBID\" ]"
[ -z "$FORBID" ] || printf '%s\n' "$FORBID" | sed 's/^/    /'
ck "Claude API 를 부르는 시험을 추가하지 않았다" "! git -C '$ROOT' diff $BASE HEAD -- scripts/ hooks/ | grep -E '^\+' | grep -qE 'claude -p|eval_replay|_claude_api|api\.anthropic'"

echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
