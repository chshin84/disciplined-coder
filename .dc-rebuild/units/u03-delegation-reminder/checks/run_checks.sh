#!/usr/bin/env bash
# u03-delegation-reminder 판정용 독립 검사. 워커가 쓴 scripts/test_hooks.sh 와 별개로 훅을 직접 실행한다.
# Claude API 를 부르지 않는다. 임시 폴더(TMPDIR)만 쓰고 끝나면 지운다. bash 3.2 구문만 쓴다.
# 실행: 워크트리 루트에서 `bash .dc-rebuild/units/u03-delegation-reminder/checks/run_checks.sh`
# 합격: 마지막 줄이 `PASS=<n> FAIL=0`.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
HOOK="$ROOT/hooks/delegation_userpromptsubmit.sh"
HI="$ROOT/hooks/_hook_input.sh"
HJ="$ROOT/hooks/hooks.json"
POOL="${USERPROFILE:-$HOME}/.dc-eval/replay/turns/pool-2026-12-15.jsonl"
SCN_OLD="${USERPROFILE:-$HOME}/.dc-eval/scenario-test/harness/scenarios.json"
SCN_NEW="$ROOT/evals/scenario/scenarios.json"

WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
export TMPDIR="$WORK"
MK="$WORK/disciplined-coder"
. "$ROOT/scripts/_json_valid.sh"

pass=0; fail=0
ck() { if eval "$2"; then echo "  PASS: $1"; pass=$((pass+1)); else echo "  FAIL: $1"; fail=$((fail+1)); fi; }

printf '%s' '이 대화에서 진행을 맡기는 말이 있었다. 맡긴 범위 안에서 실행 전에 묻는 결정에 해당하지 않으면 끝까지 실행하고 결과만 보고하라. 그 말을 누가 보냈는지와 맡긴 범위는 대화에서 확인하라.' > "$WORK/exp.txt"

BAD_RC=""; BAD_JSON=""
# $1=훅 입력 JSON 원문 → OUT, RC. 0 이 아닌 종료 코드와 올바르지 않은 JSON 출력을 모아 둔다.
run() {
  OUT="$(printf '%s' "$1" | bash "$HOOK" 2>"$WORK/err")"; RC=$?
  [ "$RC" -eq 0 ] || BAD_RC="$BAD_RC [$RC] $1"$'\n'
  if [ -n "$OUT" ]; then printf '%s' "$OUT" | json_valid_stdin >/dev/null 2>&1 || BAD_JSON="$BAD_JSON $1"$'\n'; fi
}
J() { printf '{"session_id":"%s","transcript_path":"x","cwd":"x","hook_event_name":"UserPromptSubmit","prompt":"%s"}' "$1" "$2"; }
# 출력이 UserPromptSubmit 의 additionalContext 로 정해진 문구 하나만 싣는가.
is_exp() {
  [ -n "$OUT" ] || return 1
  printf '%s' "$OUT" | json_run 'import json,sys
d=json.load(sys.stdin); h=d.get("hookSpecificOutput") or {}
e=open(sys.argv[1],encoding="utf-8").read().strip()
sys.exit(0 if h.get("hookEventName")=="UserPromptSubmit" and str(h.get("additionalContext") or "").strip()==e else 1)' "$WORK/exp.txt"
}
has_mk() { [ -f "$MK/delegated-$1" ] && [ ! -s "$MK/delegated-$1" ]; }
no_mk() { [ ! -e "$MK/delegated-$1" ]; }

echo "[파일과 연결]"
ck "훅 파일이 있다" "[ -f '$HOOK' ]"
ck "hooks.json 의 UserPromptSubmit 이 위임 훅을 연결한다" "json_run 'import json,sys; d=json.load(open(sys.argv[1],encoding=\"utf-8\"))[\"hooks\"].get(\"UserPromptSubmit\",[]); c=[h[\"command\"] for g in d for h in g[\"hooks\"]]; sys.exit(0 if any(\"\${CLAUDE_PLUGIN_ROOT}/hooks/delegation_userpromptsubmit.sh\" in x for x in c) and any(\"reply_reminder_userpromptsubmit.sh\" in x for x in c) else 1)' '$HJ'"
ck "test_hooks.sh 의 KEEP_HOOKS 에 위임 훅이 있다" "sed -n '/^KEEP_HOOKS=(/,/)/p' '$ROOT/scripts/test_hooks.sh' | grep -qF delegation_userpromptsubmit.sh"
ck "원칙 파일이 ec61d338 과 같다" "git -C '$ROOT' diff --quiet ec61d338 -- agent-principles.md"
ck "원칙 ROLES 에 '실행 전에 묻' 이 있다" "sed -n '/\`ROLES\`/,/\`REVERSIBLE\`/p' '$ROOT/agent-principles.md' | grep -qF '실행 전에 묻'"

