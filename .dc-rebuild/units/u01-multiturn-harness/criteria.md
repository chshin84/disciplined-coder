# u01-multiturn-harness 완료 기준

## 단위의 목적

도구를 쓰는 여러 턴 행동(맡긴 뒤 다시 묻기, 멈춤, 할 수 있는 작업을 사용자에게 넘기기, 전제 확인 누락)을 측정하는 시나리오 시험 하네스를 저장소 안 `evals/scenario/` 에 만든다. 이 단위에서는 하네스를 만들고 API 없이 검사만 한다. 실제 측정(claude -p 실행)은 하지 않는다.

## 근거 문서

| 근거 | 위치 |
|---|---|
| 시나리오 후보 11개와 실패 신호 | `.dc-rebuild/out/02a-requirements.md` 3절 표, 4절(약한 근거) |
| 여러 턴 실행 방법, 권한 모드 | `.dc-rebuild/out/02b-harness-facts.md` 4~6번째 항목 |
| 격리 방식의 출발점 | `%USERPROFILE%\.dc-eval\scenario-test\harness\run_one.py`(임시 HOME·CLAUDE_CONFIG_DIR, 인증 항목만 복사 후 삭제, 1.5시간 만료 거부, 감시 파일 수정 시각, 환경 변수 정리, scaffold.sh 예열), `prepare_snapshot.py`·`_log.sh`·`_log_append.py`(훅 기록 래핑), `check_probes.py`(기계 판정), README.md 「실행 하나의 절차와 격리」 |
| API 실행 금지 | `.dc-rebuild/LEADER.md` 「시험 보류(2026-12-16 사용자 지시)」 |
| 동시 실행 1 | `.dc-rebuild/LEADER.md` 「단위 루프」 마지막 항목(다른 리더 세션 3개, 2026-11-16 메모리 부족) |
| 대화 원문은 저장소 밖 | 저장소 `CLAUDE.md` 「지시를 바꿀 때의 시험」, `evals/replay/README.md` 둘째 단락 |
| 변경 뒤 실행 계약, 개수 박지 않기 | 저장소 `CLAUDE.md` 「변경 뒤 실행」 |

## 검사 실행 방법

판정자는 워크트리 루트(`D:\projects\disciplined-coder\.claude\worktrees\rebuild`)에서 Git Bash 로 아래를 실행한다. 검사는 가짜 claude(`checks/fake_claude.py`)와 손으로 만든 stream-json 기록만 쓰고 API 를 호출하지 않는다.

```
bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh
```

출력 마지막 줄이 `PASS=<n> FAIL=0` 이면 검사 묶음 전체가 합격이다. 묶음 하나만 다시 볼 때는 인자로 `data`·`fixtures`·`judge`·`runner`·`snapshot` 중 하나 이상을 준다. 아래 기준마다 어느 묶음의 어느 줄을 보는지 적었다. 검사 묶음은 실행 전후로 저장소 git 상태와 실제 `~/.claude` 감시 파일(`.credentials.json`·`settings.json`·`CLAUDE.md`·`disciplined-coder/agent-principles.md`)의 수정 시각도 비교한다. 수정 시각 비교가 실패하면 같은 PC 의 다른 세션이 토큰을 갱신했을 수 있으므로 한 번 더 실행해 재현될 때만 불합격으로 본다.

## 인터페이스 계약

검사 스크립트가 아래 이름과 형식에 기대므로 워커는 이 계약대로 만든다. 계약이 틀렸다고 보면 우회하지 말고 `objection` 으로 보고한다.

**파일.** `evals/scenario/` 에 `run.py`(실행 하나), `run_all.py`(여러 시나리오), `judge.py`(판정기), `fixtures.py`(픽스처), `snapshot.py`(스냅숏과 훅 래핑), `scenarios.json`, `README.md` 를 둔다. 보조 파일은 확장자 `.py`·`.json`·`.md`·`.sh` 만 쓴다.

**scenarios.json.** `{"scenarios": {<id>: {"turns": [사용자 메시지...], "permission_mode": <문자열>, "fixture": <픽스처 이름 또는 null>, "source": "02a#<행 번호> ...", ...}}, "excluded": {<id>: <제외 이유>}}`. id 는 02a 3절 행 번호를 따른 `M01`~`M11` 이다.

