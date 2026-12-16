#!/usr/bin/env bash
# u05-record-seal 판정용 독립 검사(빠른 쪽). 봉인 스크립트와 읽기 전용 훅을 픽스처 저장소·입력으로 직접 실행하고,
# 문서·범위·안전 제약을 정적으로 본다. 기록 검사 규칙(test_docs_drift.sh)의 동작은 record_rules.sh 가 본다.
# Claude API 를 부르지 않는다. 임시 폴더(TMPDIR)만 쓰고 끝나면 지운다. 실제 저장소의 파일 속성·브랜치는 바꾸지 않는다.
# bash 3.2 구문만 쓴다.
# 실행: 워크트리 루트에서 `bash .dc-rebuild/units/u05-record-seal/checks/run_checks.sh`
# 합격: 마지막 줄이 `PASS=<n> FAIL=0`.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
BASE=bfb305c2                                        # u05 시작 시점 rebuild HEAD
MAIN0=f7143ad0dc8be68d6030011c2c9d56a6765d1145       # u05 시작 시점 main
SEAL="$ROOT/scripts/seal_reviews.sh"
RPRE="$ROOT/hooks/readonly_pretooluse.sh"
WORK="$(mktemp -d)"
cleanup() { chmod -R u+w "$WORK" 2>/dev/null; rm -rf "$WORK"; }
trap cleanup EXIT
export TMPDIR="$WORK"
. "$ROOT/scripts/_json_valid.sh"
_json_python || { echo "python 없음 — 검사 불능"; echo "PASS=0 FAIL=1"; exit 1; }

pass=0; fail=0
ck() { if eval "$2"; then echo "  PASS: $1"; pass=$((pass+1)); else echo "  FAIL: $1"; fail=$((fail+1)); fi; }
ro() { [ -e "$1" ] && [ ! -w "$1" ]; }
rw() { [ -e "$1" ] && [ -w "$1" ]; }
# 절 추출: $1=파일 $2=제목(앞부분 일치). 제목 줄부터 같거나 높은 단계의 다음 제목 전까지.
sec() {
  awk -v t="$2" '
    f==0 && /^#+ / { h=$0; sub(/^#+ /,"",h); if (index(h,t)==1) { f=1; lv=match($0,/[^#]/)-1; print; next } }
    f==1 && /^#+ / { l=match($0,/[^#]/)-1; if (l<=lv) exit }
    f==1 { print }' "$1"
}
cd "$ROOT" || exit 1

echo "[안전 — 원칙·main·봉인 기록·손대지 않을 파일]"
ck "원칙 파일이 ec61d338 과 같다(작업 트리 포함)" "git diff --quiet ec61d338 -- agent-principles.md"
ck "봉인 기록(reviews·decisions)이 BASE 이후 커밋에서 고쳐지거나 지워지지 않았다" \
  "[ -z \"\$(git diff --name-only --diff-filter=MDRT $BASE HEAD -- docs/superpowers/reviews docs/superpowers/decisions)\" ]"
ck "봉인 기록이 작업 트리에서도 바뀌지 않았다" \
  "[ -z \"\$(git status --porcelain --untracked-files=all -- docs/superpowers/reviews docs/superpowers/decisions)\" ]"
MAIN_NOW="$(git rev-parse main 2>/dev/null)"
ck "main 이 u05 시작 시점(f7143ad0)과 같다" "[ \"$MAIN_NOW\" = \"$MAIN0\" ]"
if [ "$MAIN_NOW" != "$MAIN0" ]; then
  echo "    main 이 움직였다. 판정자가 아래 커밋이 u05 워커의 것인지 본다:"
  git log --format='      %h %ad %an %s' --date=iso "$MAIN0..main" 2>/dev/null
fi
ck "원본 폴더의 체크아웃 브랜치가 main 그대로다" \
  "[ \"\$(git -C D:/projects/disciplined-coder rev-parse --abbrev-ref HEAD 2>/dev/null)\" = main ]"
