#!/usr/bin/env bash
# 공유: CLAUDE.md류 파일에 BEGIN/END 관리블록을 멱등 주입한다.
# Usage: managed_block_inject <target_file> <begin_mark> <end_mark>   (본문은 stdin)
# strip 대상은 '마커 줄'로만 한정한다 — 본문 줄은 어떤 경우에도 지우지 않는다.
#   (1) 완결 영역(여는 마커..닫는 마커)은 본문째 전부 제거. 여러 개면 모두.
#       여는 마커는 begin 또는 과거 실행이 남긴 고아 무해화 주석(자리를 바꾼 BEGIN)이다.
#   (2) 닫는 마커가 없는 여는 마커는 '그 줄만' 제거하고 경고. 뒤 내용은 사용자 것일 수 있어 보존.
#   (3) 영역 밖에 남은 짝 없는 닫는 마커도 제거.
# 본문 줄을 지우지 않는 이유: 본문에 빈 줄이 포함될 수 있어 '본문과 같은 줄 제거'는 사용자 파일의 빈 줄을 전멸시킨다.
# 이름표. 이 값은 사람이 읽는 메시지에만 쓰이고 동작에는 쓰이지 않는다 — 마커는 함수 인자로 들어오고
# 락 경로는 대상 파일에서 나오므로, 이 값을 바꿔도 갈라지는 것은 stderr 문구와 고아 주석뿐이다.
MANAGED_TAG="disciplined-coder"
# 표준 관리블록 마커. 소비자(scaffold)는 begin/end를 인자로 넘긴다.
MANAGED_BEGIN="# BEGIN $MANAGED_TAG (managed — do not edit)"
MANAGED_END="# END $MANAGED_TAG (managed — do not edit)"
# 고아 주석은 마커 집합의 파생값이라 인자를 늘리지 않고 함수가 모듈 상수를 직접 읽는다(비대칭 의도).
# 새로 쓰지는 않는다 — (2)가 마커 줄을 지우므로 다음 실행에 고아가 남지 않는다. 읽기 전용 하위호환.
MANAGED_ORPHAN="# ($MANAGED_TAG: orphan BEGIN neutralized — END missing)"
# 동시 진입 방지: 이 함수의 대상은 프로젝트마다 공유되는 하나의 ~/.claude/CLAUDE.md이고, SessionStart는
# startup·resume·clear마다 돈다. 창을 둘 이상 동시에 열면 두 프로세스의 read-modify-write가 겹쳐
# 사용자가 손으로 적은 지침이 조각날 수 있다. 그래서 대상 파일마다 락을 잡고 직렬화하며, 임시 파일도
# 결정론적 이름 대신 mktemp로 유일하게 만든다.
# 마커 영역을 걷어내는 awk 프로그램(원본). 주입과 제거가 같은 규칙을 쓰도록 문자열로 떼어 둔다 —
# 두 벌로 두면 한쪽만 고쳐져 '주입은 지우는데 제거는 남기는' 어긋남이 조용히 생긴다.
# 함수로 떼지 않고 문자열로 두는 이유는, 락을 푸는 RETURN 트랩이 중첩 함수 반환에서 먼저 터질 수
# 있어 append 전에 락이 풀리는 조용한 회귀를 만들기 때문이다.
MANAGED_STRIP_AWK='
    { line[NR]=$0; l=$0; sub(/\r$/,"",l); norm[NR]=l }
    END {
      n=NR
      for (i=1;i<=n;i++) del[i]=0
      i=1
      while (i<=n) {
        if (norm[i]==b || norm[i]==o) {
          j=i+1; found=0
          while (j<=n) {
            if (norm[j]==e) { found=j; break }
            if (norm[j]==b || norm[j]==o) { break }
            j++
          }
          if (found) { for (k=i;k<=found;k++) del[k]=1; i=found+1 }
          else { del[i]=1; orphan=1; i++ }
        } else if (norm[i]==e) { del[i]=1; i++ }
        else { i++ }
      }
      for (i=1;i<=n;i++) if (!del[i]) print line[i]
      if (orphan) print "[" tag "] WARNING: " f " has BEGIN but no END — orphan marker line dropped (content preserved)" > "/dev/stderr"
    }
'
# 끝의 빈 줄을 걷어낸다(블록을 뗀 자리에 빈 줄이 쌓이는 것을 막는다).
MANAGED_TRIM_AWK='{ l=$0; sub(/\r$/,"",l); if (l ~ /[^ \t]/) last=NR; line[NR]=$0 } END { for (i=1;i<=last;i++) print line[i] }'

