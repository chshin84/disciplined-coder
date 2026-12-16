#!/usr/bin/env bash
# u07-docs-refs 결함 주입. 커밋된 HEAD 를 임시 폴더에 복제하고, 복제본에만 결함 하나씩을 넣어
# 워커가 test_docs_drift.sh 에 둔 check 가 실패하는지 본다. 실제 저장소는 바꾸지 않는다.
# Claude API 를 부르지 않는다. bash 3.2 구문만 쓴다.
#   F1 README 끝에 옛 이름 `spec_gate_sessionstart` 한 줄 추가          → 옛 문장 참조 check 실패
#   F2 README 의 매 턴 리마인더 인용 첫 줄의 한 글자 변경(「답하라.」→「답해라.」) → 리마인더 인용 check 실패
#   F3 README 의 'permissions.allow' 를 모두 'permissions' 로 바꿈          → 권한 준비 안내 check 실패
#   F4 README 의 `lens-rebuttal` 을 모두 `lens-rebuttals` 로 바꿈            → 이름 실재 check 실패
#   F5 저장소 CLAUDE.md 본문 줄(표 제외)의 '핸드오프' 를 '기록' 으로 바꿈       → 측정 미룸 check 실패
# 실패가 결함 때문인지 보려고, 실패한 스크립트의 FAIL: 줄이 모두 결함 주제 낱말을 포함해야 PASS 로 센다.
# 실행: 워크트리 루트에서 `bash .dc-rebuild/units/u07-docs-refs/checks/fault.sh`
#       (약 8~10분, test_docs_drift.sh 한 번 약 95초 × 5, u05 관측)
# 합격: 마지막 줄이 `PASS=5 FAIL=0`.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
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
run_expect_fail() {
  local log="$WORK/$(basename "$2").$RANDOM.log"
  ( cd "$1" && bash "$2" ) > "$log" 2>&1 && { echo "    $2 가 통과했다"; return 1; }
  local fl; fl="$(grep 'FAIL:' "$log" | grep -v '^FAIL=' || true)"
  printf '%s\n' "$fl" | sed 's/^/    /'
  [ -n "$fl" ] || { echo "    FAIL: 줄 없이 실패(스크립트 오류)"; tail -5 "$log" | sed 's/^/    /'; return 2; }
  printf '%s\n' "$fl" | grep -vqE "$3" && { echo "    주제 밖 FAIL 이 섞였다"; return 2; }
  return 0
}
# py_edit <파일> <모드> <인자> — 파일 내용을 파이썬으로 바꾼다. 바뀐 것이 없으면 3 으로 끝난다.
#   append <줄> | replace1 <old> <new> | replaceall <old> <new> | replace_prose <old> <new>(표 줄 `|` 제외)
py_edit() { python -c '
import sys
p, mode = sys.argv[1], sys.argv[2]
s = open(p, encoding="utf-8").read()
if mode == "append":
    t = s.rstrip("\n") + "\n\n" + sys.argv[3] + "\n"
elif mode == "replace1":
    t = s.replace(sys.argv[3], sys.argv[4], 1)
elif mode == "replaceall":
    t = s.replace(sys.argv[3], sys.argv[4])
elif mode == "replace_prose":
    t = "".join(l if l.lstrip().startswith("|") else l.replace(sys.argv[3], sys.argv[4]) for l in s.splitlines(True))
if t == s: sys.exit(3)
open(p, "w", encoding="utf-8", newline="").write(t)
' "$@"; }
DRIFT=scripts/test_docs_drift.sh

echo "[F1 README 에 옛 이름 spec_gate_sessionstart 추가]"
R="$WORK/f1"; clone_fresh "$R"
if py_edit "$R/README.md" append '세션 시작 표시는 `hooks/spec_gate_sessionstart.sh` 가 남깁니다.'; then
  run_expect_fail "$R" $DRIFT 'spec_gate_sessionstart|옛 문장|옛 이름|살아 있는 참조' \
    && ok "옛 이름 추가를 test_docs_drift.sh 가 잡는다" || bad "옛 이름 추가를 test_docs_drift.sh 가 잡는다"
else bad "옛 이름 추가를 test_docs_drift.sh 가 잡는다(주입 실패)"; fi

echo "[F2 README 리마인더 인용 한 글자 변경]"
R="$WORK/f2"; clone_fresh "$R"
L1="$(bash "$ROOT/hooks/reply_reminder_userpromptsubmit.sh" </dev/null 2>/dev/null | python -c '
import json, sys
print(json.load(sys.stdin)["hookSpecificOutput"]["additionalContext"].splitlines()[0])' 2>/dev/null | tr -d '\r')"
L1X="$(printf '%s' "$L1" | sed 's/답하라\.$/답해라./')"
if [ -n "$L1" ] && [ "$L1" != "$L1X" ] && py_edit "$R/README.md" replace1 "$L1" "$L1X"; then
  run_expect_fail "$R" $DRIFT '리마인더|README|reminder' \
    && ok "리마인더 인용 변경을 test_docs_drift.sh 가 잡는다" || bad "리마인더 인용 변경을 test_docs_drift.sh 가 잡는다"
else bad "리마인더 인용 변경을 test_docs_drift.sh 가 잡는다(주입 실패: README 에 훅 첫 줄이 없다)"; fi

echo "[F3 README 의 permissions.allow 안내 제거]"
R="$WORK/f3"; clone_fresh "$R"
if py_edit "$R/README.md" replaceall 'permissions.allow' 'permissions'; then
  run_expect_fail "$R" $DRIFT 'README|permissions|권한|자동 모드' \
    && ok "permissions.allow 안내 제거를 test_docs_drift.sh 가 잡는다" || bad "permissions.allow 안내 제거를 test_docs_drift.sh 가 잡는다"
else bad "permissions.allow 안내 제거를 test_docs_drift.sh 가 잡는다(주입 실패)"; fi

echo "[F4 README 의 에이전트 이름을 없는 이름으로 바꿈]"
R="$WORK/f4"; clone_fresh "$R"
if py_edit "$R/README.md" replaceall '`lens-rebuttal`' '`lens-rebuttals`'; then
  run_expect_fail "$R" $DRIFT '스킬|에이전트|실재|이름|README|lens-rebuttal' \
    && ok "없는 에이전트 이름을 test_docs_drift.sh 가 잡는다" || bad "없는 에이전트 이름을 test_docs_drift.sh 가 잡는다"
else bad "없는 에이전트 이름을 test_docs_drift.sh 가 잡는다(주입 실패)"; fi

echo "[F5 저장소 CLAUDE.md 의 핸드오프 문장 제거]"
R="$WORK/f5"; clone_fresh "$R"
if py_edit "$R/CLAUDE.md" replace_prose '핸드오프' '기록'; then
  run_expect_fail "$R" $DRIFT 'CLAUDE\.md|측정|핸드오프|미루' \
    && ok "핸드오프 문장 제거를 test_docs_drift.sh 가 잡는다" || bad "핸드오프 문장 제거를 test_docs_drift.sh 가 잡는다"
else bad "핸드오프 문장 제거를 test_docs_drift.sh 가 잡는다(주입 실패)"; fi

echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
