#!/usr/bin/env bash
# 시나리오 시험 하네스(evals/scenario)를 API 없이 본다. 판정기는 신호마다 합격·실패 사례로, 실행기는 가짜 claude 로
# 여러 턴 인자·세션 id 재사용·격리 환경 변수·감시 동작·비용 상한을, 픽스처는 생성과 결정성을 본다.
# 실제 claude 는 실행하지 않는다(가짜를 --claude-cmd 로 넘긴다). 시험 본문은 scripts/_test_scenario.py 에 있다.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
. "$HERE/scripts/_test_check.sh"
. "$HERE/scripts/_json_valid.sh"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
secrets() { json_run 'import sys; sys.path.insert(0, sys.argv[1]); import _replay; print("\n".join(_replay.check_secrets(sys.argv[2])))' "$HERE/scripts" "$1" 2>&1 || echo "RUN-ERROR"; }

echo "[시나리오 자료 — 비밀 패턴]"
SECRET="$(secrets "$HERE/evals/scenario")"
[ -n "$SECRET" ] && printf '%s\n' "$SECRET" | sed 's/^/    /'
check "evals/scenario 에 비밀 패턴(키·메일·PC 사용자 경로)이 없다" "[ -d '$HERE/evals/scenario' ] && [ -z \"\$SECRET\" ]"

echo "[판정기·실행기·픽스처 — 가짜 claude]"
OUT="$(json_run 'import runpy,sys; p=sys.argv[1]; sys.argv=[p]+sys.argv[2:]; runpy.run_path(p, run_name="__main__")' "$HERE/scripts/_test_scenario.py" "$HERE" "$T" 2>&1 || true)"
while IFS= read -r line; do
  case "$line" in "OK "*) check "${line#OK }" true ;; "NG "*) check "${line#NG }" false ;; esac
done <<< "$OUT"
check "시험 프로그램이 끝까지 실행된다" "printf '%s\n' \"\$OUT\" | tail -1 | grep -qx DONE"
printf '%s\n' "$OUT" | grep -v '^\(OK\|NG\) \|^DONE$' | sed 's/^/    /' || true

echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