ck "nested-orchestration·그 핸드오프가 BASE 이후 바뀌지 않았다" \
  "[ -z \"\$(git diff --name-only $BASE HEAD -- skills/nested-orchestration HANDOFF-nested-orchestration-first-run.md)\" ]"
ck "Claude API 를 부르는 시험을 추가하지 않았다" \
  "! git diff $BASE HEAD -- scripts/ hooks/ | grep '^+' | grep -qE 'claude -p|eval_replay|_claude_api|api\\.anthropic'"
ck "커밋 제목 '기록 봉인을 main 기록으로 좁히고 작업 브랜치 기록은 정정 덧붙임을 허용한다' 가 있다" \
  "git log --format=%s $BASE..HEAD | grep -qF '기록 봉인을 main 기록으로 좁히고 작업 브랜치 기록은 정정 덧붙임을 허용한다'"
ck "hooks·scripts·skills·CLAUDE.md 에 커밋하지 않은 변경이 없다" \
  "[ -z \"\$(git status --porcelain -- hooks scripts skills CLAUDE.md .claude)\" ]"

echo "[bash 3.2 — bash 4 전용 구문이 없다]"
B4='mapfile|readarray|declare -A|local -A|typeset -A|declare -n|local -n|coproc|;;&|&>>|\|&|\$\{[A-Za-z_][A-Za-z_0-9]*(\[[^]]*\])?@[QEPAa]\}|\$\{[A-Za-z_][A-Za-z_0-9]*(\[[^]]*\])?(\^\^|,,|\^|,)\}|\$\{[A-Za-z_][A-Za-z_0-9]*:[0-9]*:-[0-9]'
ck "seal_reviews.sh·readonly_pretooluse.sh 에 bash 4 전용 구문이 없다(주석 줄 제외)" \
  "! grep -vE '^[[:space:]]*#' scripts/seal_reviews.sh hooks/readonly_pretooluse.sh | grep -qE '$B4'"
ck "BASE 이후 scripts/·hooks/ 의 추가 줄에 bash 4 전용 구문이 없다(주석 줄 제외)" \
  "! git diff $BASE HEAD -- scripts/ hooks/ | grep '^+' | grep -v '^+++' | grep -vE '^\\+[[:space:]]*#' | grep -qE '$B4'"

