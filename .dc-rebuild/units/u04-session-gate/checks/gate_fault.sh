#!/usr/bin/env bash
# u04 판정용 결함 주입. 커밋된 HEAD 를 임시 폴더에 복제하고, 복제본에서만 훅 하나를 u04 시작 전(d18c73e9)
# 버전으로 되돌려 워커의 scripts/test_hooks.sh 가 실패하는지 본다. 워크트리와 원본 저장소는 건드리지 않는다.
# API 를 부르지 않는다. 결함 없는 복제본의 기준 실행은 하지 않는다 — 같은 HEAD 의 test_hooks.sh 통과는
# criteria C19(「변경 뒤 실행」 ALL PASS)가 본다. 그래서 test_hooks.sh 를 두 번만 실행한다(한 번 약 80초).
# 실행: 워크트리 루트에서 `bash .dc-rebuild/units/u04-session-gate/checks/gate_fault.sh`
# 합격: 마지막 줄이 `PASS=2 FAIL=0`.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
BASE=d18c73e9
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
C="$WORK/c"
git clone -q "$ROOT" "$C" && git -C "$C" checkout -q "$(git -C "$ROOT" rev-parse HEAD)" || { echo "clone 실패"; echo "PASS=0 FAIL=2"; exit 1; }
pass=0; fail=0
ck() { if eval "$2"; then echo "  PASS: $1"; pass=$((pass+1)); else echo "  FAIL: $1"; fail=$((fail+1)); fi; }
th() { ( cd "$C" && bash scripts/test_hooks.sh > "$WORK/$1.log" 2>&1 ); }

# 결함 1: 기록 쪽이 쓰기 목록을 남기지 않는다(옛 PostToolUse 훅). 세션 A 의 Stop 차단 시험이 실패해야 한다.
git -C "$C" show "$BASE:hooks/spec_review_posttooluse.sh" > "$C/hooks/spec_review_posttooluse.sh"
th ptu; R1=$?
ck "PostToolUse 훅을 u04 전 버전으로 되돌리면 test_hooks.sh 가 실패한다" "[ $R1 -ne 0 ] && grep -q 'FAIL:' '$WORK/ptu.log'"
grep 'FAIL:' "$WORK/ptu.log" | sed 's/^/    /'
git -C "$C" checkout -q -- hooks/spec_review_posttooluse.sh

# 결함 2: Stop 이 세션을 가리지 않는다(옛 Stop 훅, 세션 시작 표시가 없으면 전부 본다). 세션 B 통과 시험이 실패해야 한다.
git -C "$C" show "$BASE:hooks/stop_gates.sh" > "$C/hooks/stop_gates.sh"
th stop; R2=$?
ck "Stop 훅을 u04 전 버전으로 되돌리면 test_hooks.sh 가 실패한다" "[ $R2 -ne 0 ] && grep -q 'FAIL:' '$WORK/stop.log'"
grep 'FAIL:' "$WORK/stop.log" | sed 's/^/    /'

echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