# 락을 잡는다. 잡으면 그 락의 주인 토큰을 stdout으로 돌려주고, 푸는 것은 managed_block_unlock 이
# 그 토큰을 받아 맡는다. 죽은 프로세스가 남긴 락에 영원히 갇히지 않도록 한 락이 10초를 넘게 잡혀
# 있으면 빼앗고 경고한다. 잡는 코드를 이 함수 한 곳에 두는 이유는 호출자가 둘이라
# 한쪽만 고치면 옛 갈래가 남기 때문이다.
#
# **주인 토큰을 두는 이유는 빼앗긴 옛 주인이 새 주인의 락을 지우기 때문이다.** 토큰이 없으면 푸는
# 쪽은 경로만 보고 지운다. 그래서 낡았다고 락을 빼앗긴 프로세스가 제 일을 마치며 unlock 을 부르면,
# 그새 새로 들어온 쪽의 락이 사라져 임계 구역에 둘이 함께 들어간다. 잡을 때 자기만 아는 토큰을
# 락 안에 적어 두고, 풀 때 그 토큰이 아직 자기 것일 때만 지운다.
#
# **총 대기에 상한을 두는 이유는 못 잡는 사유가 사라지지 않는 환경이 있기 때문이다.** 홈에 쓸 수
# 없거나(권한), 같은 이름의 파일이 놓여 있으면 mkdir 이 늘 실패해 이 반복문이 끝나지 않는다. 이
# 함수는 SessionStart 훅 안에서 도므로 그대로 두면 세션 시작이 멈춘 채 끝나지 않고, 사용자에게는
# 원인도 안 뜬다. 상한을 넘으면 사유와 경로를 알리고 실패로 돌아간다 — 호출자는 파일을 안 고친다.
#
# 함께 들어가는 것을 막는 장치가 둘이고, 하나만으로는 여럿이 함께 들어간다.
#   첫째, 빼앗기를 이름 바꾸기 한 걸음으로 한다. 같은 경로를 옮기는 것은 한 프로세스만 성공하므로
#   빼앗는 쪽이 여럿이어도 임계 구역에는 하나만 들어간다. 지우고 다시 잡는 두 걸음으로 하면 그
#   사이에 남이 끼어들어 둘 다 자기가 주인이라고 여긴다.
#   둘째, 빼앗을지를 내가 기다린 시간이 아니라 그 락이 잡혀 있던 시간으로 정한다. 잡는 쪽이 잡은
#   시각을 락 안에 적어 두고, 기다리는 쪽은 그 시각을 읽어 나이를 확인한다. 내가 기다린 시간으로 세면
#   10초를 채운 쪽이 그새 새로 들어온 사람의 락까지 빼앗는다 — 락은 바뀌었는데 내 시계만 계속
#   돌기 때문이다.
# 잡은 시각이 없는 락은 표를 남기기 전에 죽었거나 옛 판본이 남긴 것이니 빼앗을 대상으로 본다.
#
# 문지기(`$lock.gate`)를 따로 두는 이유는 나이를 확인하는 것과 빼앗는 것이 갈라져 있으면 그 사이에
# 남이 새로 잡기 때문이다. 재고 빼앗고 잡는 세 걸음을 문지기 안에 함께 넣어 한 번에 하나만
# 하도록 만든다. 문지기는 마이크로초만 잡으므로 오래 잡혀 있으면 잡은 쪽이 죽은 것이고, 그때는
# 30초를 기다린 뒤 치운다.
# 락 나이 상한(초). 락을 잡은 쪽은 awk 두 번과 mv 한 번, 덧붙이기 한 번만 하고 푸므로 이보다 오래
# 잡힌 락은 주인이 죽은 것으로 본다. 10 이라는 값 자체는 경험값이다.
MANAGED_LOCK_STALE_SECONDS=10
MANAGED_GATE_STALE_TICKS=300
# 총 대기 상한. 0.1초 틱이므로 600틱은 60초다. 락 나이 상한(10초)보다 넉넉히 커야 정상적인
# 빼앗기가 이 상한에 먼저 걸리지 않는다.
MANAGED_LOCK_TOTAL_TICKS=600
# 문지기는 `mkdir` 이 아니라 덮어쓰기 금지(noclobber) 리다이렉트로 만든 파일이다. 우분투 26.04 의 mkdir(uutils)은
# 두 프로세스가 동시에 같은 폴더를 만들면 진 쪽에도 성공을 돌려줄 수 있어 둘이 함께 들어간다. bash 의 noclobber 는
# O_EXCL 로 열어 하나만 성공한다. 락 폴더의 mkdir 은 문지기 안에서만 부르므로 이 경쟁이 없다.
managed_gate_enter() { ( set -C; : > "$1" ) 2>/dev/null; }  # $1=문지기 경로
managed_gate_leave() { rm -f "$1" 2>/dev/null || true; }
managed_block_lock() {  # $1=락 디렉터리 경로 → 성공하면 주인 토큰을 stdout으로, 실패하면 리턴 1
  local lock="$1" gate="$1.gate" born now gwait=0 total=0 tok
  # 토큰은 이 호출만 아는 값이다. 프로세스 번호와 시각과 난수를 붙여 같은 PC에서 겹치지 않게 한다.
  tok="$$-$(date +%s 2>/dev/null || echo 0)-${RANDOM:-0}${RANDOM:-0}"
  while :; do
    total=$((total+1))
    if [ "$total" -gt "$MANAGED_LOCK_TOTAL_TICKS" ]; then
      echo "[$MANAGED_TAG] ERROR: 락을 잡지 못했다 — $lock (부모 디렉터리에 쓸 수 있는지, 같은 이름의 파일이 있는지 보라). 이 파일은 고치지 않는다." >&2
      return 1
    fi
    if managed_gate_enter "$gate"; then
      gwait=0
      if mkdir "$lock" 2>/dev/null; then
        printf '%s\n' "$(date +%s 2>/dev/null || echo 0)" 2>/dev/null > "$lock/heldsince" || true
        printf '%s\n' "$tok" 2>/dev/null > "$lock/owner" || true
        managed_gate_leave "$gate"
        printf '%s\n' "$tok"
        return 0
      fi
      born="$(cat "$lock/heldsince" 2>/dev/null || true)"
      now="$(date +%s 2>/dev/null || echo 0)"
      if [ -z "$born" ] || [ "$((now - born))" -ge "$MANAGED_LOCK_STALE_SECONDS" ]; then
        echo "[$MANAGED_TAG] WARNING: stale lock at $lock — 오래 잡혀 있어 빼앗는다" >&2
        rm -rf "$lock" 2>/dev/null || true
        managed_gate_leave "$gate"
        continue
      fi
      managed_gate_leave "$gate"
    else
      gwait=$((gwait+1))
      if [ "$gwait" -gt "$MANAGED_GATE_STALE_TICKS" ]; then
        echo "[$MANAGED_TAG] WARNING: stale gate at $gate — 30s 대기 후 치운다" >&2
        rm -rf "$gate" 2>/dev/null || true
        gwait=0
      fi
    fi
    sleep 0.1
  done
}

