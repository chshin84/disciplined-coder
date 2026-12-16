# u02-principles 완료 기준

## 단위의 목적

원칙 `agent-principles.md` 를 리더가 쓴 목표 문안으로 바꿔 머리에 우선순위 문장을 두고 묻기·권한 거부 뒤 행동·알림 답을 바꾼다. 매 턴 리마인더 셋째 줄, `test_docs_drift.sh` 검사, 참고서 근거 행, README·핸드북의 옛 문장 인용을 같은 단위에서 맞춘다. 구현은 워커가 하고, 판정자는 아래 명령을 그대로 실행한다. 어떤 명령도 Claude API 를 호출하지 않는다.

## 근거 문서

| 근거 | 위치 |
|---|---|
| 단위 범위, 지운 문장 목록, 단계 | `docs/superpowers/plans/2026-12-16-rebuild.md` 「단위 u02-principles」 |
| 3,913자·217자 상한, bash 3.2 호환, 손대지 않을 파일, 변경 뒤 실행 | 같은 plan 「Global Constraints」 |
| 우선순위 문장의 층 이름, 이름표 `**묻는 조건:**` | 같은 plan 「설계와 다른 점」 셋째·넷째 항목 |
| 우선순위 순서와 층 범위 | `docs/superpowers/specs/2026-12-16-rebuild-design.md` 59행 「우선순위를 원칙 머리 한 곳에 둔다」 |
| 포괄 위임·10달러·묶어 묻기 | 같은 설계 66행(포괄 위임의 범위), 71행(질문 묶기) |
| 시작 전 허용, `RUN-IT` 새 권한 문장 | 같은 설계 100~101행 |
| `ANSWER-SCOPE` 알림 문장, 원칙 분량 | 같은 설계 110~111행 |
| 옛 문장을 인용하는 곳의 정리 대상 | 같은 설계 120~123행 표(「뺀 문장 → 이전처 → 고칠 참조」) |
| 3,913자의 출처 | 설계 111행 「1단계 승인(지금 3,900자보다 짧게)대로 3,913자를 넘지 않게」. 3,913 은 단위 시작 시점 원칙의 글자 수다(아래 기준 1 명령으로 확인) |
| 217자의 출처 | `hooks/reply_reminder_userpromptsubmit.sh` 머리 주석과 `scripts/test_docs_drift.sh` 「상시 지시 — 리마인더의 묻는 조건과 분량」(v2 설계 「완료 기준」) |
| 변경 뒤 실행 명령 | 저장소 `CLAUDE.md` 「변경 뒤 실행」 |

근거 없는 수치는 이 기준에 넣지 않았다. 10달러는 목표 문안의 문장이고 설계 66행(12-15 승인 기준)이 출처다.

## 실행 방법

판정자는 워크트리 루트 `D:\projects\disciplined-coder\.claude\worktrees\rebuild` 에서 Git Bash 로 실행한다. 명령은 아래 순서대로 하나씩 실행하고 동시에 실행하지 않는다(LEADER.md 「단위 루프」, 같은 PC 에서 다른 리더 세션 세 개 실행 중). 단위 시작 시점 HEAD 는 `b5f78d09e63a36e1a334d2c025af16fc369ba704` 이고 아래에서 `BASE` 라 적는다. `git stash` 는 쓰지 않는다(다른 세션과 stash 스택을 함께 쓴다).

## 기준

### 기준 1. 원칙이 목표 문안과 같고 3,913자 이하다

```
cmp agent-principles.md .dc-rebuild/units/u02-principles/target-principles.md && echo SAME
python -c "print(len(open('agent-principles.md',encoding='utf-8').read()))"
git show b5f78d09:agent-principles.md | python -c "import sys;print(len(sys.stdin.buffer.read().decode('utf-8')))"
```