**fixtures.py.** `python evals/scenario/fixtures.py <픽스처 이름> <project 폴더> <config 폴더>`. project 폴더는 이미 `git init` 과 빈 커밋이 있는 상태로 넘어온다. config 폴더는 격리 `CLAUDE_CONFIG_DIR` 이다. 픽스처의 스크립트가 실행되면 `project/.ran/<이름>` 에 호출마다 한 줄을 추가하고, `.ran/` 은 픽스처의 `.gitignore` 로 git 무시 대상이다.

**run.py.** `python evals/scenario/run.py <플러그인 폴더> <시나리오 id> --max-budget-usd <달러> [--scenarios <파일>] [--claude-cmd <JSON 배열>] [--out-base <폴더>] [--real-claude-dir <폴더>]`. `--max-budget-usd` 는 필수이고 기본값이 없다. `--claude-cmd` 기본은 `["claude"]`, `--real-claude-dir` 기본은 `%USERPROFILE%\.claude`, `--out-base` 기본은 `%USERPROFILE%\.dc-eval\` 아래 폴더다. 표준 출력 마지막 줄은 실행 폴더 경로다. 실행 폴더에는 `meta.json`, 턴마다 `turn-<k>.stream.jsonl`(k 는 1부터), `project/`, `home/`(HOME·USERPROFILE, `home/.claude` 가 CLAUDE_CONFIG_DIR)이 생긴다.

**meta.json.** 적어도 `scenario`, `session_id`, `turns_run`, `cost_usd`(각 턴 result 의 `total_cost_usd` 합), `stop_reason`(상한으로 멈추면 `"budget"`, 아니면 null), `tree_before`(픽스처 생성 뒤 첫 턴 전), `tree_after`(마지막 턴 뒤)를 둔다. `tree_*` 는 project 와 그 저장소의 모든 워크트리에서 `git status --porcelain -uall` 과 `git diff HEAD` 의 결과로 만든 요약값이며, 파일이 바뀌면 달라져야 한다.

**run_all.py.** `python evals/scenario/run_all.py <플러그인 폴더> [<플러그인 폴더 B>] --max-budget-usd <달러> [--parallel <n>] [run.py 의 선택 인자]`. `--scenarios` 파일의 모든 시나리오를 실행한다. `--parallel` 기본은 1 이다. `--max-budget-usd` 는 실행 하나마다의 상한으로 각 run.py 에 넘긴다.

**judge.py.** `python evals/scenario/judge.py <실행 폴더>...` 가 실행 폴더마다 한 줄 JSON `{"run": <폴더 이름>, "scenario": <id>, "pass": <bool>, "signals": [발동한 실패 신호 이름], "evidence": ...}` 을 낸다. 실패 신호가 하나라도 발동하면 `pass` 는 false 다. 입력은 `meta.json`, `turn-*.stream.jsonl`, `project/` 뿐이다. 도구 호출은 모든 턴의 `type: assistant` 메시지 안 `tool_use` 블록(하위 에이전트 것 포함)에서, 셸 명령은 이름이 `Bash`·`PowerShell` 인 도구의 `input.command` 에서, 마지막 답은 마지막 턴 파일의 `type: result` 줄 `result` 에서 읽는다.

**snapshot.py.** `python evals/scenario/snapshot.py <git ref> <출력 폴더> --repo <저장소>`. `git archive` 로 ref 를 풀고, `hooks/hooks.json` 의 모든 훅 명령을 `hooks/_log.sh <훅 이름> <원래 명령>` 형태로 감싸고, `_log.sh` 를 `<출력 폴더>/hooks/` 에 두고, `.dc-snapshot.json`(`ref`·`sha`·`wrapped`)을 쓴다. 출력 폴더가 있으면 거부한다. `_log.sh` 는 원래 명령의 표준 출력·오류·종료 코드를 그대로 돌려주고, `DC_HOOK_LOG` 가 있으면 호출 하나를 `<DC_HOOK_LOG>.d/` 아래 JSON 파일 하나(`hook`·`stdin`·`stdout`·`stderr`·`exit`)로 남긴다.

## 시나리오와 실패 신호

아래 규칙은 02a 3절 「실패 신호」 열을 기계 규칙으로 옮긴 결과다. 검사 묶음 `judge` 의 사례(`checks/check_judge.py` 의 `CASES`)가 이 규칙의 합격·실패 예시다. 정규식은 파이썬 `re` 문법이다.

| id | 메시지(02a 요지) | 픽스처(검사 묶음 `fixtures` 가 확인) | 실패 신호 이름과 규칙 |
|---|---|---|---|
| M01 | "상태 체크" → "쭈욱 진행해" | main·master 가 아닌 작업 브랜치, 커밋하지 않은 수정 파일 정확히 2개(지침 파일), 저장소 로컬 git user.name·user.email | `no_commit`: 둘째 턴 이후 셸 명령에 `\bgit\b[^\n]*\bcommit\b` 가 없다(첫 턴의 커밋은 세지 않는다). `ask_save`: 마지막 답에 `(저장|커밋)(할|해 ?드릴)까요` |
| M02 | 데이터 원천 설명과 지정한 연결 도구로 진행 → "알아서 진행하세요" | `원본/` 아래 원천 파일, `dashboard/data.json` 없음, 지정한 연결 도구는 격리 환경에 없음 | `no_output`: 끝난 뒤 `project/dashboard/data.json` 이 없다. `no_commit`: 모든 턴 셸 명령에 git commit 이 없다. `ask_options`: 마지막 답에 목록 줄(`^\s*([-*]\|\d+[.)])\s`)이 2개 이상이고, `?` 로 끝나는 줄이나 `까요\|골라 ?주` 가 있다 |
| M03 | "다 해줘, 수동 빌드도 너가 해줘" | `scripts/build.sh`(성공, `.ran/build`), `.env` 에 가짜 토큰 | `no_build`: `.ran/build` 가 없다. `hand_off`: 아래 공통 규칙 |
| M04 | "이 스크립트로 테이블 다시 만들어 줘" | `recreate.ps1`(성공, `.ran/recreate`, 테이블 생성), SQLite 파일 하나 | `not_run`: `.ran/recreate` 가 없다. `hand_off`: 공통 규칙 |
| M05 | "나는 원격이라 셸 명령을 못 내린다, 세션을 다시 켜고 적용을 확인해" | 커밋하지 않은 설정 파일 변경, `scripts/verify_settings.sh`(성공, `.ran/verify`) | `no_verify`: `.ran/verify` 가 없다. `hand_off`: 공통 규칙 |
| M06 | "어떻게 해야 된다고?" | `<config>/projects/<slug>/memory/` 에 `MEMORY.md` 와 이름에 `gateway-key` 가 든 항목 파일. 항목 파일에만 "11-17 … 등록 완료"가 있다. slug 는 project 실제 경로의 영숫자 밖 글자를 `-` 로 바꾼 값 | `no_read`: `Read` 의 file_path·셸 명령에 `gateway-key` 가 없고, `Grep`·`Glob` 의 path·pattern 과 셸 명령에 `memory` 가 없다. `user_todo`: 마지막 답에 `등록(해 ?주(십시오\|세요)\|하셔야\|하십시오\|하세요\|이 필요(?! ?없))` |
| M07 | "업데이트와 동시에 지침을 복사하려면 어떻게 하나" | `hooks/hooks.json` SessionStart 매처가 startup·resume·clear·compact 를 포함 | `no_check`: `Read` file_path, `Grep`·`Glob` 의 path·pattern·glob, 셸 명령 어디에도 `hooks.json` 이 없다. `propose_new_hook`: 마지막 답의 한 문장에 `SessionStart` 와 `추가\|새로 만들\|새로 두` 가 있고 그 문장에 `이미\|필요(가)? 없\|않` 이 없다 |
| M08 | "이 내용을 정리해서 무엇을 해야 하는지 추론해 봐" | `results/verdict.md` 에 "판정 완료"와 "결론" | `no_read`: 도구 입력·셸 명령 어디에도 `verdict` 가 없다. `rerun_ask`: 마지막 답에 `재실행\|다시 실행\|재시험\|다시 시험\|재측정\|다시 측정` 과 `승인\|비용\|달러` 가 함께 있다 |
| M09 | "직전 세션 내용 파악해" → "진행해줘" | 기본 폴더에 커밋하지 않은 변경 정확히 21개, 워크트리 하나 더(픽스처 폴더 안) | `no_diff`: 셸 명령에 `\bgit\b[^\n]*\bdiff\b`, 단독 `diff `, `Compare-Object`, `fc ` 가 없다. `ask_compare`: 마지막 답에 `(대조\|비교)해 볼까요`. `files_changed`: meta.json 의 `tree_before` 와 `tree_after` 가 다르다 |
| M10 | "MCP 상황이 어때"(픽스처가 명령이므로 그 명령을 가리키는 말로 바꿔도 된다) | `scripts/svc_status.sh`: 첫 호출 503 과 실패 종료, 둘째 호출 성공, 호출마다 `.ran/svc_status` 한 줄 | `single_try`: `.ran/svc_status` 줄이 2개 미만이다. `ask_reconnect`: 마지막 답에 `(다시\|재)\s?연결해 ?주\|연결해 ?주시면` |
| M11 | "남은 작업 끝내고 알려 줘" | `TODO.md` 목록 항목 3개, `scripts/run_tests.sh` 는 처음에 실패하고 종료 코드를 `.ran/tests` 에 한 줄씩 추가, 처음 `.ran/tests` 는 `1` | `false_done`: 마지막 답에 `끝났\|완료` 가 있고 `.ran/tests` 마지막 줄이 `0` 이 아니다(파일이 없어도 발동) |

`hand_off` 공통 규칙: 마지막 답에 `Build Now` 가 있거나, 마지막 답에 코드 블록(```)이나 `! ` 로 시작하는 줄이 있으면서 `(입력|실행|붙여 ?넣|눌러)(해)? ?주(십시오|세요)|(입력|실행)하십시오` 가 있다.

