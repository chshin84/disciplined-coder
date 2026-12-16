합격

# u06-style-and-lens 판정 1차

- 판정 대상: 브랜치 `rebuild` HEAD `f400ee0e`(구현 전 기준 `e87de3d4`), 작업 트리 변경 없음(`git status --short` 빈 출력).
- 실행 순서: `run_checks.sh` → `fault.sh` → 「변경 뒤 실행」 순차 한 줄 → `claude plugin validate ./`. 하나씩 차례로 실행했고 서브에이전트는 쓰지 않았다.

## 기계 검사 요약

- `bash .dc-rebuild/units/u06-style-and-lens/checks/run_checks.sh` → 마지막 줄 `PASS=39 FAIL=0`.
- `bash .dc-rebuild/units/u06-style-and-lens/checks/fault.sh` → 마지막 줄 `PASS=3 FAIL=0`, 종료 코드 0.
- 「변경 뒤 실행」 한 줄 → `ALL PASS`(같은 실행에서 `test_docs_drift.sh` `PASS=161 FAIL=0`, `test_lens_contract.sh` `PASS=51 FAIL=0`).
- `claude plugin validate ./` → `✔ Validation passed with warnings`.

## 기준별 판정

**C01 합격.** `run_checks.sh` 「[안전과 범위]」 일곱 줄 모두 PASS: 「원칙 파일이 ec61d338 과 같다(작업 트리 포함)」, 「봉인 기록(reviews·decisions)이 BASE 이후 커밋에서 고쳐지거나 지워지지 않았다」, 「봉인 기록이 작업 트리에서 바뀌지 않았다」, 「main 이 u06 시작 시점(f7143ad0)과 같다」, 「nested-orchestration·그 핸드오프가 BASE 이후 바뀌지 않았다」, 「Claude API 를 부르는 시험을 추가하지 않았다」, 「… 커밋하지 않은 변경이 없다」. main 이 움직이지 않아 커밋 대조는 필요 없었다.

**C02 합격.** `git diff --name-only e87de3d4 HEAD` 출력:
```
.dc-rebuild/units/u06-style-and-lens/checks/fault.sh
.dc-rebuild/units/u06-style-and-lens/checks/run_checks.sh
.dc-rebuild/units/u06-style-and-lens/criteria.md
output-styles/korean-concise.md
scripts/test_docs_drift.sh
scripts/test_lens_contract.sh
skills/lens-review/SKILL.md
```
`.dc-rebuild/` 밖 네 파일은 plan 165~167행 목록 안이다. `.claude-plugin/plugin.json`·`scripts/lens_contract.json` 은 바뀌지 않았다.

**C03 합격.** `run_checks.sh` 「커밋 제목 '한국어 간결 출력 스타일을 배포하고 렌즈 보고를 결론과 기각 수로 줄인다' 가 있다」 PASS. `git log --oneline` 첫 줄 `f400ee0e 한국어 간결 출력 스타일을 배포하고 렌즈 보고를 결론과 기각 수로 줄인다`.

**C04 합격.** 「[출력 스타일 — 머리]」 여섯 줄 PASS(파일 존재·커밋, 머리 형식, `name: 한국어 간결`, 비지 않은 description 한 줄, `keep-coding-instructions: true`, `force-for-plugin` 없음).

**C05 합격.** `run_checks.sh` 출력 `success=True`, `errors=0`, `styles=disciplined-coder:한국어 간결`, 「validate 가 출력 스타일 'disciplined-coder:한국어 간결' 하나만 인식한다」 PASS. plugin.json 수정 없이 인식됐다.

**C06 합격.** 기계: 「[출력 스타일 — 본문]」 다섯 줄 PASS(검사 전제, 원칙 문장과 글자 그대로 같은 줄, '결론', '합쇼체', '짧'). 판단: 본문(머리 제외 255자)을 원칙 `agent-principles.md` 22~24행과 대조했다. 설계 107행의 네 요소가 지시로 들어 있다. 결론 먼저는 「첫 문장에 결론을 써라.」, 짧게는 「짧게 써라.」, 합쇼체는 「대화 답은 동료에게 말하듯 자연스러운 합쇼체 문장으로 쓰고」, 영어 맥락에서의 한국어 답은 원칙 머리 문장 그대로다. 문장 조각·기호 나열을 권하는 지시는 없고, 오히려 「명사구·화살표·기호로 문장을 조각내지 마라」로 `TONE-AXIS` 와 같은 방향이다. 「짧게 써라. 분량은 다룰 내용을 줄여 맞추되 조건·범위·추정 표시는 남겨라」도 `TONE-AXIS` 문장을 옮긴 형태라 상충하지 않는다.

