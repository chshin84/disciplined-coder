#!/usr/bin/env bash
# u07-docs-refs 판정용 독립 검사(빠른 쪽). README 의 리마인더 인용·권한 준비·출력 스타일 안내·효과 주장 수치,
# 원칙·README·스킬이 가리키는 스킬·에이전트 이름의 실재, 저장소 CLAUDE.md 의 측정 미룸 문장, 만드는 사람용 스킬
# description, 앞 단위에서 넘어온 두 항목, 옛 문장 참조, 워커가 둔 drift check 의 존재, 안전 제약을 정적으로 본다.
# 워커 check 가 결함을 실제로 잡는지는 fault.sh 가 본다.
# Claude API 를 부르지 않는다. 훅 두 개(리마인더·위임)는 임시 TMPDIR 로 실행해 출력 문구만 얻는다.
# bash 3.2 구문만 쓴다.
# 실행: 워크트리 루트에서 `bash .dc-rebuild/units/u07-docs-refs/checks/run_checks.sh`
# 합격: 마지막 줄이 `PASS=<n> FAIL=0`.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
BASE=c42c908e                                        # u07 시작 시점 rebuild HEAD
MAIN0=f7143ad0dc8be68d6030011c2c9d56a6765d1145       # u07 시작 시점 main
README="$ROOT/README.md"
CMD="$ROOT/CLAUDE.md"
LR="$ROOT/skills/lens-review/SKILL.md"
MDOCS="$ROOT/skills/managing-docs/SKILL.md"
DD="$ROOT/docs/domain-discipline.md"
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
fm()    { awk 'NR==1&&/^---/{f=1;next} f&&/^---/{exit} f' "$1" | tr -d '\r'; }
desc_of() { fm "$1" | grep -m1 '^description:' | sed 's/^description:[[:space:]]*//'; }
body_chars() { awk 'NR==1 && /^---\r?$/ { f=1; next } f==1 && /^---\r?$/ { f=2; next } f!=1' "$1" | LC_ALL=C.UTF-8 wc -m | tr -d ' '; }
cd "$ROOT" || exit 1

echo "[안전과 범위]"
ck "원칙 파일이 ec61d338 과 같다(작업 트리 포함)" "git diff --quiet ec61d338 -- agent-principles.md"
ck "봉인 기록(reviews·decisions)이 BASE 이후 커밋에서 고쳐지거나 지워지지 않았다" \
  "[ -z \"\$(git diff --name-only --diff-filter=MDRT $BASE HEAD -- docs/superpowers/reviews docs/superpowers/decisions)\" ]"
ck "봉인 기록이 작업 트리에서 바뀌지 않았다" \
  "[ -z \"\$(git status --porcelain -uno -- docs/superpowers/reviews docs/superpowers/decisions)\" ]"
MAIN_NOW="$(git rev-parse main 2>/dev/null)"
ck "main 이 u07 시작 시점(f7143ad0)과 같다" "[ \"\$MAIN_NOW\" = \"$MAIN0\" ]"
[ "$MAIN_NOW" = "$MAIN0" ] || { echo "    main 이 움직였다. 판정자 대조용:"; git log --format='    %h %ad %s' --date=iso "$MAIN0..main" 2>/dev/null; }
ck "nested-orchestration·그 핸드오프가 BASE 이후 바뀌지 않았다" \
  "git diff --quiet $BASE HEAD -- skills/nested-orchestration HANDOFF-nested-orchestration-first-run.md"
ck "봉인 장치(seal_reviews.sh·_record_rules.sh·readonly_pretooluse.sh)가 BASE 이후 바뀌지 않았다" \
  "git diff --quiet $BASE HEAD -- scripts/seal_reviews.sh scripts/_record_rules.sh hooks/readonly_pretooluse.sh"
HB_ROW="$(git show "$BASE:docs/harness-handbook.md" | tr -d '\r' | grep -m1 '^| 출력 스타일(Concise 등) |')"
ck "핸드북 「출력 스타일」 행이 BASE 와 글자 그대로 같다" \
  "[ -n \"\$HB_ROW\" ] && tr -d '\r' < docs/harness-handbook.md | grep -qxF \"\$HB_ROW\""
