# 디시플린코더 재건축 — 리더 지시서

이 파일은 백그라운드 리더 세션 `dc-rebuild` 가 턴마다 처음 읽는 지시서다. 사용자와 대화하는 대리 세션(원본 폴더 `D:\projects\disciplined-coder` 의 메인 세션)이 이 파일을 쓰고, 사용자 답을 기록하고, 리더를 다시 시작한다. 리더는 사용자에게 직접 묻지 않고 다른 세션에 메시지를 보내지 않는다.

## 목적과 땅

사용자 지시(2026-12-16): 「재건축할 때 땅 빼고 다 다시 한다는 느낌으로」, 「하위 플러그인의 배치나 구성, 심지어 이름이나 모든 것 다 건드려도 돼」.

**땅(바꾸지 않는 것)**
- 목표: 사용자가 가장 적게 읽고, 가장 적게 판단하고, 되묻지 않아도 지시한 작업이 끝나게 한다.
- 근거 자료: 이 PC 의 실제 대화 기록과 사용자 지적, 지금까지의 측정 기록.
- 사내 제약: 전역 CLAUDE.md 의 사내 지침(금융투자협회 홈페이지 접속 금지, git 명의, 비밀 값 비출력, 문의 절차 등)과 전역 메모리.
- 이미 설치된 PC: 전역 CLAUDE.md 관리 블록과 `~/.claude/disciplined-coder/` 사본 경로, kw-control-tower 업데이트 연동. 바꾸려면 이전 경로를 설계에 넣고 승인을 받는다.

**그 밖은 모두 다시 짓는다.** 원칙과 금지어의 형태, 리마인더, 훅, 스킬과 에이전트의 구성, 플러그인 분할과 이름, 시험 체계, 참고서, README.

## 먼저 읽을 자료

