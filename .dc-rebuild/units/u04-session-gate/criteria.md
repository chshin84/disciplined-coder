# u04-session-gate 완료 기준

## 단위의 목적

spec·plan 을 Write·Edit 하면 PostToolUse 훅(`hooks/spec_review_posttooluse.sh`)이 세션 id 별 쓰기 목록에 저장소 기준 상대 경로를 남기고, Stop 게이트(`hooks/stop_gates.sh`)는 session_id 가 있으면 그 목록에 있는 신규·HEAD 추가 문서만 본다. 같은 폴더를 보는 다른 세션의 초안 때문에 차단되는 문제를 구조로 없애고, 세션 시작 표시 훅(`hooks/spec_gate_sessionstart.sh`)을 지운다. 원칙 `agent-principles.md` 는 고치지 않는다.

## 근거 문서

| 근거 | 위치 |
|---|---|
| 단위 정의(파일, 인터페이스, Step 1 픽스처, 구현, 참조 문구, 커밋 메시지) | `docs/superpowers/plans/2026-12-16-rebuild.md` 「단위 u04-session-gate」(108~129행) |
| 원칙 불변 | 같은 plan 「원칙 수정 보류에 따른 조정」(34~41행, 특히 38행). plan 본문보다 우선한다 |
| session_id 없음은 전부 본다, Windows 절대 경로 정규화 | 같은 plan 「Review Focus」(45·46행) |
| 서브에이전트 Write 의 session_id 확인 | 같은 plan 「확인하지 못한 사항」(203~205행) |
| bash 3.2 호환, ALL PASS·validate, 손대지 않을 파일, API 시험 금지, 참조 정리 | 같은 plan 「Global Constraints」(13~25행) |
| 설계: 이 세션이 쓴 문서만 본다, 포그라운드 렌즈, 차단 횟수 유지 | `docs/superpowers/specs/2026-12-16-rebuild-design.md` 84·85행 |
| 역할 이전과 고칠 참조, 살아 있는 참조의 범위(봉인 기록과 spec·plan 제외) | 같은 설계 124·130행 |
| 훅 시험, 남는 공백(셸로 만든 spec·plan, 다른 세션이 버린 초안) | 같은 설계 138·168·171행 |
| 변경 뒤 실행 한 줄과 validate | 저장소 `CLAUDE.md` 「변경 뒤 실행」 |

## 검사 실행 방법

판정자는 워크트리 루트 `D:\projects\disciplined-coder\.claude\worktrees\rebuild` 에서 Git Bash 로 실행한다. 모든 검사는 Claude API 를 부르지 않는다. 검사 스크립트는 하나씩 차례로 실행한다.

1. `bash .dc-rebuild/units/u04-session-gate/checks/run_checks.sh` — 훅을 픽스처 git 저장소와 훅 입력 JSON 으로 직접 실행하는 독립 검사. 임시 `TMPDIR` 만 쓰고 지운다. Windows 절대 경로는 `cygpath -w` 로 만든다. 합격은 마지막 줄 `PASS=<n> FAIL=0`. 이 PC 에서 25초 정도 걸린다(2026-12-16 구현 전 실행 관측).
2. `bash .dc-rebuild/units/u04-session-gate/checks/gate_fault.sh` — 커밋된 HEAD 를 임시 폴더에 복제해 복제본에서만 훅 하나를 u04 전 버전(d18c73e9)으로 되돌리고 워커의 `scripts/test_hooks.sh` 가 실패하는지 본다. 워커가 커밋한 뒤에 실행한다. 합격은 마지막 줄 `PASS=2 FAIL=0`. 대상을 `test_hooks.sh` 두 번 실행으로 좁혔다(현행 `test_hooks.sh` 한 번이 이 PC 에서 1분 16초, 2026-12-16 관측). 결함 없는 기준 실행은 C19 의 ALL PASS 가 맡는다.

아래 기준마다 어느 스크립트의 어느 줄(`PASS:`/`FAIL:` 뒤 이름)을 보는지 적었다. 구현 전 상태(d18c73e9)에서 `run_checks.sh` 는 `PASS=25 FAIL=26` 이었다. 구현 전에도 통과하는 줄은 지금 동작을 지키는지 보는 줄이다.

