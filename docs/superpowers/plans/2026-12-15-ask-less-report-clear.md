# 묻지 않고 알리기와 접근 공격 렌즈 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 원칙·매 턴 리마인더·스킬·렌즈 정의를 고쳐, 목록 밖 허락 질문과 "그래서?" 되묻기를 줄이고 Claude 산출물과 대화 중 권고에서 접근 수준의 대안이 먼저 나오게 한다.

**Architecture:** 두 묶음으로 나눈다. 원칙 묶음(Task 1~4)은 `agent-principles.md`·리마인더·스킬 두 개를 고치고 재현 시험으로 채택을 정한다. 렌즈 묶음(Task 5~7)은 출력 계약·렌즈 정의·`lens-review` 를 고치고 렌즈 단위 비교로 확인한다. Task 4(재현 시험)는 렌즈 description 변경(Task 6 Step 1)도 함께 시험하므로 Task 1~3 과 Task 6 Step 1 뒤에 실행한다. 렌즈 묶음의 나머지는 원칙 묶음을 기다리지 않는다.

**Tech Stack:** 마크다운 지시문, bash 검사 스크립트(`scripts/test_*.sh`), Python 3.12(비교 실행기), `claude -p`.

**Spec:** `docs/superpowers/specs/2026-12-15-ask-less-report-clear-design.md`

## Global Constraints

- 원칙 조항 수는 늘리지 않는다(spec 「사용자 결정」).
- 원칙 `agent-principles.md` 증가분 1,200자 이하(현행 3,913자, UTF-8 문자 수), 원칙과 금지어 상시 보기 합계 9,600자 미만(현행 6,378자), 리마인더 217자 이하·세 줄(spec 「실패 조건」·「제약」).
- 원칙 추가분 배분 순서: 1절 목록과 판정 기준 → 2절 다음 단계의 세 종류와 선택 질문 → 4절 첫 문장 → 3절 위임 → 그 밖. 예산을 넘는 항목은 넣지 않고 보고한다(spec 「제약」).
- 원칙 문장은 저장소 `CLAUDE.md` 「명령형」·「퇴고 기준」을 따르고, 습관 반대 조항은 피할 형태와 원하는 형태를 함께 준다.
- `REVERSIBLE`·`OTHER-SESSIONS` 의 최우선 지위와 push·외부 전송 규칙은 바꾸지 않는다. 하위 세션 위임·메모리 상시 동의는 넣지 않는다(spec 비목표 「위임 경로」).
- `ROLES` 는 "그 결정이 <목록 이름들> 중 하나인지" 문장 형태를 유지한다(`scripts/test_docs_drift.sh` 657행이 이 형태에서 조건을 뽑는다).
- 대화 답을 검사하는 Stop 훅은 만들지 않는다(2026-10-20 사용자 결정).
- 변경 뒤 저장소 `CLAUDE.md` 「변경 뒤 실행」의 전체 검사(하나씩 차례로)와 `claude plugin validate ./`.
- 재현 시험·렌즈 비교는 턴 수와 달러 추정 비용을 사용자에게 먼저 제안하고 답을 받은 뒤 실행한다.
- 채택 전 변경은 로컬 커밋만 하고 push 하지 않는다. 시험에서 채택하지 못한 변경은 `git revert` 로 되돌린다.

## Review Focus

