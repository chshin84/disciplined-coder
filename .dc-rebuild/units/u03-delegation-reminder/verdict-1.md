합격

# u03-delegation-reminder 판정 1차

- 판정 대상: 브랜치 `rebuild`, HEAD 47c6dc82(「진행을 맡기는 말 뒤 매 메시지에 위임 리마인더를 싣는다」)
- 판정일: 2026-12-16. 실행 위치: 워크트리 루트, Git Bash. 검사는 하나씩 차례로 실행했고 Claude API 를 부르지 않았다.

## 실행한 검사와 전체 결과

| 검사 | 명령 | 결과 |
|---|---|---|
| 단위 검사 | `bash .dc-rebuild/units/u03-delegation-reminder/checks/run_checks.sh` | `PASS=54 FAIL=0`, 종료 코드 0 |
| 결함 주입 | `bash .dc-rebuild/units/u03-delegation-reminder/checks/drift_fault.sh` | `PASS=3 FAIL=0`, 종료 코드 0, 소요 6분 31초 |
| 변경 뒤 실행 | 저장소 `CLAUDE.md` 「변경 뒤 실행」 순차 한 줄 | `ALL PASS` (test_hooks.sh `PASS=141 FAIL=0`, test_docs_drift.sh `PASS=145 FAIL=0`) |
| 플러그인 검증 | `claude plugin validate ./` | `✔ Validation passed with warnings`, 종료 코드 0 |

## 기준별 판정

**C01 합격.** `git diff ec61d338 -- agent-principles.md | wc -c` 출력 `0`. run_checks `PASS: 원칙 파일이 ec61d338 과 같다`.

**C02 합격.** run_checks `PASS: 원칙 ROLES 에 '실행 전에 묻' 이 있다`.

**C03 합격.** run_checks `PASS: hooks.json 의 UserPromptSubmit 이 위임 훅을 연결한다`. `git diff 658cccbc HEAD -- hooks/hooks.json` 은 `reply_reminder_userpromptsubmit.sh` 항목 뒤에 `bash \"${CLAUDE_PLUGIN_ROOT}/hooks/delegation_userpromptsubmit.sh\"` 항목을 추가만 한다. validate 출력에도 UserPromptSubmit 훅 두 개가 나온다.

**C04 합격.** run_checks `PASS: test_hooks.sh 의 KEEP_HOOKS 에 위임 훅이 있다`. 변경 뒤 실행의 test_hooks.sh 로그에 `PASS: hooks.json 명령 경로가 모두 실재한다`, `PASS: hooks.json 연결 수가 남는 훅 목록과 같다`.

**C05 합격.** run_checks 「[맡김과 같은 세션]」 11줄 모두 PASS(「알아서 해 줘」 문구와 빈 표식, 같은 세션 「다음은?」 문구, 다른 세션 출력·표식 없음, 「쭉 진행해」·「묻지 말고 해」·「끝까지 해」 표식과 문구).

**C06 합격.** run_checks 「[철회]」 12줄 모두 PASS(「물어보고 해」·「물어봐」·「확인받고 커밋해」 각각 출력 없음, 표식 삭제, 뒤 「다음은?」 출력 없음).

**C07 합격.** run_checks 「[부정]」 4줄 모두 PASS(「알아서 하지 마」, 「알아서 판단하지 말고 물어봐」 표식·출력 없음).

**C08 합격.** run_checks 「[이스케이프]」 앞 네 줄 PASS: `큰따옴표 뒤의 맡김 표현 → 표식 생성`, `→ 정해진 문구(올바른 JSON)`, `백슬래시·따옴표 뒤의 맡김 표현 → 표식 생성`, `큰따옴표 뒤의 철회 표현 → 표식 삭제`.

**C09 합격.** run_checks `PASS: json_str_unescaped 가 \" \\ \n 을 풀고 끝 따옴표에서 멈춘다`.

**C10 합격.** run_checks 「[session_id 없음과 빈 입력]」 4줄 PASS(없음, 빈 값, 표식 폴더에 새 파일 없음, 빈 표준 입력).

**C11 합격.** run_checks `PASS: 모든 실행의 종료 코드가 0 이다`, `PASS: 출력이 있으면 모두 올바른 JSON 이다`.