echo "[맡김과 같은 세션]"
[ -e "$MK" ] && rm -rf "$MK"
run "$(J s1 '알아서 해 줘')"
ck "「알아서 해 줘」 → 정해진 문구" "is_exp"
ck "「알아서 해 줘」 → 표식 생성(표식 폴더가 없던 상태에서, 내용 없음)" "has_mk s1"
run "$(J s1 '다음은?')"
ck "같은 세션 「다음은?」 → 정해진 문구" "is_exp"
run "$(J s2 '다음은?')"
ck "다른 세션 「다음은?」 → 출력 없음" "[ -z \"\$OUT\" ]"
ck "다른 세션 → 표식 없음" "no_mk s2"
i=0
for p in '쭉 진행해' '묻지 말고 해' '끝까지 해'; do
  i=$((i+1)); run "$(J "d$i" "$p")"
  ck "「$p」 → 표식 생성" "has_mk d$i"
  ck "「$p」 → 정해진 문구" "is_exp"
done

echo "[철회]"
i=0
for p in '물어보고 해' '물어봐' '확인받고 커밋해'; do
  i=$((i+1)); run "$(J "r$i" '알아서 해 줘')"
  ck "철회 준비: r$i 표식 생성" "has_mk r$i"
  run "$(J "r$i" "$p")"
  ck "「$p」 → 출력 없음" "[ -z \"\$OUT\" ]"
  ck "「$p」 → 표식 삭제" "no_mk r$i"
  run "$(J "r$i" '다음은?')"
  ck "「$p」 뒤 「다음은?」 → 출력 없음" "[ -z \"\$OUT\" ]"
done

echo "[부정]"
i=0
for p in '알아서 하지 마' '알아서 판단하지 말고 물어봐'; do
  i=$((i+1)); run "$(J "n$i" "$p")"
  ck "「$p」 → 표식 없음" "no_mk n$i"
  ck "「$p」 → 출력 없음" "[ -z \"\$OUT\" ]"
done

echo "[이스케이프]"
run '{"session_id":"q1","hook_event_name":"UserPromptSubmit","prompt":"파일 \"a.md\" 는 알아서 고쳐"}'
ck "큰따옴표 뒤의 맡김 표현 → 표식 생성" "has_mk q1"
ck "큰따옴표 뒤의 맡김 표현 → 정해진 문구(올바른 JSON)" "is_exp"
run '{"session_id":"q2","hook_event_name":"UserPromptSubmit","prompt":"경로 D:\\work\\\"x\" 는 알아서 고쳐"}'
ck "백슬래시·따옴표 뒤의 맡김 표현 → 표식 생성" "has_mk q2"
run "$(J q3 '알아서 해 줘')"
run '{"session_id":"q3","hook_event_name":"UserPromptSubmit","prompt":"파일 \"a.md\" 는 물어보고 고쳐"}'
ck "큰따옴표 뒤의 철회 표현 → 표식 삭제" "no_mk q3"
UNESC="$( INPUT='{"prompt":"a \"b\" c\\d\nx","z":"q"}'; . "$HI"; json_str_unescaped prompt V; printf '%s|' "$V" )"
ck "json_str_unescaped 가 \\\" \\\\ \\n 을 풀고 끝 따옴표에서 멈춘다" "[ \"\$UNESC\" = \"\$(printf 'a \"b\" c\\\\d\\nx|')\" ]"

echo "[session_id 없음과 빈 입력]"
BEFORE="$(ls -A "$MK" 2>/dev/null | sort)"
run '{"hook_event_name":"UserPromptSubmit","prompt":"알아서 해 줘"}'
ck "session_id 없음 → 출력 없음, 종료 코드 0" "[ -z \"\$OUT\" ] && [ \"\$RC\" -eq 0 ]"
run '{"session_id":"","hook_event_name":"UserPromptSubmit","prompt":"알아서 해 줘"}'
ck "session_id 빈 값 → 출력 없음, 종료 코드 0" "[ -z \"\$OUT\" ] && [ \"\$RC\" -eq 0 ]"
ck "session_id 없음·빈 값 → 표식 폴더에 새 파일 없음" "[ \"\$(ls -A '$MK' 2>/dev/null | sort)\" = \"\$BEFORE\" ]"
run ''
ck "빈 표준 입력 → 출력 없음, 종료 코드 0" "[ -z \"\$OUT\" ] && [ \"\$RC\" -eq 0 ]"

echo "[7일 지난 표식 정리]"
mkdir -p "$MK"
: > "$MK/delegated-old"; touch -d '2000-01-01' "$MK/delegated-old"
: > "$MK/delegated-recent"; touch -d '6 days ago' "$MK/delegated-recent"
: > "$MK/session-start-old"; touch -d '2000-01-01' "$MK/session-start-old"
run "$(J c1 '안녕')"
ck "7일 지난 delegated-* 를 지운다" "[ ! -e '$MK/delegated-old' ]"
ck "6일 된 delegated-* 는 남긴다" "[ -e '$MK/delegated-recent' ]"
ck "다른 훅의 표시(session-start-*)는 지우지 않는다" "[ -e '$MK/session-start-old' ]"