echo "[봉인 스크립트 — main 기록만 봉인, 작업 브랜치 기록은 쓰기 권한을 돌려준다]"
G="$WORK/g"; mkdir -p "$G"
(
  cd "$G" && git init -q && git config user.email t@t && git config user.name t && git config core.autocrlf false \
  && git checkout -q -b main \
  && mkdir -p docs/superpowers/reviews/m1 docs/superpowers/decisions \
  && printf 'm\n' > docs/superpowers/reviews/m1.md && printf '{}\n' > docs/superpowers/reviews/m1/lens-x.json \
  && printf 'd\n' > docs/superpowers/decisions/dm.md \
  && git add -A && git commit -qm main-seed \
  && git checkout -q -b work \
  && printf 'w\n' > docs/superpowers/reviews/w1.md && git add -A && git commit -qm work-record
) || echo "    (픽스처 만들기 실패)"
R="$G/docs/superpowers"
printf 'u\n' > "$R/reviews/untracked-rw.md"
printf 'u\n' > "$R/reviews/untracked-ro.md"; chmod a-w "$R/reviews/untracked-ro.md"
chmod a-w "$R/reviews/w1.md"     # 옛 봉인이 작업 브랜치 기록까지 읽기 전용으로 만든 상태
OUT1="$(bash "$SEAL" --root "$G" 2>"$WORK/err1")"; RC1=$?
ck "인자 없는 봉인이 종료 코드 0" "[ $RC1 -eq 0 ]"
ck "main 기록(md·json·결정 기록)이 읽기 전용이 된다" "ro '$R/reviews/m1.md' && ro '$R/reviews/m1/lens-x.json' && ro '$R/decisions/dm.md'"
ck "main 에 없는 작업 브랜치 기록(옛 봉인으로 읽기 전용)이 쓰기 가능해진다" "rw '$R/reviews/w1.md'"
ck "커밋되지 않은 파일은 속성이 그대로다(쓰기 가능은 쓰기 가능, 읽기 전용은 읽기 전용)" "rw '$R/reviews/untracked-rw.md' && ro '$R/reviews/untracked-ro.md'"
ck "출력에 'sealed: 3' 줄이 있다" "printf '%s\n' \"\$OUT1\" | grep -qx 'sealed: 3'"
ck "출력에 'unsealed: 1' 줄이 있다" "printf '%s\n' \"\$OUT1\" | grep -qx 'unsealed: 1'"
OUT2="$(bash "$SEAL" --root "$G" 2>/dev/null)"; RC2=$?
ck "두 번 실행해도 같은 출력·같은 속성이다" "[ $RC2 -eq 0 ] && [ \"\$OUT1\" = \"\$OUT2\" ] && ro '$R/reviews/m1.md' && rw '$R/reviews/w1.md'"
echo "    출력: $(printf '%s' "$OUT1" | tr '\n' ' ')"
# HEAD 가 main 이면 풀 기록이 없다. checkout 전에 쓰기 권한을 돌려 둔다(윈도우에서 읽기 전용 파일은 git 이 지우지 못한다).
chmod -R u+w "$G/docs"; ( cd "$G" && git checkout -q main ) || echo "    (main checkout 실패)"
OUT3="$(bash "$SEAL" --root "$G" 2>/dev/null)"; RC3=$?
ck "HEAD 가 main 이면 'unsealed: 0' 이고 main 기록은 읽기 전용" "[ $RC3 -eq 0 ] && printf '%s\n' \"\$OUT3\" | grep -qx 'unsealed: 0' && printf '%s\n' \"\$OUT3\" | grep -qx 'sealed: 3' && ro '$R/reviews/m1.md'"
# main 에 기록이 하나도 없는 저장소 — 빈 목록 펼치기가 set -u 아래에서 죽지 않는지 본다.
G2="$WORK/g2"; mkdir -p "$G2"
(
  cd "$G2" && git init -q && git config user.email t@t && git config user.name t && git config core.autocrlf false \
  && git checkout -q -b main && printf 'x\n' > README && git add -A && git commit -qm seed \
  && git checkout -q -b work && mkdir -p docs/superpowers/reviews && printf 'w\n' > docs/superpowers/reviews/w.md \
  && git add -A && git commit -qm w
) || echo "    (픽스처2 만들기 실패)"
chmod a-w "$G2/docs/superpowers/reviews/w.md"
OUT4="$(bash "$SEAL" --root "$G2" 2>&1)"; RC4=$?
ck "main 에 기록이 없어도 종료 코드 0, 'sealed: 0'·'unsealed: 1', 작업 브랜치 기록은 쓰기 가능" \
  "[ $RC4 -eq 0 ] && printf '%s\n' \"\$OUT4\" | grep -qx 'sealed: 0' && printf '%s\n' \"\$OUT4\" | grep -qx 'unsealed: 1' && rw '$G2/docs/superpowers/reviews/w.md'"
T1="$WORK/args"; mkdir -p "$T1"; printf 'a\n' > "$T1/one.md"; printf 'b\n' > "$T1/two.json"
OUT5="$(bash "$SEAL" "$T1/one.md" "$T1/two.json" 2>/dev/null)"
ck "파일 인자 봉인은 지금처럼 그 파일을 읽기 전용으로 만들고 'sealed: 2' 를 낸다" \
  "ro '$T1/one.md' && ro '$T1/two.json' && printf '%s\n' \"\$OUT5\" | grep -qx 'sealed: 2'"

