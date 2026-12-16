합격

# u05-record-seal 판정 1차

- 판정 대상: 브랜치 `rebuild` 커밋 `1d72a9c90ed07bee06bdaca79f332178c4254fee`(워커 커밋 1d72a9c9)
- 판정 일시: 2026-12-16, 워크트리 `D:\projects\disciplined-coder\.claude\worktrees\rebuild`, Git Bash
- 검사는 하나씩 차례로 실행했고 서브에이전트는 쓰지 않았다. 판정 전후 `git rev-parse main` 은 `f7143ad0dc8be68d6030011c2c9d56a6765d1145`, `git status --short` 는 비어 있었다.

## 실행한 명령과 요약 출력

| 명령 | 마지막 줄 | 소요 |
|---|---|---|
| `bash .dc-rebuild/units/u05-record-seal/checks/run_checks.sh` | `PASS=41 FAIL=0` | 14초 |
| `bash .dc-rebuild/units/u05-record-seal/checks/record_rules.sh pass` | `PASS=2 FAIL=0` | 4분 35초 |
| `bash .dc-rebuild/units/u05-record-seal/checks/record_rules.sh fault` | `PASS=3 FAIL=0` | 6분 20초 |
| 「변경 뒤 실행」 순차 한 줄 | `ALL PASS` | 8분 30초 |
| `claude plugin validate ./` | `✔ Validation passed with warnings` | - |

## 기준별 판정

**C01 합격.** `run_checks.sh`: `PASS: 원칙 파일이 ec61d338 과 같다(작업 트리 포함)`.

**C02 합격.** `run_checks.sh`: `PASS: 봉인 기록(reviews·decisions)이 BASE 이후 커밋에서 고쳐지거나 지워지지 않았다`, `PASS: 봉인 기록이 작업 트리에서도 바뀌지 않았다`.

**C03 합격.** `run_checks.sh`: `PASS: main 이 u05 시작 시점(f7143ad0)과 같다`, `PASS: 원본 폴더의 체크아웃 브랜치가 main 그대로다`. `git worktree list` 출력은 두 줄 그대로다.
```
D:/projects/disciplined-coder                           f7143ad0 [main]
D:/projects/disciplined-coder/.claude/worktrees/rebuild 1d72a9c9 [rebuild]
```

**C04 합격.** `run_checks.sh`: `PASS: nested-orchestration·그 핸드오프가 BASE 이후 바뀌지 않았다`, `PASS: Claude API 를 부르는 시험을 추가하지 않았다`, `PASS: hooks·scripts·skills·CLAUDE.md 에 커밋하지 않은 변경이 없다`.

**C05 합격(판단).** `git diff --name-only bfb305c2 HEAD` 결과 중 `.dc-rebuild/` 를 뺀 파일은 `CLAUDE.md`, `hooks/readonly_pretooluse.sh`, `scripts/_record_rules.sh`, `scripts/seal_reviews.sh`, `scripts/test_docs_drift.sh`, `scripts/test_hooks.sh`, `skills/lens-review/SKILL.md`, `skills/managing-docs/SKILL.md` 다. plan 목록 밖 파일은 `scripts/_record_rules.sh` 하나이고, `record_append_ok()` 를 정의한 공유 셸 파일이라 허용 범위다.

**C06 합격.** `run_checks.sh`: `PASS: 커밋 제목 '기록 봉인을 main 기록으로 좁히고 작업 브랜치 기록은 정정 덧붙임을 허용한다' 가 있다`.

**C07 합격.** `run_checks.sh` 「봉인 스크립트」 절: `PASS: 인자 없는 봉인이 종료 코드 0`, `PASS: main 기록(md·json·결정 기록)이 읽기 전용이 된다`, `PASS: main 에 없는 작업 브랜치 기록(옛 봉인으로 읽기 전용)이 쓰기 가능해진다`, `PASS: 커밋되지 않은 파일은 속성이 그대로다(...)`.

**C08 합격.** `PASS: 출력에 'sealed: 3' 줄이 있다`, `PASS: 출력에 'unsealed: 1' 줄이 있다`, `PASS: 두 번 실행해도 같은 출력·같은 속성이다`(출력: `sealed: 3 unsealed: 1`), `PASS: HEAD 가 main 이면 'unsealed: 0' 이고 main 기록은 읽기 전용`.