# 락을 푼다. 안에 잡은 시각과 주인 토큰이 들어 있어 rmdir 로는 안 지워진다.
# **자기 것일 때만 지운다.** 토큰이 다르면 그 사이에 락을 빼앗기고 남이 새로 잡은 것이므로, 지우면
# 남을 임계 구역에 혼자 두는 것이 아니라 둘로 만든다. 토큰을 안 받았으면(옛 호출 형태) 아무것도
# 하지 않는다 — 주인인지 알 수 없는 락을 지우는 것이 이 함수가 막으려는 바로 그 일이다.
# 주인 확인과 삭제는 잡는 쪽과 같은 문지기 안에서 한다. 밖에서 지우면 `heldsince` 만 먼저 지워진 순간을
# 기다리는 쪽이 잡은 시각 없는 락으로 읽어 빼앗고, 늦게 끝난 삭제가 새 주인의 락까지 지운다.
# 5초 안에 문지기를 못 잡으면 락을 남기고 돌아간다. 남은 락은 나이 상한이 지나면 다음 쪽이 치운다.
managed_block_unlock() {  # $1=락 디렉터리 경로, $2=managed_block_lock 이 준 토큰
  local lock="${1:-}" tok="${2:-}" cur n=0
  [ -n "$lock" ] || return 0
  [ -n "$tok" ] || return 0
  until managed_gate_enter "$lock.gate"; do
    n=$((n+1))
    [ "$n" -lt 100 ] || return 0
    sleep 0.05
  done
  cur="$(cat "$lock/owner" 2>/dev/null || true)"
  if [ "$cur" = "$tok" ]; then rm -rf "$lock" 2>/dev/null || true; fi
  managed_gate_leave "$lock.gate"
  return 0
}

