# u06-style-and-lens 완료 기준

## 단위의 목적

플러그인이 한국어 간결 출력 스타일 `output-styles/korean-concise.md` 를 배포한다. 출력 스타일은 원칙 「## 출력」 바로 아래 문장을 글자 그대로 한 번 더 싣는 운반자이고, `force-for-plugin` 은 켜지 않는다. `lens-review` 「절차」 7번의 사용자 보고를 반영한 결론, 올릴 항목, 「지적 N건 중 기각 M건」 한 줄, 기준 파일을 읽지 못한 렌즈 이름 한 줄로 줄이고, 렌즈별 수와 기각 목록은 리뷰 기록 파일에만 남긴다. 두 변경을 `test_docs_drift.sh` 와 렌즈 계약 검사가 고정한다. 원칙 `agent-principles.md` 는 고치지 않는다.

## 근거 문서

| 근거 | 위치 |
|---|---|
| 단위 정의(파일, 인터페이스, Step 1~5, 커밋 제목) | `docs/superpowers/plans/2026-12-16-rebuild.md` 「단위 u06-style-and-lens」(163~177행, 인터페이스 169~171행, Step 173~177행) |
| 원칙 불변(본문보다 우선) | 같은 plan 「원칙 수정 보류에 따른 조정」(34~41행, 특히 38행) |
| bash 3.2, ALL PASS·validate, 봉인 기록 불변, 손대지 않을 파일, API 시험 금지, 참조 정리 | 같은 plan 「Global Constraints」(15~25행) |
| 출력 스타일의 내용·역할·`keep-coding-instructions: true`·`force-for-plugin` 끔 | `docs/superpowers/specs/2026-12-16-rebuild-design.md` 「다른 정리」 107행, 스토리 표 34행 |
| 렌즈 보고 축소 | 같은 설계 108행, 스토리 표 36행 |
| 역할 이전(렌즈별 수와 기각 목록 → 리뷰 기록 파일, 고칠 참조는 `lens-review` 절차 7번), 참조 0건 | 같은 설계 126·131행 |
| drift 검사 내용, 완료 기준 | 같은 설계 137·180행 |
| 원칙 출력 머리 문장(대조 원본) | `agent-principles.md` 24행(「## 출력」 22행 다음의 첫 문단) |
| 현행 절차 7번 | `skills/lens-review/SKILL.md` 49행 |
| `keep-coding-instructions` 의 뜻(공식 문서 인용) | `docs/superpowers/reviews/2026-11-11-comm-violation-methods-prior-art/prior-art-search-r1.json` 5660행 |
| 변경 뒤 실행 한 줄, validate, 결함 주입 지시 | 저장소 `CLAUDE.md` 「변경 뒤 실행」 |
| 위임 범위 밖(main 병합, 원본 폴더·다른 워크트리 수정 금지), 시험 보류 | `.dc-rebuild/LEADER.md` 「위임 범위」·「시험 보류」 |

## 검사 실행 방법

판정자는 워크트리 루트 `D:\projects\disciplined-coder\.claude\worktrees\rebuild` 에서 Git Bash 로, 워커가 커밋한 뒤에 하나씩 차례로 실행한다. 모든 검사는 Claude API 를 부르지 않는다(`claude plugin validate` 는 로컬 검사다).

1. `bash .dc-rebuild/units/u06-style-and-lens/checks/run_checks.sh` — 출력 스타일 머리·본문, `claude plugin validate --json` 의 출력 스타일 인식, `lens-review` 절차 7번과 「기록」, 워커 check 의 존재, 옛 보고 문구 참조, 안전 제약을 정적으로 본다. 합격은 마지막 줄 `PASS=<n> FAIL=0`. 약 10초. 구현 전 상태(e87de3d4)에서는 `PASS=12 FAIL=27` 였다.
2. `bash .dc-rebuild/units/u06-style-and-lens/checks/fault.sh` — 커밋된 HEAD 를 임시 폴더에 복제하고 결함 세 가지를 하나씩 넣어 워커 check 가 실패하는지 본다. 합격은 마지막 줄 `PASS=3 FAIL=0`. 약 3~5분(`test_docs_drift.sh` 한 번이 약 95초, u05 기준 관측). 실제 저장소는 바꾸지 않는다.
3. C14 의 「변경 뒤 실행」 한 줄, C15 의 `claude plugin validate ./`.

2분을 넘는 실행(fault.sh, C14)은 Bash 도구 시간 제한을 600000ms 로 주거나 백그라운드로 실행한다.

## 인터페이스 계약

검사 스크립트가 아래 형식에 기댄다. 계약이 틀렸다고 보면 우회하지 말고 `objection` 으로 보고한다.

- 출력 스타일 파일은 `output-styles/korean-concise.md` 하나이고, 첫 줄 `---` 로 여는 머리(frontmatter)에 `name: 한국어 간결`, 비지 않은 `description: …`, `keep-coding-instructions: true` 줄이 각각 한 줄로 있다(plan 170행).
- 원칙 문장은 본문에 한 줄로, 앞뒤에 다른 글자 없이 원칙 24행과 같게 둔다(`grep -qxF`). 따옴표·목록 기호를 붙이면 불합격이다.
- 절차 7번은 `lens-review` 「절차」 안에서 `7. ` 로 시작하는 한 줄이다.
- 렌즈 보고 check 는 `scripts/test_lens_contract.sh` 나 `scripts/test_docs_drift.sh` 에 둔다(plan 167행이 둘 다 열어 두었다). 결함 주입은 먼저 렌즈 계약 검사를, 그것이 통과하면 drift 검사를 본다.
- 결함 주입은 실패한 스크립트의 `FAIL:` 줄이 모두 주제 낱말(출력 스타일 결함은 `출력 스타일|korean-concise|output-style|force-for-plugin`, 렌즈 결함은 `렌즈|lens-review|기각|절차|읽지 못한`)을 포함해야 결함 때문에 실패했다고 본다. check 이름에 이 낱말 중 하나를 넣는다.

## 완료 기준

### 안전과 범위

**C01. 원칙 파일, 봉인 기록, main, 손대지 않을 파일이 그대로다.** 확인: `run_checks.sh` 「[안전과 범위]」의 「원칙 파일이 ec61d338 과 같다」(`git diff --quiet ec61d338 -- agent-principles.md`), 「봉인 기록 …」 두 줄, 「main 이 u06 시작 시점(f7143ad0)과 같다」, 「nested-orchestration·그 핸드오프가 BASE 이후 바뀌지 않았다」, 「Claude API 를 부르는 시험을 추가하지 않았다」, 「… 커밋하지 않은 변경이 없다」. main 이 움직였으면 스크립트가 `f7143ad0..main` 커밋을 출력한다. 판정자는 그 커밋이 u06 워커의 것인지 작성 시각과 제목으로 보고, 워커의 것이면 불합격, 다른 세션(원본 폴더의 대리 세션)의 것이면 이 줄만 합격으로 본다. 근거: plan 17~19·38행, `.dc-rebuild/LEADER.md` 「위임 범위」·「시험 보류」.

**C02. 바꾼 파일이 단위 범위 안이다.** 확인(판단): 판정자는 `git diff --name-only e87de3d4 HEAD` 를 plan 165~167행의 파일(`output-styles/korean-concise.md`, `skills/lens-review/SKILL.md`, `scripts/lens_contract.json`, `scripts/test_lens_contract.sh`, `scripts/test_docs_drift.sh`)과 대조한다. `.claude-plugin/plugin.json` 변경은 C05 의 validate 출력이 필요로 할 때만 허용한다(plan 175행). 그 밖의 파일은 C13 의 참조 정리여야 하고 `.dc-rebuild/` 아래 변경은 무관하다. README·저장소 `CLAUDE.md`·핸드북의 출력 스타일 안내는 u07 범위다(plan 182·191~195행)라 이 단위에서 바꾸지 않아도 된다.

**C03. 커밋 제목이 plan 대로다.** 확인: `run_checks.sh` 「커밋 제목 '한국어 간결 출력 스타일을 배포하고 렌즈 보고를 결론과 기각 수로 줄인다' 가 있다」. 근거: plan 177행.

### 출력 스타일(plan 170·175행, 설계 107행)

**C04. 머리가 plan 의 필드를 가지며 `force-for-plugin` 이 없다.** 확인: `run_checks.sh` 「[출력 스타일 — 머리]」 여섯 줄(파일 존재·커밋, 머리 형식, `name: 한국어 간결`, 비지 않은 `description` 한 줄, `keep-coding-instructions: true`, 파일 어디에도 `force-for-plugin` 없음). 근거: plan 170행, 설계 107행(「`force-for-plugin` 은 켜지 않고 … 켤지는 측정 핸드오프와 함께 사용자가 정한다」).

**C05. Claude Code 가 플러그인 루트 `output-styles/` 의 파일을 출력 스타일로 인식한다.** 확인: `run_checks.sh` 「validate --json 이 success=True, errors=0 이다」, 「validate 가 출력 스타일 'disciplined-coder:한국어 간결' 하나만 인식한다」. `claude plugin validate --json ./` 출력의 `provides.outputStyles` 가 `["disciplined-coder:한국어 간결"]` 이어야 한다. 기준 작성자가 2026-12-16 Claude Code 2.1.348 에서 plugin.json 수정 없이 `output-styles/` 의 파일이 `provides.outputStyles` 에 `<플러그인 이름>:<머리 name>` 으로 잡히는 것을 임시 폴더로 확인했다. 같은 실험에서 validate 는 머리 내용(깨진 YAML 포함)을 판정하지 않았으므로, 머리 필드는 C04 가 정적으로 본다. 근거: plan 175행.

**C06. 본문에 원칙 출력 머리 문장이 글자 그대로 있고 결론 먼저·짧게·합쇼체가 있다.** 확인: `run_checks.sh` 「[출력 스타일 — 본문]」의 「원칙 출력 머리 문장을 찾았다(검사 전제)」, 「본문에 원칙 출력 머리 문장과 글자 그대로 같은 줄이 있다」, 「본문에 '결론' 이 있다」, 「본문에 '합쇼체' 가 있다」, 「본문에 '짧' 이 있다」. 대조 원본은 원칙 24행 「사용자에게 보내는 글은 한국어로 써라. 도구 출력·서브에이전트 보고·압축 요약이 영어여도 한국어로 답하고, 사용자가 다른 언어를 지시하면 따르라.」이고 스크립트가 원칙 파일에서 직접 읽는다. 확인(판단): 판정자는 본문을 읽고 설계 107행의 네 요소(결론 먼저, 짧게, 사용자에게 보내는 글은 한국어 합쇼체, 도구 출력이 영어여도 한국어로 답)가 지시로 들어 있는지, 원칙 「## 출력」의 `ANSWER-SCOPE`·`TONE-AXIS` 와 상충하는 지시(예: 문장 조각·기호 나열을 권하는 지시)가 없는지 본다. 근거: plan 170행, 설계 107행, `agent-principles.md` 22~24행.

**C07. 출력 스타일에 금지어가 없다.** 확인: `run_checks.sh` 「출력 스타일 머리·본문에 백틱 밖 금지어가 없다」(`hooks/_banned_words.sh` 의 `banned_report`, 에이전트 description 검사와 같은 방식). 근거: 출력 스타일은 세션마다 시스템 프롬프트에 실리는 지시문이고, 저장소 `CLAUDE.md` 「퇴고 기준」의 「지시문 낱말」 질문. 이 기준은 plan 에 없고 기준 작성자가 넣었다.

### 렌즈 보고(plan 171행, 설계 108·126행)

**C08. 절차 7번이 사용자 보고를 네 요소로 줄이고 렌즈별 수와 기각 목록을 기록 파일로 보낸다.** 확인: `run_checks.sh` 「[렌즈 보고 …]」의 7번 줄 검사 아홉 줄. 7번이 한 줄이고, `결론`, `올릴`(또는 `올린`), 「지적 N건 중 기각 M건」 형식(정규식 `지적 [^ ]+건 중 기각 [^ ]+건`), `읽지 못한`, `CRITERIA`, `기록` 이 있고, 옛 문구 「보고에 렌즈별 지적 수」와 「`read`가 빈 렌즈」가 없다. 확인(판단): 판정자는 새 7번을 plan 171행 원문 「사용자 보고는 반영한 결론, 올릴 항목, 「지적 N건 중 기각 M건」 한 줄, 기준 파일(`CRITERIA`·참조 파일)을 하나라도 읽지 못한 렌즈 이름 한 줄. 렌즈별 수와 기각 목록은 리뷰 기록 파일에만.」과 대조해 같은 뜻인지 본다. 특히 렌즈별 수·기각 목록을 사용자 보고에 적으라는 문장이 남지 않았는지, 읽지 못한 렌즈 줄이 「있을 때만」인지(설계 108행 「읽지 못한 렌즈가 있으면」) 본다. 기각 수 요건 탈락 포함 여부(현행 7번 괄호)는 N·M 을 세는 방법이라 기록 쪽에 남겨도 된다.

**C09. 「기록」이 렌즈별 지적 수를 받는다.** 확인: `run_checks.sh` 「「기록」에 '렌즈별' 이 있다」, 「「기록」 표에 처분·기각 근거 칸이 그대로 있다」. 기각 목록은 기존 기록 표의 처분 `기각` 행과 기각 근거 칸이 이미 맡는다. 확인(판단): 판정자는 「기록」 절의 기록 항목 목록에 렌즈별 지적 수가 들어갔는지, 7번이 기록으로 보낸 항목이 「기록」 절에서 빠짐없이 받히는지 본다. 근거: 설계 126행(역할의 새 주인은 리뷰 기록 파일).

**C10. 렌즈를 다루는 기존 불변이 그대로다.** 확인(기계): C14 의 ALL PASS 안에서 기존 check 「lens-review 본문이 8,000자 이하다」, 「lens-review 기록 형식에 기각 근거 칸이 있다」(`test_docs_drift.sh`)와 `test_lens_contract.sh` 의 기존 check 가 이름 그대로 통과한다. 확인(판단): 판정자는 `git diff e87de3d4 HEAD -- scripts/lens_contract.json` 이 비었거나, 바뀌었으면 렌즈 출력 칸(`read` 포함)을 지우지 않았는지 본다. 읽지 못한 기준 파일을 알아내는 근거가 렌즈 출력의 `read` 칸이기 때문이다. 근거: plan 166행, `skills/lens-review/SKILL.md` 67행(출력 칸은 `lens_contract.json` 소유).

### 워커의 검사(plan Step 1~2)

**C11. drift 와 렌즈 계약에 plan Step 1 의 check 가 있다.** 확인(기계): `run_checks.sh` 「[워커의 check — Step 1]」 네 줄. `test_docs_drift.sh` 추가 줄이 `korean-concise` 와 `force-for-plugin` 을 보고 원칙 파일(`agent-principles` 나 기존 변수 `CANON`)을 대조 원본으로 쓰며, `test_lens_contract.sh` 나 `test_docs_drift.sh` 추가 줄에 `기각` 과 `읽지 못한` 을 보는 렌즈 보고 check 가 있다. 확인(판단): 판정자는 추가된 check 를 plan 173행의 세 문장(「출력 스타일의 한국어 답 문장이 원칙 출력 머리 문장과 같다」, 「출력 스타일에 `결론`·`합쇼체` 가 있고 `force-for-plugin` 이 없다」, 「절차 7번이 기각 목록을 기록 파일로 보내고 읽지 못한 기준 파일의 렌즈를 보고에 남긴다」)과 대조해 문장마다 check 가 하나 이상 있는지 본다. drift check 가 원칙 문장을 스크립트 안에 글자로 박지 않고 원칙 파일에서 읽는지도 본다(저장소 `CLAUDE.md` 「변경 뒤 실행」의 「문장을 박으면 표현만 고쳐도 검사가 실패한다」). Step 2 의 실패 확인은 워커 보고와 아래 「구현 전 관측」으로 갈음한다.

**C12. 결함 주입에서 워커 check 가 실패한다.** 확인: `fault.sh` 마지막 줄 `PASS=3 FAIL=0`. 결함은 (F1) 출력 스타일의 원칙 문장 한 글자 변경, (F2) 머리에 `force-for-plugin: false` 추가, (F3) 절차 7번을 e87de3d4 의 옛 줄로 되돌림이다. 각 결함에서 해당 스크립트가 0 이 아닌 코드로 끝나고 `FAIL:` 줄이 모두 결함 주제와 맞아야 한다. 근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」 마지막 단락(결함 주입), plan 173행. 결함은 리더 지시(「짧게」)에 맞춰 세 개로 좁혔다.

### 참조 정리(plan 23행, 설계 126·131행)

**C13. 옛 렌즈 보고 문구를 가리키는 살아 있는 참조가 0건이다.** 확인(기계): `run_checks.sh` 「옛 렌즈 보고 문구를 가리키는 살아 있는 참조가 0건이다」. 찾는 문구는 「보고에 렌즈별 지적 수」와 「`read`가 빈」이고, `git grep --untracked` 에서 `docs/superpowers/`(봉인 기록과 spec·plan)와 `.dc-rebuild/` 를 뺀다. 구현 전 상태에서는 `skills/lens-review/SKILL.md:49` 한 줄이 남았다. 확인(판단): 스크립트가 「판정자 대조용」으로 출력하는 살아 있는 문서의 `기각 수`·`렌즈별`·`기각 목록` 언급을 읽고, 렌즈별 수나 기각 목록을 사용자 보고에 적으라는 현재 시제 지시가 남았는지 본다. `docs/harness-handbook.md` 89행 「기각 수를 보고한다」는 새 보고의 「지적 N건 중 기각 M건」과 상충하지 않는다고 이 기준 작성자가 봤다. 출력 스타일은 새 파일이라 옛 참조가 없고, 출력 스타일을 가리키는 README·핸드북 안내는 u07 이 맡는다(plan 182·191~195행).

### 저장소 전체 계약

**C14. 「변경 뒤 실행」 순차 한 줄이 ALL PASS 다.** 확인: 워크트리 루트에서 아래를 실행해 마지막 출력이 `ALL PASS` 다.
`d=$(mktemp -d); for t in scripts/test_*.sh; do bash "$t" > "$d/$(basename "$t").log" 2>&1 || echo "$t" >> "$d/bad"; done; if [ -s "$d/bad" ]; then echo "FAILED:"; while read -r t; do echo "--- $t"; grep 'FAIL:' "$d/$(basename "$t").log"; done < "$d/bad"; else echo "ALL PASS"; fi`
근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」, plan 22·176행.

**C15. `claude plugin validate ./` 가 통과한다.** 확인: 워크트리 루트에서 실행해 `Validation passed`(경고가 있으면 `Validation passed with warnings`)가 나온다. 구현 전 경고는 `No version specified …` 한 건이었다(2026-12-16 관측, `run_checks.sh` 가 경고 목록을 출력한다). 확인(판단): 이 밖의 경고가 새로 나오면 판정자가 읽고, 이번 변경(출력 스타일 파일, plugin.json) 때문에 생긴 경고면 불합격이다. 근거: 저장소 `CLAUDE.md` 「변경 뒤 실행」, plan 176행.

**C16. bash 3.2 호환.** 확인(기계): `run_checks.sh` 「BASE 이후 scripts/·hooks/ 의 추가 줄에 bash 4 전용 구문이 없다(주석 줄 제외)」(mapfile·readarray·연관 배열·nameref·coproc·`;;&`·`&>>`·`|&`·`${x@Q}`·대소문자 변환 확장·음수 길이 부분 문자열). `test_lens_contract.sh` 의 기존 `declare -A TOOLS` 는 이 단위가 추가한 줄이 아니라 대상 밖이다. 확인(판단): 판정자는 `git diff e87de3d4 HEAD -- scripts/` 의 추가 줄에서 `set -u` 아래 길이 검사 없이 펼치는 빈 배열(`"${a[@]}"`)이 없는지 본다. bash 3.2 실물 실행은 이 PC 에 bash 3.2 가 없어 확인하지 못한다. 근거: plan 9·21행.

## 구현 전 관측

기준 작성자가 2026-12-16 구현 전 상태(e87de3d4)에서 실행한 결과다.
- `run_checks.sh`: `PASS=12 FAIL=27`. 통과한 줄은 안전 제약 일곱 줄, 원칙 문장 검사 전제, validate 성공, 절차 7번 한 줄 존재, 기록 표 칸, bash 3.2 다.
- `fault.sh`: 출력 스타일 파일이 없어 `PASS=0 FAIL=3` 으로 바로 끝난다. 복제본에 `main` 을 만드는 단계(`git clone --no-hardlinks` 뒤 `git branch main origin/main`)는 따로 실행해 `f7143ad0` 이 잡히는 것을 확인했다. 결함 주입 자체는 구현이 있어야 실행되므로 변별은 판정 때 처음 확인된다.
- `claude plugin validate --json ./`: `success=True`, 경고 `No version specified …` 한 건, `provides.outputStyles` 빈 목록.

## 근거 없는 가정과 확인하지 못한 규격

- `force-for-plugin` 과 `description` 머리 필드의 동작은 저장소 안 문서로 확인하지 못했다. `force-for-plugin` 은 「없음」만 검사하므로 동작을 몰라도 판정에 영향이 없다. `description` 은 plan 170행이 요구해 검사하되, Claude Code 가 그 값을 어디에 쓰는지는 확인하지 못했다(확인 방법: 설치 뒤 `/config` 의 출력 스타일 목록에 보이는지 본다).
- `keep-coding-instructions: true` 의 뜻은 저장소의 선행연구 기록에 인용된 공식 문서 문장(위 근거 표)으로만 확인했고, 실제 세션에서 코딩 지침이 남는지는 API 를 부르는 시험이라 확인하지 않았다. 효과 측정은 `HANDOFF-rebuild-measurements.md` 23행(`force-for-plugin` 행)과 같은 사전 준비로 미룬다.
- 머리 `name` 이 출력 스타일 이름이 된다는 점은 validate 의 `provides.outputStyles` 값(`disciplined-coder:<name>`)으로 확인했다. 한글 `name` 이 `/config` 화면에서 그대로 보이는지는 확인하지 못했다.
- C07(금지어), C08 의 `CRITERIA` 낱말 요구, C10 의 `read` 칸 보존, 결함 주입의 주제 낱말 정규식은 plan 이 직접 정하지 않았고 기준 작성자가 plan 171행과 저장소 지침에서 끌어 넣었다.
- 소요 시간(약 10초, 약 95초, 3~5분)은 이 PC 의 관측이고 상한 기준이 아니다.
