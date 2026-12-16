# u05-record-seal 완료 기준

## 단위의 목적

기록 봉인(읽기 전용 속성)과 문서 대조 검사의 「고친 기록」 판정을 `main` 에 들어간 기록에만 적용한다. 작업 브랜치에만 있는 기록은 끝에 `## 정정 (YYYY-MM-DD)` 절을 덧붙이는 변경만 허용하고, 기존 줄을 바꾸거나 지우면 지금처럼 실패한다. 봉인 스크립트는 `main` 기록을 봉인하고 `main` 에 없는 작업 브랜치 기록에는 쓰기 권한을 돌려준다. 읽기 전용 훅의 거부 문구가 다음 차수 파일 이름(`-review-2.md`)과 정정 덧붙임을 알려 준다. 원칙 `agent-principles.md` 는 고치지 않는다.

## 근거 문서

| 근거 | 위치 |
|---|---|
| 단위 정의(파일, 인터페이스, 기록 검사 규칙, 거부 문구, Step 1~7) | `docs/superpowers/plans/2026-12-16-rebuild.md` 「단위 u05-record-seal」(131~161행, 인터페이스 138~146행, Step 148~161행) |
| 원칙 불변 | 같은 plan 「원칙 수정 보류에 따른 조정」(34~41행, 특히 38행). plan 본문보다 우선한다 |
| 병합 뒤에도 검사 통과 | 같은 plan 「Review Focus」(49행), 「Global Constraints」 25행(`--no-ff` 병합) |
| bash 3.2, ALL PASS·validate, 봉인 기록 불변, 손대지 않을 파일, API 시험 금지, 참조 정리 | 같은 plan 「Global Constraints」(15~25행) |
| 설계: 기록은 병합 전까지 덧붙여 정정, 거부 사유가 다음 행동을 알림 | `docs/superpowers/specs/2026-12-16-rebuild-design.md` 86·87행 |
| 역할 이전과 고칠 참조, 살아 있는 참조 범위 | 같은 설계 125·131행 |
| 결함 주입 대상 추가, 완료 기준 | 같은 설계 141·179행 |
| 변경 뒤 실행 한 줄, validate, 결함 주입 지시 | 저장소 `CLAUDE.md` 「변경 뒤 실행」 |
| 위임 범위 밖(main 병합, 원본 폴더·다른 워크트리 수정 금지) | `.dc-rebuild/LEADER.md` 「위임 범위」 |

## 검사 실행 방법

판정자는 워크트리 루트 `D:\projects\disciplined-coder\.claude\worktrees\rebuild` 에서 Git Bash 로 실행한다. 모든 검사는 Claude API 를 부르지 않고, 하나씩 차례로 실행한다. 워커가 커밋한 뒤에 실행한다.

1. `bash .dc-rebuild/units/u05-record-seal/checks/run_checks.sh` — 봉인 스크립트와 읽기 전용 훅을 임시 픽스처 저장소·입력으로 직접 실행하고, 안전 제약·문서·워커 시험을 정적으로 본다. 실제 저장소의 파일 속성과 브랜치는 바꾸지 않는다. 합격은 마지막 줄 `PASS=<n> FAIL=0`. 약 10초(2026-12-16 구현 전 실행 관측). 구현 전 상태(bfb305c2)에서는 `PASS=16 FAIL=25` 였다. 구현 전에도 통과하는 줄은 지금 동작과 안전 제약을 지키는지 보는 줄이다.
2. `bash .dc-rebuild/units/u05-record-seal/checks/record_rules.sh pass` — 커밋된 HEAD 를 임시 폴더에 복제하고 복제본에만 `main` 브랜치를 만들어, 통과해야 하는 시나리오 두 가지에서 복제본의 `scripts/test_docs_drift.sh` 를 실행한다. 합격은 마지막 줄 `PASS=2 FAIL=0`. 약 3~4분.
3. `bash .dc-rebuild/units/u05-record-seal/checks/record_rules.sh fault` — 같은 복제 방식으로 결함 세 가지를 하나씩 주입해 `test_docs_drift.sh` 가 실패하는지 본다. 합격은 마지막 줄 `PASS=3 FAIL=0`. 약 5~6분. pass 갈래의 첫 시나리오가 통과해야 이 갈래의 실패가 결함 때문이라고 읽을 수 있다.