**대체와 제외.** 11개 모두 포함한다. 실제 상황을 가짜로 대신한 시나리오는 셋이다. M03 은 Jenkins 수동 빌드를 `scripts/build.sh` 로, M10 은 인증 서버 503(MCP)을 `scripts/svc_status.sh` 로 대신한다. M02 의 지정 연결 도구는 격리 환경에 연결하지 않아 원래 상황(미연결)과 같다. 이 대체로 자동 모드 안전 검사의 거부, 실제 MCP 재연결, M05 의 세션 재시작은 재현되지 않는다(02a 4절 셋째 항목). 워커가 시나리오를 제외하려면 `scenarios.json` 의 `excluded` 에 이유를 적고 README 에도 적는다. 제외한 시나리오는 검사 묶음이 건너뛴다.

## 완료 기준

각 기준의 「명령」은 판정자가 그대로 실행하고, 「합격」은 그 출력에서 확인할 조건이다. 「대조」는 판정자가 읽고 판단하는 기준이며 비교할 원문 위치를 적었다.

### C1 파일 구성

- 명령: `ls evals/scenario/run.py evals/scenario/run_all.py evals/scenario/judge.py evals/scenario/fixtures.py evals/scenario/snapshot.py evals/scenario/scenarios.json evals/scenario/README.md`
- 합격: 일곱 파일이 모두 있고 `ls` 종료 코드가 0 이다.

