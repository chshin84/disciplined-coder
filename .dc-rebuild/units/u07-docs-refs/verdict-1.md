합격

# u07-docs-refs 판정 1차

- 판정 대상: 브랜치 `rebuild`, 워커 커밋 c02e7954(BASE c42c908e). 판정 시작 시 `git status --short` 출력 없음.
- 판정자가 워크트리 루트에서 Git Bash 로 하나씩 차례로 실행했다. 서브에이전트는 쓰지 않았고 verdict 밖의 파일은 고치지 않았다.

## 실행한 명령과 전체 결과

| 명령 | 결과 |
|---|---|
| `bash .dc-rebuild/units/u07-docs-refs/checks/run_checks.sh` | 마지막 줄 `PASS=52 FAIL=0` |
| `bash .dc-rebuild/units/u07-docs-refs/checks/fault.sh` | 마지막 줄 `PASS=5 FAIL=0`, 종료 코드 0 |
| 「변경 뒤 실행」 순차 한 줄(`scripts/test_*.sh` 10개) | `ALL PASS`(`test_docs_drift.sh` 는 `PASS=169 FAIL=0`) |
| `claude plugin validate ./` | `✔ Validation passed with warnings` |

## 기준별 판정

**C01 합격.** run_checks 「[안전과 범위]」 9줄이 모두 PASS: 원칙 파일 ec61d338 과 같음, 봉인 기록 두 줄, `main 이 u07 시작 시점(f7143ad0)과 같다`(main 커밋 출력 없음), nested-orchestration 불변, 봉인 장치 불변, 핸드북 「출력 스타일」 행 불변, API 시험 추가 없음, 커밋하지 않은 변경 없음.

**C02 합격.** run_checks 가 출력한 BASE 이후 바뀐 파일: `.dc-rebuild/units/u07-docs-refs/` 아래 3개(무관), `CLAUDE.md`, `README.md`, `scripts/test_docs_drift.sh`, `skills/domain-plugin/SKILL.md`, `skills/domain-pruning/SKILL.md`, `skills/managing-docs/SKILL.md`. 모두 허용 목록 안이다. `_doc_keys.sh`·lens-review·핸드북·HANDOFF 는 바뀌지 않았다.

**C03 합격.** `PASS: 커밋 제목 'README·저장소 지침·스킬 설명을 재건축 구조에 맞추고 옛 문장 참조 검사를 둔다' 가 있다`. `git log --oneline -1` 도 같은 제목.

**C04 합격.** 기계: `PASS: hooks/spec_gate_sessionstart.sh 가 없다`, `PASS: spec_gate_sessionstart 를 가리키는 살아 있는 참조가 0건이다`. 판단: `git diff c42c908e HEAD -- scripts/` 에서 목록은 `OLD_REFS_RE='spec_gate_sessionstart'` 하나이고 원칙의 다섯 문장은 넣지 않았다. 검사 루프는 `$LIVE_DOCS` 와 `hooks scripts workflows commands evals .claude/settings.json` 을 대상으로 `ref_excluded`(REMOVED_REF_EXCLUDES)를 적용하고, `old_ref_hits` 가 「v1 조항 근거」 절과 「(2026-12-16 이전 문구)」 줄을 뺀다. plan 187행의 대상·제외 규칙과 맞다.

**C05 합격.** `PASS: 매 턴 리마인더 훅 출력을 얻었다(검사 전제, 세 줄)`, `PASS: README 에 매 턴 리마인더 세 줄이 훅 출력과 글자 그대로 같은 줄로 있다`, `PASS: README 에 BASE 의 옛 리마인더 인용 세 줄(46~48행)이 남지 않았다`. README 78~80행이 훅 출력과 같다. 위임 리마인더 문구는 옮기지 않았다(`README 에 위임 리마인더 문구 인용이 없다`).

