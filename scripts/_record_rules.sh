#!/usr/bin/env bash
# 공유: 기록(docs/superpowers/reviews·decisions) 검사 규칙. 소비자는 scripts/test_docs_drift.sh 다.
# main 에 들어간 기록은 고치지 않고, main 에 없는 작업 브랜치 기록은 끝에 `## 정정 (YYYY-MM-DD)` 절을
# 덧붙이는 변경만 허용한다. 「main 에 들어간 기록」은 `git ls-tree -r --name-only main` 의 파일이다.
# 로컬 main 이 없는 저장소에서는 HEAD 를 main 으로 본다(모든 커밋된 기록이 봉인 대상이 되는 안전 쪽).
# 함수는 모두 현재 폴더가 저장소 뿌리라고 보고, 위반이 있으면 한 줄에 하나씩 출력한다.
# bash 3.2 구문만 쓴다.

RECORD_DIRS="docs/superpowers/reviews docs/superpowers/decisions"

# 이력 검사의 시작일. 리뷰 기록은 규칙이 들어온 날, 결정 기록은 같은 파일에 결과를 이어 적던 시기(cfb0228)
# 가 끝난 뒤다. 그 전의 수정은 규칙이 없던 때의 일이라 소급하지 않는다.
record_since() {
  case "$1" in
    docs/superpowers/decisions) echo "2026-10-26 00:30:00 +0900" ;;
    *) echo "2026-09-02" ;;
  esac
}

record_main_ref() {
  if git rev-parse --verify -q main >/dev/null 2>&1; then echo main; else echo HEAD; fi
}

# main 트리의 기록 목록(정렬).
record_main_list() {
  # shellcheck disable=SC2086
  git -c core.quotepath=false ls-tree -r --name-only "$(record_main_ref)" -- $RECORD_DIRS 2>/dev/null | LC_ALL=C sort
}

# record_append_ok <경로> — 파일을 처음 추가한 커밋의 내용이 현재 작업 트리 내용의 앞부분과 같고,
# 덧붙은 부분의 첫 비공백 줄이 `## 정정 (YYYY-MM-DD)` 이면 참. 줄 끝의 CR 은 비교에서 뺀다
# (Windows 의 autocrlf 체크아웃은 작업 트리에 CRLF 를 쓴다).
record_append_ok() {
  local p="$1" first t n
  [ -f "$p" ] || return 1
  first="$(git log --diff-filter=A --format=%H -- "$p" 2>/dev/null | tail -1)"
  [ -n "$first" ] || return 1
  t="$(mktemp -d)"
  git show "$first:$p" 2>/dev/null | tr -d '\r' > "$t/orig" || { rm -rf "$t"; return 1; }
  tr -d '\r' < "$p" > "$t/cur"
  n="$(wc -c < "$t/orig" | tr -d ' ')"
  if ! head -c "$n" "$t/cur" | cmp -s - "$t/orig"; then rm -rf "$t"; return 1; fi
  tail -c +"$((n+1))" "$t/cur" | awk 'NF { print; exit }' > "$t/head"
  rm -f "$t/orig" "$t/cur"
  if grep -qE '^## 정정 \([0-9]{4}-[0-9]{2}-[0-9]{2}\)[[:space:]]*$' "$t/head"; then rm -rf "$t"; return 0; fi
  rm -rf "$t"; return 1
}

# 작업 트리 규칙: 새 파일(??·A)은 통과. 고친 기록(M)은 main 에 없고 record_append_ok 면 통과. 그 밖(삭제·이름
# 바꾸기·main 기록 수정·기존 줄 변경)은 위반이다.
record_tree_violations() {
  local mains line st path
  mains="$(record_main_list)"
  # shellcheck disable=SC2086
  git -c core.quotepath=false status --porcelain --untracked-files=all -- $RECORD_DIRS 2>/dev/null |
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    st="${line:0:2}"; path="${line:3}"
    case "$st" in
      '??'|'A ') continue ;;
      ' M'|'M '|'MM')
        if ! printf '%s\n' "$mains" | grep -qxF -- "$path" && record_append_ok "$path"; then continue; fi ;;
    esac
    echo "$line"
  done
}

# 이력의 수정 커밋을 「커밋 경로 더한줄 지운줄」로 낸다. 줄이 하나도 오가지 않은 변경은 뺀다(빈 파일 정리).
# $1=log 범위 인자(공백으로 나뉜 여러 낱말 가능) $2=추가 log 옵션
record_mod_commits() {
  local range="$1" opts="$2" d
  for d in $RECORD_DIRS; do
    # shellcheck disable=SC2086
    git -c core.quotepath=false log $opts --since="$(record_since "$d")" --diff-filter=M --numstat --format='C %h' $range -- "$d" 2>/dev/null |
      awk -F'\t' '/^C / { c=substr($0,3); next } NF==3 && !($1=="0" && $2=="0") { print c, $3, $1, $2 }'
  done
}

# 이력 규칙 1: main 첫 부모 이력(병합 커밋 제외)에서 기록을 고친 커밋은 main 위 직접 수정이다.
record_main_direct_edits() {
  record_mod_commits "$(record_main_ref)" "--first-parent --no-merges"
}

# 이력 규칙 2: HEAD 의 모든 이력에서 기록의 줄을 지운(바꾼) 수정 커밋. 덧붙임만 한 커밋은 지운 줄이 0 이다.
# 이진 변경(numstat 의 -)은 지운 줄을 알 수 없어 위반으로 본다.
record_line_removals() {
  record_mod_commits HEAD "" | awk '$4 != "0"'
}

# 이력 규칙 3: main 에 없는 작업 브랜치 커밋이 main 에 들어간 기록을 고쳤다(덧붙임 포함).
record_branch_main_edits() {
  local mains ref
  ref="$(record_main_ref)"
  [ "$ref" = HEAD ] && return 0
  mains="$(record_main_list)"
  record_mod_commits "main..HEAD" "" | while read -r c p a r; do
    if printf '%s\n' "$mains" | grep -qxF -- "$p"; then echo "$c $p $a $r"; fi
  done
}
