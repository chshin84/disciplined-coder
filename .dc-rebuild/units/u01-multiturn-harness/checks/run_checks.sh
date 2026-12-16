#!/usr/bin/env bash
# u01-multiturn-harness 판정용 검사 묶음. API 를 부르지 않는다(가짜 claude 와 손으로 만든 기록만 쓴다).
# 사용: bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh [data|fixtures|judge|runner|snapshot ...]
# 인자가 없으면 전부를 하나씩 차례로 실행한다. 출력 마지막 줄은 PASS=<n> FAIL=<m> 이고 FAIL=0 이 합격이다.
# 실행 전후로 저장소 git 상태와 실제 ~/.claude 의 감시 파일 수정 시각이 같은지도 본다.
set -u
CK="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$CK/../../../.." && pwd)"
export PYTHONUTF8=1
PY=python; command -v python >/dev/null 2>&1 || PY=python3
pass=0; fail=0
REAL="$($PY -c 'import os; print(os.path.join(os.environ["USERPROFILE"], ".claude"))' 2>/dev/null || echo "")"
mt() { $PY - "$REAL" <<'EOF'
import os, sys
r = sys.argv[1]
for rel in (".credentials.json", "settings.json", "CLAUDE.md", os.path.join("disciplined-coder", "agent-principles.md")):
    p = os.path.join(r, rel)
    print(rel, os.stat(p).st_mtime_ns if os.path.exists(p) else None)
EOF
}
GIT_BEFORE="$(git -C "$ROOT" status --porcelain -uall)"
MT_BEFORE="$(mt)"

sets="${*:-data fixtures judge runner snapshot}"
for s in $sets; do
  echo "[$s]"
  case "$s" in
    data) out="$($PY "$CK/check_data.py" "$ROOT" 2>&1)" ;;
    fixtures) out="$($PY "$CK/check_fixtures.py" "$ROOT" 2>&1)" ;;
    judge) out="$($PY "$CK/check_judge.py" "$ROOT" 2>&1)" ;;
    runner) out="$($PY "$CK/check_runner.py" "$ROOT" "$CK" 2>&1)" ;;
    snapshot) out="$($PY "$CK/check_snapshot.py" "$ROOT" 2>&1)" ;;
    *) echo "  알 수 없는 묶음: $s"; fail=$((fail+1)); continue ;;
  esac
  while IFS= read -r line; do
    case "$line" in
      "OK "*) echo "  PASS: ${line#OK }"; pass=$((pass+1)) ;;
      "NG "*) echo "  FAIL: ${line#NG }"; fail=$((fail+1)) ;;
      DONE) ;;
      *) [ -n "$line" ] && echo "    $line" ;;
    esac
  done <<< "$out"
  if [ "$(printf '%s\n' "$out" | tail -1)" != "DONE" ]; then
    echo "  FAIL: $s 검사 프로그램이 끝까지 실행되지 않았다"; fail=$((fail+1))
  fi
done

echo "[부작용]"
if [ "$(git -C "$ROOT" status --porcelain -uall)" = "$GIT_BEFORE" ]; then
  echo "  PASS: 검사 전후 저장소 git 상태가 같다"; pass=$((pass+1))
else
  echo "  FAIL: 검사 중 저장소에 파일이 생기거나 바뀌었다"; git -C "$ROOT" status --porcelain -uall | sed 's/^/    /'; fail=$((fail+1))
fi
if [ -n "$REAL" ] && [ "$(mt)" = "$MT_BEFORE" ]; then
  echo "  PASS: 실제 ~/.claude 감시 파일(인증·설정·CLAUDE.md·원칙 사본) 수정 시각이 그대로다"; pass=$((pass+1))
else
  echo "  FAIL: 실제 ~/.claude 감시 파일 수정 시각이 바뀌었다(다른 세션의 토큰 갱신일 수 있으니 한 번 더 실행해 재현되는지 본다)"
  diff <(echo "$MT_BEFORE") <(mt) | sed 's/^/    /'; fail=$((fail+1))
fi
echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