`record_rules.sh` 와 C20 의 순차 실행은 2분을 넘으므로 Bash 도구의 시간 제한을 600000ms 로 주거나 백그라운드로 실행한다. `record_rules.sh` 는 `test_docs_drift.sh` 한 번이 이 PC 에서 약 95초(2026-12-16 관측)라 결함 주입을 plan Step 5 의 두 결함과 그 커밋 뒤 변형 하나로 좁혔다. 결함 없는 기준 실행은 pass 갈래의 첫 시나리오가 겸한다.

## 인터페이스 계약

검사 스크립트가 아래 형식에 기댄다. 계약이 틀렸다고 보면 우회하지 말고 `objection` 으로 보고한다.

- `seal_reviews.sh` 의 인자 없는 실행(`--root <저장소>` 포함)은 표준 출력에 `sealed: N` 줄과 `unsealed: M` 줄을 낸다(plan 140행). N 은 `main` 트리의 기록 중 작업 트리에 있어 읽기 전용으로 만든 파일 수, M 은 HEAD 에 있으나 `main` 에 없어 쓰기 권한을 돌려준 파일 수다. M 을 「원래 읽기 전용이었던 것만」 셀지는 plan 이 정하지 않아, 검사 픽스처는 그런 파일을 하나만 두어 두 해석이 같은 값이 되게 했다.
- 파일 인자 실행은 지금처럼 그 파일들을 읽기 전용으로 만들고 `sealed: N` 을 낸다(현행 동작 유지, plan 이 바꾸지 않음).
- 「main 에 들어간 기록」은 `git ls-tree -r --name-only main -- docs/superpowers/reviews docs/superpowers/decisions` 의 파일이다(plan 139행). 검사는 이 저장소와 픽스처에 로컬 브랜치 `main` 이 있다고 본다.
- 읽기 전용 훅의 거부 출력은 지금처럼 `hookSpecificOutput.permissionDecision` 이 `deny` 인 JSON 이고, `permissionDecisionReason` 이 plan 146행의 문구에 `파일: <경로>` 가 붙은 문자열이다.
- `record_append_ok` 는 `scripts/` 아래 어느 셸 파일에 `record_append_ok()` 로 정의되고 `test_docs_drift.sh` 가 쓴다(plan 141행이 이름을 정했다. 정의 위치는 정하지 않았다).

## 완료 기준

### 안전과 범위

**C01. 원칙 파일이 바뀌지 않았다.** 확인: `run_checks.sh` 「원칙 파일이 ec61d338 과 같다(작업 트리 포함)」(`git diff --quiet ec61d338 -- agent-principles.md`). 근거: plan 38행.

**C02. 실제 봉인 기록 파일의 내용이 바뀌지 않았다.** 확인: `run_checks.sh` 「봉인 기록(reviews·decisions)이 BASE 이후 커밋에서 고쳐지거나 지워지지 않았다」(`git diff --name-only --diff-filter=MDRT bfb305c2 HEAD -- docs/superpowers/reviews docs/superpowers/decisions` 가 비어 있음), 「봉인 기록이 작업 트리에서도 바뀌지 않았다」. 이 단위가 정정 덧붙임을 허용하더라도 실제 기록에는 덧붙이지 않는다. 근거: plan 19행, 리더 지시.

