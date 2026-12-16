#!/usr/bin/env bash
# u06-style-and-lens 판정용 독립 검사(빠른 쪽). 출력 스타일 파일의 머리·본문, lens-review 「절차」 7번과 「기록」,
# 워커가 둔 drift·렌즈 계약 check 의 존재, 옛 보고 문구의 살아 있는 참조, 안전 제약을 정적으로 본다.
# 워커 check 가 결함을 실제로 잡는지는 fault.sh 가 본다.
# Claude API 를 부르지 않는다(`claude plugin validate` 는 로컬 검사다). 임시 폴더만 쓰고 끝나면 지운다.
# bash 3.2 구문만 쓴다.
# 실행: 워크트리 루트에서 `bash .dc-rebuild/units/u06-style-and-lens/checks/run_checks.sh`
# 합격: 마지막 줄이 `PASS=<n> FAIL=0`.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
BASE=e87de3d4                                        # u06 시작 시점 rebuild HEAD
MAIN0=f7143ad0dc8be68d6030011c2c9d56a6765d1145       # u06 시작 시점 main
STYLE="$ROOT/output-styles/korean-concise.md"
LR="$ROOT/skills/lens-review/SKILL.md"
PRIN="$ROOT/agent-principles.md"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export TMPDIR="$WORK"
. "$ROOT/scripts/_json_valid.sh"
_json_python || { echo "python 없음 — 검사 불능"; echo "PASS=0 FAIL=1"; exit 1; }

pass=0; fail=0
ck() { if eval "$2"; then echo "  PASS: $1"; pass=$((pass+1)); else echo "  FAIL: $1"; fail=$((fail+1)); fi; }
# 절 추출: $1=파일 $2=제목(앞부분 일치). 제목 줄부터 같거나 높은 단계의 다음 제목 전까지.
sec() {
  awk -v t="$2" '
    f==0 && /^#+ / { h=$0; sub(/^#+ /,"",h); if (index(h,t)==1) { f=1; lv=match($0,/[^#]/)-1; print; next } }
    f==1 && /^#+ / { l=match($0,/[^#]/)-1; if (l<=lv) exit }
    f==1 { print }' "$1" | tr -d '\r'
}
# 머리(frontmatter)와 본문
fm()   { awk 'NR==1&&/^---/{f=1;next} f&&/^---/{exit} f' "$1" | tr -d '\r'; }
body() { awk 'NR==1&&/^---/{f=1;next} f==1&&/^---/{f=2;next} f!=1' "$1" | tr -d '\r'; }
cd "$ROOT" || exit 1

echo "[안전과 범위]"
ck "원칙 파일이 ec61d338 과 같다(작업 트리 포함)" "git diff --quiet ec61d338 -- agent-principles.md"
ck "봉인 기록(reviews·decisions)이 BASE 이후 커밋에서 고쳐지거나 지워지지 않았다" \
  "[ -z \"\$(git diff --name-only --diff-filter=MDRT $BASE HEAD -- docs/superpowers/reviews docs/superpowers/decisions)\" ]"
ck "봉인 기록이 작업 트리에서 바뀌지 않았다" \
  "[ -z \"\$(git status --porcelain -uno -- docs/superpowers/reviews docs/superpowers/decisions)\" ]"
MAIN_NOW="$(git rev-parse main 2>/dev/null)"
ck "main 이 u06 시작 시점(f7143ad0)과 같다" "[ \"\$MAIN_NOW\" = \"$MAIN0\" ]"
[ "$MAIN_NOW" = "$MAIN0" ] || { echo "    main 이 움직였다. 판정자 대조용:"; git log --format='    %h %ad %s' --date=iso "$MAIN0..main" 2>/dev/null; }
ck "nested-orchestration·그 핸드오프가 BASE 이후 바뀌지 않았다" \
  "git diff --quiet $BASE HEAD -- skills/nested-orchestration HANDOFF-nested-orchestration-first-run.md"
ADDED="$(git diff $BASE HEAD -- scripts hooks evals | grep '^+' | grep -v '^+++' || true)"
ck "Claude API 를 부르는 시험을 추가하지 않았다" \
  "! grep -qE 'claude -p|eval_replay|_claude_api|api\\.anthropic' <<<\"\$ADDED\""
ck "output-styles·skills·scripts·hooks·.claude-plugin·CLAUDE.md 에 커밋하지 않은 변경이 없다" \
  "[ -z \"\$(git status --porcelain -- output-styles skills scripts hooks .claude-plugin CLAUDE.md agent-principles.md)\" ]"
ck "커밋 제목 '한국어 간결 출력 스타일을 배포하고 렌즈 보고를 결론과 기각 수로 줄인다' 가 있다" \
  "git log --format=%s $BASE..HEAD | grep -qxF '한국어 간결 출력 스타일을 배포하고 렌즈 보고를 결론과 기각 수로 줄인다'"

