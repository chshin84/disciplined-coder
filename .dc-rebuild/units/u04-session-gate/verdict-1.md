합격

# u04-session-gate 판정 1차

- 판정 대상: 브랜치 rebuild, 커밋 4af8a932(`git rev-parse --short HEAD` 출력 `4af8a932`, `git status --short` 빈 출력). 모든 검사를 이 최종 커밋에서 하나씩 차례로 실행했다.
- 실행 위치: `D:\projects\disciplined-coder\.claude\worktrees\rebuild`, Git Bash.

## 실행한 검사와 전체 결과

| 검사 | 명령 | 결과 |
|---|---|---|
| 단위 독립 검사 | `bash .dc-rebuild/units/u04-session-gate/checks/run_checks.sh` | `PASS=51 FAIL=0`, 27초 |
| 결함 주입 | `bash .dc-rebuild/units/u04-session-gate/checks/gate_fault.sh` | `PASS=2 FAIL=0`, 2분 38초 |
| 변경 뒤 실행 순차 한 줄 | 저장소 CLAUDE.md 「변경 뒤 실행」 한 줄 그대로 | `ALL PASS`, 9분 36초 |
| validate | `claude plugin validate ./` | `✔ Validation passed with warnings`, rc=0 |

순차 한 줄의 스크립트별 마지막 줄: test_assertions PASS=20, test_docs_drift PASS=145, test_hooks PASS=149, test_lens_compare PASS=5, test_lens_contract PASS=48, test_prior_art_contract PASS=19, test_replay PASS=15, test_scaffold PASS=142, test_scenario PASS=70, test_workflow PASS=113, 모두 FAIL=0.

## 기준별 판정

**C01 합격.** run_checks.sh `PASS: 원칙 파일이 ec61d338 과 같다(작업 트리 포함)`.

**C02 합격.** run_checks.sh `PASS: hooks/spec_gate_sessionstart.sh 가 없다`, `PASS: hooks.json 이 올바른 JSON 이고 spec_gate_sessionstart 가 없다`, `PASS: hooks.json 에 scaffold·copy_rules(SessionStart), spec_review_posttooluse(PostToolUse Write|Edit), stop_gates(Stop) 연결이 남는다`. test_hooks.sh 는 순차 실행에서 PASS=149 FAIL=0 이므로 `KEEP_HOOKS` 대조 check 도 통과했다. validate 의 Provides 목록에도 spec_gate_sessionstart 가 없고 나머지 훅 8개 연결이 나온다.

**C03 합격.** run_checks.sh `PASS: spec_gate_sessionstart 를 가리키는 살아 있는 참조가 0건(docs/superpowers/·.dc-rebuild/ 제외)`.

**C04 합격.** run_checks.sh 「[쓰기 목록 — Windows 절대 경로 정규화]」 네 줄 모두 PASS(리뷰 지시 출력, 목록 파일 생성, 정확히 `docs/superpowers/plans/x.md` 한 줄, POSIX·Windows 경로 재기록 뒤에도 한 줄).

**C05 합격.** run_checks.sh `마커 있는 spec → 리뷰 지시 출력 없음`, `마커 있는 spec 도 쓰기 목록에 남는다(마커와 무관)`, `Edit 도 쓰기 목록에 남는다`, `spec·plan 이 아닌 경로는 쓰기 목록에 없다` 모두 PASS.

**C06 합격.** run_checks.sh `session_id 없는 Write → 리뷰 지시는 나온다`, `session_id 없는 Write → 이름 없는 쓰기 목록(spec-writes-)을 만들지 않는다` PASS. 코드도 `[ -n "$sid" ] && record_write "$FILE"` 로 sid 가 비면 기록하지 않는다.

**C07 합격.** `세션 A 의 Stop → 차단, 사유에 docs/superpowers/plans/x.md`, `세션 B 의 Stop → 출력 없음` PASS.

**C08 합격.** `세션 A 의 두 번째 Stop(stop_hook_active 없음)도 차단(남아 있는 옛 session-start 표시에 x.md 가 있어도)`, `마커를 단 뒤 세션 A 의 Stop → 출력 없음` PASS.