**C06 합격.** 기계: 네 낱말 줄과 JSON 두 줄 PASS(`allow=Bash(git status:*) | Bash(git log:*) | Bash(git diff:*) | Bash(git show:*) | Bash(ls:*) | Read | Grep | Glob`, `write-like=` 비어 있음). 판단(README 39~63행을 02b 8행·설계 93·100·103행과 대조):
- 자동 모드는 「사용자 설정(`~/.claude/settings.json`)의 기본 권한 모드나 실행 옵션으로 켭니다. 프로젝트 설정(`.claude/settings.json`)에 넣은 자동 모드는 적용되지 않습니다」로 02b 8행과 같다.
- 「플러그인은 권한 모드나 허용 규칙을 대신 켤 수 없으므로」로, 플러그인이 켜 준다고 적지 않는다.
- allow 예시는 상태·이력·차이 조회와 읽기 도구다.
- EnterWorktree 회피는 「세션을 열기 전에 터미널에서 `git worktree add <폴더> -b <브랜치>` 로 워크트리를 만들고, 그 폴더에서 Claude Code 를 실행합니다」로 따라 할 수 있다.
- 「대화에서 「해도 된다」고 허용한 말이 분류기 판정에 반영되는지는 확인하지 못했습니다」로 단정하지 않는다.

**C07 합격.** 기계: `한국어 간결`, `/config`, force-for-plugin 없음 세 줄 PASS. 판단: README 67행 「설치만으로는 적용되지 않으며, 쓰려면 … `/config` 를 열어 출력 스타일로 `한국어 간결` 을 고릅니다」, 9행 「권한과 출력 스타일은 선택해 설정」, 102행 「`/config` 에서 `한국어 간결` 을 고르면」. 자동 적용으로 읽히는 문장은 없다. 설명 내용(한국어, 결론 먼저 짧게, 대화 답 합쇼체, 도구 출력이 영어여도 한국어, 코딩 지침 유지)은 `output-styles/korean-concise.md` 의 description·본문과 같다.

**C08 합격.** 기계: 수치 `0.93 106 14 20 58 8` 이 모두 참고서 절에 있고, 절을 가리키고, 「측정하지 않」 문장이 있다(세 줄 PASS). 판단(README 13~21행을 `docs/domain-discipline.md` 94~132행과 대조):
- 「판정자 기준으로 사용자 메시지 106개 중 58개 … 20개」는 104행 「전체(판정자) | 58 | 20 | 28」, 숨긴 세트 106턴(98행)과 같은 구분이다.
- 「사용자가 직전 답을 지적한 메시지만 보면 나은 답 8개, 나쁜 답 14개(p=0.93)로 개선이 확인되지 않았습니다」는 105행 「지적한 턴(판정자) | 8 | 14 | 24 | −0.01 | 0.93」과 같은 구분이다. 전체 개선과 함께 적었다.
- 「그 뒤 원칙 문구를 고친 세 차례의 시험은 모두 차이가 없거나 채택 기준에 못 미쳤습니다」는 120행(95턴 34·32, p=0.45), 128행(79턴 28·30, p=0.65), 132행(두 변경안 모두 채택 기준 미달·되돌림)과 방향이 맞다. BASE 19행 「격리된 환경에서 … 시험으로만 확인했습니다」는 지워졌다.
- 21행 「재건축으로 새로 넣거나 바꾼 장치(위임 리마인더, 출력 스타일, 설계 문서 리뷰의 대상 범위, 기록 봉인 범위, 렌즈 보고 형식)는 효과를 측정하지 않았습니다」는 설계 「측정」 143~145행과 맞고 HANDOFF 를 가리킨다.
- 17행은 「원칙에는 … 먼저 물으라는 지시가 있습니다. Claude 가 모든 답에서 이 지시를 지킨다는 보장은 없습니다」로, 행동 서술을 지시로 적었다.
- README 전체에서 측정하지 않은 장치를 측정했다고 적은 문장은 찾지 못했다. 다만 이 절의 「세 차례」「모두」 표현과 핸드북 기록의 차이는 아래 기준 밖 관찰 4에 적었다.

