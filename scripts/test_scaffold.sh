#!/usr/bin/env bash
# scaffold.sh(PC-레벨) 검증. 계약: FAIL=0.
# `# 핵심 계약:` 표시가 달린 검사는 v2 정리에서 지우지 않는다.
set -euo pipefail
HERE="$(cd "$(dirname "$0")/.." && pwd)"
# 픽스처는 모두 이 뿌리 아래에 만들고 끝나면 통째로 지운다. mktemp 가 TMPDIR 을 따르므로 아래의
# mktemp 호출과 이 검사가 부르는 스크립트의 임시 파일이 모두 여기로 온다.
TEST_TMP="$(mktemp -d)"; trap 'rm -rf "$TEST_TMP"' EXIT; export TMPDIR="$TEST_TMP"
SCAFFOLD="$HERE/scripts/scaffold.sh"

. "$HERE/scripts/_test_check.sh"

# 이웃 관계 검사: 파일에서 pattern과 정확히 일치하는 첫 줄 '바로 다음 줄'이 빈 줄인지 확인한다.
# 전역 grep -c '^$' 카운트는 관리블록이 항상 넣는 구분 빈 줄과 뒤섞여 무조건 참이 되므로 쓰지 않는다.
blank_follows() {  # $1=file $2=exact-line-pattern
  awk -v pat="$2" 'matched && !verified { verified=1; if ($0=="") ok=1 } $0==pat { matched=1 } END { exit (ok==1 ? 0 : 1) }' "$1"
}

run() {  # $1=HOME dir, $2=project dir  → echoes scaffold stdout
  CLAUDE_HOME_DIR="$1/.claude" CLAUDE_PROJECT_DIR="$2" CLAUDE_PLUGIN_ROOT="$HERE" bash "$SCAFFOLD"
}

# --- fresh-pc: 신규 PC ---
H1="$(mktemp -d)"; P1="$(mktemp -d)"
OUT="$(run "$H1" "$P1")"
K="$H1/.claude/disciplined-coder"; UC="$H1/.claude/CLAUDE.md"
echo "[fresh-pc] fresh PC"
check "principles in PC dir"          "[ -f '$K/agent-principles.md' ]"
# 에이전트원칙의 포인터가 이 경로를 가리킨다. Skill 도구가 없는 에이전트는 이 사본을 Read 로 읽는다.
check "managing-docs 사본이 원본과 같다" "cmp -s '$HERE/skills/managing-docs/SKILL.md' '$K/managing-docs/SKILL.md' && cmp -s '$HERE/skills/managing-docs/references/reading-docs.md' '$K/managing-docs/reading-docs.md'"
check "에이전트원칙이 사본 경로를 가리킨다" "grep -qF '~/.claude/disciplined-coder/managing-docs/SKILL.md' '$K/agent-principles.md'"
# 다른 프로젝트의 lens-review 는 독자 렌즈에 이 사본 경로를 기준으로 넘긴다.
check "문체 공격 항목 사본이 원본과 같다" "cmp -s '$HERE/skills/lens-review/references/style-attacks.md' '$K/lens-review/style-attacks.md'"
# 금지 표현 목록은 에이전트원칙과 같은 관리블록이 싣는다. 다른 플러그인이 있든 없든 같다.
check "banlist: 관리블록은 두 줄뿐이다"   "[ \$(sed -n '/BEGIN disciplined-coder/,/END disciplined-coder/p' '$UC' | wc -l) -eq 4 ]"
check "banlist: 파일도 놓인다"          "[ -f '$K/korean-banned-words.md' ]"
# 첫 세션은 @import 가 아직 안 실렸으므로 목록도 에이전트원칙과 함께 stdout 으로 보강한다.
check "banlist: 첫 세션 stdout 에 목록도 실린다" "printf '%s' \"\$OUT\" | grep -qxF \"\$(head -1 '$HERE/korean-banned-words.md')\""
# 사본은 원본 표 전체가 아니라 상시 보기다. 표와 제외어는 검사기만 쓰므로 세션에 싣지 않는다.
VIEW_REF="$(mktemp)"; ( . "$HERE/hooks/_banned_words.sh"; banned_view "$HERE/korean-banned-words.md" ) > "$VIEW_REF"
check "금지어 사본이 원본 표로 만든 상시 보기와 같다" "cmp -s '$VIEW_REF' '$K/korean-banned-words.md'"
check "금지어 사본에 표가 없다"                     "! grep -qF '|---|' '$K/korean-banned-words.md'"
rm -f "$VIEW_REF"
touch -d '2000-01-01' "$K/korean-banned-words.md"; REF6="$(mktemp)"; touch -d '2001-01-01' "$REF6"
run "$H1" "$P1" > /dev/null
check "같은 상시 보기는 다시 쓰지 않는다"           "[ ! '$K/korean-banned-words.md' -nt '$REF6' ]"
rm -f "$REF6"
touch -d '2000-01-01' "$UC"; REF5="$(mktemp)"; touch -d '2001-01-01' "$REF5"
run "$H1" "$P1" > /dev/null
check "같은 블록이면 전역 CLAUDE.md 를 다시 쓰지 않는다" "[ ! '$UC' -nt '$REF5' ]"
touch -d '2000-01-01' "$K/agent-principles.md"
run "$H1" "$P1" > /dev/null
check "같은 원칙 사본은 다시 복사하지 않는다"            "[ ! '$K/agent-principles.md' -nt '$REF5' ]"
rm -f "$REF5"

# 마켓플레이스 항목의 autoUpdate 값을 읽어 출력한다($1=파일 $2=항목 이름). 없으면 none을 찍는다.
# grep으로 파일 전체를 훑으면 우리 항목에 붙었는지 남의 항목에 붙었는지 못 가리므로 항목을 지목해 읽는다.
json_autoupdate() {
  local prog='
import json,sys,io
d=json.load(io.open(sys.argv[1],encoding="utf-8"))
e=d.get("extraKnownMarketplaces")
t=(e or {}).get(sys.argv[2]) if isinstance(e,dict) else None
if t is None: t=d.get(sys.argv[2])
if not isinstance(t,dict) or "autoUpdate" not in t: print("none")
else: print("true" if t["autoUpdate"] is True else "false")
'
  json_run "$prog" "$1" "$2"
}
. "$HERE/scripts/_json_valid.sh"   # 인터프리터 고르기는 한 곳(json_run)이 한다