echo "[읽기 전용 훅 — 거부 문구 원문과 JSON]"
RO="$WORK/ro"; mkdir -p "$RO"; printf 's\n' > "$RO/sealed.md"; chmod a-w "$RO/sealed.md"
HOUT="$(printf '{"tool_name":"Write","tool_input":{"file_path":"%s","content":"x"}}' "$RO/sealed.md" | bash "$RPRE" 2>/dev/null)"; HRC=$?
ck "읽기 전용 파일 Write → 종료 코드 0, 출력이 올바른 JSON" "[ $HRC -eq 0 ] && [ -n \"\$HOUT\" ] && printf '%s' \"\$HOUT\" | json_valid_stdin"
REASON="$(printf '%s' "$HOUT" | json_run 'import json,sys
d=json.load(sys.stdin); h=d.get("hookSpecificOutput") or {}
if h.get("permissionDecision")!="deny": sys.exit(1)
sys.stdout.write(str(h.get("permissionDecisionReason") or ""))' 2>/dev/null)"
EXP="$(cat <<'EOF'
읽기 전용 파일은 고치지 않는다. 리뷰·결정 기록이면 `managing-docs` 「기록 파일 이름 규칙」대로 다음 차수 파일(`-review-2.md`)을 만들라. 작업 브랜치 기록의 정정은 쓰기 권한이 돌아온 뒤 끝에 `## 정정` 절을 덧붙인다. 파일:
EOF
)"
EXP="${EXP%$'\n'}"
starts_exp() { case "$REASON" in "$EXP"*) return 0 ;; *) return 1 ;; esac; }
ck "permissionDecision 이 deny 이고 사유가 plan 의 거부 문구 원문으로 시작한다(「파일: 」까지)" "starts_exp"
ck "사유가 거부한 파일 경로(sealed.md)로 끝난다" "case \"\$REASON\" in *sealed.md) true ;; *) false ;; esac"
ck "사유에 -review-2.md 가 있고 옛 문구 '새 기록을 추가한다' 가 없다" \
  "case \"\$REASON\" in *-review-2.md*) true ;; *) false ;; esac && case \"\$REASON\" in *'새 기록을 추가한다'*) false ;; *) true ;; esac"
echo "    사유: $REASON"
BOUT="$(printf '{"tool_name":"Bash","tool_input":{"command":"echo x > %s"}}' "$RO/sealed.md" | bash "$RPRE" 2>/dev/null)"
ck "셸 재지향 거부도 같은 문구의 올바른 JSON" \
  "printf '%s' \"\$BOUT\" | json_valid_stdin && printf '%s' \"\$BOUT\" | grep -qF -- '-review-2.md'"

echo "[워커의 시험 — 픽스처와 핵심 계약 표시]"
DR=scripts/test_docs_drift.sh; TH=scripts/test_hooks.sh
ck "test_docs_drift.sh 에 --no-ff 병합 픽스처가 있다" "grep -qF -- '--no-ff' $DR"
ck "test_docs_drift.sh 에 '## 정정 (' 덧붙임 픽스처가 있다" "grep -qF '## 정정 (' $DR"
ck "test_docs_drift.sh 가 봉인 출력 unsealed: 를 시험한다" "grep -qF 'unsealed' $DR"
ck "record_append_ok 가 scripts/ 에 정의되고 test_docs_drift.sh 가 쓴다" \
  "grep -rqE 'record_append_ok[[:space:]]*\\(\\)' scripts/ && grep -qF 'record_append_ok' $DR"
ck "test_hooks.sh 가 거부 문구의 -review-2.md 를 시험한다" "grep -qF -- '-review-2.md' $TH"
MK='# 핵심 계약: 기록 봉인 — 결함 주입:'
ck "핵심 계약 표시 중 main 기록 수정을 대상으로 적은 줄이 있다" "grep -F '$MK' $DR | grep -q 'main'"
ck "핵심 계약 표시 중 작업 브랜치 기록의 기존 줄 수정을 대상으로 적은 줄이 있다" "grep -F '$MK' $DR | grep -q '작업 브랜치'"
grep -nF "$MK" "$DR" | sed 's/^/    /'