**C09 합격.** README 71~109·141~168행을 원본과 대조했다.
- 설계 문서 리뷰(94·104행 「그 세션이 직접 쓴 문서만 대상이고, 다른 세션이 같은 폴더에 둔 문서 때문에 멈추지는 않습니다」)는 저장소 `CLAUDE.md` 51행 「Stop 리뷰 게이트의 범위」와 같다.
- 「파일 수정이 거부될 때」(164행 「리뷰·결정 기록이 거부되었으면 … 다음 차수 파일을 새로 만들므로」)는 `hooks/readonly_pretooluse.sh` 42행 거부 문구(다음 차수 파일, 작업 브랜치 기록은 `## 정정` 덧붙임)와 상충하지 않는다. README 는 봉인 범위를 넓게 적지 않았다.
- 위임 리마인더(83행 「그 뒤 같은 세션의 메시지마다 한 줄을 더 보내 … 「물어보고 해」처럼 맡김을 거두는 말을 하면 그 한 줄은 더 붙지 않습니다」)는 `hooks/delegation_userpromptsubmit.sh` 머리 주석(맡김 뒤 같은 세션, 철회 `물어보(고|자)` 이면 표식 삭제)과 같다. 예시 「알아서 해」「묻지 말고 진행해」는 맡김 정규식에 든다.
- 원칙 문장을 고쳤다고 적은 곳은 없다.

**C10 합격.** 기계: `PASS: 원칙·README·스킬(nested-orchestration 제외)이 가리키는 플러그인 소유 이름이 모두 실재한다`, `PASS: README 렌즈 표의 에이전트 네 개가 agents/ 에 있다`. 판단: drift 의 `OWN_NAMES`·`OWN_PREFIX` 는 `ls -d skills/*/`, `ls agents/*.md` 등 폴더에서 도출하고 이름을 손으로 적지 않는다. 백틱 이름은 자기 스킬·에이전트 이름의 첫 낱말로만 걸러 `brainstorming`·`writing-plans`·`kw-doc-formats` 는 대상이 되지 않는다. F4 결함에서 실패했다(C17).

**C11 합격.** 기계: 네 줄 PASS. 판단: 저장소 `CLAUDE.md` 37행 「사용자가 측정을 미루면 실행하지 않고 워크트리 최상위의 핸드오프(`HANDOFF-<주제>.md`)에 항목·실행 명령·예상 비용을 남기고, 배포 승인 요청에 측정하지 않았다는 사실과 그 핸드오프를 적는다」는 plan 193행과 같은 뜻이다. 실재하지 않는 핸드오프 파일 이름은 적지 않았다(자리표시 형태). 39행의 명령 `snapshot.py … --repo .`, `run_all.py <플러그인 A> <플러그인 B> --max-budget-usd 3`, `judge.py <실행 폴더>...` 는 `evals/scenario/README.md` 「실행」 11~16행과 같고, 「API 비용이 들므로 … 「실행 전 승인」대로 실행 수와 예상 비용을 붙여 먼저 제안하고 승인을 받은 뒤 실행한다」로 승인 절차를 유지한다.

**C12 합격.** 기계: 네 스킬 본문 불변 네 줄과 description 변경 두 줄 PASS. 판단:
- domain-plugin: BASE 의 「훅·상시 지시가 과한지 리뷰할 때」를 지우고 「만들거나 수정할 때, 스크립트로 사용자 설정 파일을 바꿀 때」만 남겼다.
- domain-pruning: BASE 의 「프로젝트 테스트·스크립트·코드·문서가 과한지 리뷰하거나」를 지우고 「프로젝트의 테스트·스크립트·문서를 줄이거나 지울 대상을 고를 때」로 좁혔다. 리뷰만으로 발동하던 조건은 남지 않았다.
- domain-readme·review-llm-calls 는 이미 「작성·수정」「구현하거나 수정할 때」라 바뀌지 않았다.
- 포인터 대조: `skills/managing-docs/SKILL.md` 58행(README 쓰거나 고칠 때 domain-readme), 59행(플러그인·훅·사용자 설정 파일 고칠 때 domain-plugin), 저장소 `CLAUDE.md` 79행(테스트나 문서를 줄이는 작업에 domain-pruning)이 모두 새 description 발동 조건 안에 든다.

**C13 합격.** 기계: `PASS: managing-docs 에 '기본 브랜치' 가 있다`. 판단: 25행 「기본 브랜치(대개 `main`)에 들어간 기록은 수정하지 마라」, 38행 「기본 브랜치에 들어간 앞 차수를 다시 다룰 때는」. 다른 프로젝트에서 그 기본 브랜치로 읽히고, 이 저장소의 `main` 봉인(`CLAUDE.md` 49행)과 상충하지 않는다. 봉인 장치 불변은 C01 에서 PASS.