**C09 합격.** 「[Stop — 세션 A 가 쓰고 커밋한 plan(HEAD 추가)]」 네 줄 PASS(작업 트리 비어 있음 확인, 세션 A 는 y2.md 로 차단, 세션 B 통과, session_id 없음 차단).

**C10 합격.** `session_id 없음 → 차단`, `session_id 빈 값 → 차단`, `쓰기 목록에 없는 미추적 spec 과 추가(A) plan 을 모두 차단 사유에 넣는다`, `같은 저장소에서 쓰기 목록이 없는 세션 → 출력 없음` PASS.

**C11 합격.** `stop_hook_active:true → 출력 없음(루프가드)` PASS.

**C12 합격.** `추적 중인 plan 의 Edit 도 쓰기 목록에 남는다`, `HEAD 이전에 커밋된 plan 을 고친 세션 A → 출력 없음` PASS.

**C13 합격.** 「[모든 실행]」 `모든 훅 실행의 종료 코드가 0`, `출력이 있으면 모두 올바른 JSON` PASS.

**C14 합격.** 「[7일 지난 표시 정리]」 다섯 줄 PASS(spec-writes-old·session-start-old 삭제, 6일 된 spec-writes-recent 와 delegated-old 유지, 이번 Write 기록).

**C15 합격.**
- 기계: `stop_gates.sh 의 주석·코드 어디에도 spec_gate_sessionstart·session-start·세션 시작 표시가 없다`, `stop_gates.sh 머리 주석이 쓰기 목록(spec-writes)을 가리킨다` PASS.
- 판단: `hooks/stop_gates.sh` 머리 주석과 `spec_gate_check` 위 주석을 코드와 대조했다. 요구한 네 가지가 모두 있다.
  - session_id 가 있으면 쓰기 목록의 경로만 본다: 「훅 입력에 session_id 가 있으면 그 세션의 쓰기 목록에 있는 경로만 본다」, HEAD 쪽 루프 위 「이 쪽도 session_id 가 있으면 쓰기 목록에 있는 경로만 본다」. 코드의 두 루프 모두 `if [ "$have" = 1 ]; then case "$mine" in ...` 로 거른다.
  - 없으면 전부 본다: 「session_id 가 없거나 빈 값이면 ... 신규 spec·plan 을 전부 본다(안전 쪽)」. 코드는 sid 가 비면 `have=0` 으로 거르기를 하지 않는다.
  - 루프가드로만 통과하고 마커 전까지 턴마다 차단한다: 머리 주석이 옛 「턴 종료를 한 번 차단한다」를 「턴 종료를 차단한다. 같은 턴 안의 두 번째 종료는 루프가드(stop_hook_active)로 통과하고, 다음 턴에는 마커를 달 때까지 다시 차단한다」로 바꿨다. 「한 번」이 빠져 오독 여지가 없다.
  - 셸 명령으로 만든 spec·plan 의 한계: 「셸 명령으로 만든 spec·plan 은 쓰기 목록에 들어가지 않아 session_id 가 있는 세션에서는 보지 못한다(알려진 한계 — 세션 시작 알림의 「커밋하지 않은 spec·plan」 경고가 맡는다)」. 설계 84·171행과 같은 뜻이다.
  - 코드와 다른 문장은 찾지 못했다. 「목록이 없으면 이 세션은 spec·plan 을 쓰지 않았다」 주석은 `[ -n "$mine" ] || return 0` 과 일치한다.

**C16 합격.**
- 기계: `저장소 CLAUDE.md 「훅과 봉인」에 이 세션이 쓴 문서만 본다는 문장이 있다` PASS.
- 판단: 추가 문장은 「**Stop 리뷰 게이트의 범위** — Stop 게이트는 이 세션이 쓴 신규 spec·plan(Write·Edit 로 쓴 문서)만 보고, 다른 세션이 같은 폴더에 둔 초안으로는 차단하지 않는다.」 한 줄이다. 설계 84행 「Stop 게이트는 이 세션이 쓴 문서만 본다 ... Write·Edit 하면 ... 쓰기 목록에 ... 같은 폴더를 보는 다른 세션은 구조상 차단되지 않는다」와 같은 뜻이다. session_id 없음의 대체 동작과 HEAD 추가는 한 줄 요약에서 빠졌지만 설계 84행의 뜻과 상충하지 않는다.