## 인터페이스 계약

검사 스크립트가 아래 형식에 기댄다. 계약이 틀렸다고 보면 우회하지 말고 `objection` 으로 보고한다.

- 쓰기 목록 파일은 `${TMPDIR:-/tmp}/disciplined-coder/spec-writes-<session_id>` 다. 픽스처의 session_id 는 UUID 형식(영숫자와 `-`)이라 Stop 쪽의 허용 문자 거르기(`[^A-Za-z0-9_-]` 제거)와 같은 이름이 된다. 폴더가 없으면 훅이 만든다.
- 목록의 각 줄은 저장소 뿌리 기준 `/` 구분 상대 경로이고(`docs/superpowers/plans/x.md`), 같은 경로는 한 번만 적는다. 뿌리는 파일의 폴더에서 `git -C <폴더> rev-parse --show-toplevel` 로 구한다. 검사는 훅 프로세스의 현재 폴더를 픽스처 저장소 밖에 두고 실행한다(plan 116행 「파일의 폴더」).
- PostToolUse 의 리뷰 지시 출력(`hookSpecificOutput.additionalContext` 에 `lens-review`)은 지금과 같다. 마커 있는 문서에는 출력이 없다.
- Stop 차단 출력은 `{"decision":"block","reason":"..."}` 이고 `reason` 에 차단한 경로가 저장소 기준 상대 경로로 들어 있다. 통과할 때 표준 출력은 비어 있다. 종료 코드는 언제나 0 이다.
- 7일 정리는 PostToolUse 훅이 spec·plan Write 를 받았을 때 한다(plan 116행은 시점을 정하지 않았고, 검사는 spec Write 한 번 뒤에 본다).

## 완료 기준

### 원칙과 연결

**C01. 원칙 파일이 바뀌지 않았다.** 확인: `run_checks.sh` 「원칙 파일이 ec61d338 과 같다(작업 트리 포함)」(`git diff --quiet ec61d338 -- agent-principles.md`). 근거: plan 38행.

**C02. 세션 시작 표시 훅과 그 연결이 없고, 나머지 훅 연결은 남는다.** 확인: `run_checks.sh` 「hooks/spec_gate_sessionstart.sh 가 없다」, 「hooks.json 이 올바른 JSON 이고 spec_gate_sessionstart 가 없다」, 「hooks.json 에 scaffold·copy_rules(SessionStart), spec_review_posttooluse(PostToolUse Write|Edit), stop_gates(Stop) 연결이 남는다」. `test_hooks.sh` 의 기존 check 「hooks.json 연결 수가 남는 훅 목록과 같다」(`KEEP_HOOKS` 대조)가 C19 의 ALL PASS 안에서 통과한다. 근거: plan 110~114·126행.

**C03. `spec_gate_sessionstart` 를 가리키는 살아 있는 참조가 0건이다.** 확인: `run_checks.sh` 「spec_gate_sessionstart 를 가리키는 살아 있는 참조가 0건(docs/superpowers/·.dc-rebuild/ 제외)」. 명령은 `git grep -n --untracked -e spec_gate_sessionstart -- . ':!docs/superpowers/' ':!.dc-rebuild/'` 이고 출력이 비어야 한다. 실패하면 남은 줄을 출력한다. 제외 범위: 봉인 기록(`docs/superpowers/reviews/`·`decisions/`)은 리더 지시와 plan 18행, spec·plan 은 설계 130행 「봉인된 기록과 spec·plan 을 뺀 살아 있는 문서」, `.dc-rebuild/` 는 단위 작업 기록(이 기준 문서 포함)이라 이 기준 작성자가 뺐다. 저장소 공통 제외 목록 `scripts/_doc_keys.sh` 의 `REMOVED_REF_EXCLUDES` 보다 좁다(`HANDOFF-*.md`, `reply-edit/` 도 검사한다). 근거: plan 127행, 설계 124·130행.

### 쓰기 목록(PostToolUse)