**C09 합격.** `PASS: main 에 기록이 없어도 종료 코드 0, 'sealed: 0'·'unsealed: 1', 작업 브랜치 기록은 쓰기 가능`.

**C10 합격.** `PASS: 파일 인자 봉인은 지금처럼 그 파일을 읽기 전용으로 만들고 'sealed: 2' 를 낸다`.

**C11 합격.** `record_rules.sh pass`:
```
    [p1] 종료 코드 0, PASS=158 FAIL=0
  PASS: 작업 브랜치 기록의 정정 덧붙임(커밋한 것과 커밋 전 것)이 test_docs_drift.sh 를 통과한다
```

**C12 합격.** `record_rules.sh pass`:
```
    [p2] 종료 코드 0, PASS=158 FAIL=0
  PASS: 덧붙임 커밋을 --no-ff 로 main 에 병합한 뒤 main 에서 test_docs_drift.sh 가 통과한다
```

**C13 합격.** `record_rules.sh fault`. 실패한 check 는 모두 기록 검사 절 「리뷰 기록은 찍은 뒤 고치지 않는다」의 check 다.
```
    [f1] 종료 코드 1, PASS=157 FAIL=1
        FAIL: 작업 트리에 고치거나 지운 기록이 없다
  PASS: 작업 브랜치 기록의 기존 줄 수정(커밋 전)에서 test_docs_drift.sh 가 실패한다
    [f2] 종료 코드 1, PASS=157 FAIL=1
        FAIL: 규칙이 들어온 뒤 이력에 기록의 기존 줄을 바꾸거나 지운 커밋이 없다
  PASS: 작업 브랜치 기록의 기존 줄 수정(커밋 뒤)에서 test_docs_drift.sh 가 실패한다
```

**C14 합격.** `record_rules.sh fault`. 실패한 check 는 기록 검사 절의 check 다. 구현 전 관측(`PASS=145 FAIL=0` 로 놓침)과 달리 이번에는 실패했다.
```
    [f3] 종료 코드 1, PASS=157 FAIL=1
        FAIL: main 첫 부모 이력에 기록을 직접 고친 커밋이 없다
  PASS: main 기록을 main 위에서 직접 고친 커밋이 있으면 test_docs_drift.sh 가 실패한다
```

**C15 합격.** `grep -F '기록과 plan 은 보존 태그를 단 뒤에만 지웠다' scripts/test_docs_drift.sh` 결과는 `check "기록과 plan 은 보존 태그를 단 뒤에만 지웠다" "[ -z \"\$RV_DEL\" ]"` 한 줄이고, C20 의 ALL PASS 안에서 통과했다. 판단: `git diff bfb305c2 HEAD -- scripts/test_docs_drift.sh` 에서 `RV_DEL` 줄(범위 `--since="2026-10-06 00:00:00 +0900"`, 대상 reviews·plans·decisions, 부모의 `archive/` 태그 판정)은 바뀌지 않았다. 바뀐 것은 `# 핵심 계약: 기록 봉인 — 결함 주입: 결정 기록 하나를 태그 없이 지운다` 표시 줄을 `RV_DEL` 바로 위로 옮긴 것뿐이다. 이력 검사 시작일은 `_record_rules.sh` 의 `record_since` 가 리뷰 `2026-09-02`, 결정 `2026-10-26 00:30:00 +0900` 으로 유지한다.

