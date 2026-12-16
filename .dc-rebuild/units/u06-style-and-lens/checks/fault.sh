#!/usr/bin/env bash
# u06-style-and-lens 결함 주입. 커밋된 HEAD 를 임시 폴더에 복제하고, 복제본에만 결함 하나씩을 넣어
# 워커가 둔 check 가 실패하는지 본다. 실제 저장소는 바꾸지 않는다. Claude API 를 부르지 않는다. bash 3.2 구문만 쓴다.
#   F1 출력 스타일의 원칙 문장 한 글자 변경(「써라.」→「쓰라.」)   → test_docs_drift.sh 실패
#   F2 출력 스타일 머리에 'force-for-plugin: false' 줄 추가       → test_docs_drift.sh 실패
#   F3 lens-review 「절차」 7번을 BASE 의 옛 줄로 되돌림          → test_lens_contract.sh 가 실패하거나, 통과하면 test_docs_drift.sh 실패
# 실패가 결함 때문인지 보려고, 실패한 스크립트의 FAIL: 줄이 모두 결함 주제 낱말을 포함해야 PASS 로 센다.
# 실행: 워크트리 루트에서 `bash .dc-rebuild/units/u06-style-and-lens/checks/fault.sh` (약 3~5분, test_docs_drift.sh 한 번 약 95초)
# 합격: 마지막 줄이 `PASS=3 FAIL=0`.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
BASE=e87de3d4
WORK="$(mktemp -d)"
trap 'chmod -R u+w "$WORK" 2>/dev/null; rm -rf "$WORK"' EXIT
export TMPDIR="$WORK"
pass=0; fail=0
ok()  { echo "  PASS: $1"; pass=$((pass+1)); }
bad() { echo "  FAIL: $1"; fail=$((fail+1)); }

# clone_fresh <폴더> — HEAD 를 복제하고 복제본에 main 을 만든다(u05 의 기록 검사가 로컬 main 을 본다).
clone_fresh() {
  rm -rf "$1"
  git clone -q --no-hardlinks "$ROOT" "$1" || return 1
  git -C "$1" branch -q main origin/main 2>/dev/null || git -C "$1" branch -q main "$(git -C "$ROOT" rev-parse main)"
}
# run_expect_fail <복제본> <스크립트> <주제 정규식> — 스크립트가 0 이 아닌 코드로 끝나고 FAIL: 줄이 모두 주제와 맞으면 0.
# 1=통과해 버림, 2=주제 밖 실패가 섞임.
run_expect_fail() {
  local log="$WORK/$(basename "$2").$RANDOM.log"
  ( cd "$1" && bash "$2" ) > "$log" 2>&1 && { echo "    $2 가 통과했다"; return 1; }
  local fl; fl="$(grep 'FAIL:' "$log" | grep -v '^FAIL=' || true)"
  printf '%s\n' "$fl" | sed 's/^/    /'
  [ -n "$fl" ] || { echo "    FAIL: 줄 없이 실패(스크립트 오류)"; tail -5 "$log" | sed 's/^/    /'; return 2; }
  printf '%s\n' "$fl" | grep -vqE "$3" && { echo "    주제 밖 FAIL 이 섞였다"; return 2; }
  return 0
}
STYLE_RE='출력 스타일|korean-concise|output-style|force-for-plugin'
LENS_RE='렌즈|lens-review|기각|절차|읽지 못한'

[ -f "$ROOT/output-styles/korean-concise.md" ] || { echo "출력 스타일 파일 없음 — 구현 전이다"; echo "PASS=0 FAIL=3"; exit 1; }
PLINE="$(awk '/^## 출력[[:space:]]*$/{f=1;next} f&&NF{print;exit}' "$ROOT/agent-principles.md" | tr -d '\r')"

echo "[F1 출력 스타일의 원칙 문장 한 글자 변경]"
R="$WORK/f1"; clone_fresh "$R"
NEW="$(printf '%s' "$PLINE" | sed 's/한국어로 써라\./한국어로 쓰라./')"
json_line_replace() { python -c '
import sys
p, old, new = sys.argv[1:4]
s = open(p, encoding="utf-8").read()
if old not in s: sys.exit(3)
open(p, "w", encoding="utf-8", newline="").write(s.replace(old, new, 1))
' "$@"; }
if json_line_replace "$R/output-styles/korean-concise.md" "$PLINE" "$NEW"; then
  run_expect_fail "$R" scripts/test_docs_drift.sh "$STYLE_RE" && ok "원칙 문장 변경을 test_docs_drift.sh 가 잡는다" || bad "원칙 문장 변경을 test_docs_drift.sh 가 잡는다"
else bad "원칙 문장 변경을 test_docs_drift.sh 가 잡는다(주입 실패: 출력 스타일에 원칙 문장이 없다)"; fi

echo "[F2 출력 스타일 머리에 force-for-plugin 추가]"
R="$WORK/f2"; clone_fresh "$R"
if json_line_replace "$R/output-styles/korean-concise.md" "keep-coding-instructions: true" "keep-coding-instructions: true
force-for-plugin: false"; then
  run_expect_fail "$R" scripts/test_docs_drift.sh "$STYLE_RE" && ok "force-for-plugin 추가를 test_docs_drift.sh 가 잡는다" || bad "force-for-plugin 추가를 test_docs_drift.sh 가 잡는다"
else bad "force-for-plugin 추가를 test_docs_drift.sh 가 잡는다(주입 실패: keep-coding-instructions 줄이 없다)"; fi

echo "[F3 lens-review 절차 7번을 옛 줄로 되돌림]"
R="$WORK/f3"; clone_fresh "$R"
OLD7="$(git -C "$ROOT" show "$BASE:skills/lens-review/SKILL.md" | tr -d '\r' | grep -E '^7\. ' | head -1)"
CUR7="$(tr -d '\r' < "$R/skills/lens-review/SKILL.md" | grep -E '^7\. ' | head -1)"
if [ -n "$OLD7" ] && [ -n "$CUR7" ] && [ "$OLD7" != "$CUR7" ] && json_line_replace "$R/skills/lens-review/SKILL.md" "$CUR7" "$OLD7"; then
  r=1
  run_expect_fail "$R" scripts/test_lens_contract.sh "$LENS_RE"; r=$?
  if [ "$r" -eq 1 ]; then
    echo "    test_lens_contract.sh 가 통과해 test_docs_drift.sh 를 본다"
    run_expect_fail "$R" scripts/test_docs_drift.sh "$LENS_RE"; r=$?
  fi
  [ "$r" -eq 0 ] && ok "옛 절차 7번을 렌즈 계약이나 drift 검사가 잡는다" || bad "옛 절차 7번을 렌즈 계약이나 drift 검사가 잡는다"
else bad "옛 절차 7번을 렌즈 계약이나 drift 검사가 잡는다(주입 실패: 7번 줄이 없거나 BASE 와 같다)"; fi

echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
