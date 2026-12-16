#!/usr/bin/env bash
# u03 판정용 결함 주입. 커밋된 HEAD 를 임시 폴더에 복제하고, 복제본에서만 원칙과 위임 훅의 낱말을 지워
# test_docs_drift.sh 가 실패하는지 본다. 워크트리와 원본 저장소는 건드리지 않는다. API 를 부르지 않는다.
# 실행: 워크트리 루트에서 `bash .dc-rebuild/units/u03-delegation-reminder/checks/drift_fault.sh`
# 합격: 마지막 줄이 `PASS=3 FAIL=0`.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
C="$WORK/c"
git clone -q "$ROOT" "$C" && git -C "$C" checkout -q "$(git -C "$ROOT" rev-parse HEAD)" || { echo "clone 실패"; echo "PASS=0 FAIL=3"; exit 1; }
pass=0; fail=0
ck() { if eval "$2"; then echo "  PASS: $1"; pass=$((pass+1)); else echo "  FAIL: $1"; fail=$((fail+1)); fi; }
drift() { ( cd "$C" && bash scripts/test_docs_drift.sh > "$WORK/$1.log" 2>&1 ); }

drift base; BASE_RC=$?
ck "결함 없는 복제본에서 drift 검사가 통과한다" "[ $BASE_RC -eq 0 ]"
[ "$BASE_RC" -eq 0 ] || grep 'FAIL:' "$WORK/base.log" | sed 's/^/    /'

sed -i 's/실행 전에 묻는 결정에 해당하지 않으면/묻는 조건에 해당하지 않으면/g' "$C/hooks/delegation_userpromptsubmit.sh"
drift hook; HOOK_RC=$?
ck "위임 훅 출력에서 '실행 전에 묻는 결정에 해당하지 않으면' 을 지우면 drift 검사가 실패한다" "[ $HOOK_RC -ne 0 ] && grep -q 'FAIL:' '$WORK/hook.log'"
grep 'FAIL:' "$WORK/hook.log" | sed 's/^/    /'
git -C "$C" checkout -q -- hooks/delegation_userpromptsubmit.sh

sed -i 's/실행 전에 묻/먼저 묻/g' "$C/agent-principles.md"
drift canon; CANON_RC=$?
ck "원칙에서 '실행 전에 묻' 을 지우면 drift 검사가 실패한다" "[ $CANON_RC -ne 0 ] && grep -q 'FAIL:' '$WORK/canon.log'"
grep 'FAIL:' "$WORK/canon.log" | sed 's/^/    /'

echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
