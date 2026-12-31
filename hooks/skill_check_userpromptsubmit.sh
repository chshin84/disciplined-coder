#!/usr/bin/env bash
# UserPromptSubmit: 사용자 메시지마다 맞는 스킬을 먼저 열라는 한 줄을 추가 컨텍스트로 붙인다(비블로킹).
# 근거와 한계는 docs/domain-discipline.md 「스킬 알림 훅」에 있다. 문구는 시험한 문장 그대로다.
# 백그라운드 작업 알림과 다른 에이전트·세션의 메시지에는 붙이지 않는다. Claude Code 가 이런 자동 메시지도 같은
# 이벤트로 보내므로 prompt 값의 첫머리로 구분한다. 사용자가 문장 중간에 태그를 인용한 메시지에는 붙는다.
set -euo pipefail
INPUT="$(cat 2>/dev/null)" || true

DIR="${BASH_SOURCE[0]%/*}"; [ "$DIR" != "${BASH_SOURCE[0]}" ] || DIR=.
. "$DIR/_hook_input.sh"    # 훅 입력 읽기 공유
json_str prompt PROMPT
case "$PROMPT" in
  '<task-notification>'*|'<agent-message '*|'<cross-session-message '*|'[SYSTEM NOTIFICATION - NOT USER INPUT]'*) exit 0 ;;
  'Another Claude session sent a message'*) exit 0 ;;
esac
. "$DIR/_json_escape.sh"   # JSON 문자열 이스케이프 공유

msg="작업을 시작하기 전에 이 요청에 맞는 스킬이 있는지 검토하고, 있으면 먼저 열어라."
printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"%s"}}\n' "$(escape_for_json "$msg")"