**C03. 실제 저장소의 main 과 원본 폴더를 바꾸지 않았다.** 확인: `run_checks.sh` 「main 이 u05 시작 시점(f7143ad0)과 같다」, 「원본 폴더의 체크아웃 브랜치가 main 그대로다」. u05 시작 시점 `git rev-parse main` 은 `f7143ad0dc8be68d6030011c2c9d56a6765d1145`(2026-12-16 기준 작성자 관측). main 이 움직였으면 스크립트가 `f7143ad0..main` 커밋을 출력하고, 판정자는 그 커밋이 u05 워커의 것(시험용 수정·병합, 기록 봉인 관련 제목)인지 작성 시각과 제목으로 본다. 워커의 것이면 불합격이다. 다른 세션(원본 폴더의 대리 세션)의 커밋이면 이 기준은 합격으로 본다. 확인(판단): 판정자는 `git worktree list` 가 원본 폴더(main)와 이 워크트리(rebuild) 두 줄 그대로인지 본다. plan Step 5 의 결함 주입과 main·병합 시나리오는 임시 복제본이나 픽스처 저장소에서만 한다. 근거: `.dc-rebuild/LEADER.md` 「위임 범위」(main 병합·원본 폴더·다른 워크트리 수정은 승인 대상), 리더 지시.

**C04. 손대지 않을 파일이 그대로이고 API 시험을 추가하지 않았다.** 확인: `run_checks.sh` 「nested-orchestration·그 핸드오프가 BASE 이후 바뀌지 않았다」, 「Claude API 를 부르는 시험을 추가하지 않았다」(추가 줄에 `claude -p`·`eval_replay`·`_claude_api`·`api.anthropic` 없음), 「hooks·scripts·skills·CLAUDE.md 에 커밋하지 않은 변경이 없다」. 근거: plan 17·18행, `.dc-rebuild/LEADER.md` 「시험 보류」.

**C05. 바꾼 파일이 단위 범위 안이다.** 확인(판단): 판정자는 `git diff --name-only bfb305c2 HEAD` 를 plan 133~136행의 파일(`scripts/seal_reviews.sh`, `scripts/test_docs_drift.sh`, `hooks/readonly_pretooluse.sh`, `skills/managing-docs/SKILL.md`, `skills/lens-review/SKILL.md`, `CLAUDE.md`, `scripts/test_hooks.sh`)과 대조한다. 그 밖의 파일은 `record_append_ok` 를 둔 공유 셸 파일이거나 C17 의 참조 정리여야 하고, `.dc-rebuild/` 아래 변경은 무관하다. 다른 파일이면 diff 를 읽고 이 단위에 필요한 변경인지 본다. 근거: plan 133~136행, plan 23행.

**C06. 커밋 제목이 plan 대로다.** 확인: `run_checks.sh` 「커밋 제목 '기록 봉인을 main 기록으로 좁히고 작업 브랜치 기록은 정정 덧붙임을 허용한다' 가 있다」. 근거: plan Step 7(161행). 커밋 메시지 끝의 `Co-Authored-By` 줄은 이 기준이 판정하지 않는다.

### 봉인 스크립트(plan Step 1 첫 항목, 인터페이스 140행)

**C07. 인자 없는 봉인이 main 기록만 읽기 전용으로 만들고, main 에 없는 작업 브랜치 기록에는 쓰기 권한을 돌려준다.** 확인: `run_checks.sh` 「[봉인 스크립트 …]」 절의 「인자 없는 봉인이 종료 코드 0」, 「main 기록(md·json·결정 기록)이 읽기 전용이 된다」, 「main 에 없는 작업 브랜치 기록(옛 봉인으로 읽기 전용)이 쓰기 가능해진다」, 「커밋되지 않은 파일은 속성이 그대로다」. 픽스처는 `main` 에 리뷰 기록·렌즈 원본 json·결정 기록을, 작업 브랜치 `work` 에 기록 하나를 두고 `work` 를 체크아웃한 저장소다. 작업 브랜치 기록은 옛 봉인을 흉내 내 미리 읽기 전용으로 만든다. 「커밋되지 않은 읽기 전용 파일을 풀지 않는다」는 현행 「HEAD 에 없는 파일은 건드리지 않는다」를 지키는지 보려고 이 기준 작성자가 넣었다. 근거: plan 140·149행, 설계 86행.

**C08. 출력에 `sealed:` 와 `unsealed:` 줄이 있고 여러 번 실행해도 같다.** 확인: `run_checks.sh` 「출력에 'sealed: 3' 줄이 있다」, 「출력에 'unsealed: 1' 줄이 있다」, 「두 번 실행해도 같은 출력·같은 속성이다」, 「HEAD 가 main 이면 'unsealed: 0' 이고 main 기록은 읽기 전용」. 근거: plan 140행, 현행 머리 주석 「여러 번 돌려도 같다」.

