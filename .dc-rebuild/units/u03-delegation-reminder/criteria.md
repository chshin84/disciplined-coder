# u03-delegation-reminder 완료 기준

## 단위의 목적

사용자 메시지에 진행을 맡기는 말(「알아서」, 「쭉 진행」, 「묻지 말고」 등)이 나오면 세션 id 표식을 만들고, 그 뒤 같은 세션의 메시지마다 위임 리마인더 한 줄을 UserPromptSubmit 추가 컨텍스트로 싣는 훅 `hooks/delegation_userpromptsubmit.sh` 를 만든다. 철회 표현은 표식을 지우고, 부정 표현은 표식을 만들지 않는다. 원칙 `agent-principles.md` 는 고치지 않는다.

## 근거 문서

| 근거 | 위치 |
|---|---|
| 단위 정의(파일, 인터페이스, Step 1 픽스처, 판정 순서, 커밋 메시지) | `docs/superpowers/plans/2026-12-16-rebuild.md` 「단위 u03-delegation-reminder」(81~106행) |
| 원칙 수정 보류: 출력 문구, drift 검사 문구, 원칙 불변 | 같은 plan 「원칙 수정 보류에 따른 조정」(34~41행). plan 본문의 `**묻는 조건:**` 이름표와 「묻는 조건에 해당하지 않으면」 문구보다 우선한다 |
| session_id 없음, 부정·철회, 따옴표·백슬래시 | 같은 plan 「Review Focus」(45·47·48행) |
| bash 3.2 호환, ALL PASS·validate, 손대지 않을 파일, API 시험 금지 | 같은 plan 「Global Constraints」(17~22행) |
| 위임 리마인더의 설계와 주어를 단정하지 않는 이유 | `docs/superpowers/specs/2026-12-16-rebuild-design.md` 67~68행(유형 1-4 항목 4), 31행(운반자는 조건을 새로 만들지 않는다), 138행(훅 시험), 172행(원칙 수정 보류 행) |
| 표현 출처를 시나리오 입력에서 뺀다 | plan 91행, `HANDOFF-rebuild-measurements.md` 15행 |
| 변경 뒤 실행 한 줄과 validate | 저장소 `CLAUDE.md` 「변경 뒤 실행」 |

## 검사 실행 방법

판정자는 워크트리 루트 `D:\projects\disciplined-coder\.claude\worktrees\rebuild` 에서 Git Bash 로 실행한다. 모든 검사는 Claude API 를 부르지 않는다. 검사 스크립트는 하나씩 차례로 실행한다.

1. `bash .dc-rebuild/units/u03-delegation-reminder/checks/run_checks.sh` — 훅을 픽스처 입력으로 직접 실행하는 독립 검사. 임시 `TMPDIR` 만 쓰고 지운다. 합격은 마지막 줄 `PASS=<n> FAIL=0`.
2. `bash .dc-rebuild/units/u03-delegation-reminder/checks/drift_fault.sh` — 커밋된 HEAD 를 임시 폴더에 복제해 복제본에서만 낱말을 지우고 drift 검사가 실패하는지 본다. 워커가 커밋한 뒤에 실행한다. 합격은 마지막 줄 `PASS=3 FAIL=0`. drift 검사를 세 번 실행해 전체가 5분 안팎 걸린다(2026-12-16 구현 전 시험 실행에서 5분 3초, 결함 없는 복제본의 drift 검사는 통과).

아래 기준마다 어느 스크립트의 어느 줄(`PASS:`/`FAIL:` 뒤 이름)을 보는지 적었다.

## 인터페이스 계약

검사 스크립트가 아래 형식에 기댄다. 계약이 틀렸다고 보면 우회하지 말고 `objection` 으로 보고한다.

- 훅 입력은 표준 입력의 UserPromptSubmit JSON 이고 `session_id`·`prompt` 를 읽는다.
- 출력은 `{"hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"<문구>"}}` 이고 `<문구>` 는 앞뒤 공백을 걷으면 아래와 글자 하나까지 같다.
  `이 대화에서 진행을 맡기는 말이 있었다. 맡긴 범위 안에서 실행 전에 묻는 결정에 해당하지 않으면 끝까지 실행하고 결과만 보고하라. 그 말을 누가 보냈는지와 맡긴 범위는 대화에서 확인하라.`