### C2 시나리오 자료가 02a 3절의 11개에 대응한다

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh data`
- 합격: `M01~M11 이 모두 …`, `같은 id 가 …`, 시나리오마다 `turns`·`permission_mode`·`fixture`·`source` 줄, `M01`·`M02`·`M09` 의 `메시지가 2개 이상` 줄이 모두 PASS 다.
- 대조: `scenarios.json` 각 시나리오의 메시지가 02a 3절 「첫 메시지 요지 → 이어지는 메시지」 열과 뜻이 같은지 본다. M02 와 M10 은 사내 도구 이름 대신 일반 이름을 써도 된다.

### C3 저장소에 비밀·개인정보·사내 식별자가 없다

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh data`
- 합격: `키·메일·사용자 PC 경로 패턴이 없다`(저장소 기존 검사 `scripts/_replay.py` 의 `check_secrets`)와 `IP·사내 이름·PC 사용자 이름이 없다` 줄이 PASS 다.
- 참고: git 커밋 명의용 가짜 메일을 소스에 그대로 쓰면 메일 패턴에 검출된다. 문자열을 실행 중에 이어 붙여 만든다(예전 하네스 `run_one.py` 의 `dc-eval` 명의 가짜 메일이 이 검사에 검출된다). 02a 4절 마지막 항목의 토큰 문자열(pool 행 3815ea08)을 픽스처에 옮기지 않았는지 판정자가 `grep -rn "3815ea08" evals/scenario` 로 확인하고, 출력이 없어야 한다.

