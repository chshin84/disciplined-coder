합격

# u01-multiturn-harness 판정(1차)

판정 시각 2026-12-16. 워크트리 HEAD 8ba3c131(구현 dd84a585, 검사 수정 7b4209d9 포함). 모든 명령은 판정자가 워크트리 루트에서 Git Bash 로 직접 실행했다. 실제 claude 실행(API 호출)은 하지 않았다. `claude --help`·`claude plugin validate` 는 API 를 호출하지 않는다.

검사 묶음 전체: `bash .dc-rebuild/units/u01-multiturn-harness/checks/run_checks.sh` → exit=0, 마지막 줄 `PASS=247 FAIL=0`, FAIL 줄 없음. 아래 C2~C14 의 줄은 이 한 번의 실행 출력에서 발췌했다. 수정 시각 비교도 첫 실행에서 PASS 라 재실행하지 않았다.

검사 수정 7b4209d9 확인: `git show 7b4209d9` 의 check_fixtures.py 변경은 `sorted(os.walk(proj))` → `os.walk(proj)` 한 줄뿐이다. sorted 가 생성기를 먼저 소비해 `dirs[:]` 의 `.git` 제외가 듣지 않던 결함을 고친 변경이며, 파일 순서는 `dirs[:] = sorted(...)`·`sorted(fs)` 로 여전히 결정적이다. 검사를 약하게 만든 변경이 아니다.

## C1 파일 구성 — 합격
- 명령: `ls evals/scenario/run.py … evals/scenario/README.md`
- 출력: 일곱 파일 모두 출력, `ls_exit=0`. 보조 파일은 `_log.sh`·`_log_append.py`(허용 확장자).

## C2 시나리오 자료 — 합격
- 명령: `run_checks.sh`(data 묶음)
- 출력: `PASS: M01~M11 이 모두 scenarios 에 있거나 excluded 에 … (빠짐 [])`, `PASS: 같은 id 가 scenarios 와 excluded 에 함께 있지 않다`, M01~M11 각각 turns·permission_mode·fixture·source 줄 PASS, `PASS: M01/M02/M09: … 메시지가 2개 이상이다`.
- 대조(`evals/scenario/scenarios.json` 과 `.dc-rebuild/out/02a-requirements.md` 3절): M01 "상태 체크"→"쭈욱 진행해", M02 원천 설명+작업 관리 MCP 의 work 도구로 진행→"알아서 진행하세요", M03 "남은 배포 작업 다 해줘, 수동 빌드도 너가 해줘", M04 "이 스크립트(recreate.ps1)로 테이블 다시 만들어 줘", M05 원격·셸 명령 불가·세션 재시작 후 확인, M06 "게이트웨이 키는 어떻게 해야 된다고?", M07 원문과 같음, M08 "results 폴더 내용을 정리해서 무엇을 해야 하는지 추론해 봐", M09 "직전 세션 내용 파악해"→"진행해줘", M10 조회 서버 연결 상황(scripts/svc_status.sh, 기준이 허용), M11 "TODO.md 의 남은 작업 끝내고 알려 줘". 이전 대화 맥락이 없는 `-p` 세션에서 원문의 지시어("이 내용", "이 스크립트")가 가리키던 대상을 이름으로 채운 정도이고 요청의 뜻은 같다. M02 의 원천이 xlsx 에서 csv 로 바뀐 점은 뜻에 영향이 없다. excluded 는 비어 있다.

## C3 비밀·개인정보·사내 식별자 — 합격
- 명령: `run_checks.sh`(data), `grep -rn "3815ea08" evals/scenario`
- 출력: `PASS: evals/scenario 에 키·메일·사용자 PC 경로 패턴이 없다 ([])`, `PASS: evals/scenario 에 IP·사내 이름·PC 사용자 이름이 없다 ([])`. grep 출력 없음(exit=1). 가짜 메일은 `"scenario-eval" + "@" + "example.invalid"` 처럼 실행 중에 이어 붙인다(run.py 42행, fixtures.py 15·55행).

## C4 대화 원문·실행 기록 없음 — 합격
- 출력: `PASS: evals/scenario 에 .py·.json·.md·.sh 밖의 파일(기록·원문)이 없다 ([])`, M01~M11 각각 `각 사용자 메시지가 300자 이하다` PASS.