**C17 합격.** `lens-review 「실행」에 포그라운드 실행 문장이 있다`, `「설계 문서」에서 옛 문장이 빠졌다`, `「설계 문서」에 새 문장이 있다` PASS. diff 로도 「실행」에 「설계 문서 리뷰의 렌즈는 결과를 기다리는 방식(포그라운드)으로 실행하라」 한 줄 추가와 「마커」 문단의 문장 교체를 확인했다.

**C18 합격.**
- 기계: `test_hooks.sh 가 쓰기 목록(spec-writes)을 시험한다`, `test_hooks.sh 에 Windows 형식 경로 픽스처가 있다` PASS.
- 결함 주입: gate_fault.sh `PASS=2 FAIL=0`. 실패 줄 출처는 아래와 같아 모두 쓰기 목록·세션별 차단 시험에서 나왔다.
  - PostToolUse 를 되돌렸을 때: `쓰기 목록이 저장소 기준 상대 경로 한 줄이다`, `같은 파일을 다른 형식 경로로 다시 써도 한 줄이다`, `세션 A 의 Stop → 차단`, `세션 A 의 두 번째 Stop(루프가드 없음)도 차단`, `세션 A 가 쓰고 커밋한 plan → 세션 A 차단`.
  - Stop 을 되돌렸을 때: `세션 B 의 Stop → 통과(다른 세션의 초안)`, `세션 A → 쓰기 목록에 없는 다른 초안은 사유에 없다`, `세션 A 가 쓰고 커밋한 plan → 세션 B 통과`.
- 판단: `scripts/test_hooks.sh` 116~161행을 plan 120~124행 다섯 항목과 대조했다.
  - Windows 경로 Write·목록 한 줄·A 차단·B 통과: 133·134·139·140행.
  - 두 번째 Stop 차단·마커 뒤 통과: 141·149행.
  - HEAD 추가 plan 의 A 차단·B 통과: 154·155행.
  - session_id 없음 전부 차단: 143·145·156행.
  - 루프가드 통과: 142행.
  - 항목마다 check 가 하나 이상 있다. Windows 경로는 `cygpath -w` 로 만들고 훅 프로세스는 픽스처 밖(`$OUTSIDE`)에서 실행한다.

**C19 합격.** 최종 커밋 4af8a932 에서 순차 한 줄 출력 `ALL PASS`.

**C20 합격.** `✔ Validation passed with warnings`. 경고는 version 미지정(marketplace·plugin.json), 플러그인 루트 CLAUDE.md 미로드, icon 없음, network.hosts 미선언 안내로, 모두 이번 변경 대상(훅 삭제, hooks.json)과 관계없다.

**C21 합격.**
- 기계: `spec_review_posttooluse.sh·stop_gates.sh·_hook_input.sh·_spec_marker.sh 에 bash 4 전용 구문이 없다` PASS.
- 판단: `git diff d18c73e9 HEAD -- hooks/ | grep '^+' | grep '\[@\]\|:-1}\|:0:-'` 출력이 비었다. 추가 줄에 빈 배열 펼치기와 음수 길이 부분 문자열이 없다. 기존 `"${unreviewed[@]}"` 는 길이 검사 뒤에 있고 바뀌지 않았다. bash 3.2 실물 실행은 이 PC 에 bash 3.2 가 없어 확인하지 못했다.

