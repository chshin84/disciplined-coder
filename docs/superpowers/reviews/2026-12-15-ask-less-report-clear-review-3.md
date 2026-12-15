# 묻지 않고 알리기 구현 계획 리뷰

대상: `docs/superpowers/plans/2026-12-15-ask-less-report-clear.md`
렌즈: `lens-grounding`(spec), `lens-adversarial`(design). 렌즈를 한 번씩만 실행했다.
원본: 같은 이름 폴더의 `lens-grounding-1.json`, `lens-adversarial-1.json`.
지적: 대조 7건, 설계 결함 12건. 합친 뒤 모두 반영, 기각 0건.
커버리지 공백: 없음. 옛 렌즈 비교는 실행하지 않았다(spec 리뷰 차수에서 실행 여부를 이미 기록). 선행연구는 실행하지 않았다(기존 재현 시험·렌즈 계약을 고치는 계획이라 새 작업이 아님).
다시 리뷰하지 않은 이유: 반영은 개수 오기, 단계 추가, 순서·되돌리기 규칙 추가이고 계약을 새로 바꾸지 않는다.

| 지적 | source | 위치 | 처분 | 기각 근거 |
|---|---|---|---|---|
| 목록 이름 개수 '일곱'과 나열 여덟 불일치 | grounding, adversarial | Task 1 Interfaces | 반영 | - |
| Step 2 의 '새 검사 FAIL' 기대가 세 검사 중 하나만 성립, conversation 검사는 항진 | grounding, adversarial | Task 5 Step 1~2 | 반영 | - |
| 접근 공격 단계가 design 모드 한정이 빠짐 | grounding | Task 6 Step 3 | 반영 | - |
| lens-review 포인터 한 줄을 넣는 단계 없음 | grounding | Task 6 | 반영 | - |
| 렌즈 description 변경이 재현 시험에 들어가지 않음 | grounding, adversarial | Architecture, Task 4 Step 1 | 반영 | - |
| 변경 조건 커밋 등록(V2_REV) 단계 없음 | grounding | Task 4 Step 3 | 반영 | - |
| 대화 중 권고 두 문장 중 하나만 반영 | grounding | Task 1 Step 2 | 반영 | - |
| 리마인더 217자 초과 시 줄일 순서 없음 | adversarial | Task 1 Step 4 | 반영 | - |
| 리마인더 둘째 줄이 넓어진 VOCAB-PREF 와 범위 불일치 | adversarial | Task 1 Step 4 | 반영 | - |
| 채택 전 커밋, 기각 시 되돌리기 없음 | adversarial | Task 1·3·6 커밋, Task 4 Step 4 | 반영 | - |
| Review Focus 넷째 항목을 실행하는 검사 없음 | adversarial | Review Focus | 반영 | - |
| 렌즈 비교 프롬프트 구성·위치 미정, 포럼 사례 선언 없음 | adversarial | Task 7 Step 3 | 반영 | - |
| 원천 세션 기록 자동 삭제 대비 복사 단계 없음 | adversarial | Task 4 Step 1, Task 7 Step 3 | 반영 | - |
| Task 6 커밋 뒤 Task 7 실패 시 되돌리기 없음 | adversarial | Task 7 Step 6 | 반영 | - |
| Task 2 Files 에 domain-korean.md 누락 | adversarial | Task 2 | 반영 | - |
| 인계 문서 삭제를 맡은 단계 없음 | adversarial | Task 7 뒤 | 반영(삭제는 사용자에게 묻는 단계로) | - |