**C12 합격.** run_checks `PASS: 7일 지난 delegated-* 를 지운다`, `PASS: 6일 된 delegated-* 는 남긴다`, `PASS: 다른 훅의 표시(session-start-*)는 지우지 않는다`.

**C13 합격.** 기계: run_checks `PASS: test_hooks.sh 가 plan Step 1 픽스처 문구를 모두 쓴다`. 판단: `git diff 658cccbc HEAD -- scripts/test_hooks.sh` 의 「[delegation …]」 절을 plan 93~101행 여덟 항목과 대조했다. 맡김과 다음 메시지(「알아서 해 줘」 두 check, 「다음은?」 한 check), 다른 세션(출력·표식 없음), 맡김 표현 셋(반복문 세 check), 철회 셋(세 check), 부정 둘(두 check), 따옴표 뒤 맡김(한 check), session_id 없음(출력·종료 코드 0·표식 없음 한 check), 올바른 JSON(`위임 리마인더 출력이 올바른 JSON 이다` 와 따옴표 check 의 `dlg_on` 파싱) 모두 check 가 하나 이상 있다. 변경 뒤 실행 로그에서 이 절 16줄이 모두 PASS 다.

**C14 합격.** 기계: run_checks `PASS: test_docs_drift.sh 가 '실행 전에 묻' 과 '실행 전에 묻는 결정에 해당하지 않으면' 을 대조한다`. 결함 주입 출력 발췌:
```
  PASS: 결함 없는 복제본에서 drift 검사가 통과한다
  PASS: 위임 훅 출력에서 '실행 전에 묻는 결정에 해당하지 않으면' 을 지우면 drift 검사가 실패한다
      FAIL: 위임 리마인더에 '실행 전에 묻는 결정에 해당하지 않으면' 이 있다
  PASS: 원칙에서 '실행 전에 묻' 을 지우면 drift 검사가 실패한다
      FAIL: 원칙 ROLES 에 '실행 전에 묻' 이 있다
----
PASS=3 FAIL=0
```

**C15 합격.** 기계: run_checks 「[머리 주석의 표현 출처]」 5줄 모두 PASS(출처 파일 이름, `<숫자>행`, 예시 줄 정확히 3개, 예시가 출처 행에 원문 그대로 있음, 시나리오 입력과 포함 관계 아님). 판단: 머리 주석 23~26행은 대상 필드(`ask_text`·`user`), 후보 정규식(9행의 맡김 정규식), 시나리오 입력과 서로 포함 관계인 사용자 메시지를 가진 행 34개를 뺀 방법을 적고 41행이라고 한다. plan 91행 「사용자 메시지 중 시나리오 입력에 쓰지 않은 행」과 맞는다. 다시 센 결과: 출처 파일은 2,074행이고, `ask_text`·`user` 중 하나에 맡김 정규식이 걸리는 행은 75행으로 41 + 34 와 같다. 뺀 행 수 34 는 정확히 재현하지 못했다. 판정자가 두 시나리오 파일의 5자 이상 문자열 전부로 넓게 대조하면 35행이 빠져 40행이 남는다. 차이 1행은 시나리오 문자열을 어느 칸에서 뽑는지(저장소 파일의 `turns` 만인지, `excluded` 등 다른 칸도인지)의 차이로 보이며, 셈 방법 자체는 plan 과 맞으므로 판정에 영향을 주지 않는다.

**C16 합격.** `hooks/delegation_userpromptsubmit.sh` 머리 주석에 판정 순서 「철회 → 부정 → 맡김」(6~9행), 표식 경로와 폴더 생성(13행), 7일 정리와 다른 훅 표시 보존(14행), session_id 가 없거나 빈 값일 때 표식을 만들지 않고 아무것도 싣지 않음(15행), 주어를 「사용자」로 단정하지 않는 이유 「대리 세션이나 다른 세션이 같은 입력 칸으로 보낸 메시지도 이 훅에는 사용자 메시지로 보이기 때문」(18~19행)이 있다.

**C17 합격.** 순차 한 줄 출력 `ALL PASS`.

**C18 합격.** `✔ Validation passed with warnings`. 경고는 plugin.json·marketplace 의 version 없음, 플러그인 루트 CLAUDE.md 미로드, 아이콘 없음, network.hosts 미선언이다. 모두 이번 변경(새 훅, hooks.json 항목 추가)과 무관하고 이전부터 있던 저장소 설정에서 나온다.