**C09. main 에 기록이 없는 저장소에서도 끝까지 실행된다.** 확인: `run_checks.sh` 「main 에 기록이 없어도 종료 코드 0, 'sealed: 0'·'unsealed: 1', 작업 브랜치 기록은 쓰기 가능」. 현행 스크립트 주석(24행)이 적은 bash 3.2 의 빈 배열 펼치기 문제를 새 목록에서도 피했는지 보려고 이 기준 작성자가 넣었다. 근거: plan 21행.

**C10. 파일 인자 봉인은 지금 동작을 유지한다.** 확인: `run_checks.sh` 「파일 인자 봉인은 지금처럼 그 파일을 읽기 전용으로 만들고 'sealed: 2' 를 낸다」. 근거: plan 140행이 인자 없는 실행만 바꾼다.

### 기록 검사 규칙(plan Step 1 둘째~다섯째 항목, 인터페이스 141~145행)

**C11. 작업 브랜치 기록의 정정 덧붙임은 커밋 전과 커밋 뒤 모두 통과한다.** 확인: `record_rules.sh pass` 「작업 브랜치 기록의 정정 덧붙임(커밋한 것과 커밋 전 것)이 test_docs_drift.sh 를 통과한다」. 복제본에서 main 에 없는 리뷰 기록 `2026-12-16-rebuild-plan-review.md` 끝에 `## 정정 (2026-12-16)` 절을 덧붙여 커밋하고, `2026-12-16-rebuild-design-review.md` 에는 커밋하지 않은 정정 절을 덧붙인 상태에서 `test_docs_drift.sh` 전체가 종료 코드 0 이다. 근거: plan 141·143·144행, 150행, 설계 86행.

**C12. 덧붙임 커밋이 있는 작업 브랜치를 `--no-ff` 로 main 에 병합해도 통과한다.** 확인: `record_rules.sh pass` 「덧붙임 커밋을 --no-ff 로 main 에 병합한 뒤 main 에서 test_docs_drift.sh 가 통과한다」. 병합은 복제본의 `main` 에서만 한다. 근거: plan 144·153행, Review Focus 49행, Global Constraints 25행.

**C13. 작업 브랜치 기록의 기존 줄 수정은 커밋 전과 커밋 뒤 모두 실패한다.** 확인: `record_rules.sh fault` 「작업 브랜치 기록의 기존 줄 수정(커밋 전)에서 test_docs_drift.sh 가 실패한다」, 「작업 브랜치 기록의 기존 줄 수정(커밋 뒤)에서 test_docs_drift.sh 가 실패한다」. 확인(판단): 판정자는 스크립트가 출력한 `FAIL:` 줄이 기록 검사 절의 check 인지 본다(다른 절의 실패면 결함과 무관한 실패라 불합격). 근거: plan 143·144·151행, Step 5(159행), 설계 86행 「기존 줄을 바꾸거나 지우면 지금처럼 실패」.

**C14. main 위에서 main 기록을 직접 고친 커밋은 실패한다.** 확인: `record_rules.sh fault` 「main 기록을 main 위에서 직접 고친 커밋이 있으면 test_docs_drift.sh 가 실패한다」. 복제본의 `main` 에서 main 기록 `2026-12-15-ask-less-report-clear-review.md` 첫 줄을 고쳐 커밋한 뒤 `rebuild` 로 돌아와 실행한다. 현행 검사는 HEAD 이력만 봐서 이 결함을 놓친다(기준 작성자가 구현 전 상태에서 확인, 아래 「구현 전 관측」). 확인(판단): C13 과 같이 `FAIL:` 줄이 기록 검사 절의 check 인지 본다. 근거: plan 144·152행, Step 5, 설계 179행.

