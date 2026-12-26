#!/usr/bin/env bash
# Idempotent. SessionStart마다 실행. 지식을 PC(~/.claude/disciplined-coder)에 두고
# ~/.claude/CLAUDE.md 관리블록이 @import. 프로젝트 폴더에 파일을 새로 만들지는 않는다 —
# 프로젝트 파일에 손대는 예외는 아래 [project-old-block] 하나이고, 그 조건은 그 주석이 정한다.
set -euo pipefail

# 이 스크립트의 폴더. dirname 프로세스를 띄우지 않고 확장으로 구한다. 슬래시 없이 불렸으면 현재 폴더다.
SDIR="${BASH_SOURCE[0]%/*}"; [ "$SDIR" != "${BASH_SOURCE[0]}" ] || SDIR=.
PLUGIN_ROOT="${CLAUDE_PLUGIN_ROOT:-$(cd "$SDIR/.." && pwd)}"

# Claude 설정 홈 해석 — 공유 헬퍼. 도메인 PC의 네트워크 홈 리다이렉트로 bash $HOME이
# os.homedir(USERPROFILE)과 어긋나면 @import 가 조용히 빠지므로 우선순위 해석을
# _resolve_home.sh 한 곳에 둔다.
. "$SDIR/_resolve_home.sh"
. "$SDIR/_scaffold_common.sh"
. "$SDIR/_ensure_autoupdate.sh"
. "$SDIR/_ensure_focus_view.sh"
# 금지어 상시 보기를 만드는 함수. PLUGIN_ROOT 가 빈 폴더여도 함수는 이 스크립트 옆에서 온다.
. "$SDIR/../hooks/_banned_words.sh"
CLAUDE_HOME="$(resolve_home claude)"
KDIR="$CLAUDE_HOME/disciplined-coder"
UC="$CLAUDE_HOME/CLAUDE.md"

# [newer-install] 세션이 열린 뒤 플러그인이 업데이트되면 이 스크립트는 이전 버전 폴더에서 실행된다(/clear, 또는 같은
#     세션 시작에서 컨트롤 타워의 업데이트와 함께 실행될 때). 그대로 복사하면 새 지침을 이전 지침으로 되돌리므로 설치된 버전의
#     스크립트에 넘긴다. 복사하는 동안 업데이트가 끝날 수도 있어 복사 뒤에 한 번 더 확인한다.
hand_over_to_installed() {
  local new; new="$(newer_installed_root "$CLAUDE_HOME" "$PLUGIN_ROOT")"
  [ -z "$new" ] || CLAUDE_PLUGIN_ROOT="$new" exec bash "$new/scripts/scaffold.sh"
}
hand_over_to_installed

mkdir -p "$KDIR"

# [principles-copy] 에이전트원칙(static) 복사·갱신: principles. src==dst면 생략.
#     SCAFFOLD_REFS 의 스킬 사본도 같은 방식으로 복사한다.
#     금지어 목록은 원본 표 전체가 아니라 그 표로 만든 상시 보기를 사본으로 둔다. 제외어와 분류 설명은
#     검사기와 사람이 쓰는 값이라 세션에 실으면 분량만 늘어난다. 보기를 못 만들면 옛 사본을 그대로 둔다 —
#     빈 보기를 깔면 세션에서 목록이 조용히 빠진다.
for f in $SCAFFOLD_FILES $SCAFFOLD_REFS; do
  case "$f" in *=*) src="$PLUGIN_ROOT/${f%%=*}"; dst="$KDIR/${f#*=}"; mkdir -p "${dst%/*}" ;;
               *)   src="$PLUGIN_ROOT/$f"; dst="$KDIR/$f" ;; esac
  view=""
  if [ "$f" = "korean-banned-words.md" ] && [ -f "$src" ]; then
    if view="$(mktemp 2>/dev/null)" && banned_view "$src" > "$view" 2>/dev/null; then
      src="$view"
    else
      if [ -n "$view" ]; then rm -f "$view"; fi
      view=""
      echo "[disciplined-coder] ERROR: 금지어 상시 보기를 만들지 못했다 — $src (이전 사본이 있으면 그것이 그대로 쓰인다). 나머지 셋업은 계속한다."
      continue
    fi
  fi
  if [ -f "$src" ]; then
    # 복사가 실패하면 조용히 넘어가지 않는다. 이미 옛 사본이 놓여 있는 PC에서는 파일도 있고
    # @import 배선도 남아 있어 README가 알려 준 확인 셋을 그대로 통과하므로, 에이전트원칙만 낡은 채
    # 아무도 모르게 된다.
    # 같으면 다시 쓰지 않는다. cp 는 대상을 비운 뒤 쓰므로 그 순간 다른 창이 @import 로 읽으면 반쪽 파일이
    # 실린다. 그래서 옆 이름에 복사한 뒤 mv 로 한 번에 바꾼다. 복사가 실패해도 뒤 단계(관리블록·자동 갱신·
    # 핸드오프 린트)는 이어서 실행한다.
    if [ "$src" = "$dst" ] || { [ -e "$dst" ] && [ "$src" -ef "$dst" ]; }; then :
    elif [ -f "$dst" ] && [ "$(<"$src")" = "$(<"$dst")" ]; then :
    else
      tmpc="$dst.dc-new.$$"
      if cp "$src" "$tmpc" 2>/dev/null && mv "$tmpc" "$dst" 2>/dev/null; then :; else
        rm -f "$tmpc" 2>/dev/null || true
        echo "[disciplined-coder] ERROR: 에이전트원칙 복사 실패 — $src → $dst (이전 사본이 있으면 그것이 그대로 쓰인다). 나머지 셋업은 계속한다."
      fi
    fi
  else
    echo "[disciplined-coder] WARNING: source not found at $src"
  fi
  if [ -n "$view" ]; then rm -f "$view"; fi
