#!/usr/bin/env bash
# Stop: 이 세션이 쓴 spec·plan 에 리뷰 마커가 없으면 턴 종료를 차단한다. 같은 턴 안의 두 번째 종료는
# 루프가드(stop_hook_active)로 통과하고, 다음 턴에는 마커를 달 때까지 다시 차단한다.
# 이 세션이 쓴 문서는 PostToolUse 훅(spec_review_posttooluse.sh)이 남긴 쓰기 목록(spec-writes-<session_id>)으로 안다.
# git 은 rev-parse·status·diff-tree 세 번 실행한다.
# jq 비의존. git 이 없거나 저장소가 아니면 FAIL-OPEN(작업불능 방지 — 알려진 한계).
set -euo pipefail
HOOKDIR="${BASH_SOURCE[0]%/*}"; [ "$HOOKDIR" != "${BASH_SOURCE[0]}" ] || HOOKDIR=.
. "$HOOKDIR/_hook_input.sh"     # 훅 입력 읽기(json_str·slash_norm) 공유
. "$HOOKDIR/_spec_marker.sh"    # 마커 판정·경로 술어·리뷰 지시문 공유
. "$HOOKDIR/_json_escape.sh"    # JSON 문자열 이스케이프 공유
. "$HOOKDIR/_stop_preamble.sh"  # 루프가드·cwd·저장소 루트 이동 공유
IFS= read -r -d '' INPUT || true

# spec·plan 하드 게이트. 탐지: git 신규(미추적·추가) spec/plan + HEAD 커밋이 추가한 spec/plan 중 마지막
# 줄이 terminal 마커가 아닌 것(HEAD 쪽은 같은 턴에 커밋해 게이트를 비켜 가는 것을 막는다). 기존 파일
# 수정은 제외한다. 훅 입력에 session_id 가 있으면 그 세션의 쓰기 목록에 있는 경로만 본다. 같은 폴더를 보는
# 다른 세션의 초안까지 이 세션에 리뷰를 요구하면, 초안 하나가 그 작업 트리의 모든 세션을 턴마다 차단한다.
# 목록의 경로는 저장소 뿌리 기준 상대 경로라 git 출력과 문자열 그대로 비교한다. session_id 가 없거나 빈
# 값이면 누구의 문서인지 정할 수 없으므로 신규 spec·plan 을 전부 본다(안전 쪽).
# 셸 명령으로 만든 spec·plan 은 쓰기 목록에 들어가지 않아 session_id 가 있는 세션에서는 보지 못한다(알려진
# 한계 — 세션 시작 알림의 「커밋하지 않은 spec·plan」 경고가 맡는다).
spec_gate_check() {  # → SPEC_BLOCK_REASON
  local entry f u dup sid mine="" have=0 list=""
  local -a unreviewed=()
  SPEC_BLOCK_REASON=""
  json_str session_id sid; sid="${sid//[^A-Za-z0-9_-]/}"
  if [ -n "$sid" ]; then
    have=1
    [ -f "${TMPDIR:-/tmp}/disciplined-coder/spec-writes-$sid" ] && mine=$'\n'"$(<"${TMPDIR:-/tmp}/disciplined-coder/spec-writes-$sid")"$'\n'
    # 목록이 없으면 이 세션은 spec·plan 을 쓰지 않았다.
    [ -n "$mine" ] || return 0
  fi
  for entry in ${STATUS+"${STATUS[@]}"}; do
    f="${entry:3}"; [ -n "$f" ] || continue
    # 신규(미추적 ??·추가 A)만 하드게이트 — 기존 spec 수정(상태 strip 등)엔 안 건다(넛지는 PostToolUse가).
    case "${entry:0:2}" in '??'|A*) ;; *) continue ;; esac
    path_is_specplan "$f" || continue
    [ -f "$f" ] || continue
    if [ "$have" = 1 ]; then case "$mine" in *$'\n'"$f"$'\n'*) ;; *) continue ;; esac; fi
    marker_is_terminal "$f" || unreviewed+=("$f")
  done
  # 경계는 직전 커밋 하나다. 과거 이력을 소급 차단하지 않는다(훅 도입 전 무마커 레거시가 있는 레포에서
  # 상시 차단 → 게이트 영구 off 라는 더 나쁜 드리프트를 피한다). 루트 커밋·머지 커밋·다중 커밋 우회는
  # 알려진 한계다. 이 쪽도 session_id 가 있으면 쓰기 목록에 있는 경로만 본다.
  while IFS= read -r -d '' f; do
    [ -n "$f" ] || continue
    path_is_specplan "$f" || continue
    [ -f "$f" ] || continue
    if [ "$have" = 1 ]; then case "$mine" in *$'\n'"$f"$'\n'*) ;; *) continue ;; esac; fi
    dup=0; for u in ${unreviewed+"${unreviewed[@]}"}; do [ "$u" = "$f" ] && { dup=1; break; }; done
    [ "$dup" = 1 ] && continue
    marker_is_terminal "$f" || unreviewed+=("$f")
  done < <(git diff-tree -z --no-commit-id --name-only --diff-filter=A -r HEAD 2>/dev/null || true)
  [ "${#unreviewed[@]}" -gt 0 ] || return 0
  for u in "${unreviewed[@]}"; do list="$list
  - $u"; done
  SPEC_BLOCK_REASON="미리뷰 spec/plan:$list
${SPEC_REVIEW_INSTRUCTION} 반영을 마친 뒤 종료하라."
}

stop_enter_repo "턴 끝 검사(spec 리뷰 게이트)를 하지 못했다"

# -z: NUL 종료 raw 경로(공백·비ASCII 안전). --no-renames: 리네임을 del+add 로 분해한다.
# spec·plan 폴더만 본다. 큰 저장소에서 미추적 파일 전체를 훑으면 턴마다 Stop 이 수 초 걸린다.
STATUS=()
while IFS= read -r -d '' e; do STATUS+=("$e"); done \
  < <(git status -z --porcelain --untracked-files=all --no-renames -- $SPECPLAN_DIRS 2>/dev/null || true)

spec_gate_check
[ -n "$SPEC_BLOCK_REASON" ] && printf '{"decision":"block","reason":"%s"}\n' "$(escape_for_json "$SPEC_BLOCK_REASON")"
exit 0