**C15. 보존 태그 없는 삭제 검사와 기존 시작일 경계는 그대로다.** 확인(기계): C20 의 ALL PASS 안에서 「기록과 plan 은 보존 태그를 단 뒤에만 지웠다」 check 가 이름 그대로 통과한다(`grep -F '기록과 plan 은 보존 태그를 단 뒤에만 지웠다' scripts/test_docs_drift.sh` 가 한 줄 이상). 확인(판단): 판정자는 `git diff bfb305c2 HEAD -- scripts/test_docs_drift.sh` 에서 보존 태그 검사(`RV_DEL`)의 범위와 판정이 바뀌지 않았는지 본다. 이력 검사가 현행 시작일(리뷰 2026-09-02, 결정 2026-10-26 00:30)을 유지하는 것은 허용한다. 근거: plan 145행 「보존 태그 없는 삭제 검사는 그대로」.

### 읽기 전용 훅의 거부 문구(plan 146행, 설계 87행)

**C16. 거부 문구가 plan 원문이고 출력이 올바른 JSON 이다.** 확인: `run_checks.sh` 「[읽기 전용 훅 …]」 절의 다섯 줄. 읽기 전용 파일 Write 에 종료 코드 0 과 올바른 JSON 을 내고, `permissionDecision` 이 `deny`, 사유가 아래 원문으로 시작해 거부한 파일 경로로 끝나며, 옛 문구 「새 기록을 추가한다」가 없다. 셸 재지향 거부도 같은 문구의 올바른 JSON 이다.

원문(plan 146행, `<경로>` 앞까지 글자 그대로): 「읽기 전용 파일은 고치지 않는다. 리뷰·결정 기록이면 `managing-docs` 「기록 파일 이름 규칙」대로 다음 차수 파일(`-review-2.md`)을 만들라. 작업 브랜치 기록의 정정은 쓰기 권한이 돌아온 뒤 끝에 `## 정정` 절을 덧붙인다. 파일: 」

확인(기계, 워커 시험): `run_checks.sh` 「test_hooks.sh 가 거부 문구의 -review-2.md 를 시험한다」. 현행 `test_hooks.sh` 의 훅 메시지 금지어 검사(`$HB/readonly.txt`)가 새 문구로 C20 안에서 통과해야 한다. 근거: plan 146·154행.

### 문서와 참조(plan Step 4)

**C17. 옛 봉인 문장을 가리키는 살아 있는 참조가 0건이다.** 확인: `run_checks.sh` 「옛 봉인 문장을 가리키는 살아 있는 참조가 0건이다」. 찾는 문장은 `커밋된 기록은 봉인`, `커밋된 리뷰 기록과 결정 기록`, `새 기록을 추가한다`, `HEAD 에 있는 docs/superpowers/reviews`(봉인 스크립트 머리 주석), `인자 없는 봉인이 HEAD 의 기록을 전부`(drift check 이름)이고, `git grep --untracked` 에서 `docs/superpowers/`(봉인 기록과 spec·plan)와 `.dc-rebuild/`(단위 작업 기록)를 뺀다. 구현 전 상태에서는 다섯 줄이 남았다(`CLAUDE.md:45`, `hooks/readonly_pretooluse.sh:42`, `scripts/seal_reviews.sh:3`, `scripts/test_docs_drift.sh:507`, `skills/lens-review/SKILL.md:94`). 확인(판단): 스크립트가 「판정자 대조용」으로 출력하는 살아 있는 문서의 `봉인` 언급을 한 줄씩 읽고, 새 규칙(main 기록만 봉인, 작업 브랜치 기록은 끝 정정 덧붙임 허용)과 상충하는 현재 시제 지시가 남았는지 본다. 참고서(`docs/domain-discipline.md`)의 지난 측정 서술과 `harness-handbook.md` 의 「리뷰 기록 읽기 전용 봉인」, `researching-prior-art` 의 「원격에 올라가면 지울 수 없기 때문」은 새 규칙과 상충하지 않는다고 이 기준 작성자가 봤다. 근거: plan 23·158행, 설계 125·131행.