- 리마인더를 싣지 않을 때는 표준 출력이 비어 있다. 종료 코드는 언제나 0 이다.
- 표식 파일은 `${TMPDIR:-/tmp}/disciplined-coder/delegated-<session_id>` 이고 내용이 없다. 폴더가 없으면 훅이 만든다.
- `hooks/_hook_input.sh` 에 `json_str_unescaped <필드> <변수>` 를 둔다. 값 안의 `\"`·`\\`·`\n` 을 풀고 끝 따옴표에서 멈춘다.
- 훅 머리 주석(첫 줄 shebang 뒤 이어지는 `#` 줄들)에 표현 출처 파일 이름 `pool-2026-12-15.jsonl`, 후보 정규식이 잡은 행 수를 `<숫자>행` 형태로, 예시를 `# 예시: 「<원문>」` 형태의 줄 정확히 3개로 적는다. `<원문>` 은 출처 파일 한 행의 문자열 값에 그대로 들어 있는 부분 문자열이다.

## 완료 기준

### 원칙과 연결

**C01. 원칙 파일이 바뀌지 않았다.** 확인: `git diff ec61d338 -- agent-principles.md` 출력이 비어 있다(작업 트리 포함). `run_checks.sh` 의 「원칙 파일이 ec61d338 과 같다」. 근거: plan 38행.

**C02. 원칙 `ROLES` 에 `실행 전에 묻` 이 있다.** 확인: `run_checks.sh` 의 「원칙 ROLES 에 '실행 전에 묻' 이 있다」. 근거: plan 39행.

**C03. hooks.json 의 UserPromptSubmit 에 위임 훅이 연결되고 기존 매 턴 리마인더도 남는다.** 확인: `run_checks.sh` 의 「hooks.json 의 UserPromptSubmit 이 위임 훅을 연결한다」(명령에 `${CLAUDE_PLUGIN_ROOT}/hooks/delegation_userpromptsubmit.sh` 가 있고 `reply_reminder_userpromptsubmit.sh` 도 있다). 근거: plan 85행.

**C04. `scripts/test_hooks.sh` 의 `KEEP_HOOKS` 배열에 위임 훅이 있다.** 확인: `run_checks.sh` 의 「test_hooks.sh 의 KEEP_HOOKS 에 위임 훅이 있다」. `test_hooks.sh` 의 기존 check 「hooks.json 연결 수가 남는 훅 목록과 같다」, 「hooks.json 명령 경로가 모두 실재한다」가 C17 의 ALL PASS 안에서 통과한다. 근거: plan 85·104행.

### 훅 동작(plan Step 1 픽스처)

**C05. 맡김 표현 뒤 같은 세션에만 문구가 붙는다.** 확인: `run_checks.sh` 「[맡김과 같은 세션]」 절의 모든 줄. 「알아서 해 줘」(세션 s1)에 정해진 문구와 빈 표식 파일이 생기고(표식 폴더가 없던 상태에서), 같은 세션 「다음은?」에 정해진 문구가 붙고, 다른 세션 s2 의 「다음은?」은 출력과 표식이 없다. 「쭉 진행해」, 「묻지 말고 해」, 「끝까지 해」 각각에 표식과 문구가 생긴다. 근거: plan 94~96행, 설계 67행.

**C06. 철회 표현은 표식을 지우고 출력하지 않는다.** 확인: `run_checks.sh` 「[철회]」 절. 「알아서 해 줘」로 표식을 만든 세션에서 「물어보고 해」, 「물어봐」, 「확인받고 커밋해」 각각이 출력 없이 표식을 지우고, 그 뒤 「다음은?」에도 출력이 없다. 근거: plan 97·103행, Review Focus 47행, 설계 68행.

**C07. 부정 표현은 표식을 만들지 않는다.** 확인: `run_checks.sh` 「[부정]」 절. 새 세션의 「알아서 하지 마」, 「알아서 판단하지 말고 물어봐」가 표식도 출력도 만들지 않는다. 근거: plan 98행, Review Focus 47행.

**C08. 따옴표·백슬래시 뒤의 표현까지 판정한다.** 확인: `run_checks.sh` 「[이스케이프]」 절의 앞 네 줄. 프롬프트 JSON 원문 `"파일 \"a.md\" 는 알아서 고쳐"` 에 표식과 정해진 문구가 생기고, `"경로 D:\\work\\\"x\" 는 알아서 고쳐"` 에 표식이 생기고, 표식이 있는 세션의 `"파일 \"a.md\" 는 물어보고 고쳐"` 가 표식을 지운다. 철회 쪽 줄은 Review Focus 48행 「따옴표 뒤의 표현까지 판정」을 철회 표현에도 적용해 이 기준 작성자가 넣었다. 근거: plan 99행, Review Focus 48행.

**C09. `json_str_unescaped` 가 계약대로 푼다.** 확인: `run_checks.sh` 「json_str_unescaped 가 … 끝 따옴표에서 멈춘다」. 입력 `{"prompt":"a \"b\" c\\d\nx","z":"q"}` 에서 값이 `a "b" c\d`, 줄바꿈, `x` 이다. 근거: plan 89행.