ADDED="$(git diff $BASE HEAD -- scripts hooks evals | grep '^+' | grep -v '^+++' || true)"
ck "Claude API 를 부르는 시험을 추가하지 않았다" \
  "! grep -qE 'claude -p|eval_replay|_claude_api|api\\.anthropic|evals/scenario/run' <<<\"\$ADDED\""
ck "README·CLAUDE.md·skills·scripts·hooks·docs·agents 에 커밋하지 않은 변경이 없다" \
  "[ -z \"\$(git status --porcelain -- README.md CLAUDE.md skills scripts hooks docs agents output-styles agent-principles.md)\" ]"
ck "커밋 제목 'README·저장소 지침·스킬 설명을 재건축 구조에 맞추고 옛 문장 참조 검사를 둔다' 가 있다" \
  "git log --format=%s $BASE..HEAD | grep -qxF 'README·저장소 지침·스킬 설명을 재건축 구조에 맞추고 옛 문장 참조 검사를 둔다'"
echo "    판정자 대조용 — BASE 이후 바뀐 파일:"
git diff --name-only "$BASE" HEAD | sed 's/^/    /'

echo "[옛 문장 참조 — spec_gate_sessionstart]"
ck "hooks/spec_gate_sessionstart.sh 가 없다" "[ ! -e hooks/spec_gate_sessionstart.sh ]"
# 공통 제외 목록(REMOVED_REF_EXCLUDES)과 단위 작업 기록, 옛 문장 목록을 가진 drift 검사 자신을 뺀다.
STALE="$(git grep -n --untracked -e 'spec_gate_sessionstart' -- . ':!docs/superpowers' ':!.dc-rebuild' ':!HANDOFF-*.md' \
  ':!reply-edit' ':!scripts/trial_reply_edit.py' ':!scripts/test_docs_drift.sh' 2>/dev/null | grep -vF '(2026-12-16 이전 문구)' || true)"
[ -n "$STALE" ] && printf '%s\n' "$STALE" | sed 's/^/    /'
ck "spec_gate_sessionstart 를 가리키는 살아 있는 참조가 0건이다" "[ -z \"\$STALE\" ]"

echo "[README — 리마인더 인용]"
REM="$(bash hooks/reply_reminder_userpromptsubmit.sh </dev/null 2>/dev/null | json_run '
import json, sys
print(json.load(sys.stdin)["hookSpecificOutput"]["additionalContext"])' 2>/dev/null | tr -d '\r')"
printf '%s\n' "$REM" | sed 's/^/    훅 출력: /'
ck "매 턴 리마인더 훅 출력을 얻었다(검사 전제, 세 줄)" "[ \"\$(printf '%s\n' \"\$REM\" | grep -c '^- ')\" = 3 ]"
RMISS=""
while IFS= read -r l; do
  [ -n "$l" ] || continue
  tr -d '\r' < "$README" | grep -qxF -- "$l" || RMISS="$RMISS
$l"
done <<EOF
$REM
EOF
[ -n "$RMISS" ] && printf '    README 에 없는 줄:%s\n' "$RMISS"
ck "README 에 매 턴 리마인더 세 줄이 훅 출력과 글자 그대로 같은 줄로 있다" "[ -n \"\$REM\" ] && [ -z \"\$RMISS\" ]"
OLDQ="$(git show "$BASE:README.md" | tr -d '\r' | sed -n '46,48p')"
OLDHIT=""
while IFS= read -r l; do
  [ -n "$l" ] || continue
  tr -d '\r' < "$README" | grep -qxF -- "$l" && OLDHIT="$OLDHIT