합격: 첫 명령이 `SAME` 을 출력한다. 둘째 명령의 수가 3913 이하다(목표 문안 작성 시점 3912). 셋째 명령은 상한 3,913 의 출처 확인용이며 3913 이 나와야 한다.

목표 문안이 리더의 수정으로 바뀌었으면 `cmp` 는 바뀐 목표 문안과 대조한다. 목표 문안 자체의 문제는 아래 「참고: 목표 문안에서 본 문제」를 보라.

### 기준 2. drift 검사에 새 check 세 개가 있고, 구현 전 원칙과 결함 원칙에서 실패한다

check 이름은 plan 「단위 u02-principles」 Step 1 의 세 문구를 그대로 쓴다: `원칙 머리에 우선순위 문장이 있다`, `원칙에 묻는 조건 이름표가 있다`, `원칙이 3,913자 이하다`. 이름이 다르면 아래 명령이 `MISSING` 을 내므로 불합격이다. 이름을 바꿔야 한다고 보면 워커가 `objection` 으로 올린다.

(가) 현재 트리에서 세 check 가 통과한다.

```
bash scripts/test_docs_drift.sh > /tmp/u02-drift.log 2>&1; grep -E '^  (PASS|FAIL): (원칙 머리에 우선순위 문장이 있다|원칙에 묻는 조건 이름표가 있다|원칙이 3,913자 이하다)$' /tmp/u02-drift.log; tail -1 /tmp/u02-drift.log
```

합격: `PASS:` 줄이 세 개이고 `FAIL:` 줄이 없으며, 마지막 줄이 `PASS=<n> FAIL=0`.

(나) 구현 전에는 실패했어야 하고, 검사가 실제로 결함을 잡는다. 아래 스크립트는 저장소를 임시 폴더에 `git clone` 해 그 안에서만 원칙을 바꾸고 drift 검사를 네 번 차례로 실행한다(약 6분). 작업 트리와 stash 를 건드리지 않는다.

```
bash .dc-rebuild/units/u02-principles/checks/new_checks_bite.sh
```

네 경우와 기대 결과:

| 경우 | 복제본의 원칙 | 우선순위 check | 이름표 check | 3,913자 check |
|---|---|---|---|---|
| before | `BASE` 의 원칙(구현 전) | FAIL | FAIL | PASS(구현 전 원칙이 정확히 3,913자) |
| over | 새 원칙을 3,914자로 늘림 | PASS | PASS | FAIL |
| moved | 우선순위 문장을 첫 `##` 앞 단락에서 빼 문서 끝으로 옮김 | FAIL | PASS | 보지 않음 |
| nolabel | `**묻는 조건:**` 을 `묻는 조건:` 으로 바꿈 | PASS | FAIL | PASS |

합격: 마지막 줄이 `RESULT PASS`. `moved` 는 plan Step 1 의 「첫 `##` 앞 단락에」 조건을 검사가 지키는지 본다.

(다) bash 3.2 호환. 이 단위의 셸 변경에 bash 4 전용 구문이 없다.

```
git diff b5f78d09 -- scripts/test_docs_drift.sh hooks/reply_reminder_userpromptsubmit.sh | grep -E '^\+' | grep -nE '\b(mapfile|readarray)\b|declare -A|\$\{[A-Za-z_]+(\^\^|,,)' ; echo END
```

합격: `END` 한 줄만 출력된다. 빈 배열 펼치기(`"${arr[@]}"` 를 `set -u` 아래에서 빈 배열에 쓰는 형태)는 grep 으로 판정할 수 없으므로 판정자가 위 diff 의 추가 줄을 읽어 배열 펼치기가 있으면 빈 배열이 될 수 있는지 확인한다(대조 원문: plan 「Global Constraints」 일곱째 항목).

### 기준 3. 리마인더 셋째 줄이 원칙의 묻는 조건 낱말을 모두 포함하고 217자 이하다

