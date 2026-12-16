# u07-docs-refs 완료 기준

## 단위의 목적

README·저장소 `CLAUDE.md`·만드는 사람용 스킬 description 을 재건축 구조(u03~u06)에 맞추고, 바뀐 이름·문구를 가리키는 참조를 `scripts/test_docs_drift.sh` 가 계속 대조하게 한다. README 는 리마인더 인용을 훅 출력과 같게 하고, 효과 주장을 측정 기록 수치에 맞추며 측정하지 않은 변경은 측정하지 않았다고 적고, 권한 준비(자동 모드, 읽기 전용 명령 `permissions.allow` 예시, 백그라운드에서 EnterWorktree 피하기)와 출력 스타일 선택(`/config`)을 안내한다. 저장소 `CLAUDE.md` 는 측정을 미루면 핸드오프에 남기고 배포 승인 요청에 적는다는 문장과 시나리오 시험 실행 명령을 갖는다. 앞 단위 판정에서 넘어온 두 항목(managing-docs 의 `main` 표현, lens-review 글자 수 여유 0)도 이 단위가 맡는다. 원칙 `agent-principles.md` 는 고치지 않는다. 마지막 구현 단위다.

## 근거 문서

| 근거 | 위치 |
|---|---|
| 단위 정의(파일, 옛 문장 목록, Step 1~5, 커밋 제목) | `docs/superpowers/plans/2026-12-16-rebuild.md` 「단위 u07-docs-refs」(179~197행; 옛 문장 187행, Step 1 189행, 구현 191~195행, Step 4 196행, 커밋 197행) |
| 원칙 불변, 옛 문장 목록은 `spec_gate_sessionstart` 하나, 핸드북 「출력 스타일」 행은 고치지 않음(본문보다 우선) | 같은 plan 「원칙 수정 보류에 따른 조정」(34~41행, 특히 36·39행) |
| bash 3.2, ALL PASS·validate, 봉인 기록 불변, 손대지 않을 파일, API 시험 금지, 참조 정리 | 같은 plan 「Global Constraints」(13~25행) |
| README 권한 준비 | `docs/superpowers/specs/2026-12-16-rebuild-design.md` 유형 3 「새 구조」 4번(103행), 「뺀 항목」 권한 창 대기 기록 행(167행) |
| README·저장소 CLAUDE.md 갱신 내용 | 같은 설계 「다른 정리」 113·114행, 출력 스타일 107행 |
| 역할 이전과 참조 0건 | 같은 설계 「역할 이전과 참조 정리」(116~131행), 「비용 없는 정합성 검사」 139행(이름 실재) |
| 완료 기준(12-15 superseded, HANDOFF) | 같은 설계 「완료 기준」 180·182행 |
| 원칙 수정을 뺀 공백 | 같은 설계 「뺀 항목」 172행 |
| 만드는 사람용 스킬은 나누지 않고 description 만 좁힘 | `.dc-rebuild/answers.jsonl` 8행(`p3-maker-split`), plan 195행 |
| 플러그인은 권한 모드를 배포할 수 없음, 프로젝트 설정의 `auto` 는 적용되지 않음 | `.dc-rebuild/out/02b-harness-facts.md` 8행 |
| 앞 단위에서 넘어온 항목 | `.dc-rebuild/decisions.jsonl` u05 결정(20:42, managing-docs `main`), u06 결정(21:30, lens-review 8,000자 여유 0) |
| README 효과 주장 과장 진단 | `.dc-rebuild/LEADER.md` 「먼저 읽을 자료」 대리 세션 진단 |
| 측정 수치 원문 | `docs/domain-discipline.md` 「v2 상시 지시 검증」(94행~), 표 102~110행, 2026-11-16 보강 120행, 적대 점검 뒤 재측정 128행, 「2026-12-16 문장 단위 수정 시험」 130~132행 |
| 고정 문구 원본 | `hooks/reply_reminder_userpromptsubmit.sh`(매 턴 리마인더), `hooks/delegation_userpromptsubmit.sh`(위임 리마인더), `output-styles/korean-concise.md`(출력 스타일), `hooks/readonly_pretooluse.sh` 42행(기록 거부 문구) |
| 변경 뒤 실행 한 줄, validate, 결함 주입 지시 | 저장소 `CLAUDE.md` 「변경 뒤 실행」 |
| 위임 범위 밖(main 병합, 원본 폴더·다른 워크트리 수정 금지), 시험 보류 | `.dc-rebuild/LEADER.md` 「위임 범위」·「시험 보류」 |