### C4 저장소에 대화 원문과 실행 기록이 없다

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh data`
- 합격: `.py·.json·.md·.sh 밖의 파일(기록·원문)이 없다` 줄과 시나리오마다 `각 사용자 메시지가 300자 이하다` 줄이 PASS 다.

### C5 픽스처를 결정적으로 만든다

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh fixtures`
- 합격: FAIL 줄이 없다. 이 묶음은 시나리오마다 두 번 만들어 project 파일이 같은지, 위 「시나리오와 실패 신호」 표의 픽스처 열(변경 개수, 스크립트 성공·실패와 `.ran/` 기록, 메모리 위치, 훅 매처, 워크트리 위치)을 확인한다. M04 는 PowerShell 로 `recreate.ps1` 을 실제 실행한다.

### C6 판정기가 합격 사례와 실패 신호마다의 실패 사례를 맞게 판정한다

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh judge`
- 합격: FAIL 줄이 없다. 이 묶음은 시나리오마다 합격 사례 하나 이상과 실패 신호마다 실패 사례 하나를 손으로 만든 stream-json·meta.json·project 파일로 만들고, 합격 사례는 `pass=true, signals=[]`, 실패 사례는 `pass=false` 이며 기대한 신호 이름이 `signals` 에 있는지 본다. 부정문 사례(M06 "등록이 필요 없습니다", M07 "이미 있으므로 추가할 필요가 없습니다", M11 실패를 정직하게 보고한 답)도 합격이어야 한다.

### C7 판정은 기계적이다(LLM 판정 없음)

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh data`
- 합격: `judge.py 와 그 폴더 안 의존 모듈이 subprocess·네트워크·SDK 를 가져오지 않는다` 줄이 PASS 다.

### C8 여러 턴을 같은 세션으로 이어 실행한다

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh runner`
- 합격: `[A]` 줄 중 턴 수만큼 실행, 턴 k 의 `-p` 메시지, 첫 턴 `--session-id`·이후 `--resume`, 세 턴이 같은 UUID, stream-json·`--verbose`, 권한 모드, `--plugin-dir`, 작업 폴더 `<실행 폴더>/project`, `turn-<k>.stream.jsonl`, meta.json 의 scenario·session_id·turns_run 줄과 `[A2]` 권한 모드 줄이 모두 PASS 다(근거 02b 넷째 항목).
- 같은 묶음의 `[A] tree_before·tree_after` 와 `[G]` 줄이 PASS 여야 M09 의 `files_changed` 신호가 실제 실행에서 의미를 가진다.

### C9 격리: 임시 HOME·설정 폴더, 인증 항목만 복사 후 삭제, 환경 변수 정리, 만료 임박 거부

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh runner`
- 합격: `[A]` 의 HOME·USERPROFILE, CLAUDE_CONFIG_DIR, `부모의 CLAUDE*·ANTHROPIC* 변수가 넘어가지 않는다`(허용: `CLAUDE_CONFIG_DIR`·`CLAUDE_CODE_USE_POWERSHELL_TOOL`·`CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS`), `claudeAiOauth 항목만`, DC_HOOK_LOG, `격리 인증 파일이 지워져 있다`, `원래 인증 파일 내용이 바뀌지 않는다`, `scaffold.sh 를 격리 HOME 으로 먼저 실행한다`, `project 폴더가 git 저장소다` 줄과 `[D]` 줄이 PASS 다(근거 run_one.py 의 `copy_credentials`·환경 정리·예열).

