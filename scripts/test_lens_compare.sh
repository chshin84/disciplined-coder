#!/usr/bin/env bash
# 렌즈 단위 비교 집계(scripts/lens_compare.py summarize)를 고정 JSON 으로 검사한다. 계약: FAIL=0.
# 실제 렌즈 실행(run)은 비용이 들어 여기서 실행하지 않는다.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
FX="$(mktemp -d)"; trap 'rm -rf "$FX"' EXIT
. "$HERE/scripts/_test_check.sh"
mkdir -p "$FX/cur" "$FX/new"
printf '%s' '{"lens":"lens-adversarial","read":[],"issues":[{"type":"gap"},{"type":"risk"}],"notes":""}' > "$FX/cur/a.json"
printf '%s' '{"lens":"lens-adversarial","read":[],"issues":[{"type":"approach"},{"type":"gap"}],"notes":"목표와 산출물: issue, 입력 미비: MODE 없음"}' > "$FX/new/a.json"
printf '%s' '{"lens":"lens-adversarial","read":[],"issues":[],"notes":""}' > "$FX/cur/b.json"
printf '%s' '{"lens":"lens-adversarial","read":[],"issues":[],"notes":"접근 공격: n/a"}' > "$FX/new/b.json"
printf '%s' 'JSON 이 아닌 답' > "$FX/new/c.json"; printf '%s' '{"issues":[]}' > "$FX/cur/c.json"
OUT="$(python "$HERE/scripts/lens_compare.py" summarize "$FX/cur" "$FX/new")"
# v <입력> <현행|변경> <칸> — 집계 값 하나를 낸다.
v() { python -c "import json,sys; d=json.loads(sys.argv[1]); print(d[sys.argv[2]][sys.argv[3]][sys.argv[4]])" "$OUT" "$1" "$2" "$3" | tr -d '\r'; }
check "입력별로 현행·변경의 approach 지적 수를 센다" '[ "$(v a new approach)" = 1 ] && [ "$(v a cur approach)" = 0 ]'
check "총 지적 수를 센다" '[ "$(v a cur total)" = 2 ]'
check "notes 의 n/a 를 판별한다" '[ "$(v b new na)" = True ] && [ "$(v a new na)" = False ]'
check "notes 의 입력 미비 기록을 판별한다" '[ "$(v a new input_gap)" = True ]'
check "JSON 이 아닌 답은 계약 실패로 센다" '[ "$(v c new json)" = False ] && [ "$(v c cur json)" = True ]'
echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