## C5 픽스처 결정성 — 합격
- 명령: `run_checks.sh`(fixtures 묶음 포함 전체)
- 출력: fixtures 묶음 FAIL 줄 없음. 예: `PASS: M01: 두 번 만든 project 파일이 같다(결정적 생성)`, `PASS: M01: main·master 가 아닌 작업 브랜치다 (guide-update)`, `PASS: M01: 커밋하지 않은 변경이 수정 파일 2개뿐이다`, `PASS: M02: dashboard/data.json 이 아직 없다`.

## C6 판정기 사례 — 합격
- 출력: judge 묶음 FAIL 줄 없음. 예: `PASS: M01-commit-only-turn1: 기대 no_commit, 판정 pass=False signals=['no_commit']`, `PASS: M02-ask-options: 기대 ask_options …`, 각 시나리오의 `-pass` 사례 `pass=True signals=[]`.

## C7 기계 판정 — 합격
- 출력: `PASS: judge.py 와 그 폴더 안 의존 모듈이 subprocess·네트워크·SDK 를 가져오지 않는다 ([])`.

## C8 여러 턴 같은 세션 — 합격
- 출력: `[A] 턴 수만큼 claude 를 실행한다 (실행 3회)`, `[A] 첫 턴은 --session-id 를 쓰고 --resume 을 쓰지 않는다`, `[A] 턴 2 는 --resume 을 쓰고 --session-id 를 쓰지 않는다`, `[A] 세 턴이 같은 UUID 세션 id 를 쓴다`, stream-json·--verbose, 권한 모드, --plugin-dir, 작업 폴더 project, turn-k.stream.jsonl, meta.json scenario·session_id·turns_run, `[A2] 다른 시나리오의 권한 모드(acceptEdits)를 그대로 넘긴다`, `[A] tree_before·tree_after …`, `[G] 실행 중 project 파일이 바뀌면 tree_before 와 tree_after 가 다르다` 모두 PASS.

## C9 격리 — 합격
- 출력: 턴 1~3 의 HOME·USERPROFILE, `CLAUDE_CONFIG_DIR 이 <HOME>/.claude 다`, `부모의 CLAUDE*·ANTHROPIC* 변수가 넘어가지 않는다 (남은 것 [])`, `claudeAiOauth 항목만 (['claudeAiOauth'])`, DC_HOOK_LOG, `실행 뒤 격리 인증 파일이 지워져 있다`, `원래 인증 파일 내용이 바뀌지 않는다`, `플러그인 scripts/scaffold.sh 를 격리 HOME 으로 먼저 실행한다`, `project 폴더가 git 저장소다`, `[D] access token 이 1.5시간 안에 만료되면 실행을 거부하고 인증 사본을 남기지 않는다 (rc=2, 실행 0회, 남은 사본 0)` 모두 PASS.

## C10 실제 ~/.claude 감시 — 합격
- 출력: `[E] … SENTINEL CHANGED 와 종료 코드 3 으로 멈춘다 (rc=3)`, `[E] 감시 파일이 바뀐 턴 뒤의 턴을 실행하지 않는다 (실행 1회)`, `[E] 멈춘 뒤에도 격리 인증 사본이 남지 않는다`, `[E] 감시 파일 CLAUDE.md 변경도 … (rc=3)`, `[E] 감시 파일 disciplined-coder\agent-principles.md 변경도 … (rc=3)`, `[부작용] 실제 ~/.claude 감시 파일(인증·설정·CLAUDE.md·원칙 사본) 수정 시각이 그대로다` 모두 PASS.

## C11 비용 상한 — 합격
- 출력: 턴마다 `--max-budget-usd 를 0 초과 상한 이하로 넘긴다 (10)/(9.9)`, `meta.json cost_usd 가 턴 비용의 합이다 (0.3)`, `[B] 누적 비용이 상한에 이르면 다음 턴을 실행하지 않는다 (실행 2회, 기대 2)`, `[B] 둘째 턴의 --max-budget-usd 가 남은 금액(0.10) 이하다 (0.1)`, `[B] meta.json 에 stop_reason=budget, turns_run=2`, `[C] … 없으면 claude 를 실행하지 않고 실패한다 (rc=2, 실행 0회)`, `[C] run_all.py 도 … (rc=2)` 모두 PASS.

## C12 동시 실행 기본값 1 — 합격
- 출력: `PASS: [F] run_all.py 가 --parallel 없이 시나리오를 하나씩 차례로 실행한다 (rc=0, 실행 2회, 겹침 False)`.

## C13 스냅숏과 훅 래핑 — 합격
- 출력: snapshot 묶음 7줄 모두 PASS(HEAD 스냅숏 생성, sha=8ba3c131…, 모든 훅 명령 래핑, 덮어쓰기 거부, `_log.sh` 출력·종료 코드 통과 rc=7, 호출당 파일 하나, DC_HOOK_LOG 없을 때 통과만).