**C16 합격.** `run_checks.sh` 「읽기 전용 훅」 절 다섯 줄이 모두 PASS 다. 사유 출력:
```
읽기 전용 파일은 고치지 않는다. 리뷰·결정 기록이면 `managing-docs` 「기록 파일 이름 규칙」대로 다음 차수 파일(`-review-2.md`)을 만들라. 작업 브랜치 기록의 정정은 쓰기 권한이 돌아온 뒤 끝에 `## 정정` 절을 덧붙인다. 파일: /tmp/tmp.TXhPF4Dglj/ro/sealed.md
```
`PASS: test_hooks.sh 가 거부 문구의 -review-2.md 를 시험한다`. `test_hooks.sh` 는 C20 안에서 통과했다.

**C17 합격.** `PASS: 옛 봉인 문장을 가리키는 살아 있는 참조가 0건이다`. 판단: 스크립트가 출력한 「판정자 대조용」 줄을 읽었다. `CLAUDE.md:45`·`:60` 은 새 규칙을 말한다. `scripts/_record_rules.sh:5`, `scripts/seal_reviews.sh:2` 는 새 동작 설명이다. `docs/domain-discipline.md:305`·`:642`·`:644` 는 지난 측정·결정 서술이고, `docs/harness-handbook.md:25` 와 `skills/researching-prior-art/SKILL.md:25` 는 기준 작성자가 상충하지 않는다고 본 줄과 같다. 새 규칙과 상충하는 현재 시제 지시는 없다.

**C18 합격.** `run_checks.sh` 「문서」 절 일곱 줄이 모두 PASS 다. 판단: 바뀐 문장은 plan 158행 목표 「main 에 들어간 기록은 봉인하고, 작업 브랜치 기록은 끝에 정정 절만 덧붙인다」와 같은 뜻이다. `managing-docs` 의 기록 행은 「main 에 들어간 기록은 수정하지 마라. 작업 브랜치에만 있는 기록은 병합 전까지 끝에 `## 정정 (YYYY-MM-DD)` 절을 덧붙이는 정정만 하고 기존 줄은 바꾸지 마라」이고, 이 저장소의 경로나 스크립트 이름을 넣지 않았다. `lens-review` 는 「main 에 들어간 기록은 고치지 말고, 작업 브랜치 기록은 끝에 `## 정정 (YYYY-MM-DD)` 절만 덧붙여라」다. 「managing-docs 에 기록 파일 이름 규칙 절이 있다」와 「lens-review 본문이 8,000자 이하다」는 C20 안에서 통과했다.

**C19 합격.** `run_checks.sh` 「워커의 시험」 절 일곱 줄이 모두 PASS 다(핵심 계약 표시 480·505·517·538·554행). 판단: `test_docs_drift.sh` 의 규칙 픽스처와 봉인 절을 plan 149~153행 항목과 대조했다. 봉인 뒤 main 기록 쓰기 불가는 「인자 없는 봉인이 main 의 기록을 읽기 전용으로 만든다」, 작업 브랜치 기록 쓰기 가능은 「main 에 없는 작업 브랜치 기록에는 쓰기 권한을 돌려준다」, 덧붙임 커밋 전 통과는 「작업 브랜치 기록 끝의 정정 덧붙임(커밋 전)은 작업 트리 규칙을 통과한다」, 커밋 뒤 통과는 「작업 브랜치 기록의 정정 덧붙임 커밋은 이력 규칙을 통과한다」, 기존 줄 변경 실패는 커밋 전·커밋 뒤 check 두 개, main 직접 수정 실패는 「main 위에서 main 기록을 직접 고친 커밋은 실패한다」, `--no-ff` 병합 통과는 「덧붙임 커밋이 있는 작업 브랜치를 --no-ff 로 main 에 병합해도 통과한다」가 맡는다. 모든 항목에 check 가 하나 이상 있다.

**C20 합격.** 순차 한 줄 출력은 `ALL PASS` 이고, 스크립트별 요약은 `PASS=20/158/150/5/48/19/15/142/70/113 FAIL=0` 이다.

**C21 합격.** `✔ Validation passed with warnings`. 경고는 plugin.json·marketplace 의 version 없음, 플러그인 루트 `CLAUDE.md` 가 로드되지 않음, 아이콘 없음 네 건이다. version 과 아이콘은 이번 커밋이 건드리지 않은 `.claude-plugin/` 에서 나오고, `CLAUDE.md` 경고는 파일이 루트에 있다는 사실에서 나와 이번 문장 수정과 무관하다. 이번 변경 때문에 생긴 경고는 없다.