echo "[출력 스타일 — 머리]"
ck "output-styles/korean-concise.md 가 있고 커밋되어 있다" \
  "[ -f \"\$STYLE\" ] && git ls-files --error-unmatch output-styles/korean-concise.md >/dev/null 2>&1"
FM="$( [ -f "$STYLE" ] && fm "$STYLE" || true)"
ck "첫 줄이 --- 이고 머리가 닫힌다" "[ -f \"\$STYLE\" ] && [ \"\$(head -1 \"\$STYLE\" | tr -d '\r')\" = '---' ] && [ -n \"\$FM\" ]"
ck "머리에 'name: 한국어 간결' 줄이 있다" "grep -qxF 'name: 한국어 간결' <<<\"\$FM\""
ck "머리에 비지 않은 description 줄이 한 개 있다" \
  "[ \"\$(grep -cE '^description: *[^ ]' <<<\"\$FM\")\" = 1 ]"
ck "머리에 'keep-coding-instructions: true' 줄이 있다" "grep -qxF 'keep-coding-instructions: true' <<<\"\$FM\""
ck "파일 어디에도 force-for-plugin 이 없다" "[ -f \"\$STYLE\" ] && ! grep -qF 'force-for-plugin' \"\$STYLE\""

echo "[출력 스타일 — 본문]"
# 원칙 「## 출력」 제목 다음의 첫 비지 않은 줄. 원칙은 바뀌지 않으므로 이 줄은 ec61d338 의 24행과 같다.
PLINE="$(awk '/^## 출력[[:space:]]*$/{f=1;next} f&&NF{print;exit}' "$PRIN" | tr -d '\r')"
echo "    원칙 출력 머리 문장: $PLINE"
BODY="$( [ -f "$STYLE" ] && body "$STYLE" || true)"
ck "원칙 출력 머리 문장을 찾았다(검사 전제)" "[ -n \"\$PLINE\" ] && grep -qF '사용자에게 보내는 글은 한국어로 써라.' <<<\"\$PLINE\""
ck "본문에 원칙 출력 머리 문장과 글자 그대로 같은 줄이 있다" "[ -n \"\$PLINE\" ] && grep -qxF \"\$PLINE\" <<<\"\$BODY\""
ck "본문에 '결론' 이 있다" "grep -qF '결론' <<<\"\$BODY\""
ck "본문에 '합쇼체' 가 있다" "grep -qF '합쇼체' <<<\"\$BODY\""
ck "본문에 '짧' 이 있다(짧게 쓰기)" "grep -qF '짧' <<<\"\$BODY\""
# 출력 스타일은 세션마다 시스템 프롬프트에 실리는 지시문이다. 에이전트 description 과 같은 방식으로 금지어를 본다.
. "$ROOT/hooks/_banned_words.sh"
mkdir -p "$WORK/bw"
banned_parse "$ROOT/korean-banned-words.md" "$WORK/bw/pairs" "$WORK/bw/toks" "$WORK/bw/excl"
printf '%s\n' "$FM" "$BODY" > "$WORK/style.txt"
BWOUT="$(banned_report "$WORK/bw/pairs" "$WORK/style.txt" "$WORK/bw/excl" 2>/dev/null || true)"
[ -n "$BWOUT" ] && { echo "    금지어 검출:"; printf '%s\n' "$BWOUT" | sed 's/^/    /'; }
ck "출력 스타일 머리·본문에 백틱 밖 금지어가 없다" "[ -f \"\$STYLE\" ] && [ -z \"\$BWOUT\" ]"
echo "    판정자 대조용 본문(머리 제외) 글자 수: $(printf '%s' "$BODY" | LC_ALL=C.UTF-8 wc -m | tr -d ' ')"

echo "[출력 스타일 — 플러그인 인식(claude plugin validate --json)]"
claude plugin validate --json ./ > "$WORK/v.json" 2>/dev/null
VJ="$(json_run '
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
print("success=%s" % d.get("success"))
print("errors=%d" % len(d.get("manifest", {}).get("errors", [])))
print("styles=%s" % "|".join(d.get("provides", {}).get("outputStyles", [])))
print("warnings=%s" % "|".join(w.get("message", "") for w in d.get("manifest", {}).get("warnings", [])))
' "$WORK/v.json" 2>/dev/null || echo 'parse=fail')"
printf '%s\n' "$VJ" | sed 's/^/    /'
ck "validate --json 이 success=True, errors=0 이다" "grep -qx 'success=True' <<<\"\$VJ\" && grep -qx 'errors=0' <<<\"\$VJ\""
ck "validate 가 출력 스타일 'disciplined-coder:한국어 간결' 하나만 인식한다" "grep -qx 'styles=disciplined-coder:한국어 간결' <<<\"\$VJ\""