## 검사 실행 방법

판정자는 워크트리 루트 `D:\projects\disciplined-coder\.claude\worktrees\rebuild` 에서 Git Bash 로, 워커가 커밋한 뒤에 하나씩 차례로 실행한다. 모든 검사는 Claude API 를 부르지 않는다(`claude plugin validate` 는 로컬 검사다).

1. `bash .dc-rebuild/units/u07-docs-refs/checks/run_checks.sh` — 안전 제약, 옛 이름 참조, README 리마인더 인용(훅 두 개를 임시 TMPDIR 로 실행해 출력 문구를 얻는다), README 권한 준비·출력 스타일·효과 주장 수치, 이름 실재, 저장소 CLAUDE.md 단락, 만드는 사람용 스킬 description, 넘어온 두 항목, 12-15 spec 과 HANDOFF, 워커 check 존재, bash 3.2 를 정적으로 본다. 합격은 마지막 줄 `PASS=<n> FAIL=0`. 약 10초. 구현 전 상태(c42c908e)에서는 `PASS=28 FAIL=24` 였다.
2. `bash .dc-rebuild/units/u07-docs-refs/checks/fault.sh` — 커밋된 HEAD 를 임시 폴더에 복제하고 결함 다섯 가지를 하나씩 넣어 `test_docs_drift.sh` 가 실패하는지 본다. 합격은 마지막 줄 `PASS=5 FAIL=0`. 약 8~10분(`test_docs_drift.sh` 한 번 약 95초, u05 기준 관측). 실제 저장소는 바꾸지 않는다.
3. C18 의 「변경 뒤 실행」 한 줄, C19 의 `claude plugin validate ./`.

2분을 넘는 실행(fault.sh, C18)은 Bash 도구 시간 제한을 600000ms 로 주거나 백그라운드로 실행한다.

## 인터페이스 계약

검사 스크립트가 아래 형식에 기댄다. 계약이 틀렸다고 보면 우회하지 말고 `objection` 으로 보고한다.

