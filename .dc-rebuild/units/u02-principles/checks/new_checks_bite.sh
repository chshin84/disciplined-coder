#!/usr/bin/env bash
# u02-principles 기준 2: test_docs_drift.sh 의 새 check 세 개가 구현 전 원칙과 결함을 넣은 원칙에서 실패하는지 본다.
# 작업 트리와 git stash 를 건드리지 않도록 저장소를 임시 폴더에 복제해 그 안에서만 원칙을 바꾸고 drift 검사를 실행한다.
# drift 검사는 한 번에 약 1분 30초 걸리고, 네 경우를 하나씩 차례로 실행한다(동시 실행 금지, LEADER.md 「단위 루프」).
# API 를 호출하지 않는다.
#
# 사용: bash .dc-rebuild/units/u02-principles/checks/new_checks_bite.sh
# 합격: 마지막 줄이 `RESULT PASS`.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
BASE_SHA=b5f78d09e63a36e1a334d2c025af16fc369ba704   # 단위 시작 시점 HEAD(구현 전 원칙)
N_PRIO='원칙 머리에 우선순위 문장이 있다'
N_LABEL='원칙에 묻는 조건 이름표가 있다'
N_LEN='원칙이 3,913자 이하다'

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
bad=0

git clone -q --no-checkout "$ROOT" "$TMP/r" || { echo "clone 실패"; echo "RESULT FAIL"; exit 1; }
git -C "$TMP/r" checkout -q "$(git -C "$ROOT" rev-parse HEAD)" || { echo "checkout 실패"; echo "RESULT FAIL"; exit 1; }
AP="$TMP/r/agent-principles.md"
cp "$AP" "$TMP/new.md"

# 기대: <이름>=<PASS|FAIL> 목록. drift 로그에서 `  PASS: <이름>` 또는 `  FAIL: <이름>` 줄을 찾는다.
expect() {
  local label="$1"; shift
  local log="$TMP/$label.log"
  (cd "$TMP/r" && bash scripts/test_docs_drift.sh > "$log" 2>&1)
  for pair in "$@"; do
    local name="${pair%=*}" want="${pair##*=}" got
    if grep -qxF "  PASS: $name" "$log"; then got=PASS
    elif grep -qxF "  FAIL: $name" "$log"; then got=FAIL
    else got=MISSING; fi
    if [ "$got" = "$want" ]; then echo "ok   [$label] $name: $got"
    else echo "BAD  [$label] $name: 기대 $want, 실제 $got"; bad=$((bad+1)); fi
  done
}

# 경우 1: 구현 전 원칙(BASE_SHA). 우선순위·이름표는 실패, 3,913자는 통과(구현 전 원칙이 정확히 3,913자).
git -C "$ROOT" show "$BASE_SHA:agent-principles.md" > "$AP"
expect before "$N_PRIO=FAIL" "$N_LABEL=FAIL" "$N_LEN=PASS"

# 경우 2: 새 원칙 끝에 글자를 붙여 3,914자로 만든다. 3,913자 검사만 실패해야 한다.
python - "$TMP/new.md" "$AP" <<'PY'
import sys
s = open(sys.argv[1], encoding="utf-8", newline="").read()
s = s + "가" * max(0, 3914 - len(s))
open(sys.argv[2], "w", encoding="utf-8", newline="").write(s)
PY
expect over "$N_PRIO=PASS" "$N_LABEL=PASS" "$N_LEN=FAIL"

# 경우 3: 우선순위 문장을 첫 `##` 앞 단락에서 빼고 문서 끝으로 옮긴다. 우선순위 검사가 첫 `##` 앞만 보는지 확인한다.
python - "$TMP/new.md" "$AP" <<'PY'
import sys
s = open(sys.argv[1], encoding="utf-8", newline="").read()
head, sep, rest = s.partition("\n## ")
i = head.find("지시끼리 부딪히면")
j = head.find("순서로 따르라.", i)
assert i >= 0 and j > i, "우선순위 문장을 찾지 못함"
sent = head[i:j + len("순서로 따르라.")]
head = head.replace(sent, "")
open(sys.argv[2], "w", encoding="utf-8", newline="").write(head + sep + rest.rstrip("\n") + "\n\n" + sent + "\n")
PY
expect moved "$N_PRIO=FAIL" "$N_LABEL=PASS"

# 경우 4: 이름표의 굵은 표시를 지운다. 이름표 검사만 실패해야 한다.
python - "$TMP/new.md" "$AP" <<'PY'
import sys
s = open(sys.argv[1], encoding="utf-8", newline="").read()
assert "**묻는 조건:**" in s, "이름표 없음"
open(sys.argv[2], "w", encoding="utf-8", newline="").write(s.replace("**묻는 조건:**", "묻는 조건:"))
PY
expect nolabel "$N_PRIO=PASS" "$N_LABEL=FAIL" "$N_LEN=PASS"

if [ "$bad" -eq 0 ]; then echo "RESULT PASS"; else echo "RESULT FAIL ($bad)"; exit 1; fi