done
hand_over_to_installed

# [managed-dir-hygiene] 관리 디렉터리 위생(멱등): 정책 원본은 _scaffold_common.sh(SCAFFOLD_WHITELIST·STALE).
#     비화이트리스트는 사용자 데이터일 수 있어 — 비었으면 제거, 내용 있으면 surface.
scaffold_hygiene "$KDIR" 2>&1

# [global-managed-block] ~/.claude/CLAUDE.md 관리블록 재생성(멱등, CRLF 내성). 상대 @import(= ~/.claude 기준).
. "$SDIR/_managed_block.sh"

# 은퇴 조건(이 블록과 아래 [banlist-migrate]): 옛 블록이 남은 PC 가 없다는 것을 배포 현황으로 확인하면 지운다.
#     남은 블록은 낡은 지시를 세션에 실으므로 확인 전에는 지우지 않는다(2026-10-06 사용자 결정).
# [project-old-block] 없앤 기능(/add-pointer)이 프로젝트 CLAUDE.md에 심어 두던 옛 관리블록을 걷어낸다. 지금은
#     아무것도 그 블록을 다시 만들지 않으므로 남아 있으면 갱신되지 않는 고아다. 마커가 같으니
#     전역 CLAUDE.md와 같은 파일이면 건너뛴다 — 그건 이 훅이 내용이 다를 때만 다시 만드는 정상 블록이다.
#     같은 파일인지는 문자열이 아니라 -ef 로 본다. 작업 폴더가 ~/.claude 이면 Windows 형식 경로와
#     POSIX 형식 경로가 같은 파일을 가리키는데, 문자열로 견주면 다른 파일로 보아 매 세션 전역
#     블록을 걷어냈다가 다시 넣고 사본을 하나씩 쌓았다.
#     걷어내기 전에 사본을 뜬다 — 블록 안에 사람이 끼워 넣은 줄이 있으면 그것이 유일한 복구
#     수단이고, 이 파일은 git 밖일 수 있다. 사본은 프로젝트가 아니라 전역 백업에 쌓는다.
PROJ="${CLAUDE_PROJECT_DIR:-$PWD}"
pointer_note=""
PCLAUDE="$PROJ/CLAUDE.md"
if [ -f "$PCLAUDE" ] && ! { [ "$PCLAUDE" = "$UC" ] || [ "$PCLAUDE" -ef "$UC" ]; }; then
  pblabel="$(printf '%s' "$(basename "$PROJ")" | tr -c 'A-Za-z0-9._-' '_')"
  pbstamp="$(date +%Y%m%d-%H%M%S 2>/dev/null || echo unknown)"
  prc=0
  managed_block_remove "$PCLAUDE" "$MANAGED_BEGIN" "$MANAGED_END" \
    "$KDIR/backups/CLAUDE.md.$pblabel.$pbstamp.bak" || prc=$?
  if [ "$prc" -eq 0 ]; then
    pointer_note="🔵 disciplined-coder: $PCLAUDE 에 남아 있던 옛 관리블록을 걷어냈다(사용자가 쓴 줄은 그대로 두었다. 사본: $managed_block_backup)."
  elif [ "$prc" -eq 2 ]; then
    pointer_note="🔵 disciplined-coder: $PCLAUDE 에 옛 관리블록이 남아 있는데 사본을 뜨지 못해 그대로 두었다($KDIR/backups 에 쓸 수 있게 되면 다음 세션에 다시 시도한다)."
  elif [ "$prc" -eq 4 ]; then
    pointer_note="🔵 disciplined-coder: $PCLAUDE 에 옛 관리블록이 남아 있는데 변환이 실패해 원본을 그대로 두었다(사본: $managed_block_backup. 다음 세션에 다시 시도한다)."
  elif [ "$prc" -eq 3 ]; then
    pointer_note="🔵 disciplined-coder: $PCLAUDE 에 옛 관리블록이 남아 있는데 잠금을 잡지 못해 그대로 두었다(다른 창이 같은 파일을 붙들고 있거나 그 폴더에 쓸 수 없다. 다음 세션에 다시 시도한다)."
  fi