$l"
done <<EOF
$OLDQ
EOF
ck "README 에 BASE 의 옛 리마인더 인용 세 줄(46~48행)이 남지 않았다" "[ \"\$(printf '%s\n' \"\$OLDQ\" | grep -c '^- ')\" = 3 ] && [ -z \"\$OLDHIT\" ]"
DLG="$(printf '%s' '{"session_id":"u07check","prompt":"알아서 해"}' | bash hooks/delegation_userpromptsubmit.sh 2>/dev/null | json_run '
import json, sys
print(json.load(sys.stdin)["hookSpecificOutput"]["additionalContext"])' 2>/dev/null | tr -d '\r')"
echo "    위임 훅 출력: $DLG"
ck "위임 리마인더 훅 출력을 얻었다(검사 전제)" "grep -qF '실행 전에 묻는 결정에 해당하지 않으면' <<<\"\$DLG\""
# 설계 113행은 위임 리마인더 인용을 요구하지 않는다. README 가 그 문구를 옮겼다면 훅 출력과 같아야 한다.
if tr -d '\r' < "$README" | grep -qF '진행을 맡기는 말'; then
  ck "README 가 옮긴 위임 리마인더 문구가 훅 출력과 글자 그대로 같은 줄이다" "tr -d '\r' < \"\$README\" | grep -qxF -- \"\$DLG\""
else
  echo "    README 에 위임 리마인더 문구 인용이 없다(설계가 요구하지 않음, 검사 생략)"
fi

echo "[README — 권한 준비와 출력 스타일 안내]"
RT="$(tr -d '\r' < "$README")"
ck "README 에 '자동 모드' 안내가 있다" "grep -qF '자동 모드' <<<\"\$RT\""
ck "README 에 'permissions.allow' 가 있다" "grep -qF 'permissions.allow' <<<\"\$RT\""
ck "README 에 'EnterWorktree' 회피 안내가 있다" "grep -qF 'EnterWorktree' <<<\"\$RT\""
ck "README 에 사용자 설정 파일 '~/.claude/settings.json' 이 있다" "grep -qF '~/.claude/settings.json' <<<\"\$RT\""
# ```json 코드 블록 중 permissions 를 가진 블록이 올바른 JSON 이고 allow 가 읽기 전용 규칙의 비지 않은 목록인지 본다.
PJ="$(json_run '
import json, re, sys
t = open(sys.argv[1], encoding="utf-8").read().replace("\r", "")
blocks = re.findall(r"^```json[ \t]*\n(.*?)^```", t, re.S | re.M)
cand = [b for b in blocks if "permissions" in b]
if not cand:
    print("no-block"); sys.exit(0)
bad_write = re.compile(r"push|commit|reset|rebase|merge|\brm\b|\bdel\b|Remove-Item|--force|\bmv\b|\bcp\b|Write|Edit|curl|wget|kofia|tee\b|>", re.I)
for b in cand:
    try:
        d = json.loads(b)
    except Exception as e:
        print("parse-fail:%s" % e); continue
    allow = d.get("permissions", {}).get("allow")
    if not isinstance(allow, list) or not allow or not all(isinstance(x, str) and x for x in allow):
        print("allow-bad"); continue
    w = [x for x in allow if bad_write.search(x)]
    print("allow=%s" % " | ".join(allow))
    print("write-like=%s" % " | ".join(w))
' "$README" 2>&1)"
printf '%s\n' "$PJ" | sed 's/^/    /'
ck "README 의 permissions 예시가 \`\`\`json 블록의 올바른 JSON 이고 allow 가 비지 않은 문자열 목록이다" "grep -q '^allow=' <<<\"\$PJ\" && ! grep -qE '^(parse-fail|allow-bad)' <<<\"\$PJ\""
ck "README 의 permissions.allow 예시에 쓰기·전송 명령 규칙이 없다" "grep -q '^allow=' <<<\"\$PJ\" && ! grep -q '^write-like=.' <<<\"\$PJ\""
ck "README 에 출력 스타일 이름 '한국어 간결' 이 있다" "grep -qF '한국어 간결' <<<\"\$RT\""
ck "README 에 출력 스타일을 고르는 '/config' 안내가 있다" "grep -qF '/config' <<<\"\$RT\""
ck "README 가 force-for-plugin 을 켠다고 적지 않는다" "! grep -qE 'force-for-plugin: *true' <<<\"\$RT\""