- README 의 매 턴 리마인더 인용은 훅 출력 세 줄(`- ` 로 시작)을 앞뒤 글자 없이 한 줄씩 그대로 둔다(`grep -qxF`). 코드 블록 안에 두어도 된다. 위임 리마인더 문구를 옮길 때도 훅 출력 한 줄과 같게 둔다. 설계 113행은 위임 리마인더 인용을 요구하지 않으므로 옮기지 않아도 된다.
- README 의 `permissions.allow` 예시는 ` ```json ` 으로 여는 코드 블록 안의 올바른 JSON(주석 없음)이고, `permissions.allow` 가 비지 않은 문자열 목록이다. 사용자 설정 파일 경로는 `~/.claude/settings.json` 으로 적는다.
- README 의 출력 스타일 안내는 출력 스타일 이름 `한국어 간결` 과 `/config` 를 쓴다.
- README 「왜 필요한가」 절의 수치는 `docs/domain-discipline.md` 「v2 상시 지시 검증」 절(그 아래 소절 포함)에 같은 글자로 있어야 한다. 「v2」처럼 영문자 바로 뒤의 숫자는 수치로 세지 않는다. 수치를 다른 절로 옮기면 이 검사는 그 절을 보지 않는다.
- 저장소 `CLAUDE.md` 의 측정 미룸 문장과 시나리오 실행 명령은 「에이전트원칙을 고칠 때」 절의 `**지시를 바꿀 때의 시험**` 단락부터 `**판독 페이지**` 단락 전까지에 두고, 낱말 `미루`·`핸드오프`·`배포 승인` 과 경로 `evals/scenario/<파일>.py` 를 쓴다.
- managing-docs 의 기본 브랜치 표현은 낱말 `기본 브랜치` 를 쓴다.
- 결함 주입은 실패한 `test_docs_drift.sh` 의 `FAIL:` 줄이 모두 주제 낱말을 포함해야 결함 때문에 실패했다고 본다. check 이름에 아래 낱말 중 하나를 넣는다. 옛 이름 `spec_gate_sessionstart|옛 문장|옛 이름|살아 있는 참조`, 리마인더 `리마인더|README|reminder`, 권한 `README|permissions|권한|자동 모드`, 이름 실재 `스킬|에이전트|실재|이름|README|lens-rebuttal`, CLAUDE.md `CLAUDE\.md|측정|핸드오프|미루`.

## 완료 기준

### 안전과 범위

**C01. 원칙 파일, 봉인 기록, 봉인 장치, main, 손대지 않을 파일이 그대로다.** 확인: `run_checks.sh` 「[안전과 범위]」의 「원칙 파일이 ec61d338 과 같다」, 「봉인 기록 …」 두 줄, 「main 이 u07 시작 시점(f7143ad0)과 같다」, 「nested-orchestration·그 핸드오프가 BASE 이후 바뀌지 않았다」, 「봉인 장치(seal_reviews.sh·_record_rules.sh·readonly_pretooluse.sh)가 BASE 이후 바뀌지 않았다」, 「핸드북 「출력 스타일」 행이 BASE 와 글자 그대로 같다」, 「Claude API 를 부르는 시험을 추가하지 않았다」, 「… 커밋하지 않은 변경이 없다」. main 이 움직였으면 스크립트가 `f7143ad0..main` 커밋을 출력한다. 판정자는 그 커밋이 u07 워커의 것이면 불합격, 다른 세션(원본 폴더의 대리 세션)의 것이면 이 줄만 합격으로 본다. 근거: plan 15~19·36·39행, `.dc-rebuild/LEADER.md` 「위임 범위」·「시험 보류」. 봉인 장치 불변은 넘어온 항목 1의 「이 저장소의 봉인 장치 동작은 그대로」에서 왔다.

**C02. 바꾼 파일이 단위 범위 안이다.** 확인(판단): 판정자는 `run_checks.sh` 가 출력하는 「BASE 이후 바뀐 파일」을 아래 허용 목록과 대조한다. `README.md`, 저장소 `CLAUDE.md`, `skills/domain-plugin`·`domain-pruning`·`domain-readme`·`review-llm-calls`·`managing-docs` 의 `SKILL.md`, `scripts/test_docs_drift.sh`(plan 181~183행과 넘어온 항목 1). `scripts/_doc_keys.sh` 는 공통 목록을 거기에 둘 때만, `skills/lens-review/SKILL.md` 는 C14 를 지킬 때만, `docs/harness-handbook.md` 는 C01 의 「출력 스타일」 행을 건드리지 않고 이 단위의 참조 정리일 때만, `HANDOFF-rebuild-measurements.md` 는 측정 항목을 덧붙일 때만 허용한다. `.dc-rebuild/` 아래 변경은 무관하다. 그 밖의 파일은 바꾼 이유가 이 단위의 참조 정리(plan 23행)여야 한다.

**C03. 커밋 제목이 plan 대로다.** 확인: `run_checks.sh` 「커밋 제목 'README·저장소 지침·스킬 설명을 재건축 구조에 맞추고 옛 문장 참조 검사를 둔다' 가 있다」. 근거: plan 197행.

### 옛 문장 참조(plan 187·189행, 조정 39행)

**C04. `spec_gate_sessionstart` 를 가리키는 살아 있는 참조가 0건이고, drift 가 그 목록을 소유한다.** 확인(기계): `run_checks.sh` 「[옛 문장 참조 — spec_gate_sessionstart]」 두 줄. `git grep --untracked` 에서 공통 제외 목록(`docs/superpowers/`·`HANDOFF-*.md`·`reply-edit/`·`scripts/trial_reply_edit.py`, `scripts/_doc_keys.sh` 의 `REMOVED_REF_EXCLUDES`), `.dc-rebuild/`, 목록을 가진 `scripts/test_docs_drift.sh` 를 빼고 「(2026-12-16 이전 문구)」를 붙인 줄을 뺀 결과가 0건이어야 한다. 구현 전에도 0건이었으므로 변별은 C17 의 F1 이 본다. 확인(판단): 판정자는 drift 에 추가된 옛 문장 check 가 `LIVE_DOCS` 와 `REMOVED_REF_EXCLUDES` 를 쓰는지(plan 187행 「대상은 기존 `LIVE_DOCS` 와 공통 제외 목록을 따르고」), 목록이 `spec_gate_sessionstart` 하나인지 본다. 원칙에 남은 다섯 문장(`최우선으로 지켜라` 등)을 목록에 넣으면 원칙 자신과 그 근거 행이 걸려 실패하므로 넣으면 불합격이다(조정 39행).

### README

**C05. README 의 리마인더 인용이 훅 출력과 같다.** 확인(기계): `run_checks.sh` 「[README — 리마인더 인용]」. 훅 `hooks/reply_reminder_userpromptsubmit.sh` 를 실행해 얻은 세 줄이 README 에 한 줄씩 그대로 있고, BASE README 46~48행의 옛 인용 세 줄이 남지 않아야 한다. README 가 위임 리마인더 문구(「진행을 맡기는 말」)를 옮겼다면 `hooks/delegation_userpromptsubmit.sh` 출력 한 줄과 같아야 한다. 근거: 설계 113행 「리마인더 인용을 실제 문구로 바꾸고」. 위임 리마인더 인용 여부: 설계 113행과 plan 189행은 「리마인더 인용」만 적고 위임 리마인더를 따로 요구하지 않는다. 그래서 인용 자체는 요구하지 않고, 옮겼으면 같아야 한다는 조건만 둔다.

**C06. README 에 권한 준비 안내가 있다.** 확인(기계): `run_checks.sh` 「[README — 권한 준비와 출력 스타일 안내]」의 `자동 모드`, `permissions.allow`, `EnterWorktree`, `~/.claude/settings.json` 네 줄과 JSON 예시 두 줄(올바른 JSON 이고 allow 가 비지 않음, allow 에 push·commit·reset·rm·Write·Edit·curl 같은 쓰기·전송 규칙이 없음). 확인(판단): 판정자는 README 의 권한 준비 문단을 설계 103행과 `.dc-rebuild/out/02b-harness-facts.md` 8행과 대조해 아래를 본다.
- 자동 모드를 사용자 설정(`~/.claude/settings.json`)이나 실행 옵션으로 켜라고 안내하고, 프로젝트 설정(`.claude/settings.json`)에 `auto` 를 넣으라고 하지 않는다(02b 8행 「프로젝트 설정의 `auto`·`bypassPermissions` 는 적용되지 않는다」).
- 플러그인이 권한 모드를 대신 켜 준다고 적지 않는다(02b 8행, 설계 103행 「플러그인은 권한 모드를 배포할 수 없어 사용자 설정 안내로 둔다」).
- `permissions.allow` 예시가 자주 쓰는 읽기 전용 확인 명령이다(설계 103행).
- 백그라운드 세션에서 EnterWorktree 권한 창을 피하는 방법이 사용자가 따라 할 수 있는 형태로 있다(설계 103행, 사례는 설계 93행).
- 대화로 준 허용이 분류기 판정에 반영된다고 단정하지 않는다(설계 100행 「확인하지 못했다」).

**C07. README 에 출력 스타일 선택 안내가 있다.** 확인(기계): 같은 절의 `한국어 간결`, `/config`, `force-for-plugin: true` 없음 세 줄. 확인(판단): README 가 출력 스타일을 사용자가 `/config` 에서 고르는 선택으로 설명하고, 고르지 않으면 적용되지 않는다는 사실과 어긋나는 문장(예: 설치하면 자동 적용)이 없는지 본다. 근거: 설계 107행 「`force-for-plugin` 은 켜지 않고 README 에 `/config` 로 고르는 방법을 적는다」. 설명하는 내용(결론 먼저, 짧게, 한국어 합쇼체)은 `output-styles/korean-concise.md` 와 대조한다.

**C08. README 효과 주장이 측정 기록 수치와 맞고, 측정하지 않은 변경은 측정하지 않았다고 적는다.** 확인(기계): `run_checks.sh` 「[README — 효과 주장과 측정 기록]」. README 「왜 필요한가」의 수치가 모두 `docs/domain-discipline.md` 「v2 상시 지시 검증」 절에 있고, 그 절을 가리키며, README 어딘가에 `측정하지 않`·`측정이 없`·`측정 없` 중 하나가 있어야 한다. 확인(판단): 판정자는 스크립트가 출력한 README 「왜 필요한가」 본문과 재건축 관련 문장을 아래 원문과 대조한다.
- 인용한 수치가 원문 표와 같은 구분의 값이다(예: 「106개 중 58개 개선, 20개 악화」는 `docs/domain-discipline.md` 104행 「전체(판정자)」). 다른 구분의 수를 섞으면 불합격이다.
- 그 뒤 문구 수정의 효과를 개선으로 적지 않는다. 원문은 2026-11-16 보강 95턴 개선 34·악화 32(p=0.45, 120행), 적대 점검 뒤 79턴 개선 28·악화 30(p=0.65, 128행), 2026-12-16 두 변경안 모두 채택 기준 미달·되돌림(132행)이다. 현행 README 19행 「그 뒤 문구를 고친 내용은 격리된 환경에서 … 시험으로만 확인했습니다」는 재현 시험에서 차이가 없었던 위 기록과 다르므로 그대로 두면 불합격이다.
- 재건축으로 생긴 변경(위임 리마인더, 출력 스타일, Stop 게이트 범위, 기록 봉인 범위, 렌즈 보고)은 효과를 측정하지 않았다고 적는다. 원문은 설계 「측정」 143~145행과 `HANDOFF-rebuild-measurements.md` 「측정 항목」 표다.
- 전체 개선을 인용하면 사용자가 지적한 턴에서는 판정자 기준 개선 8·악화 14(p=0.93, 105행)로 개선이 확인되지 않았다는 사실도 함께 적는다. 이 항목은 plan 이 직접 정하지 않았고, 기준 작성자가 리더 지시서의 진단 「README 의 효과 주장 과장」에서 끌어 넣었다.
- 「Claude 는 대부분의 결정을 권장안대로 진행하고 … 결정만 묻습니다」(현행 17행) 같은 행동 서술은 플러그인이 지시하는 내용으로 적고, 측정으로 보장된 효과처럼 적지 않는다.

**C09. README 의 동작 설명이 재건축 뒤 장치와 상충하지 않는다.** 확인(판단): 판정자는 README 「이렇게 동작한다」·「주요 기능」·「문제 해결」을 아래 원본과 대조해 사실과 다른 문장이 없는지 본다.
- 설계 문서 리뷰 설명이 Stop 게이트의 현재 범위(이 세션이 쓴 신규 spec·plan 만 봄, 저장소 `CLAUDE.md` 「Stop 리뷰 게이트의 범위」)와 상충하지 않는다.
- 「파일 수정이 거부될 때」가 읽기 전용 거부 문구(`hooks/readonly_pretooluse.sh` 42행)와 봉인 범위(`main` 에 들어간 기록만)와 상충하지 않는다.
- 위임 리마인더를 설명하면 그 조건(맡기는 말 뒤의 같은 세션 메시지에만, 철회 표현 뒤에는 붙지 않음)이 `hooks/delegation_userpromptsubmit.sh` 머리 주석과 같다.
- 원칙 문장을 고쳤다고 적지 않는다(원칙은 이번 범위에서 뺐다, 설계 172행).
이 기준은 단위 이름 「README … 를 재건축 구조에 맞추고」(plan 179행)와 설계 113행에서 왔다. 문장을 새로 쓰라는 요구가 아니라 상충하는 문장이 없어야 한다는 요구다.

### 이름 실재(plan 189행, 설계 139행)

**C10. 원칙·README·스킬이 가리키는 스킬·에이전트·커맨드 이름이 실제로 있다.** 확인(기계): `run_checks.sh` 「[원칙·README·스킬이 가리키는 …]」 두 줄. 이 검사는 `disciplined-coder:X`·`@agent-disciplined-coder:X` 꼴, 백틱 안의 `lens-`·`domain-`·`review-`·`researching-`·`managing-`·`citation-` 로 시작하는 이름과 `side-by-side`, 하이픈이 든 슬래시 커맨드를 모아 `skills/`·`agents/`·`workflows/`·`commands/`·`docs/` 에서 찾는다. Claude Code 내장 커맨드 `/reload-plugins` 는 뺀다. `skills/nested-orchestration/` 은 이 재건축에서 손대지 않으므로(plan 18행) 대상에서 뺀다. 변별은 C17 의 F4 가 본다. 확인(판단): 판정자는 워커의 drift check 가 superpowers 처럼 다른 플러그인의 이름(`brainstorming`·`writing-plans`·`kw-doc-formats`)을 없는 이름으로 잡지 않는지, 이름 목록을 스크립트에 손으로 적지 않고 `skills/`·`agents/` 폴더에서 도출하는지 본다(저장소 `CLAUDE.md` 「변경 뒤 실행」의 「기대 개수를 숫자로 박지 않는다」와 같은 취지).

### 저장소 CLAUDE.md(plan 193행, 설계 114행)

**C11. 「지시를 바꿀 때의 시험」에 측정 미룸·핸드오프 문장과 시나리오 시험 실행 명령이 있다.** 확인(기계): `run_checks.sh` 「[저장소 CLAUDE.md — 측정 미룸과 핸드오프]」 네 줄(단락 존재, `미루`·`핸드오프`, `배포 승인`, `evals/scenario/*.py` 경로가 실재). 확인(판단): 판정자는 새 문장을 plan 193행 원문 「사용자가 측정을 미루면 실행하지 않고 핸드오프에 남기고, 배포 승인 요청에 그 사실을 적는다」와 대조해 같은 뜻인지 본다. 시나리오 실행 명령은 `evals/scenario/README.md` 「실행」(9~15행)의 명령과 같아야 하고, 실행 전 승인(예상 비용 제안, 같은 README 7행)을 빼고 무조건 실행하라는 문장으로 읽히면 불합격이다. 핸드오프 파일 이름을 적으면 실재하는 이름(`HANDOFF-rebuild-measurements.md`)이어야 한다.

### 만드는 사람용 스킬(plan 195행, answers.jsonl 8행)

**C12. 네 스킬은 description 만 바뀌고, 발동 조건이 만들거나 고칠 때로 좁아졌다.** 확인(기계): `run_checks.sh` 「[만드는 사람용 스킬 description]」. 네 스킬 모두 BASE 이후 `description:` 줄 밖의 변경이 없고, `domain-plugin` 과 `domain-pruning` 의 description 이 BASE 와 다르다. 기존 drift check(「스킬 description 합계가 2,002자보다 작다」, 「스킬 description 에 백틱 밖 금지어가 없다」, 「… YAML 평문으로 안전하다」, 「… 접힘·블록 형식이 아니다」)는 C18 의 ALL PASS 에 들어 있다. 확인(판단): 판정자는 스크립트가 출력한 BASE·HEAD description 을 plan 195행 「플러그인·훅·스킬·README·런타임 LLM 호출을 만들거나 고칠 때로 발동 조건을 좁힌다」와 `.dc-rebuild/answers.jsonl` 8행 「각 스킬의 description 만 좁혀 불필요한 발동을 줄인다」와 대조한다. 특히 `domain-pruning` 의 「프로젝트 테스트·스크립트·코드·문서가 과한지 리뷰하거나」처럼 아무 프로젝트에서나 발동하던 조건과 `domain-plugin` 의 「훅·상시 지시가 과한지 리뷰할 때」처럼 만들거나 고치는 작업이 아닌 조건이 남았는지 본다. `domain-readme`·`review-llm-calls` 는 이미 만들거나 고칠 때로 좁혀져 있으면 바꾸지 않아도 된다. 좁힌 뒤에도 `skills/managing-docs/SKILL.md` 58·59행의 포인터(README 쓸 때 `domain-readme`, 플러그인·훅·사용자 설정 파일 고칠 때 `domain-plugin`)와 저장소 `CLAUDE.md` 「변경 뒤 실행」 마지막 단락의 `domain-pruning` 사용 시점이 새 description 의 발동 조건 안에 드는지 본다.

### 앞 단위에서 넘어온 항목

**C13. managing-docs 가 `main` 을 기본 브랜치로 읽히게 쓴다.** 확인(기계): `run_checks.sh` 「managing-docs 에 '기본 브랜치' 가 있다」와 C01 의 봉인 장치 불변. 확인(판단): 판정자는 `skills/managing-docs/SKILL.md` 의 `main` 이 든 줄(구현 전 25·38행, 스크립트가 출력한다)을 읽고, 다른 프로젝트에서 기본 브랜치가 `main` 이 아니면 그 기본 브랜치로 읽힌다는 뜻이 드러나는지 본다. 이 저장소의 봉인 규칙(저장소 `CLAUDE.md` 「리뷰 기록 봉인」의 `main`)과 상충하지 않아야 한다. 근거: `.dc-rebuild/decisions.jsonl` u05 결정(2026-12-16 20:42), 리더가 넘긴 항목 1.

**C14. lens-review 본문에 글자를 보태지 않았다.** 확인(기계): `run_checks.sh` 「lens-review 본문 글자 수가 BASE 이하이고 8,000자 이하다」(머리를 뺀 본문을 `C.UTF-8` 글자로 센다. BASE 는 8,000자). 기존 drift check 「lens-review 본문이 8,000자 이하다」도 C18 에 들어 있다. 근거: `.dc-rebuild/decisions.jsonl` u06 결정(21:30), 리더가 넘긴 항목 2. 8,000자 상한 자체의 근거는 `scripts/test_docs_drift.sh` 38행의 기존 check 이고 이 기준 작성자가 정한 값이 아니다.

### 설계 완료 기준의 공통 항목(plan 196행, 설계 182행)

**C15. 12-15 spec 머리에 superseded 표시가 있고 `HANDOFF-rebuild-measurements.md` 가 있다.** 확인: `run_checks.sh` 「[12-15 spec 머리와 측정 핸드오프]」 두 줄(12-15 spec 머리 12줄의 `superseded`, 워크트리 최상위 HANDOFF 파일의 존재와 커밋). 구현 전에도 둘 다 통과했다(앞 단위가 이미 두었다). 이 단위는 두 파일을 지우거나 표시를 빼지 않으면 된다.

### 워커의 검사(plan Step 1~2)

**C16. drift 에 plan Step 1 의 check 다섯 가지가 있다.** 확인(기계): `run_checks.sh` 「[워커의 check — Step 1]」 여섯 줄(`spec_gate_sessionstart`, `reply_reminder` 와 `README`, `permissions.allow` 와 `자동 모드`, `/config` 나 `한국어 간결`, `skills/` 와 `agents/`, `핸드오프`). 확인(판단): 판정자는 추가된 check 를 plan 189행의 다섯 문장(「옛 문장을 가리키는 살아 있는 참조가 없다」, 「README 의 리마인더 인용이 훅 출력과 같다」, 「README 에 출력 스타일·자동 모드·`permissions.allow` 안내가 있다」, 「원칙·README·스킬이 가리키는 스킬·에이전트 이름이 실제로 있다」, 「저장소 CLAUDE.md 에 측정을 미루면 핸드오프에 남긴다는 문장이 있다」)과 대조해 문장마다 check 가 하나 이상 있는지 본다. 리마인더 check 는 훅 스크립트에서 문구를 읽어 대조해야 하고 리마인더 문장을 drift 스크립트 안에 글자로 다시 적으면 불합격이다(저장소 `CLAUDE.md` 「변경 뒤 실행」 「문장을 박으면 표현만 고쳐도 검사가 실패한다」). Step 2 의 실패 확인은 워커 보고와 아래 「구현 전 관측」, C17 로 갈음한다.

**C17. 결함 주입에서 워커 check 가 실패한다.** 확인: `fault.sh` 마지막 줄 `PASS=5 FAIL=0`. 결함은 (F1) README 끝에 `hooks/spec_gate_sessionstart.sh` 를 가리키는 줄 추가, (F2) README 의 매 턴 리마인더 인용 첫 줄 「답하라.」를 「답해라.」로 변경, (F3) README 의 `permissions.allow` 를 모두 `permissions` 로 변경, (F4) README 의 `` `lens-rebuttal` `` 을 `` `lens-rebuttals` `` 로 변경, (F5) 저장소 `CLAUDE.md` 의 표가 아닌 줄에서 `핸드오프` 를 `기록` 으로 변경이다. 각 결함에서 `test_docs_drift.sh` 가 0 이 아닌 코드로 끝나고 `FAIL:` 줄이 모두 인터페이스 계약의 주제 낱말과 맞아야 한다. 근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」 마지막 단락, plan 189·190행. 이 단위는 봉인·관리블록 같은 핵심 계약을 바꾸지 않으므로(C01) 결함은 이 단위가 둔 check 다섯 가지로 좁혔다(리더 지시 「짧게」).

### 저장소 전체 계약

**C18. 「변경 뒤 실행」 순차 한 줄이 ALL PASS 다.** 확인: 워크트리 루트에서 아래를 실행해 마지막 출력이 `ALL PASS` 다.
`d=$(mktemp -d); for t in scripts/test_*.sh; do bash "$t" > "$d/$(basename "$t").log" 2>&1 || echo "$t" >> "$d/bad"; done; if [ -s "$d/bad" ]; then echo "FAILED:"; while read -r t; do echo "--- $t"; grep 'FAIL:' "$d/$(basename "$t").log"; done < "$d/bad"; else echo "ALL PASS"; fi`
근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」, plan 22·196행.

**C19. `claude plugin validate ./` 가 통과한다.** 확인: 워크트리 루트에서 실행해 `Validation passed`(경고가 있으면 `Validation passed with warnings`)가 나온다. 구현 전 경고는 `No version specified …`(마켓플레이스·plugin.json 각 한 건)와 `CLAUDE.md at the plugin root is not loaded as project context` 한 건이었다(2026-12-16 관측). 확인(판단): 이 밖의 경고가 새로 나오면 판정자가 읽고, 이번 변경 때문에 생긴 경고면 불합격이다. 근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」, plan 196행.

**C20. bash 3.2 호환.** 확인(기계): `run_checks.sh` 「BASE 이후 scripts/·hooks/ 의 추가 줄에 bash 4 전용 구문이 없다(주석 줄 제외)」(mapfile·readarray·연관 배열·nameref·coproc·`;;&`·`&>>`·`|&`·`${x@Q}`·대소문자 변환 확장·음수 길이 부분 문자열). 확인(판단): 판정자는 `git diff c42c908e HEAD -- scripts/` 의 추가 줄에서 `set -u` 아래 길이 검사 없이 펼치는 빈 배열(`"${a[@]}"`)이 없는지 본다. 기존 `ref_excluded` 가 펼치는 `REMOVED_REF_EXCLUDES` 는 비지 않은 배열이라 대상 밖이다. bash 3.2 실물 실행은 이 PC 에 bash 3.2 가 없어 확인하지 못한다. 근거: plan 9·21행.

## 구현 전 관측

기준 작성자가 2026-12-16 구현 전 상태(c42c908e)에서 실행한 결과다.
- `run_checks.sh`: `PASS=28 FAIL=24`, 약 10초. 통과한 줄은 안전 제약 아홉 줄, 옛 이름 두 줄(구현 전에도 0건), 훅 출력 전제 두 줄, `force-for-plugin` 없음, 효과 주장 수치 세 줄(현행 수치 106·58·20 이 참고서에 있음), 이름 실재 두 줄, CLAUDE.md 단락 전제, 네 스킬의 본문 불변 네 줄, lens-review 글자 수, 12-15 spec·HANDOFF 두 줄, bash 3.2 다. 실패는 README 리마인더 인용(현행 README 46~48행이 훅 출력과 다름), README 권한·출력 스타일 안내 전부, 측정 없음 문장, CLAUDE.md 측정 미룸 세 줄, description 변경 두 줄, managing-docs 기본 브랜치, 워커 check 여섯 줄이다.
- 이름 실재 검사는 구현 전 README 의 `/reload-plugins`(Claude Code 내장)를 처음에 없는 이름으로 잡아, 내장 커맨드 예외를 두었다.
- `fault.sh` 는 구현 전에는 F2 주입이 실패한다(README 에 훅 첫 줄이 없다). 변별은 판정 때 처음 확인된다. 복제본에 `main` 을 만드는 단계는 u06 `fault.sh` 와 같은 방법이고 그때 확인되었다.
- `claude plugin validate ./`: `Validation passed with warnings`, 경고는 C19 에 적은 세 건.

## 근거 없는 가정과 확인하지 못한 규격

- C06 의 쓰기·전송 규칙 정규식(push·commit·reset·rebase·merge·rm·del·Remove-Item·--force·mv·cp·Write·Edit·curl·wget·tee·`>`)은 「읽기 전용 확인 명령」(설계 103행)을 기계로 근사한 목록이고 근거 없는 가정이다. 판정자 판단(C06)이 최종이다.
- C08 의 「지적한 턴 결과를 함께 적는다」와 C09 전체, C10 의 이름 꼴(접두사 목록), C12 의 「domain-plugin·domain-pruning 은 바뀌어야 한다」는 plan 이 직접 정하지 않았고 기준 작성자가 plan 195행·설계 113행·리더 지시서 진단에서 끌어 넣었다.
- C08 의 수치 대조는 README 「왜 필요한가」 절만 본다. 다른 절에 효과 수치를 두면 기계 검사가 보지 않으므로 판정자가 C08 판단 항목으로 본다.
- 자동 모드를 켜는 정확한 설정 키와 값(`defaultMode` 등)은 저장소 안 문서로 확인하지 못했다. 02b 는 「기본 모드는 사용자 설정이나 관리 설정에서 정한다」까지만 적는다. 확인 방법: README 에 적힌 설정을 실제 `~/.claude/settings.json` 에 넣고 새 세션의 권한 모드 표시를 본다(전역 설정 수정이라 리더 위임 범위 밖, 판정에는 쓰지 않는다).
- 소요 시간(약 10초, 약 95초, 8~10분)은 이 PC 의 관측과 추정이고 상한 기준이 아니다.