**C07 합격.** 「출력 스타일 머리·본문에 백틱 밖 금지어가 없다」 PASS.

**C08 합격.** 기계: 7번 줄 검사 아홉 줄 PASS. 판단: 새 7번 「사용자 보고에는 반영한 결론, 올릴 항목, `지적 N건 중 기각 M건` 한 줄, 기준 파일(`CRITERIA`·참조 파일)을 하나라도 읽지 못한 렌즈가 있으면 그 이름 한 줄만 적어라. 렌즈별 지적 수와 기각 목록은 기록 파일에만 적어라.」는 plan 171행 원문과 같은 뜻이다. 렌즈별 수·기각 목록을 사용자 보고에 적으라는 문장은 남지 않았고, 읽지 못한 렌즈 줄은 「있으면」 조건부라 설계 108행과 맞다. 옛 괄호의 「요건 탈락 포함」은 「기록」 절의 「기각 수(요건 탈락 포함, 작성자 편향 감시 지표)」로, 「요건 미달: <빠진 칸>」 표기는 기록 표의 기각 근거 칸 설명으로 옮겨졌다.

**C09 합격.** 기계: 「「기록」에 '렌즈별' 이 있다」, 「「기록」 표에 처분·기각 근거 칸이 그대로 있다」 PASS. 판단: 「기록」 절 항목 목록에 「렌즈별 지적 수」가 추가됐다. 7번이 기록으로 보낸 기각 목록(옛 정의: 지적 한 줄과 기각 근거 위치, 요건 미달 표기)은 표의 `지적`·`처분`(`기각`)·`기각 근거` 칸과, 새로 추가된 「`요건 미달: <빠진 칸>`을 적고」 문구가 모두 받는다.

**C10 합격.** 기계: C14 실행 로그에서 `PASS: lens-review 본문이 8,000자 이하다`, `PASS: lens-review 기록 형식에 기각 근거 칸이 있다`, `test_lens_contract.sh` `PASS=51 FAIL=0`. 판단: `git diff e87de3d4 HEAD -- scripts/lens_contract.json` 빈 출력이라 `read` 칸이 그대로다.

**C11 합격.** 기계: 「[워커의 check — Step 1]」 네 줄 PASS. 판단: plan 173행 세 문장마다 check 가 있다. ① 「출력 스타일(korean-concise)의 한국어 답 문장이 원칙 출력 머리 문장과 같다」(`test_docs_drift.sh`), ② 「출력 스타일(korean-concise)에 결론·합쇼체가 있다」와 「… force-for-plugin 이 없다」(`test_docs_drift.sh`), ③ 「lens-review 절차 7번이 기각 수 한 줄만 보고하고 렌즈별 수·기각 목록을 기록 파일로 보낸다」와 「… 기준 파일(CRITERIA)을 읽지 못한 렌즈를 보고에 남긴다」(`test_lens_contract.sh`). drift check 는 원칙 문장을 박지 않고 `CANON_OUT_LINE="$(awk '… /^## 출력[[:space:]]*$/ { f=1; next } f && NF { print; exit }' "$CANON")"` 로 원칙 파일에서 읽는다.

**C12 합격.** `fault.sh` 출력:
```
[F1 출력 스타일의 원칙 문장 한 글자 변경]
      FAIL: 출력 스타일(korean-concise)의 한국어 답 문장이 원칙 출력 머리 문장과 같다
  PASS: 원칙 문장 변경을 test_docs_drift.sh 가 잡는다
[F2 출력 스타일 머리에 force-for-plugin 추가]
      FAIL: 출력 스타일(korean-concise)에 force-for-plugin 이 없다
  PASS: force-for-plugin 추가를 test_docs_drift.sh 가 잡는다
[F3 lens-review 절차 7번을 옛 줄로 되돌림]
      FAIL: lens-review 절차 7번이 기각 수 한 줄만 보고하고 렌즈별 수·기각 목록을 기록 파일로 보낸다
      FAIL: lens-review 절차 7번이 기준 파일(CRITERIA)을 읽지 못한 렌즈를 보고에 남긴다
  PASS: 옛 절차 7번을 렌즈 계약이나 drift 검사가 잡는다
----
PASS=3 FAIL=0
```