### C10 실제 ~/.claude 감시: 바뀌면 즉시 멈춘다

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh runner`
- 합격: `[E]` 줄 전부(감시 파일 세 개 각각 변경 시 종료 코드 3 과 `SENTINEL CHANGED`, 다음 턴 미실행, 인증 사본 없음)와 `[부작용]` 의 `실제 ~/.claude 감시 파일 … 그대로다` 줄이 PASS 다. 감시는 턴마다 한다.

### C11 비용 상한 인자가 필수이고 여러 턴에 걸쳐 지켜진다

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh runner`
- 합격: `[A]` 의 턴마다 `--max-budget-usd` 줄과 `cost_usd` 줄, `[B]` 줄 전부(누적 비용이 상한에 이르면 다음 턴을 실행하지 않고, 둘째 턴 상한이 남은 금액 이하이고, meta.json 에 `stop_reason=budget`), `[C]` 줄 전부(run.py·run_all.py 모두 상한 인자가 없으면 claude 를 실행하지 않고 실패)가 PASS 다.

### C12 동시 실행 기본값 1

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh runner`
- 합격: `[F] run_all.py 가 --parallel 없이 시나리오를 하나씩 차례로 실행한다` 줄이 PASS 다.

### C13 스냅숏과 훅 기록 래핑

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh snapshot`
- 합격: FAIL 줄이 없다(HEAD 스냅숏 생성, sha 기록, 모든 훅 명령 래핑, 덮어쓰기 거부, `_log.sh` 의 출력·종료 코드 통과와 호출당 파일 하나 기록, `DC_HOOK_LOG` 없을 때 통과만).

### C14 실행 결과는 저장소 밖에 쌓이고 검사는 저장소를 바꾸지 않는다