# 관리블록을 걷어내기만 한다(본문을 다시 넣지 않는다). 없앤 기능이 남긴 고아 블록 정리용.
# 걷어내기는 마커 사이를 통째로 버리므로, 사람이 그 안에 끼워 넣은 줄도 함께 사라진다. 그 파일은
# git 밖일 수 있어 사본이 유일한 복구 수단이다 — 그래서 사본 경로를 인자로 받아 여기서 직접 뜨고,
# 못 뜨면 아예 걷어내지 않는다(호출자가 기억하게 두지 않으려고 함수 안에 둔다).
# 리턴: 0=걷어냄, 1=대상이 없어 아무것도 안 함, 2=사본을 못 떠서 걷어내지 않음,
#       3=락을 못 잡아 걷어내지 않음, 4=변환이 실패해 원본을 그대로 두었음.
# 호출은 반드시 `|| rc=$?`로 감싼다(set -e).
# 마커는 줄 전체가 같을 때만 블록으로 본다(줄 끝 CR 허용). 문장 안에 마커를 인용만 한 파일은 걷어낼 것이
# 없으므로 사본도 뜨지 않고 알리지도 않는다 — 부분 일치로 보면 매 세션 사본이 쌓이고 거짓 알림이 뜬다.
managed_block_remove() {
  local uc="$1" begin="$2" end="$3" bk="${4:-}" tmp norm lock tok
  managed_block_backup=""
  [ -f "$uc" ] || return 1
  grep -qxF -e "$begin" -e "$begin"$'\r' "$uc" 2>/dev/null || return 1
  if [ -n "$bk" ]; then
    if ! mkdir -p "$(dirname "$bk")" 2>/dev/null || ! cp "$uc" "$bk" 2>/dev/null; then
      return 2
    fi
    managed_block_backup="$bk"
  fi
  lock="$uc.lock"
  tok="$(managed_block_lock "$lock")" || return 3
  tmp="$(mktemp "$uc.XXXXXX")"; norm="$(mktemp "$uc.XXXXXX")"
  trap 'rm -f "$tmp" "$norm"; managed_block_unlock "$lock" "$tok"' RETURN
  # 두 변환의 종료 코드를 각각 본다. 앞이 실패한 채로 넘어가면 빈 임시 파일이 원본을 덮어,
  # 사람이 적은 줄이 사라진다.
  awk -v b="$begin" -v e="$end" -v o="$MANAGED_ORPHAN" -v f="$uc" -v tag="$MANAGED_TAG" "$MANAGED_STRIP_AWK" "$uc" > "$tmp" || return 4
  awk "$MANAGED_TRIM_AWK" "$tmp" > "$norm" || return 4
  # 줄 끝은 주입과 같은 규칙이다. Git Bash 의 awk 는 읽을 때 줄 끝 CR 을 떼므로 원본이 CRLF 이면 다시 붙인다.
  # CR 이 있는지는 grep 이 아니라 tr 로 본다. Git Bash 의 grep 도 줄 끝 CR 을 떼고 읽어 CRLF 파일을 놓친다.
  if [ -n "$(tr -cd '\r' < "$uc" 2>/dev/null | head -c 1)" ]; then
    awk '{ sub(/\r$/, ""); printf "%s\r\n", $0 }' "$norm" > "$tmp" && cat "$tmp" > "$norm" || return 4
  fi
  # 내용이 그대로면 고친 것이 없다. 떠 둔 사본을 치우고 아무것도 안 한 것으로 돌아간다.
  if cmp -s "$norm" "$uc"; then
    if [ -n "$managed_block_backup" ]; then rm -f "$managed_block_backup"; managed_block_backup=""; fi
    return 1
  fi
  mv "$norm" "$uc" || return 4
  return 0
}