**C04. Windows 절대 경로 Write 가 저장소 기준 상대 경로 한 줄로 남는다.** 확인: `run_checks.sh` 「[쓰기 목록 — Windows 절대 경로 정규화]」 절의 네 줄. 세션 A 의 Write 입력(`file_path` 와 `cwd` 가 픽스처 저장소의 `C:\...` 형식, JSON 안에서 역슬래시 이스케이프)으로 마커 없는 plan `x.md` 를 쓰면 리뷰 지시가 지금처럼 나오고, 표식 폴더가 없던 상태에서 쓰기 목록 파일이 생기고, 내용이 정확히 `docs/superpowers/plans/x.md` 한 줄이다. 같은 파일을 POSIX 경로와 Windows 경로로 다시 써도 한 줄이다. 근거: plan 116·120행, Review Focus 46행. 「POSIX 경로로 다시 써도 한 줄」은 plan 116행 「중복 없이」와 정규화를 합쳐 이 기준 작성자가 넣었다.

**C05. 마커와 무관하게 spec·plan 경로만 남고, Edit 도 남는다.** 확인: `run_checks.sh` 「[쓰기 목록 — 대상과 마커]」 절. 마커 있는 spec 은 리뷰 지시 없이 목록에 남고, Edit 한 spec 도 남고, `src/a.md` 는 남지 않는다. 근거: plan 126행 「`path_is_specplan` 인 경로를 마커와 무관하게」, 「리뷰 지시 출력은 지금대로」, 설계 84행 「Write·Edit 하면」.

**C06. session_id 가 없는 Write 는 리뷰 지시만 내고 쓰기 목록을 만들지 않는다.** 확인: `run_checks.sh` 「session_id 없는 Write → 리뷰 지시는 나온다」, 「session_id 없는 Write → 이름 없는 쓰기 목록(spec-writes-)을 만들지 않는다」. 목록을 만들지 않는 쪽은 Stop 이 session_id 없음을 전부 보는 쪽으로 처리하므로(Review Focus 45행) 이 기준 작성자가 이름 없는 파일 금지로 옮겼다.

### Stop 게이트(plan Step 1 픽스처)

**C07. 세션 A 가 쓴 마커 없는 plan 은 세션 A 만 차단하고 세션 B 는 통과한다.** 확인: `run_checks.sh` 「세션 A 의 Stop → 차단, 사유에 docs/superpowers/plans/x.md」, 「세션 B 의 Stop → 출력 없음」. 근거: plan 120행, 설계 84·138행.

**C08. 세션 A 의 두 번째 Stop 도 차단하고, 마커를 단 뒤에는 통과한다.** 확인: `run_checks.sh` 「세션 A 의 두 번째 Stop(stop_hook_active 없음)도 차단(남아 있는 옛 session-start 표시에 x.md 가 있어도)」, 「마커를 단 뒤 세션 A 의 Stop → 출력 없음」. 두 번째 Stop 앞에 옛 형식 `session-start-<세션 A>` 표시 파일에 `x.md` 를 적어 두고, Stop 이 그 표시로 거르지 않는지도 함께 본다(설치된 PC 에 옛 표시가 7일간 남기 때문에 이 기준 작성자가 넣었다). 근거: plan 121행, 설계 85행 「게이트의 차단 횟수는 바꾸지 않는다」.

**C09. 세션 A 가 쓰고 커밋한 plan(HEAD 추가)은 세션 A 만 차단한다.** 확인: `run_checks.sh` 「[Stop — 세션 A 가 쓰고 커밋한 plan(HEAD 추가)]」 절의 네 줄. 커밋 뒤 작업 트리가 비어 있고(픽스처 확인), 세션 A 는 `y2.md` 로 차단, 세션 B 는 통과, session_id 없음은 차단. 근거: plan 122행, 설계 84행 「HEAD 커밋에 추가되었는지로 계속 본다」.

**C10. session_id 가 없거나 빈 값이면 신규 마커 없는 spec·plan 을 전부 차단한다.** 확인: `run_checks.sh` 「session_id 없음 → 차단」, 「session_id 빈 값 → 차단」, 「쓰기 목록에 없는 미추적 spec 과 추가(A) plan 을 모두 차단 사유에 넣는다」, 「같은 저장소에서 쓰기 목록이 없는 세션 → 출력 없음」. 빈 값 줄은 「없음」과 같은 취급으로 이 기준 작성자가 넣었다. 근거: plan 123·126행, Review Focus 45행.