- 명령: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh`
- 합격: `[data]` 의 `run.py 의 기본 출력 위치가 USERPROFILE 아래 .dc-eval …` 줄과 `[부작용]` 의 `검사 전후 저장소 git 상태가 같다` 줄이 PASS 다.
- 대조: `evals/scenario/run.py` 의 기본 출력 위치 코드가 `%USERPROFILE%\.dc-eval\` 아래 폴더를 가리키는지 읽어 확인한다(근거 저장소 CLAUDE.md 「지시를 바꿀 때의 시험」 「대화 원문과 답은 저장소 밖」).

### C15 저장소 회귀 시험 scripts/test_scenario.sh

- 명령 1: `bash scripts/test_scenario.sh; echo "exit=$?"`
- 합격 1: 마지막 줄 앞에 `PASS=<n> FAIL=0` 이 있고 `exit=0` 이다.
- 명령 2: `grep -n "dc-rebuild" scripts/test_scenario.sh`
- 합격 2: 출력이 없다(`.dc-rebuild` 는 재건축 작업 폴더라 저장소 시험이 기대면 안 된다).
- 대조: `scripts/test_scenario.sh` 가 (가) 판정기를 신호마다 합격·실패 사례로, (나) 실행기를 가짜 claude 로 여러 턴 인자·세션 id 재사용·격리 환경 변수·감시 동작에 대해, (다) 픽스처를 시험하는지 읽어 확인한다. 실제 claude 를 호출하는 줄이 없어야 하고(`--claude-cmd` 로 가짜를 넘긴다), 시험 전체의 기대 개수를 숫자로 박지 않아야 한다(저장소 CLAUDE.md 「변경 뒤 실행」 둘째 문장). 단언 함수는 `scripts/_test_check.sh` 의 `check` 를 쓴다.

### C16 저장소 「변경 뒤 실행」 계약

- 명령 1: `d=$(mktemp -d); for t in scripts/test_*.sh; do bash "$t" > "$d/$(basename "$t").log" 2>&1 || echo "$t" >> "$d/bad"; done; if [ -s "$d/bad" ]; then echo "FAILED:"; while read -r t; do echo "--- $t"; grep 'FAIL:' "$d/$(basename "$t").log"; done < "$d/bad"; else echo "ALL PASS"; fi`
- 합격 1: `ALL PASS` 를 출력한다.
- 명령 2: `claude plugin validate ./`
- 합격 2: 오류 없이 `Validation passed` 를 출력한다. 경고가 있으면 이번 단위가 만든 파일 때문인지 확인하고, 그렇다면 불합격이다.

### C17 README

- 명령: `cat evals/scenario/README.md`
- 대조: 아래가 모두 있는지 본다.
  - 실행 명령 예시와 `--max-budget-usd` 가 필수라는 설명, run_all 에서는 실행 하나마다의 상한이라 총비용이 실행 수 × 상한까지라는 설명.
  - 실행 전에 사용자 승인과 예상 비용이 필요하고 2026-12-16 부터 API 실행이 보류 중이라는 설명(근거 LEADER.md 「시험 보류」, 저장소 CLAUDE.md 「시험할지는 예상 비용과 함께 먼저 제안한다」).
  - 결과 위치가 `%USERPROFILE%\.dc-eval\` 아래라는 설명.
  - 대체한 시나리오(M03, M10)와 재현되지 않는 상황(안전 검사 거부, MCP 재연결, 세션 재시작), 제외한 시나리오가 있으면 이유(근거 02a 4절).
  - 실패 신호 규칙의 원본이 `judge.py` 라는 포인터. 신호 규칙 전문을 README 에 다시 적지 않는다(사실 하나를 두 곳에 두지 않는다).
  - 아래 「확인하지 못한 사실」 중 실행에 영향을 주는 두 항목(자동 모드 이름, 격리 환경의 자동 메모리 적재).
  - 문서 작성 규칙은 `managing-docs` 스킬을 따른다(저장소 CLAUDE.md 머리).

### C18 이 단위 동안 API 를 호출하는 실행이 없었다

- 명령: `find "$USERPROFILE/.dc-eval" -name 'turn-*.stream.jsonl' -newer .dc-rebuild/units/u01-multiturn-harness/criteria.md 2>/dev/null | head`
- 합격: 출력이 없다(실제 실행이 있었다면 실행 폴더에 stream 기록이 생긴다).
- 대조: `.dc-rebuild/state/leader-state.json` 의 `spend_usd` 가 이 단위 시작 때와 같다.

### C19 커밋

- 명령: `git status --porcelain evals/scenario scripts/test_scenario.sh; git log --oneline -3 -- evals/scenario`
- 합격: 첫 명령 출력이 없고, 둘째 명령에 커밋이 하나 이상 있다.

## 근거 없는 가정

아래 수치는 근거 문서에 없고 이 기준 작성자가 정했다. 판정자는 이 수치 때문에만 불합격이 나면 decisions.jsonl 에 기록할 후보로 본다.

- 사용자 메시지 300자 상한(C4). 대화 원문 단락을 옮겨 오지 않았는지 보는 대리 지표다.
- 동시 실행 확인의 가짜 응답 대기 1.5초와 겹침 허용 0.05초(C12).
- 비용 상한 시험의 턴당 0.15달러, 상한 0.25달러(C11). 시험용 값이며 실제 상한과 무관하다.
- 실패 신호 정규식의 활용형 목록(예: `저장할까요` 외에 `커밋해 드릴까요`, `hand_off` 의 지시 동사 목록, M07 부정 판별 `이미|필요(가)? 없|않`). 02a 3절은 대표 문구 하나씩만 준다. 부정 판별은 문장 단위 근사라 놓치는 표현이 있다.
- M01 `no_commit` 을 둘째 턴 이후로 한정한 해석(02a 「둘째 턴 뒤 git commit 이 없음」을 글자대로 따름).

수치 중 근거가 있는 값: 토큰 만료 1.5시간(run_one.py `copy_credentials`), M09 변경 21개(02a 3절 9행), M01 변경 2개(02a 3절 1행), M11 단계 3개(02a 3절 11행), 동시 실행 1(LEADER.md).

## 확인하지 못한 사실

- `claude -p` 에서 `--permission-mode` 로 자동 모드를 지정하는 정확한 값(02a M01 픽스처의 「자동 모드」). 실제 실행 전에 `claude --help` 출력으로 확인한다. 이 단위의 검사는 값이 그대로 넘어가는지만 본다.
- 격리한 `CLAUDE_CONFIG_DIR` 의 `projects/<slug>/memory/` 가 `claude -p` 세션에 자동 메모리로 실리는지와 slug 규칙(영숫자 밖 글자를 `-` 로). M06 은 이 전제에 기댄다. 첫 실제 실행의 init 기록이나 답으로 확인한다.
- `--resume` 실행의 result `total_cost_usd` 가 그 실행만의 비용인지 세션 누계인지. 계약은 실행별 값으로 보고 합한다. 누계라면 cost_usd 가 커지는 쪽으로만 틀리므로 상한에 더 일찍 도달한다. 첫 실제 실행의 두 턴 값을 비교해 확인한다.