# --- marketplace-autoupdate: 우리 마켓플레이스만, 키가 없을 때만 켠다 ---
MKT="$(grep -o '"name"[[:space:]]*:[[:space:]]*"[^"]*"' "$HERE/.claude-plugin/marketplace.json" | head -1 | cut -d'"' -f4)"
HA="$(mktemp -d)"; PA="$(mktemp -d)"; mkdir -p "$HA/.claude/plugins"
cat > "$HA/.claude/settings.json" <<EOF
{
  "theme": "dark",
  "extraKnownMarketplaces": {
    "$MKT": { "source": { "source": "github", "repo": "chshin84/disciplined-coder" } },
    "somebody-else": { "source": { "source": "github", "repo": "other/repo" } }
  },
  "hooks": { "PreToolUse": [] }
}
EOF
cat > "$HA/.claude/plugins/known_marketplaces.json" <<EOF
{ "$MKT": { "source": { "source": "github", "repo": "chshin84/disciplined-coder" } } }
EOF
OUT_A="$(run "$HA" "$PA" 2>/dev/null)"
SET_A="$HA/.claude/settings.json"; KNOWN_A="$HA/.claude/plugins/known_marketplaces.json"
echo "[marketplace-autoupdate] 자동 갱신을 켠다"
# 켰다는 사실은 stderr 가 아니라 stdout 으로 알린다 — SessionStart 의 stderr 는 사용자에게 닿지 않고,
# 옛 관리블록을 걷어낸 알림(pointer_note)이 이미 쓰는 통로가 stdout 이다. 사용자 설정 파일을 고쳐
# 놓고 아무도 모르게 두면 안 된다.
# 핵심 계약: settings 백업 — 결함 주입: 사본 만들기 줄을 지운다
check "알림에 고친 파일 경로가 있다"       "printf '%s' \"\$OUT_A\" | grep -qF 'settings.json'"
check "우리 항목에 autoUpdate가 켜졌다"   "[ \"\$(json_autoupdate '$SET_A' \"\$MKT\")\" = 'true' ]"
check "알려진 마켓플레이스에도 켜졌다"     "[ \"\$(json_autoupdate '$KNOWN_A' \"\$MKT\")\" = 'true' ]"
check "남의 마켓플레이스는 그대로다"       "[ \"\$(json_autoupdate '$SET_A' 'somebody-else')\" = 'none' ]"
check "다른 설정이 보존된다"              "grep -qF '\"theme\"' '$SET_A' && grep -qF 'PreToolUse' '$SET_A'"
check "사본을 남긴다"                     "ls '$(dirname "$SET_A")'/settings.json.*.bak >/dev/null 2>&1"
BAK_SHOWN_A="$(printf '%s' "$OUT_A" | grep -F 'settings.json' | sed -n 's/.*(사본: \(.*\))$/\1/p' | head -n 1)"
check "알림이 보여 준 사본 경로가 실제 파일이다"  "[ -n \"\$BAK_SHOWN_A\" ] && [ -f \"\$BAK_SHOWN_A\" ]"
BEFORE_A="$(cat "$SET_A")"
run "$HA" "$PA" >/dev/null 2>&1
check "두 번째 실행에서 안 바뀐다"         "[ \"\$BEFORE_A\" = \"\$(cat '$SET_A')\" ]"

# 사용자가 일부러 끈 것은 사용자의 결정이라 되돌리지 않는다
HB="$(mktemp -d)"; PB="$(mktemp -d)"; mkdir -p "$HB/.claude"
cat > "$HB/.claude/settings.json" <<EOF
{ "extraKnownMarketplaces": { "$MKT": { "autoUpdate": false, "source": { "source": "github", "repo": "chshin84/disciplined-coder" } } } }
EOF
run "$HB" "$PB" >/dev/null 2>&1
check "꺼 둔 값을 되돌리지 않는다"         "[ \"\$(json_autoupdate '$HB/.claude/settings.json' \"\$MKT\")\" = 'false' ]"
check "꺼 둔 파일은 다시 쓰이지도 않는다"  "! ls '$HB/.claude'/settings.json.*.bak >/dev/null 2>&1"

# 우리 항목이 없으면 아무것도 만지지 않는다
HC="$(mktemp -d)"; PC2="$(mktemp -d)"; mkdir -p "$HC/.claude"
printf '{ "extraKnownMarketplaces": { "somebody-else": { "source": { "source": "github", "repo": "other/repo" } } } }
' > "$HC/.claude/settings.json"
BEFORE_C="$(cat "$HC/.claude/settings.json")"
run "$HC" "$PC2" >/dev/null 2>&1
check "우리 항목이 없으면 안 만진다"       "[ \"\$BEFORE_C\" = \"\$(cat '$HC/.claude/settings.json')\" ]"
check "사본도 안 만든다"                  "! ls '$HC/.claude'/settings.json.*.bak >/dev/null 2>&1"

# 깨진 JSON은 손대지 않고 스캐폴드도 죽지 않는다
HD="$(mktemp -d)"; PD="$(mktemp -d)"; mkdir -p "$HD/.claude"
printf '{ this is not json
' > "$HD/.claude/settings.json"
set +e; ERR_D="$(run "$HD" "$PD" 2>/dev/null)"; rc_d=$?; set -e
check "깨진 설정에도 스캐폴드가 산다"      "[ $rc_d -eq 0 ]"
check "깨진 설정을 고치지 않는다"          "grep -qF 'this is not json' '$HD/.claude/settings.json'"
check "깨진 설정에도 에이전트원칙은 깔린다"        "[ -f '$HD/.claude/disciplined-coder/agent-principles.md' ]"
check "깨진 설정을 조용히 넘기지 않는다"    "printf '%s' \"\$ERR_D\" | grep -qF 'autoUpdate 설정을 건너뛴다'"
check "읽기 실패는 읽기 실패라고 말한다"    "printf '%s' \"\$ERR_D\" | grep -qF '읽지 못했거나 내용이 JSON이 아니다'"

# 읽기는 되는데 쓰기가 안 되는 회차. 임시 자리에 폴더를 두어 새 내용을 쓰지 못하게 만든다.
# 전에는 이 갈래가 읽기 실패와 같은 문구로 나와, 사람이 멀쩡한 설정 파일을 뜯어보게 만들었다.
HE="$(mktemp -d)"; PE="$(mktemp -d)"; mkdir -p "$HE/.claude"
MKTE="$(json_run 'import json,io,sys; print(json.load(io.open(sys.argv[1],encoding="utf-8"))["name"])' "$HERE/.claude-plugin/marketplace.json")"
printf '{ "extraKnownMarketplaces": { "%s": { "source": { "source": "github", "repo": "chshin84/disciplined-coder" } } } }\n' "$MKTE" > "$HE/.claude/settings.json"
mkdir -p "$HE/.claude/settings.json.dc-tmp/막는다"
set +e; ERR_E="$(run "$HE" "$PE" 2>/dev/null)"; set -e
echo "[marketplace-autoupdate] a write failure is reported as a write failure"
# 핵심 계약: settings 백업 — 결함 주입: 사본 만들기 줄을 지운다
check "쓰기 실패에 자리가 따로 있다"        "printf '%s' \"\$ERR_E\" | grep -qF '고쳐 쓰지 못했다'"
check "쓰기 실패를 읽기 실패로 안 부른다"   "! printf '%s' \"\$ERR_E\" | grep -qF '읽지 못했거나 내용이 JSON이 아니다'"
# 사유는 stdout 으로 나오되 "켰다" 머리말 아래 섞이지 않는다. 이 픽스처는 켠 것이 없는 갈래라
# 머리말이 아예 없어야 한다. 같은 블록에 섞어 찍으면 고친 파일 목록으로 읽힌다.
check "실패 사유가 켰다는 머리말 아래 안 섞인다" "printf '%s' \"\$ERR_E\" | grep -qF '고쳐 쓰지 못했다' && ! printf '%s' \"\$ERR_E\" | grep -qF '자동 갱신을 켰다'"
check "쓰기 실패에도 설정은 그대로다"       "grep -qF '\"source\": \"github\"' '$HE/.claude/settings.json'"
check "쓰기 실패에도 임시 파일이 안 남는다" "[ ! -e '$HE/.claude/settings.json.dc-tmp' ]"

# --- project-untouched: 프로젝트 폴더 무오염 ---
echo "[project-untouched] project untouched"
# 핵심 계약: 설치 안전 — 결함 주입: 관리블록 쓰기에서 블록 밖 내용 보존 줄을 지운다
check "no principles in project"      "[ ! -f '$P1/agent-principles.md' ]"
check "no CLAUDE.md in project"       "[ ! -f '$P1/CLAUDE.md' ]"

# --- user-content-preserved: 기존 user CLAUDE.md 내용 보존 + 블랭크 비누적 + 멱등성(3회) ---
H5="$(mktemp -d)"; P5="$(mktemp -d)"
mkdir -p "$H5/.claude"; printf 'my personal global note
' > "$H5/.claude/CLAUDE.md"
for _ in 1 2 3; do run "$H5" "$P5" >/dev/null; done
UC5="$H5/.claude/CLAUDE.md"
echo "[user-content-preserved] preserve user content + no blank accumulation"
# 핵심 계약: 설치 안전 — 결함 주입: 관리블록 쓰기에서 블록 밖 내용 보존 줄을 지운다
check "personal note preserved"      "grep -qxF 'my personal global note' '$UC5'"
check "one region after 3 runs"      "[ \$(grep -cF '# BEGIN disciplined-coder' '$UC5') -eq 1 ]"
check "principles import not dup"     "[ \$(grep -cxF '@disciplined-coder/agent-principles.md' '$UC5') -eq 1 ]"
# 블록 앞의 구분 빈 줄 하나만 허용한다. 실행을 거듭할 때 빈 줄이 쌓이면 실패한다.
check "blank lines bounded (<=1)"    "[ \$(grep -c '^\$' '$UC5') -le 1 ]"

# --- banlist-migrate: 옛 공용 블록을 지우고 목록은 관리블록이 싣는다 ---
# 예전에는 금지 표현 목록을 어느 플러그인도 소유하지 않는 공용 블록이 실었다. 그 방식을 그만두었고,
# 이 플러그인은 다른 플러그인이 있든 없든 자기 관리블록에서 목록을 싣는다. 남아 있는 공용 블록은
# 어느 파일을 가리키든 통째로 지운다. 남의 마커 블록은 목록 줄을 품고 있어도 손대지 않는다.
MB_SEC() { sed -n '/^# BEGIN disciplined-coder/,/^# END disciplined-coder/p' "$1"; }
SHARED_B='# BEGIN korean-banned-words (shared — do not edit)'
SHARED_E='# END korean-banned-words (shared — do not edit)'
bak_count() { ls "$1/.claude/disciplined-coder/backups/" 2>/dev/null | grep -c '^CLAUDE\.md\.global\.' || true; }

H22="$(mktemp -d)"; P22="$(mktemp -d)"; mkdir -p "$H22/.claude"
printf 'my note above\n\n%s\n@disciplined-coder/korean-banned-words.md\n%s\n\nmy note below\n' "$SHARED_B" "$SHARED_E" > "$H22/.claude/CLAUDE.md"
OUT22="$(run "$H22" "$P22")"
UC22="$H22/.claude/CLAUDE.md"
echo "[banlist-migrate] 우리 목록을 가리키던 공용 블록을 지운다"
check "공용 블록이 사라진다"           "! grep -q 'korean-banned-words (shared' '$UC22'"
check "목록이 한 벌만 실린다"          "[ \$(grep -c '^@.*korean-banned-words' '$UC22') -eq 1 ]"
check "위아래 사용자 줄이 남는다"      "grep -qxF 'my note above' '$UC22' && grep -qxF 'my note below' '$UC22'"
check "지웠다고 알린다"              "printf '%s' \"\$OUT22\" | grep -qF '공용 블록'"
check "고치기 전 사본을 남긴다"        "[ \"\$(bak_count '$H22')\" -eq 1 ]"
check "사본에 옛 블록이 남아 있다"     "grep -qF 'korean-banned-words (shared' \"\$(ls '$H22'/.claude/disciplined-coder/backups/CLAUDE.md.global.* | head -1)\""

# 두 번째 실행은 아무것도 바꾸지 않는다. 사본도 더 뜨지 않고 알림도 없다.
BEFORE22="$(cat "$UC22")"
OUT22b="$(run "$H22" "$P22")"
echo "[banlist-migrate] 두 번째 실행은 바꾸지 않는다"
check "파일이 그대로다"                "[ \"\$BEFORE22\" = \"\$(cat '$UC22')\" ]"
check "사본을 더 뜨지 않는다"          "[ \"\$(bak_count '$H22')\" -eq 1 ]"
check "다시 알리지 않는다"             "! printf '%s' \"\$OUT22b\" | grep -qF '공용 블록'"

# 남의 목록을 가리키는 공용 블록도 지운다. 남의 마커 블록(AX)은 목록 줄이 들어 있어도 그대로 둔다
# — 그 PC 에서는 목록이 두 번 실리지만 이 정책이 받아들인 결과다.
H23="$(mktemp -d)"; P23="$(mktemp -d)"; mkdir -p "$H23/.claude"
{ printf '# BEGIN AX 설치 (자동 생성 블록 — 직접 고치지 마십시오)\n규칙 한 줄\n@kw-ax/korean-banned-words.md\n# END AX 설치\n\n'
  printf '%s\n@kw-ax/korean-banned-words.md\n%s\n' "$SHARED_B" "$SHARED_E"; } > "$H23/.claude/CLAUDE.md"
AX_BEFORE="$(sed -n '/^# BEGIN AX 설치/,/^# END AX 설치/p' "$H23/.claude/CLAUDE.md")"
OUT23="$(run "$H23" "$P23")"
UC23="$H23/.claude/CLAUDE.md"
echo "[banlist-migrate] 남의 목록을 가리키던 공용 블록도 지우고 남의 블록은 그대로 둔다"
check "공용 블록이 사라진다"           "! grep -q 'korean-banned-words (shared' '$UC23'"
check "관리블록에 두 줄이 다 있다"     "MB_SEC '$UC23' | grep -qxF '@disciplined-coder/agent-principles.md' && MB_SEC '$UC23' | grep -qxF '@disciplined-coder/korean-banned-words.md'"
check "AX 블록이 글자 하나 안 바뀐다"  "[ \"\$AX_BEFORE\" = \"\$(sed -n '/^# BEGIN AX 설치/,/^# END AX 설치/p' '$UC23')\" ]"
check "목록 줄이 AX 블록과 관리블록에 하나씩이다" "[ \$(grep -c '^@.*korean-banned-words' '$UC23') -eq 2 ]"
check "지웠다고 알린다"              "printf '%s' \"\$OUT23\" | grep -qF '공용 블록'"

# 마커는 줄 처음에서 찾고 공백과 CRLF 를 견딘다. 옛 규약의 정규식과 같은 읽기다.
H24="$(mktemp -d)"; P24="$(mktemp -d)"; mkdir -p "$H24/.claude"
printf 'keep me\r\n#   BEGIN korean-banned-words (shared)   \r\n@other/korean-banned-words.md\r\n#END korean-banned-words\r\nkeep me too\r\n' > "$H24/.claude/CLAUDE.md"
run "$H24" "$P24" >/dev/null
UC24="$H24/.claude/CLAUDE.md"
echo "[banlist-migrate] 공백과 CRLF 가 섞인 마커도 알아본다"
check "공용 블록이 사라진다"           "! grep -qE '^#[[:space:]]*(BEGIN|END) korean-banned-words' '$UC24'"
check "남의 목록 줄도 함께 사라진다"   "! grep -qF '@other/korean-banned-words.md' '$UC24'"
check "앞뒤 사용자 줄이 남는다"        "grep -qF 'keep me' '$UC24' && grep -qF 'keep me too' '$UC24'"

# 끝나는 짝이 없는 BEGIN 은 어디까지가 블록인지 알 수 없어 고치지 않고 알린다. 관리블록은 그대로 쓴다.
H25="$(mktemp -d)"; P25="$(mktemp -d)"; mkdir -p "$H25/.claude"
printf '%s\n@disciplined-coder/korean-banned-words.md\nuser line after orphan\n' "$SHARED_B" > "$H25/.claude/CLAUDE.md"
ORIG25="$(cat "$H25/.claude/CLAUDE.md")"
OUT25="$(run "$H25" "$P25")"
UC25="$H25/.claude/CLAUDE.md"
echo "[banlist-orphan] 끝나는 짝이 없는 공용 BEGIN 은 고치지 않고 알린다"
check "원래 세 줄이 그대로 앞에 있다"  "[ \"\$(head -3 '$UC25')\" = \"\$ORIG25\" ]"
check "짝이 없다고 알린다"             "printf '%s' \"\$OUT25\" | grep -F '공용 블록' | grep -qF 'END'"
check "사본을 뜨지 않는다"             "[ \"\$(bak_count '$H25')\" -eq 0 ]"
check "에이전트원칙 줄은 그대로 쓴다"  "MB_SEC '$UC25' | grep -qxF '@disciplined-coder/agent-principles.md'"

# --- install-current: 설치본이 릴리즈된 버전보다 뒤처지면 옮기고 /reload-plugins 를 안내한다 ---
# 갱신 확인은 scaffold 가 아니라 hooks/update_check_sessionstart.sh 가 실행한다. 스텁 픽스처는 공유 파일에 있다.
. "$HERE/scripts/_test_uc_fixture.sh"
last_line() { json_run 'import json,sys; print(json.load(sys.stdin)["systemMessage"].splitlines()[-1])'; }
first_line() { json_run 'import json,sys; print(json.load(sys.stdin)["systemMessage"].splitlines()[0])'; }

# 마켓플레이스 새로고침은 세션 시작 훅보다 늦게 도착해, 훅이 실행되는 시점에는 로컬 사본도 옛 커밋이다.
# 원격 release_AX 가 앞서 있으면 사본을 먼저 맞추고 설치본을 옮겨야 한다.
uc_head() { git -C "$1/$UC_M" rev-parse HEAD; }
uc_release() { git -C "$1/origin" rev-parse release_AX; }
uc_stuck() { cat "$1/.claude/disciplined-coder/update.stuck" 2>/dev/null; }
uc_seen() { mkdir -p "$1/.claude/disciplined-coder"; printf '%s\n' "$2" > "$1/.claude/disciplined-coder/update.seen"; }
UCR="/x/cache/chshin-tools/disciplined-coder"
H30="$(mktemp -d)"; uc_fixture "$H30" 0.1.0 0 0.2.0 release_AX
OUT30="$(run_uc "$H30")"; OUT30b="$(run_uc "$H30")"
echo "[install-current] release_AX 가 앞서면 사본과 설치본을 차례로 옮기고 /reload-plugins 를 안내한다"
check "사본을 먼저 원격에 맞춘다"    "[ \"\$(head -1 '$H30/args.txt')\" = 'plugin marketplace update chshin-tools' ]"
check "그다음 설치본을 옮긴다"       "[ \"\$(sed -n 2p '$H30/args.txt')\" = 'plugin update disciplined-coder@chshin-tools' ]"
check "첫 줄에 바뀐 버전을 적는다" "[ \"\$(printf '%s' \"\$OUT30\" | first_line)\" = 'disciplined-coder: 버전이 바뀌었습니다. 0.1.0 → 0.2.0' ]"
check "응답이 JSON 이다"             "printf '%s' \"\$OUT30\" | json_valid_stdin"
check "마지막 줄에서 /reload-plugins 를 안내한다" "[ \"\$(printf '%s' \"\$OUT30\" | last_line)\" = '/reload-plugins 를 입력해 주십시오.' ]"
check "Claude 에게 안내하게 한다" "printf '%s' \"\$OUT30\" | grep -qF '/reload-plugins 를 입력해 달라고 안내하라'"
check "옮긴 버전을 본 것으로 적는다" "[ \"\$(cat '$H30/.claude/disciplined-coder/update.seen')\" = '0.2.0' ]"
check "main 에만 있는 커밋은 받지 않고 다음 세션은 조용하다" "[ \"\$(uc_head '$H30')\" = \"\$(uc_release '$H30')\" ] && [ -z \"\$OUT30b\" ]"

# 업데이트를 실행한 세션의 scaffold.sh 는 이전 버전 폴더에서 실행된다. 새 버전 폴더에서 지침을 복사해야 하고,
# 이전 버전의 scaffold.sh 가 나중에 실행되어도 새 지침을 되돌리면 안 된다.
uc_cache() {  # $1=HOME. 이전 버전 0.1.0 과 새 버전 0.2.0 의 플러그인 폴더를 캐시에 만든다.
  local c="$1/.claude/plugins/cache/chshin-tools/disciplined-coder" v
  for v in 0.1.0 0.2.0; do
    mkdir -p "$c/$v"; cp -r "$HERE/scripts" "$HERE/hooks" "$HERE/skills" "$HERE/korean-banned-words.md" "$c/$v/"
    printf '원칙 %s\n' "$v" > "$c/$v/agent-principles.md"
  done
  # 실제 기록처럼 installPath 를 적고, 스텁이 버전을 바꿀 때 경로도 함께 바꾼다.
  UC_CACHE="$c"
  json_run 'import json,sys,io
f,p=sys.argv[1:]; d=json.load(io.open(f,encoding="utf-8")); d["plugins"]["disciplined-coder@chshin-tools"][0]["installPath"]=p
io.open(f,"w",encoding="utf-8").write(json.dumps(d))' "$1/.claude/plugins/installed_plugins.json" "$c/0.1.0"
  printf 'case "$1 $2" in "plugin update") sed -i "s#disciplined-coder/0.1.0#disciplined-coder/0.2.0#" "%s" ;; esac\n' "$1/.claude/plugins/installed_plugins.json" > "$1/move.sh"
}
uc_old_scaffold() { CLAUDE_HOME_DIR="$1/.claude" CLAUDE_PROJECT_DIR="$1" CLAUDE_PLUGIN_ROOT="$UC_CACHE/0.1.0" bash "$UC_CACHE/0.1.0/scripts/scaffold.sh"; }
uc_rules() { cat "$1/.claude/disciplined-coder/agent-principles.md" 2>/dev/null; }
H48="$(mktemp -d)"; uc_fixture "$H48" 0.1.0 0 0.2.0 release_AX; uc_cache "$H48"; uc_stub "$H48" 0 ". '$H48/move.sh'"
uc_old_scaffold "$H48" > /dev/null; R48a="$(uc_rules "$H48")"
OUT48="$(run_uc "$H48" "$UC_CACHE/0.1.0")"; R48b="$(uc_rules "$H48")"
mkdir "$H48/bin"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s"\nexec "%s" "$@"\n' "$H48/cp-args.txt" "$(command -v cp)" > "$H48/bin/cp"; chmod +x "$H48/bin/cp"
PATH="$H48/bin:$PATH" uc_old_scaffold "$H48" > /dev/null; R48c="$(uc_rules "$H48")"
echo "[install-current] 업데이트한 실행에서 새 버전 폴더의 지침을 복사한다"
check "업데이트 전에는 이전 지침이다"         "[ \"\$R48a\" = '원칙 0.1.0' ]"
check "업데이트한 실행이 새 지침을 복사한다"   "[ \"\$R48b\" = '원칙 0.2.0' ]"
check "복사에 성공하면 따로 알리지 않는다"     "! printf '%s' \"\$OUT48\" | grep -qF '복사하지 못했다'"
check "이전 버전의 scaffold 가 되돌리지 않는다" "[ \"\$R48c\" = '원칙 0.2.0' ]"
# 잠깐이라도 이전 지침을 쓰면 /clear 로 다시 읽는 세션이 그 파일을 읽을 수 있다.
check "이전 지침을 잠깐도 쓰지 않는다"         "! grep -qF '/0.1.0/agent-principles.md' '$H48/cp-args.txt' 2>/dev/null"
# 이전 버전의 scaffold.sh 가 복사하는 동안 업데이트가 끝난 상황. 이전 버전의 복사 명령이 기록을 바꾸게 한다.
H49="$(mktemp -d)"; uc_fixture "$H49" 0.1.0 0 0.2.0 release_AX; uc_cache "$H49"
mkdir "$H49/bin"
printf '#!/usr/bin/env bash\nsed -i "s#disciplined-coder/0.1.0#disciplined-coder/0.2.0#" "%s"\nexec "%s" "$@"\n' "$H49/.claude/plugins/installed_plugins.json" "$(command -v cp)" > "$H49/bin/cp"; chmod +x "$H49/bin/cp"
PATH="$H49/bin:$PATH" uc_old_scaffold "$H49" > /dev/null
check "복사하는 동안 업데이트가 끝나도 새 지침이 남는다" "[ \"\$(uc_rules '$H49')\" = '원칙 0.2.0' ]"
H50="$(mktemp -d)"; uc_fixture "$H50" 0.1.0 0 0.2.0 release_AX; uc_cache "$H50"; uc_stub "$H50" 0 ". '$H50/move.sh'"; rm "$UC_CACHE/0.2.0/agent-principles.md"
OUT50="$(run_uc "$H50" "$UC_CACHE/0.1.0")"
check "복사에 실패해도 갱신 실패로 적지 않고 사유를 알린다" "printf '%s' \"\$OUT50\" | grep -qF '복사하지 못했다' && [ -z \"\$(uc_stuck '$H50')\" ]"
H51="$(mktemp -d)"; uc_fixture "$H51" 0.1.0 0 0.2.0 release_AX; uc_cache "$H51"; : > "$H51/nomove"
run_uc "$H51" "$UC_CACHE/0.1.0" > /dev/null
check "설치 기록이 그대로면 복사하지 않는다" "[ -z \"\$(uc_rules '$H51')\" ]"
sed -i 's#disciplined-coder/0.1.0#disciplined-coder/0.2.0#' "$H51/.claude/plugins/installed_plugins.json"; run "$H51" "$H51" > /dev/null
check "--plugin-dir 로 실행한 저장소는 자기 지침을 복사한다" "cmp -s '$HERE/agent-principles.md' '$H51/.claude/disciplined-coder/agent-principles.md'"

# 컨트롤 타워가 업데이트를 맡는 PC. 약속한 파일이 있고 전역 설정에서 활성화되어 있을 때만 물러난다.
uc_tower() {  # $1=HOME $2=활성화 여부(true/false) $3=약속한 파일을 둘지(비면 두지 않는다)
  mkdir -p "$1/tower/scripts"; [ -z "${3:-}" ] || : > "$1/tower/scripts/plugin-updates.ps1"
  json_run 'import json,sys,io
f,p=sys.argv[1:]; d=json.load(io.open(f,encoding="utf-8")); d["plugins"]["kw-control-tower@kiwoom-ax"]=[{"scope":"user","installPath":p}]
io.open(f,"w",encoding="utf-8").write(json.dumps(d))' "$1/.claude/plugins/installed_plugins.json" "$1/tower"
  printf '{ "enabledPlugins": { "kw-control-tower@kiwoom-ax": %s } }\n' "$2" > "$1/.claude/settings.json"
}
run_copy() { CLAUDE_HOME_DIR="$1/.claude" CLAUDE_PROJECT_DIR="$1" CLAUDE_PLUGIN_ROOT="$2" DISCIPLINED_CODER_WAIT_SECONDS="${3:-0}" bash "$HERE/hooks/copy_rules_sessionstart.sh" < /dev/null; }
echo "[install-current] 컨트롤 타워가 업데이트를 맡으면 직접 확인하지 않는다"
H52="$(mktemp -d)"; uc_fixture "$H52" 0.1.0 0 0.2.0 release_AX; uc_tower "$H52" true 1; uc_seen "$H52" 0.0.9
OUT52="$(run_uc "$H52")"
check "원격도 읽지 않고 조용하다"         "[ ! -f '$H52/args.txt' ] && [ ! -f '$H52/curl-args.txt' ] && [ -z \"\$OUT52\" ]"
check "본 버전은 적어 둔다"               "[ \"\$(cat '$H52/.claude/disciplined-coder/update.seen')\" = '0.1.0' ]"
uc_tower "$H52" false 1; run_uc "$H52" > /dev/null
check "컨트롤 타워가 꺼져 있으면 직접 확인한다" "[ -f '$H52/args.txt' ]"
H53="$(mktemp -d)"; uc_fixture "$H53" 0.1.0 0 0.2.0 release_AX; uc_tower "$H53" true; run_uc "$H53" > /dev/null
check "약속한 파일이 없으면 직접 확인한다" "[ -f '$H53/args.txt' ]"
H54="$(mktemp -d)"; uc_fixture "$H54" 0.1.0 0 0.2.0 release_AX; uc_cache "$H54"; uc_tower "$H54" true 1
run_copy "$H54" "$UC_CACHE/0.1.0"
check "업데이트되지 않았으면 지침을 복사하지 않는다" "[ -z \"\$(uc_rules '$H54')\" ]"
( sleep 2; sed -i 's#disciplined-coder/0.1.0#disciplined-coder/0.2.0#' "$H54/.claude/plugins/installed_plugins.json" ) &
run_copy "$H54" "$UC_CACHE/0.1.0" 20; wait
check "기다리는 동안 업데이트되면 새 지침을 복사한다" "[ \"\$(uc_rules '$H54')\" = '원칙 0.2.0' ]"

# 버전을 적기 전에 설치한 PC: 설치된 버전은 커밋 번호이고 등록에 ref 가 없다.
H42="$(mktemp -d)"; uc_fixture "$H42" 0.1.0 0 0.1.0
sed -i 's/"version": "0.1.0"/"version": "12d50c01f9a7"/' "$H42/.claude/plugins/installed_plugins.json"
printf '{ "model": "keep", "extraKnownMarketplaces": { "chshin-tools": { "source": { "source": "github", "repo": "chshin84/disciplined-coder" } }, "other": { "source": { "source": "github", "repo": "a/b" } } } }\n' > "$H42/.claude/settings.json"
OUT42="$(run_uc "$H42")"; OUT42b="$(run_uc "$H42")"
echo "[install-current] ref 없는 등록은 두 파일 모두 release_AX 로 바꾸고, 다른 설정은 그대로 둔다"
check "known_marketplaces.json 을 바꾼다" "grep -qF '\"ref\": \"release_AX\"' '$H42/.claude/plugins/known_marketplaces.json'"
check "settings.json 의 우리 항목만 바꾼다" "[ \"\$(grep -cF '\"ref\": \"release_AX\"' '$H42/.claude/settings.json')\" -eq 1 ] && grep -qF '\"model\": \"keep\"' '$H42/.claude/settings.json'"
check "사본(.bak)을 남긴다"              "ls '$H42'/.claude/settings.json.*.bak '$H42'/.claude/plugins/known_marketplaces.json.*.bak >/dev/null 2>&1"
check "커밋 번호로 설치된 PC 를 버전으로 옮긴다" "printf '%s' \"\$OUT42\" | grep -qF 'disciplined-coder: 새 버전으로 업데이트했습니다.'"
check "다음 세션은 조용하다"             "[ -z \"\$OUT42b\" ]"

H43="$(mktemp -d)"; uc_fixture "$H43" 0.1.0 0 ""
run_uc "$H43" > /dev/null
H44="$(mktemp -d)"; uc_fixture "$H44" 0.1.0 0 0.1.0; sed -i 's#chshin84/#someone/#' "$H44/.claude/plugins/known_marketplaces.json"
run_uc "$H44" > /dev/null
H35="$(mktemp -d)"; uc_fixture "$H35" 0.1.0 0 0.2.0 v1
OUT35="$(run_uc "$H35")"
echo "[install-current] 원격에 release_AX 가 없거나 포크거나 사용자가 ref 를 적었으면 등록을 고치지 않는다"
check "release_AX 가 없으면 그대로다" "! grep -qF '\"ref\"' '$H43/.claude/plugins/known_marketplaces.json'"
check "포크 등록은 그대로다"       "! grep -qF '\"ref\"' '$H44/.claude/plugins/known_marketplaces.json'"
check "사용자가 적은 ref 는 그대로 두고 조용하다" "grep -qF '\"ref\": \"v1\"' '$H35/.claude/plugins/known_marketplaces.json' && [ -z \"\$OUT35\" ] && [ ! -f '$H35/args.txt' ]"

H45="$(mktemp -d)"; uc_fixture "$H45" 0.1.0 0 0.1.0 release_AX; git -C "$H45/origin" branch -f release_AX main
OUT45="$(run_uc "$H45")"
H46="$(mktemp -d)"; uc_fixture "$H46" 0.10.0 0 0.9.0 release_AX
OUT46="$(run_uc "$H46")"
echo "[install-current] 버전이 그대로면 설치본을 옮기지 않고, 낮은 버전으로 내리지 않는다"
check "버전이 같으면 사본만 맞추고 조용하다" "[ \"\$(cat '$H45/args.txt')\" = 'plugin marketplace update chshin-tools' ] && [ -z \"\$OUT45\" ]"
check "낮은 버전으로 내리지 않는다"        "! grep -qF 'plugin update disciplined-coder' '$H46/args.txt' && [ -z \"\$OUT46\" ]"

H31="$(mktemp -d)"; uc_fixture "$H31" 0.1.0 7 0.2.0 release_AX
OUT31="$(run_uc "$H31")"
OUT31b="$(run_uc "$H31")"
echo "[install-current] 못 옮기면 실패와 명령을 알리고, 그날은 다시 시도하지 않는다"
check "조용히 넘기지 않는다"         "printf '%s' \"\$OUT31\" | grep -qF '받지 못했다. 종료 코드 7'"
check "/reload-plugins 를 안내하지 않는다" "! printf '%s' \"\$OUT31\" | grep -qF '/reload-plugins'"
check "직접 실행할 명령을 보인다"    "printf '%s' \"\$OUT31\" | grep -qF 'plugin marketplace update chshin-tools && '"
check "Claude 에게 묻게 한다"        "printf '%s' \"\$OUT31\" | grep -qF '대신 실행할지 물어라'"
check "다음 세션에는 갱신을 안 실행한다" "[ \"\$(grep -c 'plugin marketplace update' '$H31/args.txt')\" -eq 1 ]"
check "다음 세션에도 알린다"         "printf '%s' \"\$OUT31b\" | grep -qF '오늘 이미 갱신에 실패해 다시 시도하지 않았다'"
printf '2000-01-01\n' > "$H31/.claude/disciplined-coder/update.stuck"
run_uc "$H31" > /dev/null
check "날짜가 바뀌면 다시 시도한다"  "[ \"\$(grep -c 'plugin marketplace update' '$H31/args.txt')\" -eq 2 ]"

# 편집기가 사본 폴더를 잡으면 marketplace update 가 폴더 이름을 못 바꿔 "because it is in use" 로
# 실패한다. 그때는 사본 폴더 안에서 git 으로 원격을 받아 옮긴다.
IN_USE='case "$*" in *"marketplace update"*) echo "Could not replace the marketplace directory because it is in use" >&2; exit 1 ;; esac'
H38="$(mktemp -d)"; uc_fixture "$H38" 0.1.0 0 0.2.0 release_AX; uc_stub "$H38" 0 "$IN_USE"
OUT38="$(run_uc "$H38")"
echo "[install-current] 사본 폴더가 잡혀 있으면 폴더 안 git 으로 옮긴다"
# 핵심 계약: 갱신 잠금과 폴더 잠금 대처 — 결함 주입: 잠금 확인을 건너뛰게 got=0 을 got=1 로 바꾼다
check "사본이 release_AX 의 커밋으로 옮겨진다" "[ \"\$(uc_head '$H38')\" = \"\$(uc_release '$H38')\" ]"
check "이어서 설치본을 옮긴다"           "grep -qxF 'plugin update disciplined-coder@chshin-tools' '$H38/args.txt'"
check "/reload-plugins 를 안내한다"                 "printf '%s' \"\$OUT38\" | grep -qF '/reload-plugins'"
H39="$(mktemp -d)"; uc_fixture "$H39" 0.1.0 0 0.2.0 release_AX; uc_stub "$H39" 0 "$IN_USE"
printf '{ broken' > "$H39/origin/.claude-plugin/marketplace.json"
git -C "$H39/origin" -c user.email=t@t -c user.name=t commit -qam broken; git -C "$H39/origin" branch -f release_AX main
OLD39="$(uc_head "$H39")"
OUT39="$(run_uc "$H39")"
echo "[install-current] 받은 커밋의 marketplace.json 이 깨졌으면 사본을 옮기지 않는다"
check "사본이 그대로다"                  "[ \"\$(uc_head '$H39')\" = '$OLD39' ]"
check "설치본을 옮기지 않는다"           "! grep -qF 'plugin update disciplined-coder' '$H39/args.txt'"
check "실패를 알린다"                    "printf '%s' \"\$OUT39\" | grep -qF '받지 못했다'"

# 명령이 0 으로 끝나도 기록이 그대로면 옮긴 것이 아니다. 옮겼다고 알리면 /reload-plugins 뒤에도 옛 버전이 실려
# 사용자가 원인을 찾지 못한다.
H40="$(mktemp -d)"; uc_fixture "$H40" 0.1.0 0 0.2.0 release_AX; : > "$H40/nomove"
OUT40="$(run_uc "$H40")"
H47="$(mktemp -d)"; uc_fixture "$H47" 0.1.0 0 0.2.0 release_AX; : > "$H47/noclone"
OUT47="$(run_uc "$H47")"
echo "[install-current] 명령이 성공해도 기록이 그대로면 실패로 알린다"
check "설치본이 그대로면 옮겼다고 알리지 않는다"   "printf '%s' \"\$OUT40\" | grep -qF '옮기지 못했다(0.1.0 → 0.2.0)' && ! printf '%s' \"\$OUT40\" | grep -qF '/reload-plugins'"
check "설치본이 그대로면 그날은 다시 시도하지 않는다" "[ \"\$(uc_stuck '$H40')\" = \"\$(date +%F)\" ]"
check "사본이 그대로면 받지 못했다고 알린다"       "printf '%s' \"\$OUT47\" | grep -qF '커밋이 원격과 다르다'"

H32="$(mktemp -d)"; uc_fixture "$H32" 0.1.0 0 0.1.0 release_AX
OUT32="$(run_uc "$H32")"
echo "[install-current] main 에만 새 커밋이 있으면 조용하다"
check "갱신을 실행하지 않는다"       "[ ! -f '$H32/args.txt' ]"
check "아무것도 출력하지 않는다"     "[ -z \"\$OUT32\" ]"

H33="$(mktemp -d)"; mkdir -p "$H33/.claude/plugins"
printf '{ "version": 2, "plugins": { "superpowers@claude-plugins-official": [ { "scope": "user" } ] } }\n' > "$H33/.claude/plugins/installed_plugins.json"
OUT33="$(run_uc "$H33")"
echo "[install-current] 우리 설치 기록이 없으면 건너뛴다"
check "아무것도 출력하지 않는다"     "[ -z \"\$OUT33\" ]"

H34="$(mktemp -d)"; uc_fixture "$H34" 0.1.0 0 0.2.0 release_AX; : > "$H34/offline"
OUT34="$(run_uc "$H34")"
git -C "$H34/$UC_M" fetch -q origin release_AX; git -C "$H34/$UC_M" reset -q --hard FETCH_HEAD
run_uc "$H34" > /dev/null
echo "[install-current] 원격을 못 읽으면 사본의 버전과 비교한다"
check "사본과 같으면 조용하다"       "[ -z \"\$OUT34\" ]"
check "사본이 앞서면 설치본만 옮긴다" "[ \"\$(cat '$H34/args.txt')\" = 'plugin update disciplined-coder@chshin-tools' ]"

# 세션 사이에 자동 갱신이 설치본을 옮긴 상황. 이 세션이 새 버전으로 실행되는지는 실행 중인 플러그인
# 폴더 이름으로 판정한다.
H36="$(mktemp -d)"; uc_fixture "$H36" 0.2.0 0 0.2.0 release_AX
OUT36a="$(run_uc "$H36" "$UCR/0.2.0")"
uc_seen "$H36" 0.1.0
OUT36="$(run_uc "$H36" "$UCR/0.2.0")"
OUT36c="$(run_uc "$H36" "$UCR/0.2.0")"
uc_seen "$H36" 12d50c01f9a7a21067e6a168da4b85486ad5bf48
OUT36d="$(run_uc "$H36" "$UCR/0.2.0")"
echo "[install-current] 세션 사이에 자동 갱신이 옮겼으면 알린다"
check "처음 본 PC 에서는 조용하다"   "[ -z \"\$OUT36a\" ]"
check "옮긴 사실을 알린다"           "printf '%s' \"\$OUT36\" | grep -qF 'disciplined-coder: 버전이 바뀌었습니다. 0.1.0 → 0.2.0'"
check "새 버전으로 실행 중이면 안내하지 않는다" "! printf '%s' \"\$OUT36\" | grep -qF '/reload-plugins'"
check "한 번만 알린다"               "[ -z \"\$OUT36c\" ]"
check "옛 기록이 커밋 번호면 조용하다" "[ -z \"\$OUT36d\" ]"

H37="$(mktemp -d)"; uc_fixture "$H37" 0.2.0 0 0.2.0 release_AX; uc_seen "$H37" 0.1.0
OUT37="$(run_uc "$H37" "$UCR/0.1.0")"
uc_seen "$H37" 0.1.0
OUT37b="$(run_uc "$H37" "/d/projects/disciplined-coder")"
echo "[install-current] 옛 버전으로 실행 중이면 /reload-plugins 를 안내한다"
check "/reload-plugins 를 안내한다"             "printf '%s' \"\$OUT37\" | grep -qF '/reload-plugins 를 입력해 주십시오.'"
check "바뀐 버전을 적는다"           "printf '%s' \"\$OUT37\" | grep -qF '버전이 바뀌었습니다. 0.1.0 → 0.2.0'"
check "--plugin-dir 세션에는 안내하지 않는다" "! printf '%s' \"\$OUT37b\" | grep -qF '/reload-plugins'"

HAU1="$(mktemp -d)"; uc_fixture "$HAU1" 0.1.0 0 0.2.0
printf '{ "chshin-tools": { "autoUpdate": false, "source": { "source": "github", "repo": "chshin84/disciplined-coder" } } }\n' > "$HAU1/.claude/plugins/known_marketplaces.json"
OUTAU1="$(run_uc "$HAU1")"
echo "[install-current] autoUpdate 를 false 로 두면 확인도 알림도 하지 않는다"
check "갱신을 실행하지 않는다"   "[ ! -f '$HAU1/args.txt' ]"
check "원격도 읽지 않는다"       "[ ! -f '$HAU1/curl-args.txt' ]"
check "아무것도 출력하지 않는다" "[ -z \"\$OUTAU1\" ]"

HAUSET1="$(mktemp -d)"; uc_fixture "$HAUSET1" 0.1.0 0 0.2.0
printf '{ "extraKnownMarketplaces": { "chshin-tools": { "autoUpdate": false, "source": { "source": "github", "repo": "chshin84/disciplined-coder" } } } }\n' > "$HAUSET1/.claude/settings.json"
OUTAUSET1="$(run_uc "$HAUSET1")"
echo "[install-current] settings.json 에서만 autoUpdate 를 false 로 둬도 확인도 알림도 하지 않는다"
check "갱신을 실행하지 않는다"   "[ ! -f '$HAUSET1/args.txt' ]"
check "원격도 읽지 않는다"       "[ ! -f '$HAUSET1/curl-args.txt' ]"
check "아무것도 출력하지 않는다" "[ -z \"\$OUTAUSET1\" ]"

HAU2="$(mktemp -d)"; uc_fixture "$HAU2" 0.1.0 0 0.2.0 release_AX
mkdir -p "$HAU2/.claude/disciplined-coder/update.lock"
run_uc "$HAU2" > /dev/null
echo "[install-current] 다른 창이 갱신 중이면 이 창은 갱신하지 않는다"
# 핵심 계약: 갱신 잠금과 폴더 잠금 대처 — 결함 주입: 잠금 확인을 건너뛰게 got=0 을 got=1 로 바꾼다
check "잠금이 있으면 갱신을 실행하지 않는다"     "[ ! -f '$HAU2/args.txt' ]"
touch -d '2000-01-01' "$HAU2/.claude/disciplined-coder/update.lock"
run_uc "$HAU2" > /dev/null
check "10분 지난 잠금은 치우고 그 실행은 물러난다" "[ ! -f '$HAU2/args.txt' ] && [ ! -e '$HAU2/.claude/disciplined-coder/update.lock' ]"
run_uc "$HAU2" > /dev/null
check "다음 실행이 갱신한다"                     "[ -f '$HAU2/args.txt' ]"
check "끝나면 잠금을 푼다"                       "[ ! -e '$HAU2/.claude/disciplined-coder/update.lock' ]"

HAU4="$(mktemp -d)"; uc_fixture "$HAU4" 0.2.0 0 0.3.0 release_AX; uc_seen "$HAU4" 0.1.0
mkdir -p "$HAU4/.claude/disciplined-coder/update.lock"
OUTAU4="$(run_uc "$HAU4" "$UCR/0.1.0")"
echo "[install-current] 잠금 때문에 갱신을 건너뛰어도 자동 갱신 알림은 낸다"
check "갱신은 실행하지 않는다"   "[ ! -f '$HAU4/args.txt' ]"
check "자동 갱신 알림을 낸다"    "printf '%s' \"\$OUTAU4\" | grep -qF '버전이 바뀌었습니다. 0.1.0 → 0.2.0'"

HAU3="$(mktemp -d)"; uc_fixture "$HAU3" 0.1.0 124 0.2.0 release_AX
OUTAU3="$(run_uc "$HAU3")"
echo "[install-current] 시간 초과도 그날은 다시 시도하지 않는다"
check "시간 초과를 알린다"                     "printf '%s' \"\$OUTAU3\" | grep -qF '60초'"
check "update.stuck 에 오늘 날짜를 남긴다"     "[ \"\$(uc_stuck '$HAU3')\" = \"\$(date +%F)\" ]"

# --- crlf-region: CRLF 관리영역 인식 ---
H6="$(mktemp -d)"; P6="$(mktemp -d)"; mkdir -p "$H6/.claude"
printf 'note\r\n# BEGIN disciplined-coder (managed — do not edit)\r\n@disciplined-coder/agent-principles.md\r\n# END disciplined-coder (managed — do not edit)\r\n' > "$H6/.claude/CLAUDE.md"
run "$H6" "$P6" >/dev/null
echo "[crlf-region] CRLF region recognized"
check "CRLF region not duplicated"   "[ \$(grep -cF '# BEGIN disciplined-coder' '$H6/.claude/CLAUDE.md') -eq 1 ]"

# --- stray-end: 정상 블록이 있고 블록 밖에 짝 없는 END 한 줄이 더 있으면 다음 세션이 그 줄을 치운다 ---
H6S="$(mktemp -d)"; P6S="$(mktemp -d)"; mkdir -p "$H6S/.claude"
run "$H6S" "$P6S" >/dev/null
printf 'user line\n# END disciplined-coder (managed — do not edit)\n' >> "$H6S/.claude/CLAUDE.md"
run "$H6S" "$P6S" >/dev/null
echo "[stray-end] 블록 밖의 짝 없는 END 를 치운다"
check "END 마커가 하나만 남는다"     "[ \$(grep -cF '# END disciplined-coder' '$H6S/.claude/CLAUDE.md') -eq 1 ]"
check "BEGIN 마커도 하나다"          "[ \$(grep -cF '# BEGIN disciplined-coder' '$H6S/.claude/CLAUDE.md') -eq 1 ]"

# --- missing-canon: 에이전트원칙 소스 부재 → 경고(stderr) + 계속 진행(exit 0) ---
H8="$(mktemp -d)"; P8="$(mktemp -d)"; ED="$(mktemp -d)"   # ED = 에이전트원칙 없는 빈 plugin root
set +e
ERR8="$(CLAUDE_HOME_DIR="$H8/.claude" CLAUDE_PROJECT_DIR="$P8" CLAUDE_PLUGIN_ROOT="$ED" bash "$SCAFFOLD" 2>/dev/null)"; rc8=$?
set -e
echo "[missing-canon] missing source → warning, exit 0"
check "missing source warns to stdout"      "printf '%s' \"\$ERR8\" | grep -qF 'WARNING: source not found'"
check "missing source still exit 0"         "[ $rc8 -eq 0 ]"
# 금지어 원본 표가 없거나 행을 못 읽으면 옛 사본을 지우지 않는다. 빈 보기를 깔면 세션에서 목록이 조용히 빠진다.
HV1="$(mktemp -d)"; HV2="$(mktemp -d)"; PV="$(mktemp -d)"; RV1="$(mktemp -d)"; RV2="$(mktemp -d)"
for hv in "$HV1" "$HV2"; do mkdir -p "$hv/.claude/disciplined-coder"; printf 'old view\n' > "$hv/.claude/disciplined-coder/korean-banned-words.md"; done
cp "$HERE/agent-principles.md" "$RV1/"; cp "$HERE/agent-principles.md" "$RV2/"; printf '# 빈 목록\n' > "$RV2/korean-banned-words.md"
set +e
OUTV1="$(CLAUDE_HOME_DIR="$HV1/.claude" CLAUDE_PROJECT_DIR="$PV" CLAUDE_PLUGIN_ROOT="$RV1" bash "$SCAFFOLD" 2>/dev/null)"; rcv1=$?
OUTV2="$(CLAUDE_HOME_DIR="$HV2/.claude" CLAUDE_PROJECT_DIR="$PV" CLAUDE_PLUGIN_ROOT="$RV2" bash "$SCAFFOLD" 2>/dev/null)"; rcv2=$?
set -e
check "원본 표가 없으면 경고하고 옛 금지어 사본을 남긴다" "printf '%s' \"\$OUTV1\" | grep -qF 'WARNING: source not found' && [ \"\$(cat '$HV1/.claude/disciplined-coder/korean-banned-words.md')\" = 'old view' ] && [ $rcv1 -eq 0 ]"
check "행 없는 표면 오류를 알리고 옛 금지어 사본을 남긴다" "printf '%s' \"\$OUTV2\" | grep -qF 'ERROR: 금지어 상시 보기를 만들지 못했다' && [ \"\$(cat '$HV2/.claude/disciplined-coder/korean-banned-words.md')\" = 'old view' ] && [ $rcv2 -eq 0 ]"

# --- home-resolution: 홈 해석이 bash $HOME에 의존하지 않음 (CLAUDE_CONFIG_DIR 우선) ---
# AD 리다이렉트 홈(예: $HOME=U:\ 네트워크 드라이브)에서 Claude Code 실제 홈(USERPROFILE/CLAUDE_CONFIG_DIR)과
# 어긋나던 버그 회귀 방지. 임시 HOME을 줘서 실패 시에도 실제 ~/.claude를 오염시키지 않는다.
H9="$(mktemp -d)/cfg"; P9="$(mktemp -d)"; HJUNK="$(mktemp -d)"
OUT9="$(HOME="$HJUNK" CLAUDE_CONFIG_DIR="$H9" CLAUDE_PROJECT_DIR="$P9" CLAUDE_PLUGIN_ROOT="$HERE" bash "$SCAFFOLD")"
echo "[home-resolution] home resolution honors CLAUDE_CONFIG_DIR, not bash \$HOME"
# 핵심 계약: 설치 안전 — 결함 주입: 관리블록 쓰기에서 블록 밖 내용 보존 줄을 지운다
check "CLAUDE_CONFIG_DIR honored (KDIR)"     "[ -f '$H9/disciplined-coder/agent-principles.md' ]"
check "CLAUDE_CONFIG_DIR honored (CLAUDE.md)" "[ -f '$H9/CLAUDE.md' ]"
check "did not fall back to bash \$HOME"      "[ ! -d '$HJUNK/.claude' ]"

# USERPROFILE 갈래: CLAUDE_CONFIG_DIR도 CLAUDE_HOME_DIR도 없을 때 bash $HOME이 아니라 USERPROFILE을 따른다.
# 우선순위를 바꿔도 초록이던 구멍이라 이 갈래만 따로 밟는다. Windows 형식 경로는 cygpath가 있어야 만든다.
if command -v cygpath >/dev/null 2>&1; then
  H9B="$(mktemp -d)"; P9B="$(mktemp -d)"; HJUNK2="$(mktemp -d)"
  ( HOME="$HJUNK2" USERPROFILE="$(cygpath -w "$H9B")" CLAUDE_CONFIG_DIR= CLAUDE_HOME_DIR= CLAUDE_PROJECT_DIR="$P9B" CLAUDE_PLUGIN_ROOT="$HERE" bash "$SCAFFOLD" >/dev/null 2>&1 ) || true
  echo "[home-resolution] USERPROFILE beats bash \$HOME when no override is set"
  # 핵심 계약: 설치 안전 — 결함 주입: 관리블록 쓰기에서 블록 밖 내용 보존 줄을 지운다
  check "USERPROFILE honored (KDIR)"            "[ -f '$H9B/.claude/disciplined-coder/agent-principles.md' ]"
  check "USERPROFILE: did not touch bash \$HOME" "[ ! -d '$HJUNK2/.claude' ]"
else
  echo "  (skip) cygpath 없음 — USERPROFILE 갈래 검사를 건너뛴다"
fi

# 프로젝트 폴더가 전역 설정 폴더 자신이면(작업 폴더가 ~/.claude) 프로젝트 CLAUDE.md와 전역 CLAUDE.md가
# 같은 파일이다. 문자열로만 견주던 판본은 Windows 형식과 POSIX 형식을 다른 파일로 보아 매 세션 전역
# 관리블록을 걷어냈다가 다시 넣고 사본을 하나씩 쌓았다.
if command -v cygpath >/dev/null 2>&1; then
  HSF="$(mktemp -d)"; mkdir -p "$HSF/.claude"; PSF="$(cygpath -w "$HSF/.claude")"
  CLAUDE_HOME_DIR="$HSF/.claude" CLAUDE_PROJECT_DIR="$PSF" CLAUDE_PLUGIN_ROOT="$HERE" bash "$SCAFFOLD" >/dev/null 2>&1 || true
  CLAUDE_HOME_DIR="$HSF/.claude" CLAUDE_PROJECT_DIR="$PSF" CLAUDE_PLUGIN_ROOT="$HERE" bash "$SCAFFOLD" >/dev/null 2>&1
  echo "[same-file] a project CLAUDE.md that is the global CLAUDE.md is left alone"
  check "같은 파일: 사본을 쌓지 않는다"      "! ls '$HSF/.claude/disciplined-coder/backups' 2>/dev/null | grep -q '^CLAUDE.md'"
  check "같은 파일: 관리블록이 하나다"       "[ \$(grep -cF '# BEGIN disciplined-coder' '$HSF/.claude/CLAUDE.md') -eq 1 ]"
fi

# --- managed-dir-hygiene: 관리 디렉터리 위생 — 에이전트원칙/사용자데이터 보존·빈 고아 제거 ---
H10="$(mktemp -d)"; P10="$(mktemp -d)"
run "$H10" "$P10" >/dev/null
K10="$H10/.claude/disciplined-coder"
printf '내 개인 메모\n'   > "$K10/my_notes.md"             # 정체 모를 사용자 파일(내용 있음) → 보존 + surface
: > "$K10/orphan_empty.md"                                 # 빈 고아 → 제거
mkdir -p "$K10/rogue_dir"                                  # 하위 디렉터리 → 중단 없이 surface
# 갱신 확인 훅(update_check_sessionstart.sh)이 쓰는 기록 — 위생 검사가 지우면 안 된다.
printf 'x\n' > "$K10/update.seen"; printf 'y\n' > "$K10/update.stuck"
set +e
ERR10="$(run "$H10" "$P10" 2>/dev/null)"; rc10=$?
set -e
echo "[managed-dir-hygiene] managed-dir hygiene (whitelist pruning)"
check "update.seen·update.stuck 이 남는다" "[ -f '$K10/update.seen' ] && [ -f '$K10/update.stuck' ]"
check "unknown user file preserved"     "[ -f '$K10/my_notes.md' ]"
check "empty orphan removed"            "[ ! -f '$K10/orphan_empty.md' ]"
check "non-empty orphan surfaced"       "printf '%s' \"\$ERR10\" | grep -qF 'my_notes.md'"
check "subdir does not abort scaffold"  "[ $rc10 -eq 0 ]"
check "subdir surfaced to stderr"       "printf '%s' \"\$ERR10\" | grep -qF 'rogue_dir'"
check "subdir preserved"                "[ -d '$K10/rogue_dir' ]"
check "사본 폴더 lens-review 는 비관리로 알리지 않는다" "! printf '%s' \"\$ERR10\" | grep -qF \"'lens-review'\""

# --- managed-region-heal: 손상된 관리영역 자기 치유 (실측 ~/.claude/CLAUDE.md 모양 재현) ---
# 고아 무해화 주석이 여는 마커 자리를 대신한 반복 블록 + 짝 없는 END + 사용자 줄.
# 계약: 관리영역 1개, 고아 주석 0, 짝 없는 마커 0, 사용자 줄 보존, 본문 줄은 삭제 대상 아님.
H18="$(mktemp -d)"; P18="$(mktemp -d)"; mkdir -p "$H18/.claude"
{ printf '\n\n'
  printf '# END disciplined-coder (managed — do not edit)\n\n'
  printf '@disciplined-coder/agent-principles.md\n'
  printf '# END disciplined-coder (managed — do not edit)\n\n'
  printf '# (disciplined-coder: orphan BEGIN neutralized — END missing)\n'
  printf '@disciplined-coder/agent-principles.md\n'
  printf '# END disciplined-coder (managed — do not edit)\n\n'
  printf 'MY OWN GLOBAL NOTE\n'
  printf '# BEGIN disciplined-coder (managed — do not edit)\n'
  printf '@disciplined-coder/agent-principles.md\n'
  printf '# END disciplined-coder (managed — do not edit)\n'
} > "$H18/.claude/CLAUDE.md"
run "$H18" "$P18" >/dev/null
UC18="$H18/.claude/CLAUDE.md"
echo "[managed-region-heal] corrupted region self-heals"
check "one BEGIN after heal"          "[ \$(grep -cF '# BEGIN disciplined-coder' '$UC18') -eq 1 ]"
check "one END after heal"            "[ \$(grep -cF '# END disciplined-coder' '$UC18') -eq 1 ]"
check "no orphan marker left"         "! grep -qF 'orphan BEGIN neutralized' '$UC18'"
check "user note preserved"           "grep -qxF 'MY OWN GLOBAL NOTE' '$UC18'"
run "$H18" "$P18" >/dev/null
check "still one BEGIN (idempotent)"  "[ \$(grep -cF '# BEGIN disciplined-coder' '$UC18') -eq 1 ]"
check "user note still there"         "grep -qxF 'MY OWN GLOBAL NOTE' '$UC18'"

# --- orphan-opener: 고아 여는 마커 뒤 본문은 한 줄도 지우지 않는다 (빈 줄 포함) ---
H19="$(mktemp -d)"; P19="$(mktemp -d)"; mkdir -p "$H19/.claude"
{ printf 'head note\n'
  printf '# BEGIN disciplined-coder (managed — do not edit)\n'
  printf 'para one\n'
  printf '\n'
  printf 'para two\n'
} > "$H19/.claude/CLAUDE.md"
ERR19="$(run "$H19" "$P19" 2>/dev/null)" || true
UC19="$H19/.claude/CLAUDE.md"
echo "[orphan-opener] orphan opener drops only its own line"
check "orphan: head preserved"        "grep -qxF 'head note' '$UC19'"
check "orphan: para one preserved"    "grep -qxF 'para one' '$UC19'"
check "orphan: para two preserved"    "grep -qxF 'para two' '$UC19'"
check "orphan: blank line right after para one preserved" "blank_follows '$UC19' 'para one'"
check "orphan: warns BEGIN w/o END"   "printf '%s' \"\$ERR19\" | grep -qF 'BEGIN but no END'"
check "orphan: marker line gone"      "[ \$(grep -cF '# BEGIN disciplined-coder' '$UC19') -eq 1 ]"
check "orphan: complete region appended" "[ \$(grep -cF '# END disciplined-coder' '$UC19') -eq 1 ]"
# 2회차 실행 — 1회차가 다음 실행의 파괴를 준비하면 안 된다.
run "$H19" "$P19" >/dev/null 2>&1 || true
check "2nd run: user lines preserved" "grep -qxF 'head note' '$UC19' && grep -qxF 'para one' '$UC19' && grep -qxF 'para two' '$UC19'"
check "2nd run: single managed region" "[ \$(grep -cF '# BEGIN disciplined-coder' '$UC19') -eq 1 ]"

# --- canon-first-run-only: 에이전트원칙 stdout 덤프는 첫 설치 세션에만 (이중 주입 회귀 가드) ---
H20="$(mktemp -d)"; P20="$(mktemp -d)"; mkdir -p "$H20/.claude/plugins"
# 여기서 보려는 것은 에이전트원칙 덤프가 첫 회차에만 나오는지다. 함께 쓰는 플러그인 알림이 섞이면
# "2회차에 아무것도 안 보낸다" 단언이 그 알림 때문에 실패하므로 설치 기록을 넣어 잠재운다.
printf '{ "version": 2, "plugins": { "superpowers@claude-plugins-official": [ { "scope": "user" } ] } }
' > "$H20/.claude/plugins/installed_plugins.json"
OUT20a="$(run "$H20" "$P20")"
OUT20b="$(run "$H20" "$P20")"
echo "[canon-first-run-only] canon dumped on first run only"
check "1st run dumps principles"      "printf '%s' \"\$OUT20a\" | grep -qF '# 디시플린코더(혹은 dc코더)'"
# 토글이 사라져 2회차에는 보낼 것이 없다. 빈 문자열을 단언해 두면 무엇이 새로 새어 나와도 실패한다
# — 부정 단언만 남기면 스크립트가 아무것도 못 내도 통과하는 vacuous 구멍이 생긴다.
check "2nd run sends nothing"         "[ -z \"\$OUT20b\" ]"

# --- crlf-import-line: CRLF 관리영역에서도 재주입하지 않는다 (had_import의 CR 내성) ---
H21="$(mktemp -d)"; P21="$(mktemp -d)"; mkdir -p "$H21/.claude/plugins"
# 여기서 보려는 것은 CRLF 배선 인식뿐이라 함께 쓰는 플러그인 둘의 설치 기록을 넣어 그 알림을
# 잠재우고, "아무것도 안 보낸다" 단언은 그대로 둔다.
printf '{ "version": 2, "plugins": { "superpowers@claude-plugins-official": [ { "scope": "user" } ] } }
' > "$H21/.claude/plugins/installed_plugins.json"
# 블록 안 줄이 기대 본문과 다르면 사본을 뜨고 알리므로(global-block-preserve), 본문은 현재 두 줄로 둔다.
printf '# BEGIN disciplined-coder (managed — do not edit)\r\n@disciplined-coder/agent-principles.md\r\n@disciplined-coder/korean-banned-words.md\r\n# END disciplined-coder (managed — do not edit)\r\n' > "$H21/.claude/CLAUDE.md"
OUT21="$(run "$H21" "$P21")"
echo "[crlf-import-line] CRLF import line still counts as present"
check "CRLF: sends nothing"           "[ -z \"\$OUT21\" ]"

# --- adjacent-openers: 인접 여는 마커 가드 — 첫 BEGIN이 뒤쪽 닫는 마커까지 훑어 사용자 줄을 삼키면 안 된다 ---
# 모양: 여는마커 / 사용자줄 / 여는마커 / 본문 / 닫는마커. _managed_block.sh 내부 while 루프의
# "다음 여는 마커를 만나면 멈춘다" 가드가 없으면, 첫 BEGIN(고아)이 END 탐색을 두 번째 BEGIN 너머까지
# 계속해 사이에 낀 사용자 줄까지 완결 영역으로 오판해 통째로 삭제한다.
HAO="$(mktemp -d)"; PAO="$(mktemp -d)"; mkdir -p "$HAO/.claude"
{ printf '# BEGIN disciplined-coder (managed — do not edit)\n'
  printf 'USER LINE BETWEEN TWO OPENERS\n'
  printf '# BEGIN disciplined-coder (managed — do not edit)\n'
  printf '@disciplined-coder/agent-principles.md\n'
  printf '# END disciplined-coder (managed — do not edit)\n'
} > "$HAO/.claude/CLAUDE.md"
run "$HAO" "$PAO" >/dev/null
UCAO="$HAO/.claude/CLAUDE.md"
echo "[adjacent-openers] adjacent opening-marker guard: inner scan must not skip past a second opener"
check "user line between two openers preserved" "grep -qxF 'USER LINE BETWEEN TWO OPENERS' '$UCAO'"
check "single managed region after run"         "[ \$(grep -cF '# BEGIN disciplined-coder' '$UCAO') -eq 1 ]"

# --- canon-refresh: 이미 옛 에이전트원칙을 갖고 있는 PC도 갱신을 받는다 ---
# 갓 설치한 경로만 검사하면, 에이전트원칙 복사를 '없을 때만'으로 바꿔도 초록이 유지된다.
# 그 순간 이미 깔린 모든 설치가 옛 에이전트원칙에 멈추는데, 새 문장이 필요한 쪽은 정확히 그 설치들이다.
# 문장이나 조항 ID 가 아니라 저장소 원본과 같은지로 본다 — 조항을 바꿔도 이 검사를 고치지 않는다.
HRU="$(mktemp -d)"; PRU="$(mktemp -d)"; mkdir -p "$HRU/.claude/disciplined-coder"
OLDCANON="$HRU/.claude/disciplined-coder/agent-principles.md"
printf '# 디시플린 (팀 원칙)\n\n옛 사본이라 새 문장이 없다.\n' > "$OLDCANON"
run "$HRU" "$PRU" >/dev/null
echo "[canon-refresh] an existing older canon copy is refreshed, not left behind"
check "옛 사본이 갱신된다"                 "cmp -s '$HERE/agent-principles.md' '$OLDCANON'"
check "옛 내용이 남지 않는다"              "! grep -qF '옛 사본이라 새 문장이 없다' '$OLDCANON'"

# --- 동시 진입: 창을 여럿 열면 SessionStart가 같은 ~/.claude/CLAUDE.md를 동시에 고친다 ---
# 락이 없으면 사용자 본문을 통째로 잃고 관리블록이 여러 벌 남는다.
# 순차 멱등성 테스트는 이 경로를 구조적으로 밟지 못하므로 별도로 동시 실행한다.
CT="$(mktemp -d)"; CU="$CT/CLAUDE.md"
printf 'user line one\n\nuser line two\n' > "$CU"
for i in 1 2 3 4; do
  ( . "$HERE/scripts/_managed_block.sh"; printf 'body-%s\n' "$i" | managed_block_inject "$CU" "# BEGIN t" "# END t" ) &
done
wait
check "동시 주입: 사용자 본문 두 줄 보존"   "[ \"\$(grep -c '^user line' '$CU')\" = 2 ]"
check "동시 주입: 관리블록이 정확히 하나"   "[ \"\$(grep -c '^# BEGIN t\$' '$CU')\" = 1 ]"
check "동시 주입: 닫는 마커도 하나"         "[ \"\$(grep -c '^# END t\$' '$CU')\" = 1 ]"
check "동시 주입: 임시 파일 잔여 없음"      "[ -z \"\$(ls '$CT' | grep -v '^CLAUDE.md\$')\" ]"

# --- 낡은 락 빼앗기: 빼앗는 갈래도 한 번에 하나만 들어간다 ---
# 위 동시 진입 테스트는 락이 정상으로 도는 경로만 밟는다. 죽은 프로세스가 남긴 락을 빼앗는 갈래는
# 10초를 기다려야 열리므로 그 테스트가 구조적으로 못 밟는다. 그 갈래는 지우고 다시 잡는 두 걸음이
# 갈라져 있어 여럿이 함께 들어갔고, 결과 파일만 보면 고아 마커 복구가 손상을 덮어 초록으로 보였다.
# 그래서 결과가 아니라 임계 구역 출입 자체를 확인한다 — 들어가며 IN, 나가며 OUT을 적고 IN이 연달아
# 나오는지 본다. 잡은 시각을 한참 전으로 적은 락을 심어, 셋이 동시에 빼앗으려 들게 만든다.
LT="$(mktemp -d)"; LW="$LT/witness"; LK="$LT/x.lock"; LN=3
: > "$LW"
mkdir "$LK"; printf '%s\n' "$(( $(date +%s) - 600 ))" > "$LK/heldsince"
for i in $(seq 1 "$LN"); do
  ( . "$HERE/scripts/_managed_block.sh"
    ltok="$(managed_block_lock "$LK")" || exit 1
    printf 'IN\n' >> "$LW"; sleep 0.3; printf 'OUT\n' >> "$LW"
    managed_block_unlock "$LK" "$ltok" ) 2>/dev/null &
done
wait
echo "[stale-lock] stealing a stale lock still admits one writer at a time"
# 핵심 계약: 설치 안전 — 결함 주입: 관리블록 쓰기에서 블록 밖 내용 보존 줄을 지운다
check "낡은 락 빼앗기: 모두 들어갔다"          "[ \"\$(grep -c '^IN\$' '$LW')\" = '$LN' ]"
check "낡은 락 빼앗기: 겹쳐 들어가지 않았다"   "awk '\$0==\"IN\" && prev==\"IN\" { bad=1 } { prev=\$0 } END { exit bad?1:0 }' '$LW'"
check "낡은 락 빼앗기: 락이 남지 않는다"       "[ ! -e '$LK' ]"
check "낡은 락 빼앗기: 치운 락도 남지 않는다"  "[ -z \"\$(ls '$LT' | grep -v '^witness\$')\" ]"

# --- 락에 주인이 있다: 빼앗긴 옛 주인이 새 주인의 락을 지우지 않는다 ---
# 전에는 푸는 쪽이 경로만 보고 지웠다. 그래서 낡았다고 락을 빼앗긴 프로세스가 제 일을 마치며
# unlock을 부르면 그새 새로 들어온 쪽의 락이 사라져 임계 구역에 둘이 함께 들어갔다.
echo "[lock-owner] a preempted holder must not delete the new holder's lock"
OT="$(mktemp -d)"; OL="$OT/o.lock"
OWN_TOK1="$( . "$HERE/scripts/_managed_block.sh"; managed_block_lock "$OL" )"
rm -rf "$OL"   # 빼앗김
OWN_TOK2="$( . "$HERE/scripts/_managed_block.sh"; managed_block_lock "$OL" )"
( . "$HERE/scripts/_managed_block.sh"; managed_block_unlock "$OL" "$OWN_TOK1" )   # 옛 주인이 푼다
# 핵심 계약: 설치 안전 — 결함 주입: 관리블록 쓰기에서 블록 밖 내용 보존 줄을 지운다
check "옛 주인이 새 주인의 락을 안 지운다"     "[ -d '$OL' ]"
( . "$HERE/scripts/_managed_block.sh"; managed_block_unlock "$OL" "$OWN_TOK2" )
check "제 주인은 푼다"                         "[ ! -e '$OL' ]"
# 토큰을 안 주면 아무것도 하지 않는다 — 주인인지 알 수 없는 락을 지우는 것이 막으려는 그 일이다.
NT="$(mktemp -d)"; NL="$NT/n.lock"; mkdir "$NL"; date +%s > "$NL/heldsince"; echo other > "$NL/owner"
( . "$HERE/scripts/_managed_block.sh"; managed_block_unlock "$NL" )
check "토큰 없이 부르면 안 지운다"             "[ -d '$NL' ]"

# --- 락을 못 잡으면 멈추지 않고 물러난다 ---
# 홈에 쓸 수 없거나 남이 계속 잡고 있으면 이 반복문이 끝나지 않았다. SessionStart 훅 안에서 도므로
# 세션 시작이 멈춘 채 끝나지 않고 사용자에게는 원인도 안 떴다. 사유를 알리고 실패로 돌아와야 한다.
echo "[lock-timeout] an unobtainable lock must fail loudly instead of hanging"
TT="$(mktemp -d)"; TF="$TT/CLAUDE.md"; printf 'keep\n' > "$TF"
mkdir "$TF.lock"; date +%s > "$TF.lock/heldsince"; echo someone-else > "$TF.lock/owner"
TERR="$TT/err"; TRC=0
( . "$HERE/scripts/_managed_block.sh"
  MANAGED_LOCK_TOTAL_TICKS=5
  printf 'body\n' | managed_block_inject "$TF" "# B" "# E" ) 2>"$TERR" || TRC=$?
# 핵심 계약: 설치 안전 — 결함 주입: 관리블록 쓰기에서 블록 밖 내용 보존 줄을 지운다
check "락을 못 잡으면 실패로 돌아온다"         "[ '$TRC' -ne 0 ]"
check "못 잡은 사유를 알린다"                  "grep -qF '락을 잡지 못했다' '$TERR'"
check "못 잡으면 파일을 안 고친다"             "[ \"\$(cat '$TF')\" = 'keep' ]"
check "남의 락을 안 건드린다"                  "[ -d '$TF.lock' ]"
# 부모 디렉터리가 없어 mkdir이 늘 실패하는 경우도 같은 길로 나온다.
NOPAR="$TT/없는폴더/x.lock"; PRC=0
( . "$HERE/scripts/_managed_block.sh"; MANAGED_LOCK_TOTAL_TICKS=5; managed_block_lock "$NOPAR" ) >/dev/null 2>&1 || PRC=$?
check "부모 폴더가 없어도 물러난다"            "[ '$PRC' -ne 0 ]"

# --- 걷어내기가 실패하면 원본을 갈아치우지 않는다 ---
# 주입과 걷어내기는 두 awk를 거쳐 원본을 바꿔치기한다. 앞 awk의 종료 코드를 안 보면 빈 임시 파일이
# 그대로 원본을 덮어, 사용자가 손으로 적은 줄이 사라진 채 관리블록만 남고 함수는 성공으로 돌아온다.
# 대상이 git 밖의 ~/.claude/CLAUDE.md 라 사본이 없으면 되돌릴 수단이 없다.
echo "[strip-fail] a failing strip pass must not blank the user's file"
AT="$(mktemp -d)"; AF="$AT/CLAUDE.md"; ABIN="$AT/bin"; mkdir -p "$ABIN"
printf 'user keep one\nuser keep two\n' > "$AF"
REALAWK="$(command -v awk)"
{ printf '#!/usr/bin/env bash\n'
  printf 'case "$*" in *"-v b="*) exit 1 ;; esac\n'
  printf 'exec %s "$@"\n' "$REALAWK"
} > "$ABIN/awk"; chmod +x "$ABIN/awk"
ARC=0
( . "$HERE/scripts/_managed_block.sh"
  PATH="$ABIN:$PATH"
  printf 'body\n' | managed_block_inject "$AF" "# B" "# E" ) >/dev/null 2>&1 || ARC=$?
# 핵심 계약: 설치 안전 — 결함 주입: 관리블록 쓰기에서 블록 밖 내용 보존 줄을 지운다
check "걷어내기 실패: 사용자 줄이 남는다"    "[ \"\$(grep -c '^user keep' '$AF')\" = 2 ]"
check "걷어내기 실패: 실패로 돌아온다"       "[ '$ARC' -ne 0 ]"
check "걷어내기 실패: 관리블록을 안 남긴다"  "! grep -qF '# B' '$AF'"
check "걷어내기 실패: 임시 파일이 안 남는다" "[ -z \"\$(ls '$AT' | grep -v -e '^CLAUDE.md$' -e '^bin$')\" ]"


# 걷어내기 쪽도 같은 길로 나온다. 이쪽은 사본을 이미 떠 둔 뒤라, 원본을 그대로 두고 물러나야
# 사본과 원본이 함께 남는다.
RRC=0
AF2="$AT/PROJ.md"; printf 'user keep one\n# B\nold\n# E\n' > "$AF2"
( . "$HERE/scripts/_managed_block.sh"
  PATH="$ABIN:$PATH"
  managed_block_remove "$AF2" "# B" "# E" "$AT/backup.bak" ) >/dev/null 2>&1 || RRC=$?
check "걷어내기 실패: 변환 실패를 4로 알린다" "[ '$RRC' = 4 ]"
check "걷어내기 실패: 원본을 그대로 둔다"     "[ \"\$(grep -c '^user keep one$' '$AF2')\" = 1 ]"
check "걷어내기 실패: 사본은 남는다"          "[ -s '$AT/backup.bak' ]"


# --- project-old-block: 없앤 기능이 프로젝트 CLAUDE.md에 심어 둔 옛 관리블록을 걷어낸다. 전역 블록은 건드리지 않는다.
HR11="$(mktemp -d)"; PR11="$(mktemp -d)"
{ printf '# 내 프로젝트 지침\n\n'
  printf '이 줄은 사용자 것이라 남아야 한다.\n\n'
  printf '# BEGIN disciplined-coder (managed — do not edit)\n'
  printf '## 오답노트 (solved_problems)\n'
  printf '옛 포인터 본문.\n'
  printf '# END disciplined-coder (managed — do not edit)\n'
} > "$PR11/CLAUDE.md"
OUTR11="$(run "$HR11" "$PR11")"
echo "[project-old-block] the retired project pointer block is removed"
check "포인터: 블록 제거"                 "! grep -qF 'BEGIN disciplined-coder' '$PR11/CLAUDE.md'"
check "포인터: 본문도 제거"               "! grep -qF '옛 포인터 본문' '$PR11/CLAUDE.md'"
check "포인터: 사용자 줄 보존"            "grep -qF '이 줄은 사용자 것이라 남아야 한다' '$PR11/CLAUDE.md'"
check "포인터: 제거를 알린다"             "printf '%s' \"\$OUTR11\" | grep -qF '옛 관리블록'"
check "포인터: 전역 블록은 그대로"        "[ \$(grep -cF '# BEGIN disciplined-coder' '$HR11/.claude/CLAUDE.md') -eq 1 ]"
# 블록을 걷어내기 전에 사본을 뜬다. 걷어내기는 마커 사이를 통째로 버리므로, 사람이 그 안에
# 끼워 넣은 줄도 함께 사라진다. 이 파일은 git 밖일 수 있어 사본이 유일한 복구 수단이다
# (규율은 _managed_block.sh 가 소유한다).
check "포인터: 블록 안 줄이 사본에 남는다" "grep -rqF '옛 포인터 본문' '$HR11/.claude/disciplined-coder/backups'"
check "포인터: 사본 경로를 알린다"        "printf '%s' \"\$OUTR11\" | grep -qF '사본:'"
check "포인터: 사본은 전역에 쌓인다"      "[ ! -d '$PR11/backups' ]"
run "$HR11" "$PR11" >/dev/null
check "포인터: 재실행도 사용자 줄 보존"   "grep -qF '이 줄은 사용자 것이라 남아야 한다' '$PR11/CLAUDE.md'"
# CRLF 로 쓴 프로젝트 CLAUDE.md 에서 옛 블록을 걷어내도 남은 줄의 줄 끝을 LF 로 바꾸지 않는다(주입과 같은 규칙).
HR12="$(mktemp -d)"; PR12="$(mktemp -d)"
printf 'user line one\r\n\r\nuser line two\r\n# BEGIN disciplined-coder (managed — do not edit)\r\nold body\r\n# END disciplined-coder (managed — do not edit)\r\n' > "$PR12/CLAUDE.md"
run "$HR12" "$PR12" >/dev/null
echo "[project-old-block-crlf] 걷어낸 뒤에도 CRLF 를 유지한다"
check "포인터 CRLF: 블록을 걷어낸다"          "! grep -qF 'BEGIN disciplined-coder' '$PR12/CLAUDE.md' && grep -qF 'user line two' '$PR12/CLAUDE.md'"
check "포인터 CRLF: 남은 모든 줄이 CRLF 다"   "[ \"\$(tr -cd '\r' < '$PR12/CLAUDE.md' | wc -c)\" = \"\$(tr -cd '\n' < '$PR12/CLAUDE.md' | wc -c)\" ]"

# --- project-old-block-nobackup: 사본을 못 뜨면 블록을 걷어내지 않는다. 못 뜨는 채로 걷어내면 되돌릴 방법이 없기 때문이다.
# backups 자리를 파일이 막고 있으면 mkdir이 실패한다 — 권한이나 백신이 막는 PC를 흉내 낸 것이다.
HR13="$(mktemp -d)"; PR13="$(mktemp -d)"; mkdir -p "$HR13/.claude/disciplined-coder"
printf 'backups 자리를 파일이 막고 있다\n' > "$HR13/.claude/disciplined-coder/backups"
{ printf '# BEGIN disciplined-coder (managed — do not edit)\n'
  printf '옛 포인터 본문.\n'
  printf '# END disciplined-coder (managed — do not edit)\n'
} > "$PR13/CLAUDE.md"
OUTR13="$(run "$HR13" "$PR13")"
echo "[project-old-block-nobackup] a block that cannot be copied is left alone"
check "사본 실패: 블록을 안 걷어낸다"     "grep -qF 'BEGIN disciplined-coder' '$PR13/CLAUDE.md'"
check "사본 실패: 사유를 알린다"          "printf '%s' \"\$OUTR13\" | grep -qF '사본을 뜨지 못해'"
check "사본 실패: 나머지 셋업은 돈다"     "[ -f '$HR13/.claude/disciplined-coder/agent-principles.md' ]"

# --- project-marker-quote: 마커를 문장 안에 인용만 한 프로젝트 CLAUDE.md 는 고치지 않고 사본도 뜨지 않는다 ---
HR14="$(mktemp -d)"; PR14="$(mktemp -d)"
printf '# 지침\n\n마커는 `# BEGIN disciplined-coder (managed — do not edit)` 이다.\n' > "$PR14/CLAUDE.md"
cp "$PR14/CLAUDE.md" "$HR14/orig.md"
OUTR14="$(run "$HR14" "$PR14")"
echo "[project-marker-quote] 마커를 인용만 한 줄은 블록이 아니다"
check "마커 인용: 사본을 뜨지 않는다"   "! ls '$HR14/.claude/disciplined-coder/backups' 2>/dev/null | grep -q '^CLAUDE.md'"
check "마커 인용: 걷어냈다고 알리지 않는다" "! printf '%s' \"\$OUTR14\" | grep -qF '옛 관리블록'"
check "마커 인용: 파일이 그대로다"      "cmp -s '$HR14/orig.md' '$PR14/CLAUDE.md'"

# --- global-block-preserve: 전역 관리블록 안에 사람이 넣은 줄이 있으면 다시 쓰기 전에 사본을 뜨고 알린다 ---
HG1="$(mktemp -d)"; PG1="$(mktemp -d)"; mkdir -p "$HG1/.claude"
{ printf 'user top\n\n'
  printf '# BEGIN disciplined-coder (managed — do not edit)\n'
  printf '@disciplined-coder/agent-principles.md\n'
  printf '내가 끼워 넣은 줄\n'
  printf '@disciplined-coder/korean-banned-words.md\n'
  printf '# END disciplined-coder (managed — do not edit)\n'
} > "$HG1/.claude/CLAUDE.md"
OUTG1="$(run "$HG1" "$PG1")"
echo "[global-block-preserve] 블록 안 줄이 기대 본문과 다르면 사본을 남긴다"
check "블록 보존: 끼워 넣은 줄이 사본에 남는다" "grep -rqF '내가 끼워 넣은 줄' '$HG1/.claude/disciplined-coder/backups'"
check "블록 보존: 사본 경로를 알린다"           "printf '%s' \"\$OUTG1\" | grep -F '관리블록' | grep -qF '사본:'"
check "블록 보존: 블록이 기대 본문이 된다"      "! grep -qF '내가 끼워 넣은 줄' '$HG1/.claude/CLAUDE.md'"
# CRLF 로 쓴 전역 CLAUDE.md 에 LF 줄을 섞지 않는다. 다시 실행해도 파일이 바뀌지 않는다.
HG2="$(mktemp -d)"; PG2="$(mktemp -d)"; mkdir -p "$HG2/.claude"
printf 'user line one\r\nuser line two\r\n' > "$HG2/.claude/CLAUDE.md"
run "$HG2" "$PG2" >/dev/null
cp "$HG2/.claude/CLAUDE.md" "$HG2/after1.md"
run "$HG2" "$PG2" >/dev/null
check "줄 끝 유지: CRLF 파일의 모든 줄이 CRLF 다" "[ \"\$(tr -cd '\r' < '$HG2/.claude/CLAUDE.md' | wc -c)\" = \"\$(tr -cd '\n' < '$HG2/.claude/CLAUDE.md' | wc -c)\" ] && grep -qF 'BEGIN disciplined-coder' '$HG2/.claude/CLAUDE.md'"
check "줄 끝 유지: 다시 실행해도 그대로다"      "cmp -s '$HG2/after1.md' '$HG2/.claude/CLAUDE.md'"

# --- deps-notice: 함께 쓰는 플러그인 확인 — 매 세션, 없을 때만, 건너뛸 이름은 skip 파일이 정한다 ---
HDN1="$(mktemp -d)"; PDN1="$(mktemp -d)"
OUTDN1a="$(run "$HDN1" "$PDN1")"
HDN2="$(mktemp -d)"; PDN2="$(mktemp -d)"; mkdir -p "$HDN2/.claude/plugins"
printf '{ "version": 2, "plugins": { "superpowers@claude-plugins-official": [ { "scope": "user" } ] } }
' > "$HDN2/.claude/plugins/installed_plugins.json"
OUTDN2="$(run "$HDN2" "$PDN2")"
# 건너뛰기: 관리 디렉터리에 이름 하나를 적어 두고 실행한다.
HDN3="$(mktemp -d)"; PDN3="$(mktemp -d)"; mkdir -p "$HDN3/.claude/disciplined-coder"
printf 'superpowers
' > "$HDN3/.claude/disciplined-coder/plugin-notice.skip"
OUTDN3="$(run "$HDN3" "$PDN3")"
# skip 은 적힌 이름만 잠재운다. 다른 이름을 적어 두고도 알림이 그대로 나오는지 따로 본다 —
# 이 단언이 없으면 skip 파일이 있기만 하면 통째로 조용해지는 구현도 초록으로 지나간다.
HDN4="$(mktemp -d)"; PDN4="$(mktemp -d)"; mkdir -p "$HDN4/.claude/disciplined-coder"
printf 'not-a-dependency
' > "$HDN4/.claude/disciplined-coder/plugin-notice.skip"
OUTDN4="$(run "$HDN4" "$PDN4")"
echo "[deps-notice] 함께 쓰는 플러그인 알림"
check "없으면 superpowers 를 알린다"       "printf '%s' \"\$OUTDN1a\" | grep -qF 'superpowers@claude-plugins-official'"
# superpowers 는 공식 마켓플레이스라 추가 명령이 없다. 목록의 '-' 가 실제로 그 줄을 뺐는지 본다.
check "superpowers 는 마켓플레이스 추가가 없다" "[ \$(printf '%s' \"\$OUTDN1a\" | grep -cF 'claude plugin marketplace add') -eq 0 ]"
check "끄는 방법을 함께 알린다"            "printf '%s' \"\$OUTDN1a\" | grep -qF 'plugin-notice.skip'"
check "깔렸으면 조용하다"                  "! printf '%s' \"\$OUTDN2\" | grep -qF 'claude plugin install'"
check "skip 에 적힌 것은 안 알린다"        "! printf '%s' \"\$OUTDN3\" | grep -qF 'superpowers@claude-plugins-official'"
check "skip 에 없는 것은 그대로 알린다"    "printf '%s' \"\$OUTDN4\" | grep -qF 'superpowers@claude-plugins-official'"

# --- handoff-lint: 남은 핸드오프를 세션 시작에 알리고, 머리의 유예 날짜가 지나지 않았으면 조용하다 ---
# CLAUDE.md 의 문서 타입 표가 이 린트를 핸드오프 타입의 강제 장치로 적는다. 글자가 아니라 동작으로 본다.
HHO="$(mktemp -d)"; PHO="$(mktemp -d)"
printf '<!-- handoff-keep-until: 2999-12-31 -->\n# 인계\n' > "$PHO/HANDOFF-later.md"
printf '<!-- handoff-keep-until: 2000-01-01 -->\n# 인계\n' > "$PHO/HANDOFF-expired.md"
printf '# 인계\n' > "$PHO/HANDOFF-plain.md"
OUTHO="$(run "$HHO" "$PHO")"
echo "[handoff-lint] 핸드오프 잔존 린트"
check "유예 날짜가 남았으면 안 알린다"   "! printf '%s' \"\$OUTHO\" | grep -qF 'HANDOFF-later.md'"
check "유예 날짜가 지났으면 알린다"      "printf '%s' \"\$OUTHO\" | grep -qF 'HANDOFF-expired.md'"
check "유예 표시가 없으면 알린다"        "printf '%s' \"\$OUTHO\" | grep -qF 'HANDOFF-plain.md'"

# --- worktree-docs: 워크트리에 커밋하지 않은 설계·기록이 있으면 브랜치 이름과 함께 알리고, 없으면 조용하다 ---
HWT="$(mktemp -d)"; PWT="$(mktemp -d)"; WTX="$(mktemp -d)/side"
( cd "$PWT" && git init -q -b main && git -c user.name=t -c user.email=t@t commit -q --allow-empty -m init \
  && git worktree add -q -b side-work "$WTX" ) >/dev/null 2>&1
OUTWT0="$(run "$HWT" "$PWT")"
mkdir -p "$WTX/docs/superpowers/specs"; printf '# 초안\n' > "$WTX/docs/superpowers/specs/x-design.md"
OUTWT1="$(run "$HWT" "$PWT")"
echo "[worktree-docs] 워크트리 미커밋 설계·기록 알림"
check "남은 것이 없으면 조용하다"          "! printf '%s' \"\$OUTWT0\" | grep -qF '워크트리에 남아 있다'"
check "다른 워크트리의 미커밋 spec 을 알린다" "printf '%s' \"\$OUTWT1\" | grep -qF 'side-work(1개)'"

echo "[파이썬 고르기 — 한 프로세스에서 한 번만 찾고 윈도우는 python 이 먼저다]"
# 윈도우의 python3 은 스토어 안내판일 수 있어 먼저 부르면 실패하는 데만 프로세스를 쓴다. 맥·리눅스는
# python 이 없거나 파이썬 2 일 수 있어 python3 이 먼저다. 둘 다 부르는 이름을 기록하는 가짜로 본다 —
# 찾기 한 번과 실행 두 번이면 같은 이름이 세 번 적힌다.
PSH="$TEST_TMP/py-shim"; mkdir -p "$PSH"; PLOG="$TEST_TMP/py.log"
for pn in python python3; do printf '#!/usr/bin/env bash\necho %s >> "%s"\nexit 0\n' "$pn" "$PLOG" > "$PSH/$pn"; done
chmod +x "$PSH"/*
py_probe() {  # $1=OSTYPE → 불린 이름을 차례로
  : > "$PLOG"
  ( PATH="$PSH:$PATH"; OSTYPE="$1"; unset _JSON_PY; . "$2"; json_run x; json_run y ) >/dev/null 2>&1 || true
  tr '\n' ' ' < "$PLOG"
}
check "윈도우는 python 을 먼저 고르고 한 번만 찾는다" "[ \"\$(py_probe msys '$HERE/scripts/_json_valid.sh')\" = 'python python python ' ]"
check "맥·리눅스는 python3 을 먼저 고르고 한 번만 찾는다" "[ \"\$(py_probe linux-gnu '$HERE/scripts/_json_valid.sh')\" = 'python3 python3 python3 ' ]"

echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