fi

# 마커는 _managed_block.sh의 MANAGED_BEGIN/END를 쓴다.
# 스킬과 에이전트 정의는 플러그인에서 온디맨드 — 복사/주입 안 함.
# 첫 설치 판정은 반드시 주입 '전에' 한다 — 주입 후엔 항상 존재해 판정이 무의미해진다.
# -x(줄 전체 일치)를 쓰지 않는 이유: CRLF 파일에서 줄 끝 CR 때문에 영원히 거짓이 되어
# 이중 주입이 조용히 되살아난다(이 레포는 CRLF를 실재 문제로 이미 다룬다).
had_import=0
if [ -f "$UC" ] && grep -qF '@disciplined-coder/agent-principles.md' "$UC"; then had_import=1; fi

# [banlist-migrate] 옛 공용 블록을 지운다. 예전에는 금지 표현 목록을 어느 플러그인도 소유하지 않는
#     공용 블록(`# BEGIN korean-banned-words`)이 실었다. 그 방식을 그만두고 목록은 아래 관리블록이
#     에이전트원칙과 함께 싣는다. 다른 플러그인이 있든 없든 같게 싣고, 남의 판단을 기다리지 않는다.
#     공용 블록은 어느 파일을 가리키든 통째로 지운다. 남의 마커 블록(예: `# BEGIN AX 설치`)은 목록 줄을
#     품고 있어도 손대지 않는다 — 그 PC 에서는 목록이 두 번 실리지만 받아들인 결과다.
#     마커는 옛 규약의 정규식과 같게 읽는다. 줄 처음에서 찾고 `#` 뒤 공백과 줄 끝 CR 을 견디며,
#     BEGIN 다음의 첫 END 까지를 한 블록으로 본다.
#     끝나는 짝이 없는 BEGIN 이 하나라도 있으면 어디까지 지울지 알 수 없어 파일을 고치지 않고 알린다.
#     _managed_block.sh 는 자기 마커의 고아 BEGIN 줄을 지우지만, 여기서는 그 뒤가 사용자 줄인지 남의
#     목록 줄인지 가릴 수 없어 아예 손대지 않는다.
SHARED_BEGIN_RE='^#[ \t]*BEGIN korean-banned-words([^A-Za-z0-9_]|$)'
SHARED_END_RE='^#[ \t]*END korean-banned-words'
# 리턴: 0=걷어냄, 1=블록이 없음, 2=사본을 못 떠서 그대로 둠, 3=락을 못 잡음, 4=변환이 실패해 원본을
#       그대로 둠, 5=끝나는 짝이 없는 BEGIN 이 있어 그대로 둠. 호출은 `|| rc=$?` 로 감싼다(set -e).
# 사본은 락 안에서 고치기 직전에 뜬다. 고아 BEGIN 이면 고치지 않으므로 사본도 뜨지 않는다.
shared_block_remove() {  # $1=대상 파일 $2=사본 경로
  local uc="$1" bk="$2" state tmp norm lock tok
  [ -f "$uc" ] || return 1
  grep -qE '^#[[:space:]]*BEGIN korean-banned-words' "$uc" 2>/dev/null || return 1
  lock="$uc.lock"
  tok="$(managed_block_lock "$lock")" || return 3
  tmp="$(mktemp "$uc.XXXXXX")"; norm="$(mktemp "$uc.XXXXXX")"
  # 이 트랩 뒤에는 셸 함수를 호출하지 않는다. 중첩 함수가 끝날 때 트랩이 먼저 터져 락이 풀린다.
  trap 'rm -f "$tmp" "$norm"; managed_block_unlock "$lock" "$tok"' RETURN
  state="$(awk -v b="$SHARED_BEGIN_RE" -v e="$SHARED_END_RE" '
    { l=$0; sub(/\r$/,"",l) }
    inb && l ~ e { inb=0; next }
    !inb && l ~ b { inb=1; seen=1 }
    END { if (inb) print "orphan"; else if (seen) print "block" }' "$uc")" || return 4
  [ "$state" = "orphan" ] && return 5
  [ "$state" = "block" ] || return 1
  if ! mkdir -p "$(dirname "$bk")" 2>/dev/null || ! cp "$uc" "$bk" 2>/dev/null; then return 2; fi
  # 블록을 지운 뒤 앞뒤 빈 줄이 겹치면 뒤쪽 빈 줄 하나를 함께 지운다. 안 지우면 빈 줄이 두 개 이어진다.
  awk -v b="$SHARED_BEGIN_RE" -v e="$SHARED_END_RE" '
    { l=$0; sub(/\r$/,"",l) }
    inb { if (l ~ e) { inb=0; after=1 } next }
    l ~ b { inb=1; next }
    after && l !~ /[^ \t]/ && (kept==0 || lastblank) { after=0; next }
    { after=0; print; kept++; lastblank=(l !~ /[^ \t]/) }' "$uc" > "$tmp" || return 4
  awk "$MANAGED_TRIM_AWK" "$tmp" > "$norm" || return 4
  mv "$norm" "$uc" || return 4
  return 0
}
shared_bk="$KDIR/backups/CLAUDE.md.global.$(date +%Y%m%d-%H%M%S 2>/dev/null || echo unknown).bak"
shared_rc=0
shared_block_remove "$UC" "$shared_bk" || shared_rc=$?
shared_note=""
case "$shared_rc" in
  0) shared_note="🔵 disciplined-coder: $UC 의 옛 공용 블록(# BEGIN korean-banned-words)을 지웠다. 금지 표현 목록은 이제 이 플러그인의 관리블록이 싣는다(사본: $shared_bk)." ;;
  2) shared_note="🔵 disciplined-coder: $UC 에 옛 공용 블록이 남아 있는데 사본을 뜨지 못해 그대로 두었다($KDIR/backups 에 쓸 수 있게 되면 다음 세션에 다시 시도한다)." ;;
  3) shared_note="🔵 disciplined-coder: $UC 에 옛 공용 블록이 남아 있는데 잠금을 잡지 못해 그대로 두었다(다음 세션에 다시 시도한다)." ;;
  4) shared_note="🔵 disciplined-coder: $UC 에 옛 공용 블록이 남아 있는데 변환이 실패해 원본을 그대로 두었다(다음 세션에 다시 시도한다)." ;;
  5) shared_note="🔵 disciplined-coder: $UC 에 옛 공용 블록의 시작 줄(# BEGIN korean-banned-words)은 있는데 끝 줄(END)이 없어 어디까지 지울지 알 수 없다. 파일을 고치지 않았다. 그 줄부터 블록을 손으로 지우면 된다." ;;