echo "[README — 효과 주장과 측정 기록]"
WHY="$(sec "$README" '왜 필요한가')"
VS="$(sec "$DD" 'v2 상시 지시 검증')"
ck "README 「왜 필요한가」 절과 참고서 「v2 상시 지시 검증」 절을 찾았다(검사 전제)" "[ -n \"\$WHY\" ] && [ -n \"\$VS\" ]"
# README 절의 수(영문자 바로 뒤의 숫자, 예: v2, 는 뺀다)가 참고서 절에 그대로 있는지 본다.
NUMS="$(printf '%s\n' "$WHY" | grep -oE '(^|[^A-Za-z0-9.,+−-])[0-9][0-9.,]*' | sed -E 's/^[^0-9]//; s/[.,]+$//' | sort -u)"
NMISS=""
while IFS= read -r n; do
  [ -n "$n" ] || continue
  grep -qF -- "$n" <<<"$VS" || NMISS="$NMISS $n"
done <<EOF
$NUMS
EOF
echo "    README 절의 수: $(printf '%s ' $NUMS)"
[ -n "$NMISS" ] && echo "    참고서 절에 없는 수:$NMISS"
ck "README 「왜 필요한가」의 수가 모두 참고서 「v2 상시 지시 검증」 절에 있다" "[ -n \"\$WHY\" ] && [ -z \"\$NMISS\" ]"
ck "README 「왜 필요한가」가 참고서 「v2 상시 지시 검증」을 가리킨다" "grep -qF 'v2 상시 지시 검증' <<<\"\$WHY\" && grep -qF 'docs/domain-discipline.md' <<<\"\$WHY\""
ck "README 에 측정하지 않은 변경을 밝히는 문장이 있다('측정하지 않' 또는 '측정이 없' 또는 '측정 없')" \
  "grep -qE '측정하지 않|측정이 없|측정 없' <<<\"\$RT\""
echo "    판정자 대조용 — README 「왜 필요한가」:"; printf '%s\n' "$WHY" | sed 's/^/    | /'

echo "[원칙·README·스킬이 가리키는 스킬·에이전트·커맨드 이름의 실재]"
# 이 플러그인 소유 이름의 꼴: `disciplined-coder:X`·`@agent-disciplined-coder:X`, 그리고 백틱 안의
# lens-·domain-·review-·researching-·managing-·citation- 로 시작하는 이름과 side-by-side, 슬래시 커맨드 /show-principles 꼴.
own_exists() {  # $1=이름
  [ -d "skills/$1" ] || [ -f "agents/$1.md" ] || [ -f "workflows/$1.js" ] || [ -f "commands/$1.md" ] || [ -f "docs/$1.md" ]
}
# Claude Code 내장 커맨드(이 플러그인 소유가 아님). README 가 업데이트 안내에서 가리킨다.
BUILTIN="reload-plugins"
SRC="agent-principles.md README.md $(ls skills/*/SKILL.md | grep -v '^skills/nested-orchestration/')"
NAMES="$( { grep -ohE '(@agent-)?disciplined-coder:[a-z][a-z0-9-]*' $SRC | sed 's/.*://'
           grep -ohE '`(lens|domain|review|researching|managing|citation)-[a-z0-9-]+`|`side-by-side`' $SRC | tr -d '`'
           grep -ohE '(^|[ `(])/[a-z][a-z0-9-]+-[a-z0-9-]+' README.md agent-principles.md | sed -E 's/^[ `(]?\///'
         } | sort -u )"
NMISS2=""
while IFS= read -r n; do
  [ -n "$n" ] || continue
  case " $BUILTIN " in *" $n "*) continue ;; esac
  own_exists "$n" || NMISS2="$NMISS2 $n"