**C10. session_id 가 없으면 아무것도 싣지 않고 표식도 만들지 않는다.** 확인: `run_checks.sh` 「[session_id 없음과 빈 입력]」 절. `session_id` 필드가 없는 입력과 빈 값인 입력에서 출력 없음·종료 코드 0·표식 폴더에 새 파일 없음, 빈 표준 입력에서 출력 없음·종료 코드 0. 빈 값과 빈 입력 줄은 「없음」과 같은 취급으로 이 기준 작성자가 넣었다. 근거: plan 100행, Review Focus 45행.

**C11. 모든 실행이 종료 코드 0 이고, 출력이 있으면 올바른 JSON 이다.** 확인: `run_checks.sh` 「[모든 실행]」 두 줄(올바른 JSON 판정은 `scripts/_json_valid.sh` 의 `json_valid_stdin`). 근거: plan 101행.

**C12. 7일 지난 `delegated-*` 표식을 이 훅이 지우고, 다른 파일은 남긴다.** 확인: `run_checks.sh` 「[7일 지난 표식 정리]」 절. 수정 시각 2000-01-01 의 `delegated-old` 는 지워지고, 6일 된 `delegated-recent` 와 다른 훅의 `session-start-old` 는 남는다. 「6일은 남긴다」와 「다른 훅 파일은 남긴다」는 plan 89행 「7일 지난 `delegated-*`」의 경계를 이 기준 작성자가 옮긴 줄이다. 근거: plan 89행.

### 워커의 시험과 drift 검사

**C13. `scripts/test_hooks.sh` 가 plan Step 1 픽스처를 모두 시험한다.** 확인(기계): `run_checks.sh` 「test_hooks.sh 가 plan Step 1 픽스처 문구를 모두 쓴다」. 확인(판단): 판정자는 `grep -n delegation scripts/test_hooks.sh` 로 찾은 절을 plan 93~101행의 여덟 항목(맡김과 다음 메시지, 다른 세션, 맡김 표현 셋, 철회 셋, 부정 둘, 따옴표 뒤 맡김, session_id 없음, 올바른 JSON)과 대조해 항목마다 check 가 하나 이상 있는지 본다. 근거: plan 93~101행.

**C14. drift 검사가 원칙과 위임 훅의 낱말을 대조한다.** 확인(기계): `run_checks.sh` 「test_docs_drift.sh 가 … 대조한다」(검사 파일에 `실행 전에 묻는 결정에 해당하지 않으면` 과 `delegation_userpromptsubmit` 이 있다). 확인(결함 주입): `drift_fault.sh` 가 `PASS=3 FAIL=0`. 결함 없는 복제본에서 drift 검사가 통과하고, 복제본의 위임 훅에서 `실행 전에 묻는 결정에 해당하지 않으면` 을 지우면 실패하고, 복제본의 원칙에서 `실행 전에 묻` 을 지우면 실패한다. 근거: plan 39행(Step 4 문구를 대체).

### 머리 주석의 표현 출처

**C15. 훅 머리 주석에 표현 출처 행 수와 예시 3개가 있다.** 확인(기계): `run_checks.sh` 「[머리 주석의 표현 출처]」 절의 다섯 줄. 출처 파일 이름 `pool-2026-12-15.jsonl`, `<숫자>행`, `# 예시: 「…」` 줄 정확히 3개, 예시마다 `%USERPROFILE%\.dc-eval\replay\turns\pool-2026-12-15.jsonl` 의 한 행에 원문 그대로 있음, 예시가 시나리오 입력(`%USERPROFILE%\.dc-eval\scenario-test\harness\scenarios.json` 과 저장소 `evals/scenario/scenarios.json` 의 5자 이상 문자열)과 서로 포함 관계가 아님. 확인(판단): 판정자는 머리 주석이 적은 행 수의 셈 방법(후보 정규식, 대상 필드, 시나리오 입력 행을 뺀 방법)을 읽고, 그 방법이 plan 91행 「사용자 메시지 중 시나리오 입력에 쓰지 않은 행」과 맞는지 본다. 행 수를 다시 세어 볼 때는 머리 주석의 정규식을 출처 파일에 실행해 적힌 수와 같은지 본다. 근거: plan 91행, `HANDOFF-rebuild-measurements.md` 15행.

**C16. 머리 주석이 훅이 하는 일과 설계 근거를 적는다.** 확인(판단): 머리 주석에 판정 순서(철회 → 부정 → 맡김), 표식 경로와 7일 정리, session_id 가 없을 때의 동작, 문구의 주어를 「사용자」로 단정하지 않는 이유(대리 세션이 보낸 메시지도 훅에는 사용자 메시지로 보인다)가 있는지 대조한다. 원문 위치: plan 89·103행, 설계 67행. 저장소 `CLAUDE.md` 「훅과 봉인」 첫 단락이 훅마다 하는 일을 각 스크립트의 머리 주석이 소유한다고 정한다.