**C14 합격.** `lens-review 본문 글자 수: BASE 8000, HEAD 8000`, `PASS: lens-review 본문 글자 수가 BASE 이하이고 8,000자 이하다`. 파일 자체가 바뀌지 않았다(C02 목록).

**C15 합격.** `PASS: 12-15 spec 머리 12줄에 superseded 표시가 있다`, `PASS: HANDOFF-rebuild-measurements.md 가 워크트리 최상위에 있고 커밋되어 있다`.

**C16 합격.** 기계: 「[워커의 check — Step 1]」 여섯 줄 PASS. 판단: plan 189행 다섯 문장마다 drift check 가 있다. 옛 문장은 「옛 이름(spec_gate_sessionstart)을 가리키는 살아 있는 참조가 없다」(고정 입력 자체 검사 포함), 리마인더는 「README 의 매 턴 리마인더 인용이 훅 출력과 줄마다 같다」, 안내는 「README 에 권한 준비 안내(…)가 있다」와 「README 에 출력 스타일 이름과 /config 선택 안내가 있다」, 이름 실재는 두 check, CLAUDE.md 는 「… 측정을 미루면 핸드오프에 남기고 배포 승인 요청에 적는다는 문장이 있다」. 리마인더 문구는 `REMIND_TXT`(694~696행, 훅 `reply_reminder_userpromptsubmit.sh` 실행 출력)에서 읽고 drift 에 글자로 다시 적지 않았다. 출력 스타일 이름도 `output-styles/*.md` 의 `name:` 에서 읽는다.

**C17 합격.** fault.sh 출력:
```
[F1 README 에 옛 이름 spec_gate_sessionstart 추가]
      FAIL: 옛 이름(spec_gate_sessionstart)을 가리키는 살아 있는 참조가 없다
[F2 README 리마인더 인용 한 글자 변경]
      FAIL: README 의 매 턴 리마인더 인용이 훅 출력과 줄마다 같다
[F3 README 의 permissions.allow 안내 제거]
      FAIL: README 에 권한 준비 안내(자동 모드·permissions.allow·~/.claude/settings.json·EnterWorktree)가 있다
[F4 README 의 에이전트 이름을 없는 이름으로 바꿈]
      FAIL: 원칙·README·스킬이 가리키는 스킬·에이전트 이름이 실재한다
[F5 저장소 CLAUDE.md 의 핸드오프 문장 제거]
      FAIL: 저장소 CLAUDE.md 「지시를 바꿀 때의 시험」에 측정을 미루면 핸드오프에 남기고 배포 승인 요청에 적는다는 문장이 있다
----
PASS=5 FAIL=0
```
결함마다 FAIL 줄이 하나이고 주제 낱말과 맞다.

**C18 합격.** 순차 한 줄 출력 `ALL PASS`. `test_docs_drift.sh` 마지막 줄 `PASS=169 FAIL=0`. 실행 뒤 `git status --short` 출력 없음.

**C19 합격.** `✔ Validation passed with warnings`. 기존 경고 세 건(마켓플레이스·plugin.json 의 `No version specified`, `CLAUDE.md at the plugin root is not loaded as project context`)이 그대로 나왔다. 구현 전 관측에 없던 출력 두 가지(「Hosts not read for: hooks (5), skills (9), commands (1)」·`network.hosts` 안내, 플러그인 디렉터리 점검의 `ICON_MISSING`)가 있다. 이번 단위는 `plugin.json`·훅·아이콘을 바꾸지 않았으므로(C02 목록) 이번 변경 때문에 생긴 경고가 아니다. CLI 쪽 점검 항목이 늘어난 결과로 보이며 「these checks do not change the result below」로 결과에 영향이 없다.

**C20 합격.** 기계: `PASS: BASE 이후 scripts/·hooks/ 의 추가 줄에 bash 4 전용 구문이 없다(주석 줄 제외)`. 판단: `git diff c42c908e HEAD -- scripts/` 의 추가 줄에서 `[@]` 전개는 `"${REMOVED_REF_EXCLUDES[@]}"` 한 곳이고, 비지 않은 배열(`_doc_keys.sh` 36행)이라 대상 밖이다. bash 3.2 실물 실행은 이 PC 에 bash 3.2 가 없어 확인하지 못했다.