done <<EOF
$NAMES
EOF
echo "    찾은 이름: $(printf '%s ' $NAMES)"
[ -n "$NMISS2" ] && echo "    없는 이름:$NMISS2"
ck "원칙·README·스킬(nested-orchestration 제외)이 가리키는 플러그인 소유 이름이 모두 실재한다" "[ -n \"\$NAMES\" ] && [ -z \"\$NMISS2\" ]"
ck "README 렌즈 표의 에이전트 네 개가 agents/ 에 있다" \
  "( for a in lens-grounding lens-adversarial lens-rebuttal lens-readability; do grep -qF \"\$a\" \"\$README\" && [ -f \"agents/\$a.md\" ] || exit 1; done )"

echo "[저장소 CLAUDE.md — 측정 미룸과 핸드오프]"
# 「에이전트원칙을 고칠 때」 절의 「지시를 바꿀 때의 시험」 단락부터 「판독 페이지」 단락 전까지.
TP="$(sec "$CMD" '에이전트원칙을 고칠 때' | awk '/^\*\*지시를 바꿀 때의 시험\*\*/{f=1} /^\*\*판독 페이지\*\*/{f=0} f')"
ck "「지시를 바꿀 때의 시험」 단락을 찾았다(검사 전제)" "[ -n \"\$TP\" ]"
ck "그 단락에 측정을 미루는 문장이 있다('미루' 와 '핸드오프')" "grep -qF '미루' <<<\"\$TP\" && grep -qF '핸드오프' <<<\"\$TP\""
ck "그 단락에 '배포 승인' 요청에 적는다는 문장이 있다" "grep -qF '배포 승인' <<<\"\$TP\""
SCMD="$(grep -oE 'evals/scenario/[a-z_]+\.py' <<<"$TP" | sort -u)"
ck "그 단락에 시나리오 시험 실행 명령(evals/scenario/*.py)이 있고 그 파일이 실재한다" \
  "[ -n \"\$SCMD\" ] && ( for p in \$SCMD; do [ -f \"\$p\" ] || exit 1; done )"
echo "    판정자 대조용 — 단락에서 '핸드오프'·'scenario' 줄:"; grep -nE '핸드오프|scenario' <<<"$TP" | sed 's/^/    /'

echo "[만드는 사람용 스킬 description]"
for s in domain-plugin domain-pruning domain-readme review-llm-calls; do
  f="skills/$s/SKILL.md"
  echo "    $s BASE: $(git show "$BASE:$f" | tr -d '\r' | awk 'NR==1&&/^---/{f=1;next} f&&/^---/{exit} f' | grep -m1 '^description:' | sed 's/^description:[[:space:]]*//')"
  echo "    $s HEAD: $(desc_of "$f")"
  # 본문은 그대로 두고 description 만 좁힌다(사용자 결정 2026-12-16, answers.jsonl p3-maker-split).
  NONDESC="$(git diff -U0 "$BASE" HEAD -- "$f" | grep -E '^[+-]' | grep -vE '^(\+\+\+|---)' | grep -vE '^[+-]description:' || true)"
  ck "$s: BASE 이후 description 줄 밖의 변경이 없다" "[ -z \"\$NONDESC\" ]"
done
ck "domain-pruning description 이 BASE 와 다르다(어느 프로젝트에나 걸리던 발동 조건을 좁힘)" \
  "[ \"\$(desc_of skills/domain-pruning/SKILL.md)\" != \"\$(git show $BASE:skills/domain-pruning/SKILL.md | tr -d '\r' | awk 'NR==1&&/^---/{f=1;next} f&&/^---/{exit} f' | grep -m1 '^description:' | sed 's/^description:[[:space:]]*//')\" ]"
ck "domain-plugin description 이 BASE 와 다르다" \
  "[ \"\$(desc_of skills/domain-plugin/SKILL.md)\" != \"\$(git show $BASE:skills/domain-plugin/SKILL.md | tr -d '\r' | awk 'NR==1&&/^---/{f=1;next} f&&/^---/{exit} f' | grep -m1 '^description:' | sed 's/^description:[[:space:]]*//')\" ]"