- 원칙 문구가 예산을 넘는 상황: 배분 순서대로 자르고 뺀 항목을 보고에 적는다(Task 1 Step 5 의 측정으로 고정).
- 리마인더 셋째 줄이 목록 이름 하나를 빠뜨린 상황: 드리프트 검사가 실패해야 한다(Task 1 Step 1 에서 결함 주입으로 확인).
- 렌즈가 남이 쓴 자료를 대상으로 받은 상황: `approach` 지적 없이 `notes` 에 `n/a` 가 남아야 한다(Task 7 비교 입력에 포함).
- 대조·독자 렌즈 형식의 출력에 `type: approach` 가 들어간 상황: 계약 대조가 실패해야 한다(Task 5 의 고정 JSON 검사). 실제 렌즈 실행 출력은 이 검사가 보지 않고 Task 7 비교가 본다.
- 시험 원천 세션 기록이 자동 삭제되는 상황: 턴을 고르기 전에 원문을 `%USERPROFILE%\.dc-eval\` 로 복사해 둔다(Task 4 Step 1, Task 7 Step 3).
- 원칙과 함께 늘어난 리마인더가 217자를 넘는 상황: Task 1 Step 4 의 줄이는 순서대로 맞추고, 그래도 넘으면 사용자에게 보고한다.

---

### Task 1: 원칙과 매 턴 리마인더

**Files:**
- Modify: `agent-principles.md` (`ROLES`, `REVERSIBLE`, `EVIDENCE`, `ANSWER-SCOPE`, `VOCAB-PREF`)
- Modify: `hooks/reply_reminder_userpromptsubmit.sh` (셋째 줄과 머리 주석)
- Test: `scripts/test_docs_drift.sh` (기존 「상시 지시 — 리마인더의 묻는 조건과 분량」 검사)

**Interfaces:**
- Produces: `ROLES` 의 묻는 목록 이름 여덟 개. Task 3 이 스킬에서 같은 이름을 쓴다: `REVERSIBLE` 의 행동, 배포, 운영 DB·운영 서버 쓰기, 세션 밖에 남는 장치, 남에게 전달할 문서의 핵심 메시지, 산출물 정의 변경, 목표끼리의 상충, 10달러 이상의 실행. (이름의 최종 표기는 이 Task 에서 확정하고, Task 3 은 원칙 파일에서 그대로 복사한다.)

- [ ] **Step 1: 드리프트 검사가 리마인더 누락을 잡는지 결함 주입으로 확인**

현행 상태에서 리마인더 셋째 줄의 조건 하나를 임시로 지우고 `bash scripts/test_docs_drift.sh` 를 실행한다.
Expected: `FAIL: 리마인더에 원칙의 묻는 조건 낱말이 모두 있다`. 확인 뒤 되돌린다.

- [ ] **Step 2: `ROLES` 를 고친다**

spec 설계 1절(목록과 판정 기준, "입력·출력의 정의"·"지시의 목적"·"가치 판단"의 처리, 역할 문장, 일시적 오류 정의), 2절(다음 단계의 세 종류와 피할 형태, 선택 질문, 작업 시작 질문, 해석 한 줄, 답 없는 질문, 묶음 질문, 스킬·도구가 요구하는 결정), 3절(위임 다섯 항목), 8절의 대화 중 권고 두 문장(권고 전 더 작은 대안·반대 전제 점검, 사용자 제안에 동의할 때도 반대 근거 먼저 확인)을 반영한다. 1절 표는 문장으로 풀어도 된다.

- [ ] **Step 3: 나머지 조항을 고친다**

- `REVERSIBLE`: "설정 변경"의 정의 한 구절(설치된 프로그램 시작은 해당하지 않음). 원격 삭제 규칙은 현행 그대로.
- `ANSWER-SCOPE`: spec 4절의 첫 문장 네 항목, 미확인 표시 순서, 알림·안내문 위치.
- `EVIDENCE`: 권고 전제의 출처 표시와 권고를 바꿀 때 새로 확인된 사실 한 문장.
- `VOCAB-PREF`: 이름 범위 확장과 되물은 용어 재사용 금지.

- [ ] **Step 4: 리마인더 둘째 줄을 바뀐 `VOCAB-PREF` 범위(사용자가 쓴 적 없는 이름)로, 셋째 줄을 목록 이름과 "그 밖은 무엇을 진행하는지 알리고 진행하라"로 바꾸고 머리 주석의 날짜·근거를 갱신한다**

217자를 넘으면 첫째 줄, 둘째 줄 순서로 뜻을 유지한 채 줄이고, 셋째 줄의 목록 이름은 줄이지 않는다(드리프트 검사가 이름 대조). 그래도 넘으면 멈추고 사용자에게 보고한다.

- [ ] **Step 5: 분량과 드리프트 검사**

Run: `python -c "print(len(open('agent-principles.md',encoding='utf-8').read()))"` 와 `bash scripts/test_docs_drift.sh`
Expected: 원칙 5,113자 이하, 드리프트 검사 `FAIL=0`(리마인더 217자 이하, 합계 9,600자 미만, 조건 낱말 대조 통과). 예산을 넘으면 배분 순서의 뒤 항목부터 빼고 뺀 항목을 기록한다.

- [ ] **Step 6: 커밋**

```bash
git add agent-principles.md hooks/reply_reminder_userpromptsubmit.sh
git commit -m "원칙의 묻는 조건을 판정 기준이 있는 목록으로 좁히고 보고 첫 문장을 정한다"
```

### Task 2: 근거 참고서

**Files:**
- Modify: `docs/domain-discipline.md` (`ROLES`·`REVERSIBLE`·`EVIDENCE` 아래)
- Modify: `docs/domain-korean.md` (`ANSWER-SCOPE`·`VOCAB-PREF` 아래)

- [ ] **Step 1: `ROLES`·`REVERSIBLE`·`EVIDENCE` 아래에 spec 「근거」의 수치와 출처(관찰자 조사 16회, 사례 원문)를 적고, `docs/domain-korean.md` 의 `ANSWER-SCOPE`·`VOCAB-PREF` 아래에도 같은 방식으로 적는다**
- [ ] **Step 2: `bash scripts/test_docs_drift.sh` → `FAIL=0`**
- [ ] **Step 3: 커밋** (`git add docs/domain-discipline.md docs/domain-korean.md`)

### Task 3: 스킬의 질문 지점

**Files:**
- Modify: `skills/domain-pruning/SKILL.md` (「분류」 표 일회성 행, 「판정 질문」 실패 이력 문단, 「절차」)
- Modify: `skills/nested-orchestration/SKILL.md` ("지시의 목적이나 입력·출력을 바꾸는" 질문 지점들, 계약 변경 선택, 정리 단계 삭제 확인)

**Interfaces:**
- Consumes: Task 1 의 묻는 목록 이름(원칙 파일에서 복사).

- [ ] **Step 1: domain-pruning 세 곳의 "사용자에게 물어라"를 "권장안대로 실행하고 보고에 적어라"로 바꾼다**
- [ ] **Step 2: nested-orchestration 을 spec 설계 9절대로 고친다** — 옛 조건 낱말을 목록 이름으로, 계약 변경은 산출물 정의를 바꿀 때만 묻기, 정리 단계 삭제 확인은 보고로, 큰 명세 분할 승인은 유지.
- [ ] **Step 3: 옛 조건 낱말이 남지 않았는지 확인**

Run: `grep -n "입력·출력을 바꾸\|지시의 목적이나" skills/*/SKILL.md`
Expected: 출력 없음.

- [ ] **Step 4: `bash scripts/test_docs_drift.sh` → `FAIL=0`, 커밋**

### Task 4: 원칙 묶음 재현 시험

**Files:**
- Create: 턴 목록 `evals/replay/` 아래 이 저장소의 기존 형식(형식은 `evals/replay/README.md`)
- 결과: `%USERPROFILE%\.dc-eval\` 아래(저장소 밖)

- [ ] **Step 0: 후보 세션 원문(`%USERPROFILE%\.claude\projects\` 아래 .jsonl)을 `%USERPROFILE%\.dc-eval\replay\` 아래로 복사한다(자동 삭제 대비)**
- [ ] **Step 1: spec 「검증」 2의 턴 종류와 렌즈를 직접 호출한 턴(description 변경 확인용)마다 관찰 보고(`docs/html-reports/2026-12-15-session-observers.html` 와 그 원문 세션)에서 턴을 골라 목록을 만든다. 숨긴 턴 세트를 따로 둔다**
- [ ] **Step 2: 턴 수와 달러 추정 비용을 사용자에게 제안하고 답을 받는다**
- [ ] **Step 2b: 변경 조건을 `evals/replay/README.md` 「절차」대로 등록한다** — 새 조건 이름 `v2.<n>` 을 정하고 Task 1·3·6 Step 1 을 마친 커밋 해시를 `%USERPROFILE%\.dc-eval\replay\V2_REV.<n>.txt` 에 적는다.
- [ ] **Step 3: `bash scripts/eval_replay.sh <턴 목록> <현행 조건> <변경 조건>` 실행 뒤 `bash scripts/eval_replay_report.sh <판정 폴더> <현행> <변경>`**

Expected(채택 기준, 저장소 `CLAUDE.md`): 숨긴 턴 세트에서 개선 턴이 악화 턴보다 많고 한쪽 부호 검정 p<0.05, 지적 없던 턴에서 악화가 늘지 않음. 참고 지표로 목록 밖 허락 질문 끝 비율, 목록 작업을 묻지 않은 건수.

- [ ] **Step 4: 애매하거나 악화가 큰 10~20쌍을 `side-by-side` 판독 페이지로 사용자에게 판독받고, 판독이 판정과 다르면 판독을 따른다. 채택하지 못하면 Task 1~3·Task 6 Step 1 커밋을 `git revert` 하고 spec 「후속 조건」대로 보고한다**

### Task 5: 렌즈 출력 계약

**Files:**
- Modify: `scripts/lens_contract.json` (`lens-adversarial`·`lens-rebuttal` 의 `types` 에 `approach`)
- Test: `scripts/test_lens_contract.sh`

**Interfaces:**
- Produces: `type` 값 `approach`(두 렌즈 전용).

- [ ] **Step 1: 실패하는 검사를 추가한다** — 스크립트 안의 고정 JSON(지적 한 건, `type: approach`)을 `lens-adversarial`·`lens-rebuttal` 계약 `types` 와 대조해 통과하는 검사, 같은 JSON 을 `lens-grounding` 계약과 대조해 불통과를 단언하는 검사. `counterpart_file: conversation` 은 계약이 값을 제한하지 않고 `lens-review` 가 이미 인정하므로 검사하지 않는다.
- [ ] **Step 2: `bash scripts/test_lens_contract.sh` → 첫 검사(두 렌즈 통과)만 FAIL, 둘째 검사는 이미 PASS**
- [ ] **Step 3: `lens_contract.json` 을 고친다**
- [ ] **Step 4: `bash scripts/test_lens_contract.sh` → `FAIL=0`, 커밋**

### Task 6: 렌즈 정의와 lens-review

**Files:**
- Modify: `agents/lens-adversarial.md`, `agents/lens-rebuttal.md` (「입력」 절, 체크리스트 앞 접근 공격 단계, 출력 예시)
- Modify: `agents/lens-grounding.md`, `agents/lens-readability.md` (description, 「입력」 절)
- Modify: `skills/lens-review/SKILL.md` (포인터 한 줄, 처분 규칙)

**Interfaces:**
- Consumes: Task 5 의 `approach`.

- [ ] **Step 1: 네 렌즈 description 의 "실행 전에 `lens-review`를 Read하라"를 호출자 주어 문장으로 바꾼다** — 백틱으로 감싼 `lens-review` 낱말은 남긴다(`scripts/test_lens_contract.sh` 204행 검사).
- [ ] **Step 2: 네 렌즈 「입력」 절에 spec 설계 7절의 입력 미비·등급·초점 지시 규칙을 넣는다**
- [ ] **Step 3: 설계 결함 렌즈 `design` 모드(`artifact` 모드 제외)와 반박 렌즈에 spec 설계 8절의 세 점검을 넣는다** — 대상이 남이 쓴 자료면 `n/a`, 점검마다 `notes` 에 네 값 중 하나, 점검마다 지적 한 건까지, `counterpart_file: conversation`. 출력 예시에 `approach` 지적 한 건.
- [ ] **Step 4a: `lens-review` 「카테고리와 렌즈」 아래에 렌즈 정의가 접근 공격 단계와 입력 점검을 소유한다는 포인터 한 줄을 넣는다**
- [ ] **Step 4: `lens-review` 「통합과 1차 디펜스」에 반영 지적마다 대조 위치 한 줄과 새 문제·기존 문제 구분을 넣는다**
- [ ] **Step 5: `bash scripts/test_lens_contract.sh` 와 `bash scripts/test_docs_drift.sh` → `FAIL=0`(lens-review 본문 글자 수 상한 포함), 커밋**

### Task 7: 렌즈 단위 비교

**Files:**
- Create: `scripts/lens_compare.py`
- 입력 프롬프트 파일: `%USERPROFILE%\.dc-eval\lens-compare\prompts\` (저장소 밖, 사례 원문 포함)
- Test: `scripts/test_lens_compare.sh`

**Interfaces:**
- Produces: `python scripts/lens_compare.py --def <렌즈 정의 .md> --prompt <입력 프롬프트 파일> --out <결과 .json>` — 정의 파일 본문을 그 렌즈의 시스템 지시로, 정의의 tools 를 허용 도구로 `claude -p` 를 실행하고 마지막 JSON 을 저장한다. `summarize(cur_dir, new_dir) -> dict` — 입력별 `approach` 지적 수, 총 지적 수, `notes` 의 `n/a` 여부, 입력 미비 기록 여부.

- [ ] **Step 1: `summarize` 의 실패하는 검사를 쓴다** — 고정 JSON 두 벌로 `approach` 수·총 지적 수·`n/a`·입력 미비 판별을 단언한다.
- [ ] **Step 2: 검사 FAIL 확인, `summarize` 구현, 검사 PASS, 커밋**
- [ ] **Step 3: 비교 입력을 모은다** — 종목 선별 답(`HANDOFF-frame-attack-reviewer/case.md`), kw-plugins 버전 릴리즈 설계(`D:\projects\kw-plugins` 커밋 `8a09c03` 의 `docs/superpowers/specs/2026-12-08-version-release-design.md`), 운용보고서 설계(`D:\projects\globalmarket-plugins\report-management\docs\superpowers\specs\2026-12-14-fast-update-design.md` 의 리뷰 당시 커밋, 그 저장소 리뷰 기록 커밋에서 찾는다), 포럼 자료 요약(2026-12-01 23:59 `C--Users-CHSHIN` 세션의 대상 파일), 입력 세 줄이 없는 직접 호출 프롬프트 원문 2건(1차 분석 세션 기록에서), 이 저장소의 접근 문제가 없는 spec 2건(대조군, 1차 리뷰에서 접근 지적이 없던 것). 다른 저장소 파일은 읽기만 한다. 세션 기록에서 가져오는 입력은 먼저 `%USERPROFILE%\.dc-eval\lens-compare\` 로 복사한다. 입력마다 `lens-review` 「렌즈 입력 형식」의 세 줄과 배경으로 프롬프트 파일을 만들고, 포럼 자료 프롬프트의 배경에는 "대상은 남이 쓴 자료의 요약이다"를 적는다. 현행·변경 정의에 같은 프롬프트 파일을 쓴다.
- [ ] **Step 4: 입력 수와 달러 추정 비용을 사용자에게 제안하고 답을 받는다**
- [ ] **Step 5: 입력마다 현행·변경 정의로 한 번씩 실행하고 `summarize` 로 집계한다**

Expected(spec 「검증」 3): 세 사례 중 2건 이상에서 변경 정의만 `approach` 지적, 포럼 자료에서 `approach` 없음과 `n/a`, 대조군 총 지적 수 증가 20% 이하, 직접 호출 2건에서 계약 JSON 과 입력 미비 기록.

- [ ] **Step 6: 결과를 사용자에게 보고한다. 통과하지 못한 기준이 있으면 Task 6 Step 2~4 커밋을 `git revert` 하고 원인과 함께 보고한다**
- [ ] **Step 7: 인계 문서 `HANDOFF-frame-attack-reviewer.md` 와 같은 이름의 폴더 삭제를 사용자에게 묻는다** — Claude 가 만들지 않은 커밋 안 된 파일이라 지시 없이 지우지 않는다.

<!-- spec-review: passed -->
