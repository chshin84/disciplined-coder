#!/usr/bin/env bash
# SessionStart(비동기): kw-control-tower 가 이 플러그인을 업데이트하면 새 버전 폴더의 지침을 바로 복사한다.
# 컨트롤 타워는 업데이트한 뒤 다른 플러그인의 스크립트를 실행하지 않고, 이 세션의 scaffold.sh 는 업데이트보다 먼저
# 끝난다. 그래서 설치 기록이 다른 버전 폴더로 바뀔 때까지 3초마다 확인한다. 컨트롤 타워 훅의 제한 시간이 90초라
# 95초까지만 기다린다. 컨트롤 타워가 맡지 않는 PC 에서는 바로 끝나고, 복사는 scripts/_ensure_current.sh 가 한다.
# 컨트롤 타워가 업데이트를 확인하는 시점마다 실행한다(startup, resume, clear, compact, fork).
set -uo pipefail
DIR="${BASH_SOURCE[0]%/*}"; [ "$DIR" != "${BASH_SOURCE[0]}" ] || DIR=.
SDIR="$DIR/../scripts"
. "$SDIR/_resolve_home.sh"
. "$SDIR/_json_valid.sh"
. "$SDIR/_scaffold_common.sh"

H="$(resolve_home claude 2>/dev/null)"
tower_updates_us "$H" || exit 0
# 시험에서 오래 기다리지 않도록 주입한다.
until="$((SECONDS + ${DISCIPLINED_CODER_WAIT_SECONDS:-95}))"
while :; do
  new="$(newer_installed_root "$H" "${CLAUDE_PLUGIN_ROOT:-}")"
  # 실패해도 알리지 않는다. 다음 세션의 scaffold.sh 가 다시 복사한다.
  if [ -n "$new" ]; then copy_rules_from "$new" || true; exit 0; fi
  [ "$SECONDS" -lt "$until" ] || exit 0
  sleep 3
done