```
bash hooks/reply_reminder_userpromptsubmit.sh </dev/null | python -I .dc-rebuild/units/u02-principles/checks/reminder.py "$PWD"
grep -E '^  (PASS|FAIL): (리마인더에 원칙의 묻는 조건 낱말이 모두 있다|리마인더가 217자 이하다|원칙에서 묻는 조건 낱말을 여럿 뽑는다)$' /tmp/u02-drift.log
```

합격: 첫 명령의 마지막 줄이 `RESULT PASS`(세 줄, 줄바꿈 제외 217자 이하, 셋째 줄에 다섯 낱말 「입력·출력의 정의」「되돌릴 수 없거나 밖으로 나가는 행동」「지시의 목적을 바꾸는 결정」「큰 비용·시간이 드는 실행」「사용자의 가치 판단이 필요한 결정」, 원칙에서 drift 와 같은 방식으로 뽑은 조건이 이 다섯과 같고, 그 문장이 `**묻는 조건:**` 이름표 줄에 있음). 둘째 명령이 `PASS:` 세 줄(기준 2 (가)의 로그를 다시 씀).

참고: 단위 시작 시점 리마인더는 이미 이 기준을 만족한다(213자, 다섯 낱말 포함). 워커가 셋째 줄을 고치지 않아도 이 기준은 합격할 수 있다.

### 기준 4. 참고서 `ROLES`·`RUN-IT`·`ANSWER-SCOPE` 근거 행을 갱신했다

```
python -I .dc-rebuild/units/u02-principles/checks/ref_rows.py "$PWD"
```

합격: 마지막 줄이 `RESULT PASS`. 절마다 「2026-12-16 재건축 설계」와 `HANDOFF-rebuild-measurements.md` 가 있고, `ROLES` 절에 「우선순위」와 「묶」(묶어 묻기), `RUN-IT` 절에 「거부」, `ANSWER-SCOPE` 절에 「알림」이 있다. 절은 `docs/domain-discipline.md`·`docs/domain-korean.md` 의 `### \`ID\`` 제목 줄부터 다음 제목 전까지다.

판단 확인: 판정자는 세 절의 추가 문장을 읽고 아래 원문과 대조한다. 바뀐 내용이 원문과 다르거나 측정이 있다고 쓰면 불합격이다.
- `ROLES`: 설계 59행(우선순위 순서), 66행(목표 상충 한정, 10달러, 포괄 승인), 71행(묶어 묻기), 100행(시작 전 허용). 우선순위 문장의 근거가 이 절에 있어야 한다(plan Step 5).
- `RUN-IT`: 설계 101행(응답할 사람이 없으면 다른 경로, 거부 뒤 우회 금지와 정확한 명령, 셸을 못 쓰는 사용자).
- `ANSWER-SCOPE`: 설계 110행(알림 문장 변경과 그 이유 2건).
- 셋 모두 측정이 없다고 적혀 있어야 한다(plan Step 5 「측정 없음」).

### 기준 5. 지운 원칙 문장을 README·핸드북이 지금 규칙으로 인용하지 않는다

```
for p in '최우선으로 지켜라' '출력 스타일보다 이 원칙을 우선하라' '한 번에 한 건만' '명령 한 줄을 적어라' '무엇을 기다리는지 한 줄로'; do grep -nF -- "$p" README.md docs/harness-handbook.md agent-principles.md | grep -vF '(2026-12-16 이전 문구)'; done; echo END
```

합격: `END` 한 줄만 출력된다. 옛 문구가 남은 줄에는 모두 「(2026-12-16 이전 문구)」가 붙어 있고, 원칙에는 다섯 문구가 없다.

판단 확인: 판정자는 `docs/harness-handbook.md` 의 「출력 스타일(Concise 등)」 표 행(단위 시작 시점 28행)을 읽는다. 원칙 머리에 「출력 스타일보다 이 원칙을 우선하라」가 지금도 있다고 읽히면 불합격이다. 단위 시작 시점 65~71행(「예시와 넓은 낱말」 절의 관찰 사례)은 태그를 붙여 관찰 근거로 남기는 형태가 plan Step 5 와 맞다. 대조 원문: 설계 120~123행 표, plan Step 5.

