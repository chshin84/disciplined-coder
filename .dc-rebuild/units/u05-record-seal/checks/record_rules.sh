#!/usr/bin/env bash
# u05 판정용 기록 검사 규칙 시험과 결함 주입. 커밋된 HEAD 를 임시 폴더에 복제하고, 복제본에서만 main 브랜치를
# 만들어 기록을 고치거나 덧붙이거나 병합한 뒤 복제본의 scripts/test_docs_drift.sh 를 실행한다.
# 실제 저장소의 main·rebuild·다른 워크트리·원본 폴더와 실제 봉인 기록은 건드리지 않는다(복제본은 TMPDIR 아래).
# API 를 부르지 않는다. test_docs_drift.sh 한 번이 이 PC 에서 약 95초라(2026-12-16 관측) 두 갈래로 나눴다.
#   pass  — 통과해야 하는 시나리오 둘(덧붙임 커밋+커밋 전 덧붙임, --no-ff 병합 뒤 main). 약 3~4분.
#   fault — 실패해야 하는 결함 셋(작업 브랜치 기록 기존 줄 수정 커밋 전/커밋 뒤, main 기록 직접 수정 커밋). 약 5~6분.
# 실행: 워크트리 루트에서 `bash .dc-rebuild/units/u05-record-seal/checks/record_rules.sh pass`, 이어서 `... fault`.
# 합격: 각 실행의 마지막 줄이 pass 는 `PASS=2 FAIL=0`, fault 는 `PASS=3 FAIL=0`.
set -uo pipefail
MODE="${1:-}"
case "$MODE" in pass|fault) ;; *) echo "사용법: record_rules.sh pass|fault"; exit 2 ;; esac
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
# 작업 브랜치에만 있는 기록 둘(W1·W2)과 main 에 들어간 기록 하나(M1). u05 시작 시점에 확인한 경로다.
W1=docs/superpowers/reviews/2026-12-16-rebuild-plan-review.md
W2=docs/superpowers/reviews/2026-12-16-rebuild-design-review.md
M1=docs/superpowers/reviews/2026-12-15-ask-less-report-clear-review.md
WORK="$(mktemp -d)"
cleanup() { chmod -R u+w "$WORK" 2>/dev/null; rm -rf "$WORK"; }
trap cleanup EXIT
C="$WORK/c"
HEADSHA="$(git -C "$ROOT" rev-parse HEAD)"
pass=0; fail=0
ck() { if eval "$2"; then echo "  PASS: $1"; pass=$((pass+1)); else echo "  FAIL: $1"; fail=$((fail+1)); fi; }

if [ -n "$(git -C "$ROOT" status --porcelain -- hooks scripts skills CLAUDE.md)" ]; then
  echo "  경고: 워크트리에 커밋하지 않은 변경이 있다. 복제본은 커밋된 HEAD 만 시험한다."
fi
git clone -q "$ROOT" "$C" || { echo "clone 실패"; echo "PASS=0 FAIL=1"; exit 1; }
cd "$C" || exit 1
git config user.email t@t; git config user.name t
git checkout -q -B rebuild "$HEADSHA"
git branch -f main origin/main >/dev/null 2>&1 || git branch main origin/main
for p in "$W1" "$W2"; do
  git cat-file -e "main:$p" 2>/dev/null && { echo "  전제 실패: $p 가 main 에 있다"; echo "PASS=0 FAIL=1"; exit 1; }
  [ -f "$p" ] || { echo "  전제 실패: $p 가 없다"; echo "PASS=0 FAIL=1"; exit 1; }
done
git cat-file -e "main:$M1" 2>/dev/null || { echo "  전제 실패: $M1 가 main 에 없다"; echo "PASS=0 FAIL=1"; exit 1; }

restore() {
  git checkout -q -f rebuild && git reset -q --hard "$HEADSHA" && git clean -qfd -- docs >/dev/null 2>&1
  git branch -f main origin/main >/dev/null
}
drift() {  # $1=로그 이름. 복제본의 test_docs_drift.sh 를 실행하고 종료 코드를 돌려준다.
  bash scripts/test_docs_drift.sh > "$WORK/$1.log" 2>&1; local rc=$?
  echo "    [$1] 종료 코드 $rc, $(tail -1 "$WORK/$1.log")"
  grep 'FAIL:' "$WORK/$1.log" | sed 's/^/      /'
  return $rc
}
append_fix() { printf '\n## 정정 (2026-12-16)\n\n시험용 정정 문장.\n' >> "$1"; }
change_line() {  # 첫 줄 앞에 글자를 붙여 기존 줄을 바꾼다
  sed -i '1s/^/X /' "$1"
}

if [ "$MODE" = pass ]; then
  # P1: 작업 브랜치 기록 W1 에 정정 절을 덧붙여 커밋하고, W2 에는 커밋하지 않은 정정 절을 덧붙인다.
  append_fix "$W1"; git add "$W1"; git commit -qm '정정 덧붙임(시험)'
  append_fix "$W2"
  drift p1; R=$?
  ck "작업 브랜치 기록의 정정 덧붙임(커밋한 것과 커밋 전 것)이 test_docs_drift.sh 를 통과한다" "[ $R -eq 0 ]"
  # P2: 덧붙임 커밋이 있는 rebuild 를 --no-ff 로 main 에 병합하고 main 에서 검사한다.
  git checkout -q -- "$W2"
  git checkout -q main && git merge -q --no-ff -m '병합(시험)' rebuild >/dev/null 2>&1
  MR=$?
  drift p2; R=$?
  ck "덧붙임 커밋을 --no-ff 로 main 에 병합한 뒤 main 에서 test_docs_drift.sh 가 통과한다" "[ $MR -eq 0 ] && [ \"\$(git rev-parse --abbrev-ref HEAD)\" = main ] && [ $R -eq 0 ]"
else
  # F1: 작업 브랜치 기록의 기존 줄 수정, 커밋 전(작업 트리 규칙).
  change_line "$W1"
  drift f1; R=$?
  ck "작업 브랜치 기록의 기존 줄 수정(커밋 전)에서 test_docs_drift.sh 가 실패한다" "[ $R -ne 0 ] && grep -q 'FAIL:' '$WORK/f1.log'"
  restore
  # F2: 작업 브랜치 기록의 기존 줄 수정, 커밋 뒤(이력의 지운 줄 규칙).
  change_line "$W1"; git add "$W1"; git commit -qm '기존 줄 수정(시험)'
  drift f2; R=$?
  ck "작업 브랜치 기록의 기존 줄 수정(커밋 뒤)에서 test_docs_drift.sh 가 실패한다" "[ $R -ne 0 ] && grep -q 'FAIL:' '$WORK/f2.log'"
  restore
  # F3: main 위에서 main 기록 한 줄을 직접 고쳐 커밋하고, rebuild 로 돌아와 검사한다(첫 부모 이력 규칙).
  git checkout -q main && change_line "$M1" && git add "$M1" && git commit -qm 'main 기록 직접 수정(시험)' && git checkout -q rebuild
  drift f3; R=$?
  ck "main 기록을 main 위에서 직접 고친 커밋이 있으면 test_docs_drift.sh 가 실패한다" "[ $R -ne 0 ] && grep -q 'FAIL:' '$WORK/f3.log'"
fi
cd "$ROOT" || true
echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