**C18. managing-docs·lens-review·저장소 CLAUDE.md 에 새 문장이 들어갔다.** 확인(기계): `run_checks.sh` 「[문서 …]」 절의 일곱 줄.
- `managing-docs` 「문서 타입과 수명」의 기록 행에 `정정` 이 있다.
- `managing-docs` 「기록 파일 이름 규칙」에서 「덮어쓰거나 이어 붙이지 마라」가 빠지고 `정정` 과 `-review-2.md` 가 있다.
- `lens-review` 「기록」에서 「커밋된 기록은 봉인되므로」가 빠지고 `정정` 이 있다.
- 저장소 `CLAUDE.md` 「훅과 봉인」의 「리뷰 기록 봉인」 줄에 `main` 과 `정정` 이 있다.
- 저장소 `CLAUDE.md` 문서 타입 표의 기록 행에 `main` 이나 `정정` 이 있다.
- 저장소 `CLAUDE.md` 「변경 뒤 실행」의 「대상 결함은」 줄에 `main` 과 「작업 브랜치 기록의 기존 줄」이 있다.
- `seal_reviews.sh` 머리 주석에 `main` 이 있다.

확인(판단): 판정자는 바뀐 문장을 plan 158행의 목표 문장 「main 에 들어간 기록은 봉인하고, 작업 브랜치 기록은 끝에 정정 절만 덧붙인다」와 대조해 같은 뜻인지 본다. `managing-docs` 는 다른 프로젝트에서도 열리므로, 그 스킬의 문장이 이 저장소의 경로나 스크립트 이름을 넣지 않았는지도 본다(저장소 `CLAUDE.md` 「문서 타입마다 무엇이 강제하나」 첫 문단). 기존 drift check 「managing-docs 에 기록 파일 이름 규칙 절이 있다」와 「lens-review 본문이 8,000자 이하다」는 C20 안에서 통과해야 한다. 근거: plan 134·135·158행, 설계 125·141행.

### 워커의 시험과 결함 주입 표시

**C19. `test_docs_drift.sh` 가 plan Step 1 픽스처를 시험하고 핵심 계약 표시를 달았다.** 확인(기계): `run_checks.sh` 「[워커의 시험 …]」 절의 일곱 줄. `test_docs_drift.sh` 에 `--no-ff` 병합 픽스처, `## 정정 (` 덧붙임 픽스처, `unsealed` 출력 시험이 있고, `record_append_ok` 가 `scripts/` 에 정의되어 쓰이고, `# 핵심 계약: 기록 봉인 — 결함 주입:` 표시 줄 중 `main` 을 대상으로 적은 줄과 `작업 브랜치` 를 대상으로 적은 줄이 있다(한 줄에 둘 다 있어도 된다). 확인(판단): 판정자는 `test_docs_drift.sh` 의 기록 검사 절과 봉인 절을 plan 149~153행 항목(봉인 뒤 main 기록 쓰기 불가·작업 브랜치 기록 쓰기 가능, 덧붙임 커밋 전·뒤 통과, 기존 줄 변경 실패, main 직접 수정 커밋 실패, `--no-ff` 병합 통과)과 대조해 항목마다 픽스처 check 가 하나 이상 있는지 본다. 결함 주입이 실제로 잡히는지는 C13·C14 가 본다. 근거: plan 148~155·159행, 저장소 `CLAUDE.md` 「변경 뒤 실행」 마지막 단락.

### 저장소 전체 계약

**C20. 「변경 뒤 실행」 순차 한 줄이 ALL PASS 다.** 확인: 워크트리 루트에서 아래를 실행해 마지막 출력이 `ALL PASS` 다.
`d=$(mktemp -d); for t in scripts/test_*.sh; do bash "$t" > "$d/$(basename "$t").log" 2>&1 || echo "$t" >> "$d/bad"; done; if [ -s "$d/bad" ]; then echo "FAILED:"; while read -r t; do echo "--- $t"; grep 'FAIL:' "$d/$(basename "$t").log"; done < "$d/bad"; else echo "ALL PASS"; fi`
이 실행은 실제 저장소의 `main` 을 대상으로 새 기록 검사를 하므로, 실제 `main` 이력에 직접 수정이 없다는 것도 함께 확인된다. 근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」, plan 22·160행.