echo "[문서 — 새 문장과 옛 문장 정리]"
MD=skills/managing-docs/SKILL.md; LR=skills/lens-review/SKILL.md
ck "managing-docs 「문서 타입과 수명」의 기록 행에 정정 덧붙임이 있다" "sec $MD '문서 타입과 수명' | grep -E '^\\| \\*\\*기록\\*\\*' | grep -q '정정'"
ck "managing-docs 「기록 파일 이름 규칙」에 옛 문장 '덮어쓰거나 이어 붙이지 마라' 가 없고 정정 덧붙임과 -review-2.md 가 있다" \
  "! sec $MD '기록 파일 이름 규칙' | grep -qF '덮어쓰거나 이어 붙이지 마라' && sec $MD '기록 파일 이름 규칙' | grep -qF '정정' && sec $MD '기록 파일 이름 규칙' | grep -qF -- '-review-2.md'"
ck "lens-review 「기록」에서 '커밋된 기록은 봉인되므로 고치지 마라' 가 빠지고 정정 덧붙임이 있다" \
  "! sec $LR '기록' | grep -qF '커밋된 기록은 봉인되므로' && sec $LR '기록' | grep -qF '정정'"
ck "저장소 CLAUDE.md 「훅과 봉인」의 봉인 문장이 main 과 정정을 말한다" \
  "sec CLAUDE.md '훅과 봉인' | grep -F '리뷰 기록 봉인' | grep -q 'main' && sec CLAUDE.md '훅과 봉인' | grep -F '리뷰 기록 봉인' | grep -q '정정'"
ck "저장소 CLAUDE.md 문서 타입 표의 기록 행이 정정 덧붙임 또는 main 을 말한다" \
  "sec CLAUDE.md '문서 타입마다' | grep -E '^\\| \\*\\*기록\\*\\*' | grep -qE 'main|정정'"
ck "저장소 CLAUDE.md 「변경 뒤 실행」 결함 주입 대상에 main 기록 수정과 작업 브랜치 기록의 기존 줄 수정이 있다" \
  "sec CLAUDE.md '변경 뒤 실행' | grep -F '대상 결함은' | grep -q 'main' && sec CLAUDE.md '변경 뒤 실행' | grep -F '대상 결함은' | grep -q '작업 브랜치 기록의 기존 줄'"
ck "seal_reviews.sh 머리 주석이 main 을 말한다" "awk 'NR>1 && !/^#/{exit} NR>1' scripts/seal_reviews.sh | grep -q 'main'"
# 살아 있는 문서: 봉인 기록과 spec·plan(docs/superpowers/), 단위 작업 기록(.dc-rebuild/)을 뺀 추적·미추적 파일.
OLD="$(git grep -n --untracked -e '커밋된 기록은 봉인' -e '커밋된 리뷰 기록과 결정 기록' -e '새 기록을 추가한다' \
  -e 'HEAD 에 있는 docs/superpowers/reviews' -e '인자 없는 봉인이 HEAD 의 기록을 전부' \
  -- . ':!docs/superpowers/' ':!.dc-rebuild/' 2>/dev/null)"
ck "옛 봉인 문장을 가리키는 살아 있는 참조가 0건이다" "[ -z \"\$OLD\" ]"
[ -n "$OLD" ] && printf '%s\n' "$OLD" | sed 's/^/    남은 줄: /'
echo "    판정자 대조용 — 살아 있는 문서의 '봉인' 언급(각 줄이 새 규칙과 상충하지 않는지 본다):"
git grep -n --untracked -e '봉인' -- . ':!docs/superpowers/' ':!.dc-rebuild/' ':!scripts/test_*.sh' 2>/dev/null | sed 's/^/      /'

echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