esac

# 잠금을 못 잡으면 배선을 안 쓰고 물러난다. 그 사실을 여기서 알린다 — 에이전트원칙 파일은 깔렸는데
# @import만 빠지면 세션은 원칙 없이 도는데 파일이 다 있어 아무도 눈치채지 못한다.
inject_rc=0
# 관리블록은 에이전트원칙과 금지 표현 목록을 함께 싣는다. 다른 플러그인이 목록을 싣고 있어도
# 이 두 줄은 그대로 쓴다. 블록 안에 이 두 줄과 다른 줄이 있으면 다시 쓰기 전에 사본을 뜬다(_managed_block.sh).
# 사본 경로를 돌려받아야 하므로 파이프로 부르지 않는다.
block_bk="$KDIR/backups/CLAUDE.md.block.$(date +%Y%m%d-%H%M%S 2>/dev/null || echo unknown).bak"
managed_block_inject "$UC" "$MANAGED_BEGIN" "$MANAGED_END" "$block_bk" 2>&1 <<'BODYEOF' || inject_rc=$?
@disciplined-coder/agent-principles.md
@disciplined-coder/korean-banned-words.md
BODYEOF
block_note=""
if [ "$inject_rc" -eq 3 ]; then
  block_note="🔵 disciplined-coder: $UC 의 관리블록 안에 기대 본문과 다른 줄이 있는데 사본을 뜨지 못해 그대로 두었다($KDIR/backups 에 쓸 수 있게 되면 다음 세션에 다시 시도한다)."
