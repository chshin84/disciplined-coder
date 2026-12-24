#!/usr/bin/env bash
# UserPromptSubmit: 사용자 메시지마다 대화 답의 형태 지시 세 줄을 추가 컨텍스트로 붙인다(비블로킹).
# 원칙은 세션 첫머리에 한 번 실려 긴 대화에서 멀어지므로, 가장 자주 지적받은 세 가지만 메시지 바로 옆에 다시 둔다.
#
# 근거(spec 2026-11-13-v2-rebuild-design 「매 턴 리마인더」): 첫 줄은 실제 메시지 29개 시험에서 조항과 함께 실어
# 20개가 나아지고 3개가 나빠진 줄(p=0.0002)이다. 둘째 줄은 사용자 판독 10쌍에서 위반 0 이던 세 줄 조건의 줄이다.
# 셋째 줄은 110턴 재판정에서 고쳐짐 3·나빠짐 0 이던 결정 질문 줄을 원칙 `ROLES` 의 묻는 조건과 같은 낱말로 고쳤다.
# 2026-11-17 둘째 줄을 원칙 `VOCAB-PREF` 와, 셋째 줄을 `ROLES` 의 묻는 조건 다섯 가지와 같은 낱말로 맞췄다
# scripts/test_docs_drift.sh 는 셋째 줄의 묻는 조건 낱말만 원칙과 대조하고, 첫째·둘째 줄은 대조하지 않는다.
# 글자 수 상한은 spec 「완료 기준」의 217자(줄바꿈 제외)다.
# 세 줄을 함께 실은 측정은 3단계 검증의 v2 조건이다(docs/domain-discipline.md 「v2 상시 지시 검증」: 숨긴 106턴에서
# 개선 58·악화 20). 그 측정은 11-17 수정 전 184자 문구로 실행했고, 지금 217자 문구는 측정하지 않았다.
# 그 비교는 원칙·목록과 함께 실은 조건이라 리마인더만의 효과도 따로 측정하지 않았다.
# 지시를 셋보다 늘리면 리마인더끼리 경쟁해 효과가 줄었다는 선행 사례가 있어 세 줄로 둔다.
#
# 백그라운드 작업 알림과 다른 에이전트·세션의 메시지에는 붙이지 않는다(2026-12-23 사용자 지시). Claude Code 가 이런
# 자동 메시지도 같은 이벤트로 보내기 때문이다. prompt 값의 첫머리가 아래 태그나 머리말일 때만 자동 메시지로 보므로,
# 사용자가 문장 중간에 태그를 인용한 메시지에는 붙는다. 그 밖에는 메시지 내용과 무관하게 같은 글을 낸다.
# `<task-notification>` 첫머리는 2026-12-23 실제 훅 입력에서 확인했고, 나머지는 대화 기록의 형태를 보고 넣었다.
set -euo pipefail
INPUT="$(cat 2>/dev/null)" || true

DIR="${BASH_SOURCE[0]%/*}"; [ "$DIR" != "${BASH_SOURCE[0]}" ] || DIR=.
. "$DIR/_hook_input.sh"    # 훅 입력 읽기 공유
json_str prompt PROMPT
case "$PROMPT" in
  '<task-notification>'*|'<agent-message '*|'<cross-session-message '*|'[SYSTEM NOTIFICATION - NOT USER INPUT]'*) exit 0 ;;
  'Another Claude session sent a message'*'<agent-message '*|'Another Claude session sent a message'*'<cross-session-message '*) exit 0 ;;
esac
. "$DIR/_json_escape.sh"   # JSON 문자열 이스케이프 공유

msg="- 지시면 실행하고 결과만 알리고, 질문이면 물은 내용에만 답하라.
- 이 대화에서 네가 지은 약칭·번호·조항 이름은 풀어 쓰고, 사용자가 열 파일은 전체 경로를 적어라.
- 결정은 권장안대로 실행해 보고에 적고, 입력·출력의 정의, 되돌릴 수 없거나 밖으로 나가는 행동, 지시의 목적을 바꾸는 결정, 큰 비용·시간이 드는 실행, 사용자의 가치 판단이 필요한 결정만 실행 전에 물어라."
printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"%s"}}\n' "$(escape_for_json "$msg")"