**C19 합격.** 기계: run_checks `PASS: 위임 훅과 _hook_input.sh 에 bash 4 전용 구문이 없다`. 판단: 위임 훅과 `_hook_input.sh` 추가 줄에 배열이 없어 `set -u` 아래 빈 배열 펼치기가 없고, `${x:0:-1}` 형태의 음수 길이 부분 문자열도 없다. 쓰인 `printf -v`·`[[ =~ ]]`·`${x//a/b}` 는 bash 3.1 이상에서 동작한다. bash 3.2 실물 실행은 이 PC 에 bash 3.2 가 없어 확인하지 못했다.

**C20 합격.**
- `git log 658cccbc..HEAD --format=%s` 출력: `진행을 맡기는 말 뒤 매 메시지에 위임 리마인더를 싣는다`.
- `git status --porcelain -- hooks scripts agent-principles.md` 출력 비어 있음.
- `git diff --name-only 658cccbc HEAD` 출력: `.dc-rebuild/units/u03-delegation-reminder/` 아래 세 파일과 `hooks/_hook_input.sh`, `hooks/delegation_userpromptsubmit.sh`, `hooks/hooks.json`, `scripts/test_docs_drift.sh`, `scripts/test_hooks.sh`. 금지 대상(원칙, nested-orchestration, HANDOFF-nested…, reviews, decisions) 없음. plan 84~85행 다섯 파일과 `.dc-rebuild/` 밖의 파일이 없으므로 참조 정리용 파일 검토 대상도 없다.
- `_hook_input.sh` 의 지운 줄 검사 출력 비어 있음(함수 `json_str_unescaped` 추가만).
- `grep -c '위임 리마인더 단독 효과' HANDOFF-rebuild-measurements.md` 출력 `1`.

**C21 합격.** `git diff 658cccbc HEAD -- scripts/test_hooks.sh scripts/test_docs_drift.sh hooks/ | grep -nE 'claude -p|eval_replay|_claude_api|anthropic|api\.anthropic'` 출력 비어 있음.

## 기준 밖 관찰

판정에 넣지 않았다. 임시 `TMPDIR` 에서 훅을 직접 실행해 확인했고 임시 폴더는 지웠다.

1. **부정 표현이 기존 표식도 지운다(워커가 밝힌 동작, 확인됨).** 세션 x1 에서 「알아서 해 줘」로 표식이 생긴 뒤 「알아서 하지 마」를 보내면 출력 없이 표식이 지워지고, 이어 「다음은?」에도 출력이 없다. 머리 주석 8행 「있던 표식은 지운다」와 일치한다. plan 98행은 「표식 없음」만 정해 기존 표식 처리를 정하지 않았으므로 기준과 충돌하지 않는다.
2. **8자 창이 로캘에 의존한다(워커가 밝힌 동작, 확인됨).** 훅 30행이 `LC_ALL=C.UTF-8` 을 설정한다. 이 PC 의 Git Bash 에는 `C.utf8` 로캘이 있다. 같은 정규식 `(알아서).{0,8}하지 ?(마|말)` 로 「알아서 결정해서 하지 마」를 판정하면 `LC_ALL=C` 에서는 불일치, `LC_ALL=C.UTF-8` 에서는 일치했다. C.UTF-8 이 없는 시스템에서는 한글이 바이트로 세어져 창이 약 2~3글자로 좁아지고, 부정 표현이 맡김으로 판정될 수 있다. 머리 주석 11행이 이 한계를 적었다.
3. **창 밖의 부정과 단순 언급은 맡김으로 판정된다.** C.UTF-8 에서도 「알아서 결정하고 테스트하지 마」(맡김 표현과 「하지 마」 사이 9글자)는 표식을 만들고 리마인더를 싣는다. 「알아서 판단할 내용 정리해 줘」처럼 맡김이 아닌 서술도 표식을 만든다. 머리 주석 26행이 출처 41행에 이런 서술이 섞여 있다고 적었다.
4. **C15 의 뺀 행 수 34 를 판정자가 정확히 재현하지 못했다.** 위 C15 항목 참조(판정자 셈 35행 제외, 40행 남음, 정규식이 잡은 전체 75행은 일치).
