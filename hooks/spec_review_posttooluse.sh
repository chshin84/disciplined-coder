#!/usr/bin/env bash
# PostToolUse(Write|Edit): spec/plan 작성 감지 → 마커가 없으면 리뷰 지시를 Claude 에게 준다(비블로킹).
# 지시문과 리뷰 스킬 이름은 _spec_marker.sh 의 SPEC_REVIEW_INSTRUCTION·REVIEW_SKILL 이 소유한다.
# 마커: 마지막 비공백 줄의 terminal HTML 주석(passed|escalated)만 인정. 경로는 _hook_input.sh 의 hook_file_paths(다중 순회).
#
# 쓰기 목록: Stop 게이트(stop_gates.sh)가 이 세션이 쓴 spec·plan 만 보도록, 세션 id 별 목록
# ${TMPDIR:-/tmp}/disciplined-coder/spec-writes-<session_id> 에 spec·plan 경로를 마커와 무관하게 남긴다.
# 경로는 저장소 뿌리 기준 `/` 구분 상대 경로로 한 줄에 하나, 중복 없이 적는다. 상대 경로는 파일의 폴더에서
# `git rev-parse --show-prefix` 로 구한다 — 훅 입력은 Windows 형식(D:\...)이고 git 뿌리는 다른 형식으로 올 수
# 있어 문자열로 뿌리를 떼면 형식이 다를 때 틀린다. Stop 은 git status 경로와 문자열 그대로 비교한다.
# session_id 가 없거나 빈 값이면 목록을 만들지 않는다. 그때 Stop 은 신규 spec·plan 을 전부 본다.
# 7일 지난 spec-writes-* 와 옛 세션 시작 표시(session-start-*)는 spec·plan 을 받았을 때 여기서 지운다.
# 셸 명령으로 만든 spec·plan 은 이 훅이 받지 않아 목록에 들어가지 않는다(알려진 한계).
set -euo pipefail
DIR="${BASH_SOURCE[0]%/*}"; [ "$DIR" != "${BASH_SOURCE[0]}" ] || DIR=.
. "$DIR/_hook_input.sh"    # 훅 입력 읽기(hook_file_paths·slash_norm·path_resolve) 공유
. "$DIR/_spec_marker.sh"   # terminal 마커 판정 공유
. "$DIR/_json_escape.sh"   # JSON 문자열 이스케이프 공유
INPUT="$(cat)"
hook_file_paths
json_str session_id sid; sid="${sid//[^A-Za-z0-9_-]/}"
mdir="${TMPDIR:-/tmp}/disciplined-coder"
swept=0

record_write() {  # $1=파일 경로(슬래시 정규화) → 쓰기 목록에 저장소 기준 상대 경로를 한 번 적는다
  local p="$1" d pre list
  hook_cwd
  path_resolve p "$HOOK_CWD"
  d="${p%/*}"; [ "$d" != "$p" ] || d=.
  [ -d "$d" ] || return 0
  pre="$(git -C "$d" rev-parse --show-prefix 2>/dev/null)" || return 0
  pre="${pre##*$'\n'}"
  list="$mdir/spec-writes-$sid"
  mkdir -p "$mdir" 2>/dev/null || return 0
  [ -f "$list" ] && grep -qxF "$pre${p##*/}" "$list" && return 0
  printf '%s\n' "$pre${p##*/}" >> "$list" 2>/dev/null || true
}

match=""
while IFS= read -r FILE; do
  [ -n "$FILE" ] || continue
  path_is_specplan "$FILE" || continue
  if [ "$swept" = 0 ]; then
    swept=1
    [ -d "$mdir" ] && find "$mdir" -maxdepth 1 \( -name 'spec-writes-*' -o -name 'session-start-*' \) -mtime +7 -exec rm -f {} + 2>/dev/null || true
  fi
  [ -n "$sid" ] && record_write "$FILE"
  [ -n "$match" ] && continue
  path_in_project "$FILE" || continue   # 프로젝트 밖 spec 은 리뷰 지시 대상이 아니다
  if [ -f "$FILE" ] && marker_is_terminal "$FILE"; then continue; fi
  match="$FILE"
done <<EOF
$FILE_PATHS
EOF
[ -n "$match" ] || exit 0
base="${match##*/}"
msg="📋 spec/plan(${base}) 작성됨 — ${SPEC_REVIEW_INSTRUCTION}"
esc="$(escape_for_json "$msg")"
printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$esc"
exit 0