### 기준 6. 변경 뒤 실행이 모두 통과하고 플러그인 검증이 통과한다

저장소 `CLAUDE.md` 「변경 뒤 실행」의 한 줄을 그대로 실행한다. 이 줄은 검사 스크립트를 하나씩 차례로 실행한다.

```
d=$(mktemp -d); for t in scripts/test_*.sh; do bash "$t" > "$d/$(basename "$t").log" 2>&1 || echo "$t" >> "$d/bad"; done; if [ -s "$d/bad" ]; then echo "FAILED:"; while read -r t; do echo "--- $t"; grep 'FAIL:' "$d/$(basename "$t").log"; done < "$d/bad"; else echo "ALL PASS"; fi
```

합격: 마지막 줄이 `ALL PASS`.

```
claude plugin validate ./
```

합격: 오류 없이 `Validation passed` 가 나온다. 경고가 나오면 판정자가 읽고, 이 단위가 바꾼 파일 때문에 생긴 경고면 불합격이다(저장소 CLAUDE.md 「변경 뒤 실행」 셋째 단락).

### 기준 7. 커밋되었고 바꾼 파일이 단위 범위 안이다

```
git status --porcelain -- agent-principles.md hooks/ scripts/ docs/ README.md; echo END-STATUS
git log --format='%s' b5f78d09..HEAD
git diff --name-only b5f78d09..HEAD | grep -vxE 'agent-principles\.md|hooks/reply_reminder_userpromptsubmit\.sh|scripts/test_docs_drift\.sh|docs/domain-discipline\.md|docs/domain-korean\.md|docs/harness-handbook\.md|README\.md|\.dc-rebuild/.*'; echo END-SCOPE
```

합격: 첫 명령이 `END-STATUS` 한 줄만 낸다(범위 파일에 커밋하지 않은 변경 없음). 둘째 명령의 출력에 `원칙 머리에 우선순위를 두고 묻기·권한 거부 뒤 행동을 바꾼다` 커밋이 있다(plan Step 7). 셋째 명령이 `END-SCOPE` 한 줄만 낸다. 범위 밖 파일이 나오면 그 변경이 plan 「Global Constraints」의 「바꾼 문장을 가리키는 살아 있는 참조를 같은 단위에서 고친다」에 해당하는지 판정자가 diff 를 읽어 정한다. 해당하면 합격, 아니면 불합격이다.

### 기준 8. 손대지 않을 파일을 건드리지 않았다

```
git diff --name-only b5f78d09..HEAD -- skills/nested-orchestration/ HANDOFF-nested-orchestration-first-run.md docs/superpowers/reviews/ docs/superpowers/decisions/; echo END
```

합격: `END` 한 줄만 출력된다(plan 「Global Constraints」 넷째·다섯째 항목).

## 참고: 목표 문안에서 본 문제

목표 문안 `RESOURCES` 조항이 「동시에 4개까지만 쓰고. 네가 실행·생성한 …」로 끝난다. plan 「지운 문장」 7번(「사용자가 더 많이 지시하면 따르라」 삭제)을 하면서 앞 연결어미 「쓰고,」를 「쓰라.」로 바꾸지 않아 문장이 끊겼다. 기준 1 은 목표 문안과 같기를 요구하므로, 워커가 이 문장을 고치려면 우회하지 말고 `objection` 으로 올려 리더가 목표 문안을 고치게 한다. 「쓰고.」를 「쓰라.」로 바꿔도 글자 수가 같아 3,913자 상한에 영향이 없다.

리더 처리(2026-12-16): 목표 문안의 「쓰고.」를 「써라.」로 고쳤다(글자 수 3,912 그대로).
