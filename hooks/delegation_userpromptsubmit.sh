#!/usr/bin/env bash
# UserPromptSubmit: 메시지에 진행을 맡기는 말이 나오면 세션 표식을 만들고, 그 뒤 같은 세션의 메시지마다 위임 리마인더
# 한 줄을 추가 컨텍스트로 싣는다(비블로킹). 원칙은 세션 첫머리에 한 번 실려 긴 대화에서 맡긴 사실이 멀어지므로
# 맡긴 뒤 다시 묻거나 멈추는 일을 줄이려고 메시지 바로 옆에 다시 둔다(설계 2026-12-16-rebuild-design 유형 1-4 항목 4).
#
# 판정 순서는 철회 → 부정 → 맡김이다. 앞에서 걸린 판정이 뒤를 보지 않는다.
#   철회 `물어보(고|자)|물어봐|확인 ?받고` — 표식을 지우고 아무것도 싣지 않는다.
#   부정 맡김 표현 뒤 8자 안의 `하지 ?(마|말)`(「알아서 하지 마」) — 표식을 만들지 않고, 있던 표식은 지운다.
#   맡김 `알아서|쭉 ?(진행|해)|묻지 ?말고|끝까지 ?(진행|해)` — 표식을 만든다.
# 그다음 표식이 있으면 리마인더를 싣는다. 판정은 이스케이프를 푼 prompt 값으로 하므로 큰따옴표·백슬래시 뒤의 표현도 본다.
# 글자 수 창(8자)은 UTF-8 로캘에서 글자로 센다. C.UTF-8 이 없는 시스템에서는 바이트로 세어 창이 좁아진다.
#
# 표식은 ${TMPDIR:-/tmp}/disciplined-coder/delegated-<session_id> 빈 파일이다. 폴더가 없으면 만든다.
# 7일 지난 delegated-* 표식은 이 훅이 지운다. 다른 훅의 표시(session-start-* 등)는 건드리지 않는다.
# 입력에 session_id 가 없거나 빈 값이면 어느 세션의 표식인지 정할 수 없으므로 표식을 만들지 않고 아무것도 싣지 않는다.
# 종료 코드는 언제나 0 이다. 리마인더는 알림이라 실패해도 메시지를 막지 않는다.
#
# 문구의 주어를 「사용자」로 단정하지 않는다. 대리 세션이나 다른 세션이 같은 입력 칸으로 보낸 메시지도 이 훅에는
# 사용자 메시지로 보이기 때문이다. 그래서 누가 보냈는지와 맡긴 범위는 대화에서 확인하라고 적는다. 문구는 원칙
# `ROLES` 의 「실행 전에 묻」는 조건을 그대로 남기므로 표식이 켜져도 `REVERSIBLE` 과 묻는 조건은 바뀌지 않는다.
# scripts/test_docs_drift.sh 가 이 문구의 「실행 전에 묻는 결정에 해당하지 않으면」과 원칙 `ROLES` 의 낱말을 대조한다.
#
# 표현 출처: %USERPROFILE%\.dc-eval\replay\turns\pool-2026-12-15.jsonl(2,074행). 행마다 사용자 메시지 칸 ask_text·user
# 중 하나에 위 맡김 정규식이 걸리는 행을 셌다. 시나리오 시험 입력(.dc-eval\scenario-test\harness\scenarios.json 의 값,
# 저장소 evals/scenario/scenarios.json 의 turns)과 서로 포함 관계인 사용자 메시지를 가진 행 34개를 빼고 41행이다.
# 41행에는 「알아서 판단할 내용」처럼 맡김이 아닌 서술도 섞여 있다. 시험 입력과 겹치지 않는 예시는 아래와 같다.
# 예시: 「전부 묻지말고 그대로 해도 됨」
# 예시: 「mcp 빌드는 너가 알아서 해줘」
# 예시: 「쭉쭉 진행해」
{ export LC_ALL=C.UTF-8; } 2>/dev/null
INPUT="$(cat 2>/dev/null)" || true
DIR="${BASH_SOURCE[0]%/*}"; [ "$DIR" != "${BASH_SOURCE[0]}" ] || DIR=.
. "$DIR/_hook_input.sh"
. "$DIR/_json_escape.sh"

mdir="${TMPDIR:-/tmp}/disciplined-coder"
mkdir -p "$mdir" 2>/dev/null || exit 0
find "$mdir" -maxdepth 1 -name 'delegated-*' -mtime +7 -exec rm -f {} + 2>/dev/null || true

json_str session_id sid
ssid="${sid//[^A-Za-z0-9_-]/}"
[ -n "$ssid" ] || exit 0
marker="$mdir/delegated-$ssid"

json_str_unescaped prompt prompt
re_withdraw='물어보(고|자)|물어봐|확인 ?받고'
re_delegate='알아서|쭉 ?(진행|해)|묻지 ?말고|끝까지 ?(진행|해)'
re_negate="($re_delegate).{0,8}하지 ?(마|말)"

if [[ $prompt =~ $re_withdraw ]] || [[ $prompt =~ $re_negate ]]; then
  rm -f "$marker" 2>/dev/null
  exit 0
fi
if [[ $prompt =~ $re_delegate ]]; then
  : > "$marker" 2>/dev/null || exit 0
fi
[ -f "$marker" ] || exit 0

msg="이 대화에서 진행을 맡기는 말이 있었다. 맡긴 범위 안에서 실행 전에 묻는 결정에 해당하지 않으면 끝까지 실행하고 결과만 보고하라. 그 말을 누가 보냈는지와 맡긴 범위는 대화에서 확인하라."
printf '{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"%s"}}\n' "$(escape_for_json "$msg")"
exit 0