elif [ "$inject_rc" -ne 0 ]; then
  echo "[disciplined-coder] ERROR: $UC 의 @import 배선을 못 했다 — 이 세션에는 원칙이 실리지 않는다. 위 사유를 보고 고친 뒤 새 세션을 열어라."
elif [ -n "$managed_block_backup" ]; then
  block_note="🔵 disciplined-coder: $UC 의 관리블록 안에 기대 본문과 다른 줄이 있어 블록을 다시 썼다. 블록 밖 줄은 그대로 두었다(사본: $managed_block_backup)."
fi

# [first-session-dump] 첫 세션 도달 보강: CLAUDE.md는 이 훅보다 먼저 로드되므로, 블록을 방금 만든 세션은
#    @import만으로 에이전트원칙과 금지 표현 목록에 닿지 못한다. 그 세션에만 stdout(additionalContext)으로 보강한다.
#    이후 세션은 @import 한 경로로만 로드한다 — 같은 내용을 두 번 싣지 않는다.
if [ "$had_import" -eq 0 ]; then
  for f in $SCAFFOLD_FILES; do
    [ -f "$KDIR/$f" ] || continue
    # 읽기가 거부돼도 훅 전체를 죽이지 않는다. set -e 아래에서 cat 실패는 스캐폴드를 그 자리에서
    # 끝내 @import 배선까지 못 하게 만든다. 대신 못 읽었다는 사실을 stderr로 드러낸다.
    if ! cat "$KDIR/$f" 2>/dev/null; then
      echo "[disciplined-coder] WARNING: cannot read $KDIR/$f — 이 세션의 stdout 보강에서 빠진다"
    fi
  done
fi
# 무엇을 했는지 알린다. 파일을 고쳤으면 조용히 넘기지 않는다 — 사용자가 열어 둔 레포가 바뀌었을 수
# 있고, 그 사실은 사본 경로와 함께 눈에 보여야 한다.
for note in "$pointer_note" "$shared_note" "$block_note"; do
  if [ -n "$note" ]; then printf '%s\n' "$note"; fi
done

# [marketplace-autoupdate] 마켓플레이스 자동 갱신(멱등): 사용자가 손으로 켜지 않아도 깃허브의 갱신이 따라오게 한다.
#     규칙과 안전장치는 _ensure_autoupdate.sh가 소유한다 — 우리 항목만, 키가 없을 때만, 사본을 남기고.
#     그 함수는 실패마다 사유를 stderr 로 찍고 모든 갈래에서 0 으로 끝난다. 종료 코드는 통로가 못
#     되므로 stderr 를 받아 stdout 으로 옮긴다. 함수의 stdout 은 바뀐 파일 목록을 돌려주는 반환
#     통로라 거기 섞으면 "켰다" 머리말 아래 거짓 통지가 된다.
# 파이썬 인터프리터를 여기서 한 번 골라 둔다. 아래 두 확인은 명령 치환 안에서 돌아, 거기서 처음
# 고르면 고른 결과가 그 서브셸과 함께 사라지고 확인마다 다시 찾는다. 없으면 각 확인이 사유를 알린다.
_json_python || true
au_err="$(mktemp)"
autoupdated="$(ensure_marketplace_autoupdate "$CLAUDE_HOME" "$PLUGIN_ROOT" 2>"$au_err" || true)"
#     켰다는 사실은 stdout 으로 알린다 — SessionStart 의 stderr 는 사용자에게 닿지 않는다. 옛 관리블록을
#     걷어낸 알림과 같은 통로다. 사용자 설정 파일을 고쳐 놓고 아무도 모르게 두지 않는다.
if [ -n "$autoupdated" ]; then
  echo "🔵 disciplined-coder: 이 플러그인의 자동 갱신을 켰다(마켓플레이스 항목에 autoUpdate 만 넣었고 다른 설정은 그대로다). 고친 파일과 그 사본(.bak):"
  printf '%s\n' "$autoupdated" | while IFS= read -r changed; do
    [ -n "$changed" ] && echo "  ${changed%%|*} (사본: ${changed#*|})"
  done