echo "[앞 단위에서 넘어온 항목]"
MD_MAIN="$(tr -d '\r' < "$MDOCS" | grep -nE '(^|[^A-Za-z])main([^A-Za-z]|$)' || true)"
printf '%s\n' "$MD_MAIN" | sed 's/^/    managing-docs main 줄 /'
ck "managing-docs 에 '기본 브랜치' 가 있다(다른 프로젝트에서는 그 기본 브랜치로 읽힘)" "tr -d '\r' < \"\$MDOCS\" | grep -qF '기본 브랜치'"
LRN="$(body_chars "$LR")"
LRB="$(git show "$BASE:skills/lens-review/SKILL.md" > "$WORK/lr-base.md" && body_chars "$WORK/lr-base.md")"
echo "    lens-review 본문 글자 수: BASE $LRB, HEAD $LRN"
ck "lens-review 본문 글자 수가 BASE 이하이고 8,000자 이하다" "[ \"\$LRN\" -le \"\$LRB\" ] && [ \"\$LRN\" -le 8000 ]"

echo "[12-15 spec 머리와 측정 핸드오프]"
ck "12-15 spec 머리 12줄에 superseded 표시가 있다" \
  "head -12 docs/superpowers/specs/2026-12-15-ask-less-report-clear-design.md | grep -qi 'superseded'"
ck "HANDOFF-rebuild-measurements.md 가 워크트리 최상위에 있고 커밋되어 있다" \
  "[ -f HANDOFF-rebuild-measurements.md ] && git ls-files --error-unmatch HANDOFF-rebuild-measurements.md >/dev/null 2>&1"

echo "[워커의 check — Step 1(test_docs_drift.sh 추가 줄)]"
DDA="$(git diff $BASE HEAD -- scripts/test_docs_drift.sh | grep '^+' | grep -v '^+++' || true)"
ck "추가 줄에 옛 문장 목록 'spec_gate_sessionstart' 가 있다" "grep -qF 'spec_gate_sessionstart' <<<\"\$DDA\""
ck "추가 줄이 리마인더 훅(reply_reminder)과 README 를 대조한다" "grep -qF 'reply_reminder' <<<\"\$DDA\" && grep -qF 'README' <<<\"\$DDA\""
ck "추가 줄에 README 의 permissions.allow·자동 모드 check 가 있다" "grep -qF 'permissions.allow' <<<\"\$DDA\" && grep -qF '자동 모드' <<<\"\$DDA\""
ck "추가 줄에 README 의 출력 스타일 안내 check 가 있다('/config' 또는 '한국어 간결')" "grep -qE '/config|한국어 간결' <<<\"\$DDA\""
ck "추가 줄에 스킬·에이전트 이름 실재 check 가 있다(skills/ 와 agents/ 를 본다)" "grep -qF 'skills/' <<<\"\$DDA\" && grep -qF 'agents/' <<<\"\$DDA\""
ck "추가 줄에 저장소 CLAUDE.md 측정 미룸 check 가 있다('핸드오프')" "grep -qF '핸드오프' <<<\"\$DDA\""

echo "[bash 3.2]"
B4='mapfile|readarray|declare -A|local -A|typeset -A|declare -n|local -n|coproc|;;&|&>>|\|&|\$\{[A-Za-z_][A-Za-z0-9_]*@Q\}|\$\{[A-Za-z_][A-Za-z0-9_]*(\^\^|,,)|\$\{[A-Za-z_][A-Za-z0-9_]*:[^}]*:-[0-9]'
ADDSH="$(git diff $BASE HEAD -- scripts hooks | grep '^+' | grep -v '^+++' | grep -vE '^\+[[:space:]]*#' || true)"
ck "BASE 이후 scripts/·hooks/ 의 추가 줄에 bash 4 전용 구문이 없다(주석 줄 제외)" "! grep -qE \"\$B4\" <<<\"\$ADDSH\""

echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