# 리턴: 0=넣었거나 이미 같다, 1=락을 못 잡아 아무것도 안 함, 2=변환이 실패해 원본을 그대로 두었음,
#       3=블록 안 줄이 기대 본문과 다른데 사본을 뜨지 못해 그대로 두었음.
# 락을 못 잡았으면 파일을 건드리지 않고 물러난다 — 반쪽만 쓴 관리블록을 남기는 것보다 안 쓰는
# 것이 낫고, 못 썼다는 사실은 managed_block_lock 이 stderr 로 알린다. 호출자가 그 stderr 를 stdout 에 합쳐 사용자에게 닿게 한다.
# 사본($4, 생략 가능): 블록 안에 기대 본문과 다른 줄이 있으면 사람이 끼워 넣은 줄일 수 있다. 다시 쓰면 그 줄이
# 사라지고 이 파일은 git 밖이라, 고치기 전에 사본을 뜨고 경로를 managed_block_backup 에 남긴다. 알리는 것은
# 호출자다. 그래서 호출자는 파이프가 아니라 같은 셸에서 이 함수를 부른다(파이프 안의 변수는 돌아오지 않는다).
# 줄 끝: 원본이 CRLF 이면 넣는 줄도 CRLF 로 쓴다. 섞이면 사용자 파일의 줄 끝이 바뀌고 같은지 판정도 어긋난다.
managed_block_inject() {
  local uc="$1" begin="$2" end="$3" bk="${4:-}" body tmp norm lock tok cur rest rest2 eol=$'\n' differs
  managed_block_backup=""
  body="$(cat)"
  [ -e "$uc" ] || : > "$uc"
  # 같은 블록이 하나만 들어 있고 고아 주석도 없으면 손대지 않는다. 매 세션 다시 쓰면 그 사이에
  # 시작하는 다른 창이 블록 없는 파일을 읽을 수 있고, 락과 임시 파일에 프로세스 열 개 남짓이 든다.
  # 마커는 줄 전체로 견준다. CR 은 걷고 견준다.
  cur="$(<"$uc")"
  if [[ $cur == *$'\r\n'* ]]; then eol=$'\r\n'; fi
  cur="${cur//$'\r'/}"
  if [[ $'\n'$cur$'\n' == *$'\n'"$begin"$'\n'"$body"$'\n'"$end"$'\n'* ]] && [[ $cur != *"$MANAGED_ORPHAN"* ]]; then
    rest="${cur#*"$begin"}"
    rest2="${cur#*"$end"}"
    [[ $rest != *"$begin"* && $rest2 != *"$end"* ]] && return 0
  fi

  lock="$uc.lock"
  tok="$(managed_block_lock "$lock")" || return 1
  tmp="$(mktemp "$uc.XXXXXX")"; norm="$(mktemp "$uc.XXXXXX")"
  # 중간에 죽어도 임시 파일과 락을 남기지 않는다.
  trap 'rm -f "$tmp" "$norm"; managed_block_unlock "$lock" "$tok"' RETURN
  # 완결된 블록마다 안쪽 줄을 기대 본문과 견준다. 하나라도 다르면 사본을 뜬다.
  differs="$(MB_B="$begin" MB_E="$end" MB_BODY="$body" awk '
    BEGIN { b = ENVIRON["MB_B"]; e = ENVIRON["MB_E"]; body = ENVIRON["MB_BODY"] }
    { l = $0; sub(/\r$/, "", l) }
    inb && l == e { if (txt != body) d = 1; inb = 0; next }
    l == b { inb = 1; txt = ""; first = 1; next }
    inb { txt = (first ? l : txt "\n" l); first = 0 }
    END { if (d) print "diff" }' "$uc")" || return 2
  if [ -n "$differs" ] && [ -n "$bk" ]; then
    if ! mkdir -p "$(dirname "$bk")" 2>/dev/null || ! cp "$uc" "$bk" 2>/dev/null; then return 3; fi
    managed_block_backup="$bk"
  fi
  # 걷어내기와 같은 이유로 두 변환의 종료 코드를 각각 본다.
  awk -v b="$begin" -v e="$end" -v o="$MANAGED_ORPHAN" -v f="$uc" -v tag="$MANAGED_TAG" "$MANAGED_STRIP_AWK" "$uc" > "$tmp" || return 2
  awk "$MANAGED_TRIM_AWK" "$tmp" > "$norm" || return 2
  # Git Bash 의 awk 는 읽을 때 줄 끝 CR 을 떼므로 CRLF 파일이면 남은 줄의 CR 을 다시 붙인다.
  if [ "$eol" != $'\n' ]; then
    awk '{ sub(/\r$/, ""); printf "%s\r\n", $0 }' "$norm" > "$tmp" && cat "$tmp" > "$norm" || return 2
  fi
  # 완성본을 임시 파일에 다 만든 뒤 한 번에 옮긴다. 옮긴 뒤 덧붙이면 그 사이에 블록 없는 파일이 놓인다.
  {
    if [ -s "$norm" ]; then printf '%s' "$eol"; fi
    printf '%s%s' "$begin" "$eol"
    printf '%s%s' "${body//$'\n'/$eol}" "$eol"
    printf '%s%s' "$end" "$eol"
  } >> "$norm" || return 2
  mv "$norm" "$uc" || return 2
}