## 기준 밖 관찰

1. **기존 경로 검사에서 `spec_gate_sessionstart` 줄을 뺀 처리.** `DPOUT="$(DP … | grep -vE "$OLD_REFS_RE" || true)"` 는 `_doc_paths.py` 출력 중 옛 이름이 든 줄만 뺀다. 그 출력은 깨진 참조 하나마다 한 줄(`<파일>:<줄>\t<참조>`)이므로 같은 문서 줄의 다른 깨진 경로는 따로 남는다. 판정 시점에 필터 없이 실행한 결과는 `CHECKED 113` 한 줄뿐이라 지금 숨겨진 깨진 경로는 없다. 남는 빈틈은 두 검사의 대상 차이다. `_doc_paths.py` 는 glob 으로 커밋하지 않은 `.md` 와 머리에 superseded 가 있는 문서도 보지만, 옛 이름 검사의 `LIVE_DOCS` 는 커밋한 파일만 보고 superseded 문서를 뺀다. 그런 파일에 `hooks/spec_gate_sessionstart.sh` 경로가 생기면 두 검사 모두 보고하지 않는다. 범위가 좁아 실제 위험은 작다.
2. **옛 이름 검사 대상에서 `.dc-rebuild/` 를 뺀 처리.** 이 폴더에서 옛 이름이 든 커밋 파일은 6개(u04·u07 의 criteria·checks·verdict)이고 모두 단위 작업 기록이라 빼는 판단은 맞다. criteria C04 와 run_checks 도 같은 제외를 쓴다. 다만 제외를 공통 목록 `REMOVED_REF_EXCLUDES` 가 아니라 drift 의 `case` 한 곳에 두어, plan 187행 「공통 제외 목록을 따르고」에서 제외 목록의 소유처가 두 곳으로 나뉘었다. `LIVE_DOCS` 는 `.dc-rebuild/*.md` 를 포함하므로 같은 목록을 쓰는 다른 검사(예: v1 조항 ID 인용 검사)는 이 폴더를 계속 본다. 재건축이 끝나 `.dc-rebuild/` 를 main 에 넣을지 정할 때 함께 정리할 사항이다.
3. **README 의 permissions.allow 예시의 범위.** 8개 규칙(`git status`·`git log`·`git diff`·`git show`·`ls`·Read·Grep·Glob)은 모두 조회용이고 commit·push·reset·rm·Write·Edit·curl 은 없다. 한 가지 예외로 `git diff`·`git log` 는 `--output=<파일>` 옵션으로 파일을 쓸 수 있어, 접두사 규칙 `Bash(git diff:*)`·`Bash(git log:*)` 가 그 쓰기까지 허용한다. 실제 사용에서 드문 형태라 판정에는 넣지 않았다.
4. **README 19행 「그 뒤 원칙 문구를 고친 세 차례의 시험은 모두 차이가 없거나 채택 기준에 못 미쳤습니다」.** `docs/domain-discipline.md` 「v2 상시 지시 검증」 안의 기록(120·128·132행)과는 맞다. 그러나 `docs/harness-handbook.md` 40행에는 2026-11-23 원문 다듬기 시험에서 Gemini 4 Neon 버전이 현행 대비 42 대 19(p=0.002)로 채택 기준을 넘었다는 기록이 있다. 현재 원칙과 매 턴 리마인더 문구는 그 버전을 병합한 것이다(커밋 976a5152 가 리마인더 세 줄을 지금 문구로 바꿈). 따라서 「세 차례」「모두」는 v2 이후 시험을 빠짐없이 센 표현이 아니다. 효과를 부풀린 쪽이 아니라 줄여 적은 쪽이며, 측정하지 않은 장치를 측정했다고 쓴 문장은 아니다.
5. **validate 의 새 출력.** C19 에 적은 `network.hosts` 안내와 `ICON_MISSING` 은 이번 변경과 무관하지만 구현 전 관측(같은 날)에 없던 출력이다. 다음 단위 기준의 「구현 전 경고」 목록을 갱신할 때 참고한다.