**C11. `stop_hook_active` 루프가드는 지금처럼 통과한다.** 확인: `run_checks.sh` 「stop_hook_active:true → 출력 없음(루프가드)」(차단 대상이 있는 세션 A 로 실행해 변별한다). 근거: plan 124행.

**C12. 이미 커밋된 spec·plan 의 수정은 차단하지 않는다.** 확인: `run_checks.sh` 「추적 중인 plan 의 Edit 도 쓰기 목록에 남는다」, 「HEAD 이전에 커밋된 plan 을 고친 세션 A → 출력 없음」. 현행 `stop_gates.sh` 13~15행 「기존 파일 수정은 제외한다」를 지키는지 보려고 이 기준 작성자가 넣었다. 근거: plan 126행 「신규(`??`·`A`)와 HEAD 추가 중」.

**C13. 모든 훅 실행이 종료 코드 0 이고, 출력이 있으면 올바른 JSON 이다.** 확인: `run_checks.sh` 「[모든 실행]」 두 줄. 근거: 저장소 훅 계약(`scripts/test_hooks.sh` 의 기존 JSON 검사), 인터페이스 계약.

### 7일 정리

**C14. 7일 지난 `spec-writes-*`·`session-start-*` 를 PostToolUse 훅이 지운다.** 확인: `run_checks.sh` 「[7일 지난 표시 정리]」 절의 다섯 줄. 수정 시각 2000-01-01 의 `spec-writes-old`·`session-start-old` 는 지워지고, 6일 된 `spec-writes-recent` 와 다른 훅의 `delegated-old` 는 남고, 그 Write 자신은 기록된다. 근거: plan 116행. 「6일은 남긴다」와 「delegated-* 는 남긴다」는 경계를 시험하려고 이 기준 작성자가 넣었다(`delegated-*` 는 u03 위임 훅이 정리를 맡는다, `hooks/delegation_userpromptsubmit.sh` 14행).

### 참조 문구(plan Step 4)

**C15. `stop_gates.sh` 의 주석이 새 동작을 적는다.** 확인(기계): `run_checks.sh` 「stop_gates.sh 의 주석·코드 어디에도 spec_gate_sessionstart·session-start·세션 시작 표시가 없다」, 「stop_gates.sh 머리 주석이 쓰기 목록(spec-writes)을 가리킨다」(머리 주석은 shebang 뒤 이어지는 `#` 줄). 확인(판단): 판정자는 머리 주석과 `spec_gate_check` 위 주석을 읽고, session_id 가 있을 때 쓰기 목록의 신규·HEAD 추가만 본다, 없으면 전부 본다, 루프가드로만 통과하고 마커 전까지 턴마다 차단한다, 셸 명령으로 만든 spec·plan 은 보지 못한다(설계 84·171행의 한계)가 있는지와 코드 동작과 다른 문장이 없는지 대조한다. 현행 머리 주석의 「턴 종료를 한 번 차단한다」가 남았다면 「같은 턴 안에서 한 번, 다음 턴에 다시」로 읽히는지 본다. 원문 위치: plan 126·127행, 설계 84·85행.

**C16. 저장소 `CLAUDE.md` 「훅과 봉인」에 Stop 게이트가 이 세션이 쓴 문서만 본다는 문장이 있다.** 확인(기계): `run_checks.sh` 「저장소 CLAUDE.md 「훅과 봉인」에 이 세션이 쓴 문서만 본다는 문장이 있다」(절 안에 `이 세션이 쓴`). 확인(판단): 판정자는 추가된 문장이 한 줄 분량이고 설계 84행과 같은 뜻인지 본다. 근거: plan 127행.

**C17. `lens-review` 「실행」과 「설계 문서」의 문장이 바뀌었다.** 확인: `run_checks.sh` 「lens-review 「실행」에 포그라운드 실행 문장이 있다」(`설계 문서 리뷰의 렌즈는 결과를 기다리는 방식(포그라운드)으로 실행하라`), 「lens-review 「설계 문서」에서 옛 문장이 빠졌다」(`Stop 훅은 마커 유무만 보고 턴당 1회만 차단하므로`), 「lens-review 「설계 문서」에 새 문장이 있다」(`Stop 훅은 이 세션이 쓴 문서의 마커만 보므로`). 근거: plan 127행, 설계 85·124행.