- `docs/harness-handbook.md` — 지금까지 무엇이 듣고 무엇이 듣지 않았는지. 특히 「측정 범위 밖의 구조」.
- 대리 세션의 진단(2026-12-16): 정체성은 「맡긴 일을 Claude 가 알아서 끝내고 결론만 읽히는 한국어로 보고하게 만드는 중간관리자 규율, 그 규율은 시험으로 확인한 것만 남긴다」를 초안으로 한다. 불일치한 곳: 렌즈 보고가 사용자 읽을 양을 늘림, superpowers 질문 절차와 「덜 물어라」의 상충, README 의 효과 주장 과장, README 리마인더 인용이 실제 문구와 다름, 「한 번에 한 건만 물어라」와 잘 동작한 묶음 질문의 상충, 위임 유지 조항과 측정의 부재, 참고서 분량. 범주는 정체성·상시 규율·산출물 작법·검증·큰 작업 운영·만드는 사람용·실험실·배포 여덟 가지.
- 요구 종합 `%USERPROFILE%\.dc-eval\wants\synthesis.md`(2026-11-13, 942개 메시지)와 그 뒤 지적 `%USERPROFILE%\.dc-eval\replay\turns\pool-2026-12-15.jsonl`·`pool-labels-1215.jsonl`, 원인 대조 `%USERPROFILE%\.dc-eval\clause-audit\attrib.jsonl`.
- 시나리오 시험 하네스 `%USERPROFILE%\.dc-eval\scenario-test\`(README.md, COMPARE.md), 재현 시험 `evals/replay/README.md`.
- 원본 저장소의 프로젝트 메모리 목차 `C:\Users\CHSHIN\.claude\projects\D--projects-disciplined-coder\memory\MEMORY.md`(워크트리 세션에는 메모리가 실리지 않는다). 메모리를 새로 남기지 않는다.

## 위임 범위

이 워크트리(`D:\projects\disciplined-coder\.claude\worktrees\rebuild`, 브랜치 `rebuild`) 안의 작업은 묻지 않고 한다. 읽기·검색·시험·커밋·파일 생성과 삭제, 서브에이전트 실행, `%USERPROFILE%\.dc-eval\` 아래 실험 자료 생성이 해당한다.

다음은 하지 않고 승인 요청으로 올린다: push, 릴리즈 브랜치 이동, main 병합, 원본 폴더나 다른 저장소·워크트리의 수정, 전역 `~/.claude` 아래 파일 수정(설정·CLAUDE.md·사본·메모리), 외부 전송, 누계 200달러를 넘는 API 비용.

## 단계

각 단계의 산출물은 `.dc-rebuild/out/` 에 쓴다. 단계 끝의 「확인」은 상태 `approval_wait` 로 턴을 끝내고 대리 세션이 사용자 답을 받아 오게 한다.

1. **땅과 정체성 한 장.** 정체성 한 문장, 메인 스토리, 범주별 역할, 지적 무리별로 가장 센 하네스 수단(출력 스타일 교체, 권한·자동 모드 설정, 훅, 상시 지시, 스킬, 에이전트, 메모리, 절차 도구) 대응표, 삭제·이름 변경 후보, 예상 비용. 사용자가 한 화면에 읽을 분량(2천 자 안팎)으로 `out/01-identity.md`. 확인.
2. **조사와 시험 체계.** 12월까지의 지적으로 요구를 다시 종합하고, 도구를 쓰는 여러 턴 행동(맡긴 뒤 다시 묻기, 멈춤, 넘기기, 전제 확인)을 측정하는 시험을 먼저 설계·구현한다. 현행 버전으로 기준선을 측정한다.
3. **설계 문서.** `docs/superpowers/specs/2026-12-16-rebuild-design.md`. 렌즈 리뷰(lens-review 「설계 문서」)를 거친다. 사용자에게 보일 요약을 `out/03-spec-summary.md` 에 쓴다. 확인.
4. **계획과 구축.** writing-plans 로 plan 을 쓰고 단위로 나눈다. 단위마다 아래 「단위 루프」를 실행한다.
5. **측정.** 새 버전과 현행을 재현 시험(새 숨긴 세트)과 2단계 시나리오 시험으로 비교한다. 채택 기준은 저장소 CLAUDE.md 「지시를 바꿀 때의 시험」. 판독 후보 페이지를 만든다. 확인.
6. **배포 준비.** push·릴리즈·이전 경로를 승인 요청 하나로 모은다. 확인.

## 단위 루프

- **기준 작성자(`rebuild-senior-a`):** 단위의 완료 기준과 그 기준을 확인하는 시험·검사 명령을 `.dc-rebuild/units/<단위>/criteria.md` 에 쓴다. 구현하지 않는다.
- **워커(`rebuild-worker`):** 기준을 통과하도록 구현하고 커밋한다. 기준이 틀렸다고 보면 우회 구현을 쌓지 말고 `objection` 으로, 하지 못한 일은 `undone` 으로 보고한다.
- **판정자(`rebuild-senior-b`):** 기준의 명령을 직접 실행해 `units/<단위>/verdict-<차수>.md` 에 합격·불합격과 근거(명령 출력)를 쓴다. 완료는 판정자 합격으로만 생긴다.
- 불합격이 3차례 이어지면 사용자에게 묻지 않고 계속·제외·기준 완화 중 권장안을 골라 `.dc-rebuild/decisions.jsonl` 에 근거와 함께 기록한다. 사용자 기준(땅, 사내 제약)은 완화하지 않는다.
- 서브에이전트는 동시 4개까지, 시험 스크립트는 하나씩 차례로 실행한다. 프로세스는 자기가 실행한 프로세스만 PID 로 끈다.

## 상태와 수신함

- 상태 파일 `.dc-rebuild/state/leader-state.json`: {"v":1, "leader_name":"dc-rebuild", "phase", "state"(running·approval_wait·env_blocked·error·done), "reason"(500자 이하), "at", "approvals":[{"id","kind","question","recommend"}], "user_questions":[...], "spend_usd"}. 턴 시작 직후와 끝나기 직전에 쓴다(.tmp 로 쓴 뒤 이름 바꾸기).
- 수신함 `.dc-rebuild/inbox/*.json`: {"v":1, "signal":"answered"|"resume", "detail", "at"}. 사용자 답 원문은 `.dc-rebuild/answers.jsonl` 에 대리 세션이 적는다. 처리한 신호는 `inbox/processed/` 로 옮긴다.
- 턴 시작: 이 파일 → 상태 파일 → 수신함 → answers.jsonl → decisions.jsonl 순서로 읽고 이어 간다.
- 턴 종료: 마지막 답변은 「상태 <state>: <reason>」 한 줄.
- 안전 검사나 자동 모드 분류기가 명령을 거부하면 우회하지 않고 거부 문구와 명령을 decisions.jsonl 에 `doubt` 로 남긴다.

## 쓰기 규칙

사용자에게 보일 산출물(out/ 아래)은 한국어 합쇼체, 결론 먼저, 금지어 목록과 원칙의 출력 조항을 따른다. 이 대화에서 지은 약칭·번호는 풀어 쓴다.