**C22 합격.**
- 기계: `커밋 제목 ... 이 있다`, `그 커밋 본문에 session_id 확인 결과가 있다`, `hooks·scripts·skills·CLAUDE.md·.claude 에 커밋하지 않은 변경이 없다` PASS.
- 판단: `git log d18c73e9..HEAD --format=%B` 의 4af8a932 본문을 읽었다.
  - 결과: 「서브에이전트 Write 의 session_id 확인 결과: 같다.」
  - 방법: 「워크트리 .claude/settings.json 에 훅 입력을 파일로 저장하는 PostToolUse(Write) 훅을 잠시 넣고 임시 폴더에 파일 하나를 Write 했다」.
  - 두 값의 관계: 「기록된 훅 입력의 session_id 는 부모(리더) 세션 id 와 같았고(부모 transcript 파일 이름과 부모의 session-start 표시 파일 이름의 id 와 일치), 서브에이전트는 별도 agent_id 칸으로 구분되었다」.
  - 결과가 「같다」이므로 영향 문장은 요구되지 않는다. 본문에는 「워커가 쓴 spec·plan 도 부모 세션의 쓰기 목록에 들어가 부모 게이트가 본다」가 있다.
  - 임시 장치 정리: `git diff d18c73e9 HEAD -- .claude/` 출력이 비었고, `git diff HEAD -- .claude/` 도 비었다.

**C23 합격.**
- 기계: `손대지 않을 파일(원칙, nested-orchestration, 봉인 기록)이 바뀌지 않았다` PASS.
- 판단: `git diff --stat d18c73e9 HEAD` 의 파일은 plan 110~114행 목록(CLAUDE.md, hooks/hooks.json, hooks/spec_gate_sessionstart.sh 삭제, hooks/spec_review_posttooluse.sh, hooks/stop_gates.sh, scripts/test_hooks.sh, skills/lens-review/SKILL.md)과 `.dc-rebuild/` 아래 파일뿐이다. `hooks/_hook_input.sh`·`_spec_marker.sh` 는 바뀌지 않았다. 각 diff 를 읽었고 모두 이 단위의 동작과 참조 정리에 필요한 변경이다.

**C24 합격.** `Claude API 를 부르는 시험을 추가하지 않았다` PASS.

## 기준 밖 관찰

- 임시 설정 변경의 흔적: `git diff d18c73e9 HEAD -- .claude/` 와 `git diff HEAD -- .claude/` 모두 빈 출력이다. `.claude/settings.json` 은 수정 시각만 18:53 이고 내용은 seal_reviews.sh SessionStart 연결 하나로 커밋본과 같다. `git status --short --untracked-files=all` 에 미추적 파일이 없고, 무시 목록(`--ignored`)에는 `.claude/settings.local.json`(14:03, 작업 전 시각)·`.dc-rebuild/inbox/`·`.dc-rebuild/state/`·`.env`·`scripts/__pycache__/` 만 있다. `${TMPDIR:-/tmp}/disciplined-coder/` 에 `spec-writes-*` 파일은 없다. 임시 폴더에서 기준 작성 시각 뒤에 생긴 이름에 hook·input·probe 가 들어간 파일은 `judge-u6a-858631/`(19:10 이후, 다른 판정 세션 이름)과 이 판정의 순차 실행 로그뿐이어서 워커의 훅 입력 기록 파일은 찾지 못했다. 워커가 기록 파일을 둔 정확한 경로는 보고에 없어 그 경로를 직접 확인하지는 못했다.
- 구현 방식의 차이: plan 116행과 criteria 인터페이스 계약은 뿌리를 `git rev-parse --show-toplevel` 로 구해 떼라고 적었지만, 구현은 `git -C <파일의 폴더> rev-parse --show-prefix` 에 파일 이름을 붙인다. 결과 형식(저장소 기준 `/` 구분 상대 경로)은 같고 run_checks.sh 의 정규화 줄이 통과한다. 이유는 훅 머리 주석과 커밋 본문에 적혀 있다.
- `${TMPDIR:-/tmp}/disciplined-coder/` 에 7일보다 오래된 `session-start-*` 가 남아 있다(예: 12-09). 이 단위의 정리는 spec·plan Write 를 받을 때만 실행되므로 설치된 PC 에서는 다음 spec·plan Write 까지 남는다. 설계대로의 동작이다.
- 순차 한 줄 실행은 9분 36초가 걸렸다. 같은 시간대에 결함 주입 검사(2분 38초) 뒤 실행했다.