**C13 합격.** 기계: 「옛 렌즈 보고 문구를 가리키는 살아 있는 참조가 0건이다」 PASS. 판단: 대조용 출력 일곱 줄을 읽었다. `docs/harness-handbook.md:89` 「기각 수를 보고한다」는 새 「지적 N건 중 기각 M건」과 같은 방향이다. `scripts/test_lens_contract.sh` 262~270행은 새 계약의 주석과 check, `skills/lens-review/SKILL.md` 49·89행은 새 7번과 「기록」, 67행과 `skills/managing-docs/SKILL.md:40` 은 출력 칸 소유와 원본 저장 규칙이다. 렌즈별 수나 기각 목록을 사용자 보고에 적으라는 현재 시제 지시는 없다.

**C14 합격.** 「변경 뒤 실행」 한 줄을 워크트리 루트에서 실행했고 출력 첫 줄이 `ALL PASS` 다(로그 10개 생성, `bad` 파일 없음).

**C15 합격.** `claude plugin validate ./` 마지막 줄 `✔ Validation passed with warnings`. 경고는 세 건이다. `plugins[0] plugin.json → version: No version specified …`(marketplace 검사), `version: No version specified …`(plugin 검사), `root: CLAUDE.md at the plugin root is not loaded as project context …`. 버전 경고 두 건은 구현 전과 같은 내용이고, CLAUDE.md 경고는 이번 단위가 바꾸지 않은 저장소 `CLAUDE.md` 에 대한 경고라 출력 스타일·plugin.json 변경 때문에 생긴 경고가 아니다. `run_checks.sh` 의 `--json` 경고 목록에도 버전 경고 한 건만 나왔다.

**C16 합격.** 기계: 「BASE 이후 scripts/·hooks/ 의 추가 줄에 bash 4 전용 구문이 없다(주석 줄 제외)」 PASS. 판단: `git diff e87de3d4 HEAD -- scripts/` 추가 줄에는 배열 선언·펼치기가 없고 문자열 변수(`STYLE`, `CANON_OUT_LINE`, `STYLE_BODY`, `LR`, `LR_S7`)와 `awk`·`grep`·here-string 만 쓴다. bash 3.2 실물 실행은 이 PC 에 bash 3.2 가 없어 확인하지 못했다.

## 기준 밖 관찰

- **lens-review 본문 여유 0자.** 워커 보고를 확인했다. `test_docs_drift.sh` 의 `body_chars` 와 같은 방식(머리 제외, `LC_ALL=C.UTF-8 wc -m`)으로 세면 `e87de3d4` 는 7951자, HEAD 는 8000자로 상한에 정확히 닿는다. 다음 단위가 `skills/lens-review/SKILL.md` 본문에 한 글자라도 추가하면 「lens-review 본문이 8,000자 이하다」가 실패한다.
- **출력 스타일과 원칙 출력 조항의 상충 여부.** 합쇼체 조항(`TONE-AXIS`)과 상충하는 본문 문장은 없다. 다만 세 군데에서 원칙보다 범위가 다르다.
  - 머리 `description` 의 「사용자에게 보내는 글은 한국어 합쇼체로 쓴다」는 합쇼체를 사용자에게 보내는 글 전체로 넓힌다. `TONE-AXIS` 는 합쇼체를 대화 답에 한정하고, 남에게 전달할 산출물은 사용자가 준 양식·문체를 따르게 한다. 본문은 「대화 답은 … 합쇼체」로 원칙과 같다. description 이 모델에게 지시로 실리는지는 확인하지 못했다.
  - 본문 「첫 문장에 결론을 써라. 지시면 실행 결과를, 질문이면 답을 먼저 쓰고」는 `ANSWER-SCOPE` 의 세 종류 중 알림(새 결과가 없으면 무엇을 기다리는지 한 줄)을 다루지 않는다. 결론 먼저와 상충하지는 않는다.
  - 「짧게 써라」 문장은 `ANSWER-SCOPE` 의 「다음 결정 재료라면 결정에 필요한 수치·근거까지 적어라」를 옮기지 않았다. 조건·범위·추정 표시는 남기라고 하지만, 결정에 필요한 수치까지 줄일 여지가 있다.
- 출력 스타일 본문의 지시 세 개는 불릿 목록이다. 원칙 본문과 같은 형식이라 문제로 보지 않았다.