### 워커의 시험과 결함 주입

**C18. `scripts/test_hooks.sh` 가 plan Step 1 픽스처를 모두 시험하고, 회귀를 잡는다.** 확인(기계): `run_checks.sh` 「test_hooks.sh 가 쓰기 목록(spec-writes)을 시험한다」, 「test_hooks.sh 에 Windows 형식 경로 픽스처가 있다(cygpath 또는 드라이브 문자 경로)」. 확인(결함 주입): `gate_fault.sh` 가 `PASS=2 FAIL=0`. 복제본의 PostToolUse 훅을 u04 전 버전으로 되돌리면(쓰기 목록이 생기지 않음) `test_hooks.sh` 가 실패하고, Stop 훅을 u04 전 버전으로 되돌리면(세션을 가리지 않음) 실패한다. 판정자는 두 결함의 `FAIL:` 줄이 쓰기 목록·세션별 차단 시험에서 나왔는지 출력으로 본다. 확인(판단): 판정자는 `grep -n 'spec-writes\|session_id' scripts/test_hooks.sh` 로 찾은 절을 plan 120~124행의 다섯 항목(Windows 경로 Write 와 목록 한 줄과 세션 A 차단·B 통과, 두 번째 Stop 차단과 마커 뒤 통과, HEAD 추가 plan 의 A 차단·B 통과, session_id 없음 전부 차단, 루프가드 통과)과 대조해 항목마다 check 가 하나 이상 있는지 본다. 세션 시작 표시 훅의 시험(현행 「[spec-gate-sessionstart …]」 절과 「[적대 점검 — 세션 시작 표시와 Stop 게이트]」의 표시 관련 줄)이 지워졌는지는 C03 이 본다. 근거: plan 119~126행, 저장소 `CLAUDE.md` 「변경 뒤 실행」의 결함 주입 지시.

### 저장소 전체 계약

**C19. 「변경 뒤 실행」 순차 한 줄이 ALL PASS 다.** 확인: 워크트리 루트에서 아래를 실행해 마지막 출력이 `ALL PASS` 다.
`d=$(mktemp -d); for t in scripts/test_*.sh; do bash "$t" > "$d/$(basename "$t").log" 2>&1 || echo "$t" >> "$d/bad"; done; if [ -s "$d/bad" ]; then echo "FAILED:"; while read -r t; do echo "--- $t"; grep 'FAIL:' "$d/$(basename "$t").log"; done < "$d/bad"; else echo "ALL PASS"; fi`
근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」, plan 22·128행.

**C20. `claude plugin validate ./` 가 `Validation passed` 를 낸다.** 확인: 워크트리 루트에서 실행. 경고가 나오면 판정자가 읽고, 이번 변경(훅 삭제, hooks.json) 때문에 생긴 경고면 불합격이다. 근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」, plan 128행.

**C21. bash 3.2 호환.** 확인(기계): `run_checks.sh` 「spec_review_posttooluse.sh·stop_gates.sh·_hook_input.sh·_spec_marker.sh 에 bash 4 전용 구문이 없다」(mapfile·readarray·연관 배열·nameref·coproc·`;;&`·`&>>`·`|&`·`${x@Q}`·대소문자 변환 확장, 주석 줄 제외). 확인(판단): 판정자는 `git diff d18c73e9 HEAD -- hooks/` 의 추가 줄에서 `set -u` 아래 빈 배열 펼치기(`"${a[@]}"` 를 `${a+"${a[@]}"}` 형태나 길이 검사 없이 쓴 곳)와 음수 길이 부분 문자열(`${x:0:-1}`)이 없는지 본다. bash 3.2 실물 실행은 이 PC 에 bash 3.2 가 없어 확인하지 못한다. 근거: plan 9·21행.

