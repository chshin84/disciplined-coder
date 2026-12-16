#!/usr/bin/env bash
# 기록을 봉인한다 — 파일 인자를 읽기 전용(chmod a-w)으로 만든다. 파일 인자가 없으면 --root(기본은 레포 루트)의
# main 에 들어간 docs/superpowers/reviews/ 와 decisions/ 아래 파일을 읽기 전용으로 만들고, HEAD 에 있으나 main 에
# 없는 작업 브랜치 기록에는 쓰기 권한(chmod u+w)을 돌려준다. 작업 브랜치 기록은 병합 전까지 끝에 정정 절을
# 덧붙일 수 있어야 하기 때문이다. 덧붙임만 허용한다는 계약은 속성이 아니라 scripts/test_docs_drift.sh 의 기록
# 검사가 강제한다. 로컬 main 이 없으면 HEAD 를 main 으로 본다. 출력은 `sealed: N` 과 `unsealed: M` 이고
# 여러 번 돌려도 같다. 읽기 전용 속성은 만든 쪽의 의도라 어느 저장소에서든 같은 뜻이고, 훅
# (hooks/readonly_pretooluse.sh)은 이 속성만 읽는다. git은 이 속성을 옮기지 않으므로 새 클론에서는
# SessionStart 훅이 이 스크립트를 다시 돈다.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
ROOT="$HERE"; files=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --root) ROOT="$2"; shift 2 ;;
    *) files+=("$1"); shift ;;
  esac
done
# 파일 인자 갈래. set -u 아래 빈 배열 펼치기는 bash 4.4 미만(맥 기본 3.2)에서 unbound 로 죽으므로 길이를 먼저 본다.
if [ "${#files[@]}" -gt 0 ]; then
  n=0
  for f in "${files[@]}"; do
    [ -f "$f" ] || continue
    chmod a-w "$f"
    n=$((n+1))
  done
  echo "sealed: $n"
  exit 0
fi
# 인자 없는 갈래. 목록은 배열 대신 while read 로 읽는다. mapfile 은 bash 4 부터라 mac 의 기본 bash 3.2 에서
# 조용히 빈 배열이 되어 기록이 열린 채로 남는다. 반복문 본문의 마지막 명령이 조건 결합이면 값이 빌 때
# 상태 1 로 끝나 set -e 아래에서 죽으므로 if 로 감싼다.
cd "$ROOT"
DIRS="docs/superpowers/reviews docs/superpowers/decisions"
REF=main; git rev-parse --verify -q main >/dev/null 2>&1 || REF=HEAD
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
# shellcheck disable=SC2086
git -c core.quotepath=false ls-tree -r --name-only "$REF" -- $DIRS 2>/dev/null | LC_ALL=C sort > "$T/main" || true
# shellcheck disable=SC2086
git -c core.quotepath=false ls-tree -r --name-only HEAD -- $DIRS 2>/dev/null | LC_ALL=C sort > "$T/head" || true
n=0
while IFS= read -r rel; do
  if [ -n "$rel" ] && [ -f "$rel" ]; then chmod a-w "$rel"; n=$((n+1)); fi
done < "$T/main"
m=0
while IFS= read -r rel; do
  if [ -n "$rel" ] && [ -f "$rel" ]; then chmod u+w "$rel"; m=$((m+1)); fi
done < <(LC_ALL=C comm -13 "$T/main" "$T/head")
echo "sealed: $n"
echo "unsealed: $m"