fi
#     실패 사유는 켰다는 블록 뒤에 따로 찍는다. 켠 것이 없으면 머리말 자체가 안 나오고 사유만 나온다.
if [ -s "$au_err" ]; then
  while IFS= read -r au_line; do
    if [ -n "$au_line" ]; then printf '%s\n' "$au_line"; fi
  done < "$au_err"
fi
rm -f "$au_err"

# [focus-view] 포커스 보기: 코드와 명령을 한 줄 요약으로 줄여 최종 답 위주로 보이게 한다. 조건과 안전장치는
#     _ensure_focus_view.sh 가 소유한다. 실패 사유는 stderr 로 나오므로 stdout 으로 합쳐 알린다.
focus_out="$(ensure_focus_view "$CLAUDE_HOME" "$KDIR/focus-view.applied" 2>&1 || true)"
case "$focus_out" in
  '') ;;
  *WARNING*) printf '%s\n' "$focus_out" ;;
  *) echo "🔵 disciplined-coder: 다음 세션부터 코드와 명령을 한 줄로 줄이고 최종 답 위주로 보이는 포커스 보기를 설정했다. 전체 화면 모드에서만 적용된다. 첫 답에서 사용자에게 이 사실과, 다음 세션에도 화면이 그대로면 /tui fullscreen 을 입력하면 되고, Ctrl+O 로 전체를 펼칠 수 있고 「포커스 보기 꺼 줘」라고 하면 끌 수 있다는 점을 한 줄로 알려라. 끌 때는 아래 파일의 viewMode 를 default 로 바꾼다(/focus 만으로는 다음 세션에 다시 켜진다)."
     echo "  고친 파일: ${focus_out%%|*} (사본: ${focus_out#*|}). 서식은 바뀔 수 있으나 다른 설정 값은 그대로다." ;;
esac

# [deps-notice] 함께 쓰는 플러그인 확인(매 세션): 없을 때만 설치 명령을 알리고 대신 깔지는 않는다. 다른
#     플러그인을 사용자 대신 까는 것은 지나치다는 결정이 있었다. 깔려 있으면 아무것도 안 나오므로
#     매 세션 돌아도 조용하다. 안 깔기로 정했으면 plugin-notice.skip 에 이름을 한 줄 적어 끈다 —
#     건너뛸 목록을 이 스크립트에 안 적으므로 그 파일 하나로 정해지고 끈 근거도 거기 남는다.
#     설치 여부는 Claude Code 의 설치 기록 파일의 키로 본다. 마켓플레이스 이름은 설치 방법에 따라
#     갈리므로 '이름@' 앞부분만 맞대고, 마켓플레이스 인자가 '-' 면 추가 없이 바로 설치한다.
#     카파시 플러그인은 이 목록에서 뺐다. 에이전트원칙의 「행동」 절이 그 지침을 산출물 기준으로
#     일반화해 이미 포함하고 있어, 함께 깔면 비슷하지만 서로 다른 지침이 매 세션 두 벌 실린다.
DEP_SKIP="$KDIR/plugin-notice.skip"
DEP_LIST="superpowers|-|superpowers@claude-plugins-official"
dep_missing=0
while IFS='|' read -r dep_name dep_mkt dep_key; do
  [ -n "$dep_name" ] || continue
  if grep -qF "\"$dep_name@" "$CLAUDE_HOME/plugins/installed_plugins.json" 2>/dev/null; then continue; fi
  if [ -f "$DEP_SKIP" ] && grep -qxF "$dep_name" "$DEP_SKIP" 2>/dev/null; then continue; fi
  dep_missing=1
  echo "🔵 disciplined-coder: 함께 쓰는 플러그인 $dep_name 이 이 PC에 없다. 디시플린은 이것과 함께 쓰도록 맞춰져 있어 설치를 권한다(설치하지는 않았다):"
  [ "$dep_mkt" = "-" ] || echo "  claude plugin marketplace add $dep_mkt"
  echo "  claude plugin install $dep_key"