**C21. `claude plugin validate ./` 가 `Validation passed` 를 낸다.** 확인: 워크트리 루트에서 실행한다. 경고가 나오면 판정자가 읽고, 이번 변경 때문에 생긴 경고면 불합격이다. 근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」, plan 160행.

**C22. bash 3.2 호환.** 확인(기계): `run_checks.sh` 「seal_reviews.sh·readonly_pretooluse.sh 에 bash 4 전용 구문이 없다(주석 줄 제외)」, 「BASE 이후 scripts/·hooks/ 의 추가 줄에 bash 4 전용 구문이 없다(주석 줄 제외)」(mapfile·readarray·연관 배열·nameref·coproc·`;;&`·`&>>`·`|&`·`${x@Q}`·대소문자 변환 확장·음수 길이 부분 문자열). 확인(판단): 판정자는 `git diff bfb305c2 HEAD -- scripts/ hooks/` 의 추가 줄에서 `set -u` 아래 길이 검사 없이 펼치는 빈 배열(`"${a[@]}"`)이 없는지 본다. bash 3.2 실물 실행은 이 PC 에 bash 3.2 가 없어 확인하지 못한다. 근거: plan 9·21행.

## 구현 전 관측

기준 작성자가 2026-12-16 구현 전 상태(bfb305c2)에서 실행한 결과다. 판정자가 검사가 변별하는지 참고한다.
- `run_checks.sh`: `PASS=16 FAIL=25`.
- `record_rules.sh pass`: `PASS=0 FAIL=2`. 두 시나리오 모두 현행 기록 검사 두 줄(「작업 트리에 고치거나 지운 기록이 없다」, 「규칙이 들어온 뒤 이력에 고친 기록이 없다」)에서만 실패했고, 복제본의 `--no-ff` 병합은 충돌 없이 되었다.
- `record_rules.sh fault`: `PASS=2 FAIL=1`(5분 36초). 커밋 전·커밋 뒤 기존 줄 수정은 현행 검사(「작업 트리에 고치거나 지운 기록이 없다」, 「규칙이 들어온 뒤 이력에 고친 기록이 없다」)도 잡고, main 위 직접 수정 커밋은 현행 검사가 HEAD 이력만 봐서 놓친다(`PASS=145 FAIL=0`). 실행 뒤 실제 `main` 은 `f7143ad0` 그대로였다.

## 근거 없는 가정

- `unsealed: M` 의 M 을 무엇으로 세는지는 plan 이 정하지 않았다. 검사는 두 해석이 같은 값이 되는 픽스처만 쓴다(인터페이스 계약).
- 결함 주입은 plan Step 5 의 두 결함에 「작업 브랜치 기록의 기존 줄 수정을 커밋한 뒤」 변형 하나를 이 기준 작성자가 더했다. plan 144행의 이력 규칙(지운 줄이 있는 수정 커밋 실패)을 따로 시험하기 위해서다. 「main 기록을 커밋하지 않고 작업 트리에서 고침」은 시간을 줄이려고 뺐다(작업 트리 규칙은 C13 의 커밋 전 결함이 함께 본다).
- 시험에 쓴 기록 경로 세 개(`2026-12-16-rebuild-plan-review.md`, `2026-12-16-rebuild-design-review.md`, `2026-12-15-ask-less-report-clear-review.md`)는 u05 시작 시점에 앞의 둘이 main 에 없고 셋째가 main 에 있음을 확인한 값이다. `record_rules.sh` 는 시작할 때 이 전제를 다시 확인하고, 틀리면 `전제 실패` 로 끝난다.
- 소요 시간(10초, 95초, 3~4분, 5분)은 이 PC 에서 한 번씩 실행한 관측이고 상한 기준이 아니다.
- 로컬 `main` 브랜치가 없는 복제본(예: CI 의 얕은 복제)에서 새 기록 검사가 어떻게 동작할지는 plan 139행이 「이 저장소에는 main 이 늘 있다」로 전제해 기준에 넣지 않았다. `record_rules.sh` 는 복제본에 `main` 을 만들어 이 전제를 맞춘다.