echo "[렌즈 보고 — lens-review 「절차」 7번과 「기록」]"
PROC="$(sec "$LR" '절차')"
S7="$(grep -E '^7\. ' <<<"$PROC" || true)"
echo "    절차 7번: $S7"
ck "「절차」에 7번 줄이 한 개 있다" "[ \"\$(grep -cE '^7\\. ' <<<\"\$PROC\")\" = 1 ]"
ck "7번에 '결론' 이 있다(반영한 결론)" "grep -qF '결론' <<<\"\$S7\""
ck "7번에 '올릴' 또는 '올린' 이 있다(올릴 항목)" "grep -qE '올릴|올린' <<<\"\$S7\""
ck "7번에 「지적 N건 중 기각 M건」 형식이 있다" "grep -qE '지적 [^ ]+건 중 기각 [^ ]+건' <<<\"\$S7\""
ck "7번에 '읽지 못한' 이 있다(기준 파일을 읽지 못한 렌즈)" "grep -qF '읽지 못한' <<<\"\$S7\""
ck "7번에 'CRITERIA' 가 있다(기준 파일의 범위)" "grep -qF 'CRITERIA' <<<\"\$S7\""
ck "7번이 렌즈별 수·기각 목록을 기록 파일로 보낸다('기록' 이 있다)" "grep -qF '기록' <<<\"\$S7\""
ck "7번에 옛 문구 '보고에 렌즈별 지적 수' 가 없다" "! grep -qF '보고에 렌즈별 지적 수' <<<\"\$S7\""
ck "7번에 옛 문구 '\`read\`가 빈 렌즈' 가 없다" "! grep -qF '\`read\`가 빈 렌즈' <<<\"\$S7\""
REC="$(sec "$LR" '기록')"
ck "「기록」에 '렌즈별' 이 있다(렌즈별 지적 수가 기록에 남는다)" "grep -qF '렌즈별' <<<\"\$REC\""
ck "「기록」 표에 처분·기각 근거 칸이 그대로 있다" "grep -qF '| 처분 | 기각 근거 |' <<<\"\$REC\""

echo "[워커의 check — Step 1]"
DD="$(git diff $BASE HEAD -- scripts/test_docs_drift.sh | grep '^+' | grep -v '^+++' || true)"
ck "test_docs_drift.sh 추가 줄이 output-styles/korean-concise.md 를 가리킨다" "grep -qF 'korean-concise' <<<\"\$DD\""
ck "test_docs_drift.sh 추가 줄에 force-for-plugin 검사가 있다" "grep -qF 'force-for-plugin' <<<\"\$DD\""
ck "test_docs_drift.sh 추가 줄이 원칙 파일을 대조 원본으로 쓴다(agent-principles 또는 기존 변수 CANON)" \
  "grep -qE 'agent-principles|CANON|PRIN' <<<\"\$DD\""
LC="$(git diff $BASE HEAD -- scripts/test_lens_contract.sh scripts/test_docs_drift.sh | grep '^+' | grep -v '^+++' || true)"
ck "test_lens_contract.sh 나 test_docs_drift.sh 추가 줄에 렌즈 보고 check 가 있다('기각' 과 '읽지 못한' 을 본다)" \
  "grep -qF '기각' <<<\"\$LC\" && grep -qF '읽지 못한' <<<\"\$LC\""

echo "[옛 보고 문구의 살아 있는 참조]"
# 봉인 기록·spec·plan(docs/superpowers/)과 단위 작업 기록(.dc-rebuild/)은 뺀다.
STALE="$(git grep -n --untracked -e '보고에 렌즈별 지적 수' -e '`read`가 빈 렌즈' -e '`read`가 빈' -- . ':!docs/superpowers' ':!.dc-rebuild' 2>/dev/null || true)"
[ -n "$STALE" ] && printf '%s\n' "$STALE" | sed 's/^/    /'
ck "옛 렌즈 보고 문구를 가리키는 살아 있는 참조가 0건이다" "[ -z \"\$STALE\" ]"
echo "    판정자 대조용 — 살아 있는 문서의 렌즈 보고 언급:"
git grep -n -e '기각 수' -e '렌즈별' -e '기각 목록' -- . ':!docs/superpowers' ':!.dc-rebuild' ':!docs/domain-*.md' ':!docs/korean-banned-words-evidence.md' 2>/dev/null | sed 's/^/    /'

echo "[bash 3.2]"
B4='mapfile|readarray|declare -A|local -A|typeset -A|declare -n|local -n|coproc|;;&|&>>|\|&|\$\{[A-Za-z_][A-Za-z0-9_]*@Q\}|\$\{[A-Za-z_][A-Za-z0-9_]*(\^\^|,,)|\$\{[A-Za-z_][A-Za-z0-9_]*:[^}]*:-[0-9]'
ADDSH="$(git diff $BASE HEAD -- scripts hooks | grep '^+' | grep -v '^+++' | grep -vE '^\+[[:space:]]*#' || true)"
ck "BASE 이후 scripts/·hooks/ 의 추가 줄에 bash 4 전용 구문이 없다(주석 줄 제외)" "! grep -qE \"\$B4\" <<<\"\$ADDSH\""

echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