done <<DEPEOF
$DEP_LIST
DEPEOF
if [ "$dep_missing" -eq 1 ]; then
  echo "  안 깔기로 정했으면 그 이름을 $DEP_SKIP 에 한 줄씩 적으면 이 알림이 조용해진다."
fi


# [handoff-lint] 핸드오프 잔존 린트: 소비되면 곧바로 지우는 문서가 프로젝트에 남아 있으면 알린다.
#     이 저장소 CLAUDE.md 의 「문서 타입마다 무엇이 강제하나」 표가 핸드오프의 강제 장치로 이 린트를 적는다. 세는 규칙은 test_docs_drift.sh 의 살아 있는 문서
#     목록과 같은 HANDOFF- 접두사다. 유예는 건너뛸 목록을 여기 적지 않고 파일 머리의
#     `handoff-keep-until: YYYY-MM-DD` 를 읽어 정한다 — 목록을 손으로 안 적으므로 날짜가 지나면
#     저절로 다시 걸리고, 유예의 근거가 그 파일 안에 남는다. 값이 0 이면 아무것도 안 낸다.
if [ -n "${CLAUDE_PROJECT_DIR:-}" ] && [ -d "${CLAUDE_PROJECT_DIR:-}" ]; then
  ho_today="$(date +%Y-%m-%d)"
  ho_left=""
  for ho in "$CLAUDE_PROJECT_DIR"/HANDOFF-*.md; do
    [ -f "$ho" ] || continue
    ho_until="$(head -20 "$ho" | grep -oE 'handoff-keep-until:[[:space:]]*[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1 | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' || true)"
    # 문자열 비교로 날짜를 견준다 — YYYY-MM-DD 는 사전순이 곧 시간순이다.
    if [ -n "$ho_until" ] && [ "$ho_today" \< "$ho_until" ]; then continue; fi
    ho_left="$ho_left $(basename "$ho")"
  done
  if [ -n "$ho_left" ]; then
    echo "WARNING disciplined-coder: 핸드오프가 남아 있다 —$ho_left. 그 내용을 오래 남길 문서(spec·결정 기록·메모리)로 옮긴 뒤 지워라. 미루려면 그 파일 머리에 handoff-keep-until: YYYY-MM-DD 를 적어라."
  fi
fi

# [worktree-docs] 워크트리 미커밋 설계·기록 알림: 저장소의 워크트리마다 커밋하지 않은 spec·plan·리뷰·결정 기록이 있으면 알린다.
#     세션이 끝난 워크트리에 설계와 리뷰가 커밋되지 않은 채 남으면 아무도 다시 보지 않아, 작업의 결과와 근거가 조용히 사라진다.
#     읽기만 한다(git status). 다른 세션의 워크트리를 제어하지 않는다. 값이 0 이면 아무것도 안 낸다.
if [ -n "${CLAUDE_PROJECT_DIR:-}" ] && git -C "$CLAUDE_PROJECT_DIR" rev-parse --git-dir >/dev/null 2>&1; then
  wt_left=""
  while IFS= read -r wt_line; do
    case "$wt_line" in "worktree "*) wt_path="${wt_line#worktree }" ;; *) continue ;; esac
    [ -d "$wt_path" ] || continue
    wt_n="$(git -C "$wt_path" status --porcelain --untracked-files=normal -- docs/superpowers/specs docs/superpowers/plans docs/superpowers/reviews docs/superpowers/decisions 2>/dev/null | wc -l | tr -d ' ')"
    [ "${wt_n:-0}" -gt 0 ] || continue
    wt_br="$(git -C "$wt_path" rev-parse --abbrev-ref HEAD 2>/dev/null || echo '?')"
    wt_left="$wt_left $wt_br(${wt_n}개)"
  done < <(git -C "$CLAUDE_PROJECT_DIR" worktree list --porcelain 2>/dev/null)
  if [ -n "$wt_left" ]; then
    echo "WARNING disciplined-coder: 커밋하지 않은 spec·plan·리뷰·결정 기록이 워크트리에 남아 있다 —$wt_left. 그 작업을 맡은 세션에서 커밋하거나 버릴지 정하라."
  fi
fi

exit 0