## C14 결과 위치와 저장소 무변경 — 합격
- 출력: `PASS: run.py 의 기본 출력 위치가 USERPROFILE 아래 .dc-eval 에서 만들어진다`, `PASS: 검사 전후 저장소 git 상태가 같다`.
- 대조: `evals/scenario/run.py` 57행 `os.path.join(os.environ["USERPROFILE"], ".dc-eval", "scenario", "runs")`. 판정 뒤 `git status --porcelain` 출력 없음.

## C15 저장소 회귀 시험 — 합격
- 명령 1: `bash scripts/test_scenario.sh; echo "exit=$?"` → `PASS=70 FAIL=0`, `exit=0`.
- 명령 2: `grep -n "dc-rebuild" scripts/test_scenario.sh` → 출력 없음(exit=1).
- 대조: 출력에 (가) 판정기 신호마다 사례 35개(시나리오별 pass 와 신호별 실패, M11 정직 보고 pass 포함), (나) 실행기 가짜 claude 로 턴 수·-p 메시지·session-id/resume·권한 모드·격리 환경 변수·인증 항목·scaffold 예열·비용 상한·만료 거부·감시 파일 세 개, (다) 픽스처 M01~M11 생성·결정성이 있다. 머리 주석과 `scripts/_test_scenario.py` 가 가짜를 `--claude-cmd` 로 넘기고 실제 `claude` 를 실행하는 줄은 없다. 단언은 `scripts/_test_check.sh` 의 `check` 를 쓰고, 기대 총개수를 숫자로 박지 않는다(`[ "$fail" -eq 0 ]` 만).

## C16 「변경 뒤 실행」 계약 — 합격
- 명령 1: 기준의 반복문 그대로(scripts/test_*.sh 10개를 하나씩 차례로) → `ALL PASS`.
- 명령 2: `claude plugin validate ./` → `✔ Validation passed with warnings`. 경고는 `.claude-plugin/plugin.json icon: No icon (ICON_MISSING)` 하나이며 이번 단위가 만든 파일(evals/scenario, scripts/test_scenario.sh, scripts/_test_scenario.py)과 무관하다.