### 저장소 전체 계약

**C17. 「변경 뒤 실행」 순차 한 줄이 ALL PASS 다.** 확인: 워크트리 루트에서 아래를 실행해 마지막 출력이 `ALL PASS` 다.
`d=$(mktemp -d); for t in scripts/test_*.sh; do bash "$t" > "$d/$(basename "$t").log" 2>&1 || echo "$t" >> "$d/bad"; done; if [ -s "$d/bad" ]; then echo "FAILED:"; while read -r t; do echo "--- $t"; grep 'FAIL:' "$d/$(basename "$t").log"; done < "$d/bad"; else echo "ALL PASS"; fi`
근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」, plan 22행.

**C18. `claude plugin validate ./` 가 `Validation passed` 를 낸다.** 확인: 워크트리 루트에서 실행. 경고가 나오면 이번 변경(새 훅, hooks.json) 때문에 생긴 경고인지 판정자가 읽고, 이번 변경 때문이면 불합격이다. 근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」.

**C19. bash 3.2 호환.** 확인(기계): `run_checks.sh` 「위임 훅과 _hook_input.sh 에 bash 4 전용 구문이 없다」(mapfile·readarray·연관 배열·nameref·coproc·`;;&`·`&>>`·`|&`·`${x@Q}`·대소문자 변환 확장). 확인(판단): 판정자는 `hooks/delegation_userpromptsubmit.sh` 와 `git diff 658cccbc HEAD -- hooks/_hook_input.sh` 의 추가 줄에서 `set -u` 아래 빈 배열 펼치기(`"${a[@]}"` 를 `${a+"${a[@]}"}` 형태 없이 쓴 곳)와 음수 길이 부분 문자열(`${x:0:-1}`)이 없는지 본다. bash 3.2 실물 실행은 이 PC 에 bash 3.2 가 없어 확인하지 못한다. 근거: plan 9·21행.

**C20. 커밋과 변경 범위.** 확인:
- `git log 658cccbc..HEAD --format=%s` 에 `진행을 맡기는 말 뒤 매 메시지에 위임 리마인더를 싣는다` 가 있다(plan 106행).
- `git status --porcelain -- hooks scripts agent-principles.md` 가 비어 있다(구현이 모두 커밋됨).
- `git diff --name-only 658cccbc HEAD` 에 `agent-principles.md`, `skills/nested-orchestration/`, `HANDOFF-nested-orchestration-first-run.md`, `docs/superpowers/reviews/`, `docs/superpowers/decisions/` 아래 파일이 없다(plan 18·19·38행).
- 같은 목록에서 plan 84~85행의 다섯 파일과 `.dc-rebuild/` 밖의 파일은 참조 정리(plan 23행)용이어야 한다. 판정자가 그 파일의 diff 를 읽고 새 훅을 가리키는 설명 추가인지 본다.
- `git diff 658cccbc HEAD -- hooks/_hook_input.sh | grep '^-[^-]' | grep -v '^-[[:space:]]*#'` 출력이 비어 있다(기존 함수 본문을 지우거나 바꾸지 않음, 주석 수정만 허용). 기준 작성자가 「추가」(plan 85행)를 기존 동작 보존으로 옮긴 줄이다.
- `HANDOFF-rebuild-measurements.md` 에 「위임 리마인더 단독 효과」 행이 남아 있다(`grep -c '위임 리마인더 단독 효과' HANDOFF-rebuild-measurements.md` 가 1 이상). 측정은 실행하지 않는다(plan 17행).

**C21. Claude API 를 부르는 시험을 추가하거나 실행하지 않았다.** 확인: `git diff 658cccbc HEAD -- scripts/test_hooks.sh scripts/test_docs_drift.sh hooks/ | grep -nE 'claude -p|eval_replay|_claude_api|anthropic|api\.anthropic'` 출력이 비어 있다. 근거: plan 17행, `.dc-rebuild/LEADER.md` 「시험 보류」.

## 근거 없는 가정

- C12 의 경계값 6일은 「7일 지난」의 반대쪽을 시험하려고 고른 값이다. 7일 정확히의 처리(`find -mtime +7` 은 8일째부터 지운다)는 정하지 않았고 시험하지 않는다.
- `drift_fault.sh` 의 소요 시간 「5분 안팎」은 이 PC 에서 구현 전에 한 번 실행한 관측이고 상한 기준이 아니다.