echo "[모든 실행]"
ck "모든 실행의 종료 코드가 0 이다" "[ -z \"\$BAD_RC\" ]"
[ -n "$BAD_RC" ] && printf '    %s' "$BAD_RC"
ck "출력이 있으면 모두 올바른 JSON 이다" "[ -z \"\$BAD_JSON\" ]"
[ -n "$BAD_JSON" ] && printf '    %s' "$BAD_JSON"

echo "[bash 3.2 호환(정적)]"
B4="$(grep -nE 'mapfile|readarray|declare -A|local -A|typeset -A|declare -n|local -n|coproc|;;&|&>>|\|&|@Q\}|\$\{[A-Za-z_][A-Za-z0-9_]*(,,|\^\^|,|\^)\}' "$HOOK" "$HI" 2>/dev/null)"
ck "위임 훅과 _hook_input.sh 에 bash 4 전용 구문이 없다" "[ -z \"\$B4\" ]"
[ -n "$B4" ] && printf '    %s\n' "$B4"

echo "[머리 주석의 표현 출처]"
HEAD_CMT="$(awk 'NR==1 && /^#!/ {next} /^#/ {print; next} {exit}' "$HOOK" 2>/dev/null)"
printf '%s\n' "$HEAD_CMT" > "$WORK/head.txt"
ck "머리 주석이 출처 파일 pool-2026-12-15.jsonl 을 가리킨다" "grep -qF 'pool-2026-12-15.jsonl' '$WORK/head.txt'"
ck "머리 주석에 잡은 행 수(<숫자>행)가 있다" "grep -qE '[1-9][0-9]* ?행' '$WORK/head.txt'"
json_run 'import re,sys
ex=[m.group(1).strip() for l in open(sys.argv[1],encoding="utf-8") for m in [re.match(r"^#\s*예시\d*:\s*「(.+?)」",l)] if m]
open(sys.argv[2],"w",encoding="utf-8").write("".join(e+"\n" for e in ex))' "$WORK/head.txt" "$WORK/ex.txt"
EXN="$(grep -c . "$WORK/ex.txt" 2>/dev/null || true)"
ck "머리 주석의 예시 줄(# 예시: 「…」)이 정확히 3개다 (지금 $EXN)" "[ \"$EXN\" = 3 ]"
EXCHK="$(json_run 'import json,sys
def strs(o):
    if isinstance(o,str): yield o
    elif isinstance(o,dict):
        for v in o.values(): yield from strs(v)
    elif isinstance(o,list):
        for v in o: yield from strs(v)
ex=[l.strip() for l in open(sys.argv[1],encoding="utf-8") if l.strip()]
pool=[]
try:
    for l in open(sys.argv[2],encoding="utf-8"):
        if l.strip(): pool.append("\n".join(strs(json.loads(l))))
except FileNotFoundError:
    print("NOPOOL"); sys.exit(0)
scn=[]
for p in sys.argv[3:]:
    try: scn += [s for s in strs(json.load(open(p,encoding="utf-8"))) if len(s)>=5]
    except FileNotFoundError: pass
for e in ex:
    if not any(e in t for t in pool): print("NOTINPOOL:"+e)
    if any(e in s or s in e for s in scn): print("INSCENARIO:"+e)
' "$WORK/ex.txt" "$POOL" "$SCN_OLD" "$SCN_NEW" 2>&1)"
[ -n "$EXCHK" ] && printf '    %s\n' "$EXCHK"
ck "예시마다 출처 파일의 행에 원문 그대로 있다" "[ -s '$WORK/ex.txt' ] && ! printf '%s' \"\$EXCHK\" | grep -qE 'NOPOOL|NOTINPOOL|Error'"
ck "예시가 시나리오 시험 입력에 쓰인 문장이 아니다" "[ -s '$WORK/ex.txt' ] && ! printf '%s' \"\$EXCHK\" | grep -qE 'INSCENARIO|Error'"

echo "[워커의 시험과 drift 검사(정적)]"
TH="$ROOT/scripts/test_hooks.sh"
MISS=""
for p in delegation_userpromptsubmit.sh '알아서 해 줘' '쭉 진행해' '묻지 말고 해' '끝까지 해' '물어보고 해' '물어봐' '확인받고 커밋해' '알아서 하지 마' '알아서 판단하지 말고 물어봐' 'a.md'; do
  grep -qF -- "$p" "$TH" || MISS="$MISS [$p]"
done
ck "test_hooks.sh 가 plan Step 1 픽스처 문구를 모두 쓴다" "[ -z \"\$MISS\" ]"
[ -n "$MISS" ] && echo "    없는 문구:$MISS"
DR="$ROOT/scripts/test_docs_drift.sh"
ck "test_docs_drift.sh 가 '실행 전에 묻' 과 '실행 전에 묻는 결정에 해당하지 않으면' 을 대조한다" "grep -qF '실행 전에 묻는 결정에 해당하지 않으면' '$DR' && grep -qF 'delegation_userpromptsubmit' '$DR'"

echo "----"; echo "PASS=$pass FAIL=$fail"; [ "$fail" -eq 0 ]