**C22. 서브에이전트 Write 의 session_id 확인 결과를 커밋 메시지에 적었다.** 확인(기계): `run_checks.sh` 「커밋 제목 'Stop 게이트가 이 세션이 쓴 spec·plan 만 보게 한다' 가 있다」, 「그 커밋 본문에 session_id 확인 결과가 있다(낱말 session_id 포함)」. 확인(판단): 판정자는 `git log d18c73e9..HEAD --format=%B` 의 그 커밋 본문을 읽고 아래를 본다.
- 결과가 「같다」, 「다르다」, 「확인하지 못했다」 중 하나로 적혀 있다.
- 같다·다르다면 확인 방법(무엇이 훅 입력을 기록했는지)과 관측한 두 값의 관계가 적혀 있다. 값 원문은 없어도 된다.
- 확인하지 못했다면 이유와 확인 방법 한 줄이 있다.
- 다르다면 영향(워커가 쓴 spec·plan 을 부모 세션 게이트가 보지 않음, plan 205행)이 적혀 있다.
- 확인에 쓴 임시 장치(로그 훅, 설정 변경)가 남지 않았다. `run_checks.sh` 「hooks·scripts·skills·CLAUDE.md·.claude 에 커밋하지 않은 변경이 없다」가 통과하고, `git diff d18c73e9 HEAD -- .claude/` 가 비어 있다.

원문 위치: plan 203~205행. 커밋 메시지 끝의 `Co-Authored-By` 줄은 리더가 정한 규칙을 따른다(이 기준은 판정하지 않는다).

**C23. 변경 범위를 지켰다.** 확인:
- `run_checks.sh` 「손대지 않을 파일(원칙, nested-orchestration, 봉인 기록)이 바뀌지 않았다」(`git diff --name-only d18c73e9 HEAD` 에 `agent-principles.md`, `skills/nested-orchestration/`, `HANDOFF-nested-orchestration-first-run.md`, `docs/superpowers/reviews/`, `docs/superpowers/decisions/` 아래 파일이 없다). 근거: plan 18·19·38행.
- 같은 목록에서 plan 110~114행의 파일(`hooks/spec_review_posttooluse.sh`, `hooks/stop_gates.sh`, `hooks/spec_gate_sessionstart.sh` 삭제, `hooks/hooks.json`, `scripts/test_hooks.sh`, `CLAUDE.md`, `skills/lens-review/SKILL.md`)과 `.dc-rebuild/` 밖의 다른 파일은 참조 정리(plan 23행)나 공유 함수 수정이어야 한다. 판정자가 그 파일의 diff 를 읽고 이 단위의 동작에 필요한 변경인지 본다. `hooks/_hook_input.sh`·`_spec_marker.sh` 를 고쳤다면 `git diff d18c73e9 HEAD -- hooks/_hook_input.sh hooks/_spec_marker.sh | grep '^-[^-]' | grep -v '^-[[:space:]]*#'` 의 지운 줄이 다른 훅의 동작을 바꾸지 않는지 함께 본다.

**C24. Claude API 를 부르는 시험을 추가하거나 실행하지 않았다.** 확인: `run_checks.sh` 「Claude API 를 부르는 시험을 추가하지 않았다」(`git diff d18c73e9 HEAD -- scripts/ hooks/` 의 추가 줄에 `claude -p`·`eval_replay`·`_claude_api`·`api.anthropic` 이 없다). 근거: plan 17행, `.dc-rebuild/LEADER.md` 「시험 보류」.

## 근거 없는 가정

- C14 의 경계값 6일은 「7일 지난」의 반대쪽을 시험하려고 고른 값이다. 7일 정확히의 처리(`find -mtime +7` 은 8일째부터 지운다)는 정하지 않았고 시험하지 않는다.
- 소요 시간(25초, 1분 16초)은 이 PC 에서 한 번씩 실행한 관측이고 상한 기준이 아니다.
- 쓰기 목록은 저장소 기준 상대 경로만 적으므로, 한 세션이 두 저장소에서 같은 상대 경로의 spec·plan 을 쓰면 다른 저장소의 Stop 이 그 경로를 이 세션의 것으로 본다. plan 116행의 형식에서 생기는 한계이고 이 단위의 기준에 넣지 않았다. 검사 픽스처는 저장소마다 다른 파일 이름을 써서 이 겹침을 피한다.
