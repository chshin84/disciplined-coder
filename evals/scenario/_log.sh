#!/usr/bin/env bash
# 훅 기록 래퍼. 사용: bash _log.sh <훅 이름> <원래 명령 낱말...>
# 원래 명령을 같은 표준 입력으로 실행하고 표준 출력·오류·종료 코드를 그대로 돌려준다.
# DC_HOOK_LOG 가 있으면 호출 하나를 <DC_HOOK_LOG>.d/ 아래 JSON 파일 하나(hook·stdin·stdout·stderr·exit)로 남기고,
# 없으면 기록 없이 통과만 시킨다. snapshot.py 가 스냅숏의 hooks/ 에 복사한다.
name="$1"; shift
d="$(mktemp -d)"
cat > "$d/in"
"$@" < "$d/in" > "$d/out" 2> "$d/err"
rc=$?
if [ -n "${DC_HOOK_LOG:-}" ]; then
  src="${BASH_SOURCE[0]//\\//}"  # 역슬래시 경로로 불려도 폴더를 찾는다
  python -I "${src%/*}/_log_append.py" "$DC_HOOK_LOG" "$name" "$rc" "$d" 2>/dev/null || true
fi
cat "$d/out"
cat "$d/err" >&2
rm -rf "$d"
exit "$rc"