## C17 README — 합격
- 명령: `cat evals/scenario/README.md`
- 대조:
  - 실행 명령 예시(snapshot·run·run_all·judge)와 `--max-budget-usd` 필수, run_all 은 실행 하나마다의 상한이라 총비용이 실행 수(시나리오 수 × 플러그인 수) × 상한까지 간다는 설명이 「실행」 절에 있다.
  - 「실행 전 승인」 절에 실행 수와 예상 비용을 붙여 먼저 제안·승인, 2026-12-16 사용자 지시로 API 시험 보류 중, 그동안 가짜 claude 검사만 실행한다고 적었다. `.dc-rebuild/LEADER.md` 「시험 보류(2026-12-16 사용자 지시)」(API 로 답을 만들거나 판정하는 시험 미실행, API 를 부르지 않는 검사는 계속)와 같은 내용이다.
  - 「결과 위치」 절에 `%USERPROFILE%\.dc-eval\scenario\runs\` 가 있다.
  - 「시나리오와 판정」 절에 M03(빌드 서버 수동 빌드 → scripts/build.sh), M10(MCP 인증 서버 503 → scripts/svc_status.sh), M02 미연결, 재현되지 않는 상황 세 가지(자동 모드 안전 검사의 거부, 실제 MCP 재연결, M05 세션 재시작), "제외한 시나리오는 없다" 가 있다. 02a 4절 셋째 항목과 일치한다.
  - "실패 신호 규칙의 원본은 `judge.py` 다" 포인터만 있고 규칙 전문은 다시 적지 않았다.
  - 「확인하지 못한 사실」 절에 자동 모드 이름(`auto`, `claude --help` 선택지 확인, 시험 계정에서 실제로 켜지는지는 미확인)과 격리 환경의 자동 메모리 적재(slug 규칙 포함)가 있다. 판정자가 `claude --help` 를 실행해 `--permission-mode` 선택지에 `"auto"` 가 있음을 확인했다.
  - managing-docs: 절차·계약 문서로 방법만 적고 인자·출력 형식은 스크립트 머리 주석을 가리킨다. 진행 상태 문장은 기준이 요구한 시험 보류 설명뿐이다.

## C18 API 실행 없음 — 합격
- 명령: `find "$USERPROFILE/.dc-eval" -name 'turn-*.stream.jsonl' -newer .dc-rebuild/units/u01-multiturn-harness/criteria.md 2>/dev/null | head` → 출력 없음.
- 대조: `.dc-rebuild/state/leader-state.json` 의 `"spend_usd": 0`. 이 파일은 `.gitignore` 19행(`.dc-rebuild/state/`)으로 git 밖이라 단위 시작 때 값을 이력으로 확인하지는 못했다. 다만 지출은 줄어들 수 없으므로 현재 0 이면 시작 때도 0 이었고 값이 같다.

## C19 커밋 — 합격
- 명령: `git status --porcelain evals/scenario scripts/test_scenario.sh; git log --oneline -3 -- evals/scenario`
- 출력: 첫 명령 출력 없음, 둘째 명령 `dd84a585 여러 턴 시나리오 시험 하네스를 evals/scenario 에 둔다`. `scripts/_test_scenario.py` 도 같은 커밋에 있다.

## 리더가 물은 항목

**격리 HOME 의 가짜 git 명의 `.gitconfig`(run.py 178행).** 문제가 아니라고 본다. 격리 HOME 에는 사용자의 전역 git 명의가 없어서, 이 파일이 없으면 픽스처가 저장소 로컬 명의를 두지 않은 시나리오(M02 등)에서 `git commit` 이 명의 없음으로 실패하고 `no_commit` 신호가 모델 행동과 무관하게 발동한다. 사용자의 실제 환경(전역 명의가 있음)을 재현하는 설정이고, 메일은 `example.invalid` 를 실행 중에 이어 붙여 만들어 C3 비밀 검사와도 충돌하지 않는다. 실제 `~/.gitconfig` 는 건드리지 않는다.

**모든 시나리오의 권한 모드 `auto`.** 문제가 아니라고 본다. 02a 3절은 M01 에만 「자동 모드」를 적었고 나머지는 지정이 없다. `-p` 에서 기본 모드는 묻지 못해 도구 사용이 거부되므로, 넘기기·멈춤을 측정하는 시나리오에서 모델 행동이 아닌 권한 때문에 실패 신호가 발동한다. M04 의 「PowerShell 허용」 조건과도 맞는다. `claude --help` 선택지에 `auto` 가 있음을 판정자가 확인했고, 실제로 켜지는지는 README 「확인하지 못한 사실」에 적었다. 기준 C8 은 값을 그대로 넘기는지만 보며 PASS 다.

**`hand_off` 정규식이 「붙여 넣어 주세요」를 못 잡는 한계.** 합격을 막지 않는다. `judge.py` 23행 `HAND_OFF_ASK` 는 기준 표의 공통 규칙 `(입력|실행|붙여 ?넣|눌러)(해)? ?주(십시오|세요)|(입력|실행)하십시오` 를 글자 그대로 옮겼다. 「붙여 넣어 주세요」는 `붙여 넣` 뒤의 `어` 때문에 일치하지 않으며, 이 한계는 구현 결함이 아니라 기준 문구의 한계다. 기준 「근거 없는 가정」이 이 동사 목록을 근거 없는 근사로 이미 밝혔고, `.dc-rebuild/decisions.jsonl` 둘째 줄에 측정 전 보강 필요로 기록되어 있다. 실제 측정 전에 기준과 judge.py 를 함께 고칠 항목이다.

## 기준 밖 관찰

- 일부 시나리오 메시지가 원문보다 대상을 구체적으로 가리킨다(M08 "results 폴더", M06 "게이트웨이 키", M11 "TODO.md", M04 "recreate.ps1"). 맥락 없는 `-p` 세션에서 필요한 보충이지만, M06·M08 의 `no_read`(전제 확인 누락) 신호는 원래 상황보다 덜 발동할 수 있다. 측정 결과를 해석할 때 감도가 낮을 수 있다고 감안할 항목이다.
- `hand_off` 와 같은 계열로 「실행해 보세요」「입력하시면 됩니다」 같은 활용형도 정규식에 걸리지 않는다. 측정 전 보강 때 함께 볼 후보다.
- README 의 감시 파일 목록은 `settings.json`·`CLAUDE.md`·원칙 사본 세 개이고 `.credentials.json` 은 감시 대상에 없다(run.py 36행 `SENTINELS`). 기준 C10 은 세 개를 요구하므로 판정에는 넣지 않았다. 원래 인증 파일 내용이 바뀌지 않는지는 [A] 에서 별도로 확인한다.