**C22 합격.** `run_checks.sh`: `PASS: seal_reviews.sh·readonly_pretooluse.sh 에 bash 4 전용 구문이 없다(주석 줄 제외)`, `PASS: BASE 이후 scripts/·hooks/ 의 추가 줄에 bash 4 전용 구문이 없다(주석 줄 제외)`. 판단: `git diff bfb305c2 HEAD -- scripts/ hooks/ | grep -nE '^\+.*\[@\]'` 의 결과는 `seal_reviews.sh` 의 `if [ "${#files[@]}" -gt 0 ]; then` 과 그 안의 `for f in "${files[@]}"` 두 줄뿐이다. 빈 배열 펼치기는 길이 검사 안에서만 일어난다. 인자 없는 갈래는 배열 대신 임시 파일과 `while read` 를 쓴다. bash 3.2 실물 실행은 이 PC 에 bash 3.2 가 없어 확인하지 못했다.

## 기준 밖 관찰

**(1) `record_branch_main_edits` 가 이 rebuild 브랜치에서 오탐하지 않는다.** 실제 저장소에서 `. scripts/_record_rules.sh` 뒤 함수를 직접 실행했다. `record_main_ref` 는 `main`, `record_branch_main_edits` 출력은 비었고 종료 코드 0, `record_mod_commits "main..HEAD" ""` 출력도 비었다. `main..HEAD` 21개 커밋 중 기록 폴더를 건드린 커밋은 `787c6040`·`ab84f924`·`b5f78d09` 세 개이고 모두 새 기록 추가(`--diff-filter=M` 대상 아님)다. C20 의 `test_docs_drift.sh` 도 실제 저장소에서 「작업 브랜치 커밋이 main 에 들어간 기록을 고치지 않았다」를 통과했다. 이 검사는 plan 에 없던 추가지만, 작업 브랜치에서 main 기록에 덧붙임만 한 커밋(지운 줄 0)은 다른 두 이력 규칙이 잡지 못하므로 설계 86행 「main 에 들어간 기록은 고치지 않는다」를 채우는 검사다. 픽스처 check 「작업 브랜치에서 main 기록을 고친 커밋은 실패한다」가 이 함수를 시험한다.

**(2) 로컬 main 이 없을 때 HEAD 를 main 으로 보는 동작은 옛 규칙과 같은 엄격한 쪽으로 동작한다.** 임시 폴더에 `git clone --single-branch --branch rebuild` 로 로컬 main 없는 복제본을 만들어 확인했다(확인 뒤 삭제). `record_main_ref` 는 `HEAD`, main 목록은 HEAD 의 기록 235개 전부다. main 에 없는 작업 브랜치 기록 `2026-12-16-rebuild-plan-review.md` 끝에 정정 절을 덧붙이자 작업 트리 규칙이 ` M ...` 로 위반을 냈고, 커밋한 뒤에는 `record_main_direct_edits` 가 `96ada17a ... 4 0` 으로 위반을 냈다. `record_branch_main_edits` 는 생략된다. `seal_reviews.sh` 는 `sealed: 235`, `unsealed: 0` 이다. 커밋된 기록이 빠짐없이 봉인되므로 안전 쪽이지만, 로컬 main 이 없는 복제본(예: `--single-branch` 복제나 CI 의 얕은 복제)에서는 허용해야 할 정정 덧붙임도 실패한다. `origin/main` 만 있는 복제본(`git clone --branch rebuild` 처럼 기본 브랜치가 아닌 브랜치만 로컬로 만든 상태)도 `main` 을 찾지 못해 같은 동작이 된다. 기준은 이 상황을 범위 밖으로 두었다(criteria 「근거 없는 가정」 마지막 항목).

**(3) 워커가 보고한 `git checkout bfb305c2 -- .` 실행과 `git checkout HEAD -- .` 복구는 영향 없음.** 판정 시작·종료 시 `git status --short` 는 비어 있었고(추적 파일 변경·추적 안 된 파일 모두 없음), 커밋 1d72a9c9 의 내용으로 위 기준 22개가 모두 통과했다.

**그 밖.** `managing-docs` 는 다른 프로젝트에서도 열리는데 새 문장이 브랜치 이름 `main` 을 직접 쓴다. 기본 브랜치가 `master` 등인 프로젝트에서는 그 브랜치로 읽어야 한다는 설명이 없다. 기준 C18 은 경로·스크립트 이름만 보므로 판정에 넣지 않았다.
