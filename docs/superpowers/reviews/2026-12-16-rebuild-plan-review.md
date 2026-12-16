# 재건축 구현 계획 리뷰

대상: `docs/superpowers/plans/2026-12-16-rebuild.md`(초안). 짝 문서: `docs/superpowers/specs/2026-12-16-rebuild-design.md`.

- 실행한 렌즈: `lens-adversarial`(design), `lens-grounding`(spec). 렌즈를 한 번씩만 실행했다. 두 렌즈 모두 백그라운드로 실행돼 결과를 기다리는 동안 Stop 게이트가 두 번 차단했다(설계 유형 2 사례 B-3 과 같은 형태, u04 가 lens-review 포그라운드 실행 문장으로 다룬다).
- 렌즈 원본 JSON 은 저장하지 못했다. 서브에이전트 결과 파일이 비어 있었고, 원본은 리더 세션 대화에만 있다. 아래 표는 그 원본의 지적을 한 줄씩 옮긴 것이다.
- 커버리지 공백: 없음(두 렌즈 모두 CRITERIA 파일을 읽었다). 원칙 글자 수는 두 렌즈 모두 실측하지 못해 리더가 실측했다(현행 3,913자, 목표 문안 3,912자).
- 옛 렌즈 비교: 실행하지 않음(첫 spec·전달 문서가 아닌 plan).
- 선행연구: 실행하지 않음(이미 승인된 설계를 구현하는 plan).
- 기각 수: 0 / 22.

| 지적 | source | 위치 | 처분 | 기각 근거 |
|---|---|---|---|---|
| 지울 문장 후보가 추가 분량보다 짧아 워커가 지울 문장을 고르게 되고 목록이 plan 에 없다 | lens-adversarial, lens-grounding | u02 Step 3 | 반영(목표 문안 파일과 지운 문장 목록 고정) | - |
| 작업 트리 기록 검사가 정정 덧붙임을 커밋 전에 실패시킨다 | lens-adversarial | u05 Step 3 | 반영 | - |
| 정정 커밋이 main 병합 뒤 이력 검사를 실패시킨다 | lens-adversarial | u05 Interfaces | 반영(첫 부모 이력·지운 줄 규칙, --no-ff 제약) | - |
| 쓰기 목록 정규화 위치가 Interfaces 와 시험에서 다르다 | lens-adversarial | u04 | 반영(기록 쪽 정규화) | - |
| 위임 리마인더 검사가 원칙과 대조하지 않는다 | lens-adversarial | u03 Step 4 | 반영(원칙 이름표와 대조) | - |
| 「묻는 조건」 이름이 원칙 본문에 없다 | lens-adversarial | u02 Interfaces | 반영(`ROLES` 이름표) | - |
| 부정 「하지 말고」, 철회 「물어봐」「확인받고 커밋해」를 놓친다 | lens-adversarial | u03 Step 3 | 반영 | - |
| `json_str` 이 따옴표에서 끊겨 prompt 를 잘라 읽는다 | lens-adversarial | u03 Step 3 | 반영(`json_str_unescaped`) | - |
| 표현 목록의 실사용 출처 단계가 없다 | lens-adversarial | u03 Step 3 | 반영(출처 파일과 주석 요건) | - |
| hooks.json 경로 실재 검사가 test_hooks.sh 와 중복 | lens-adversarial | u03 Step 4 | 반영(추가하지 않음) | - |
| 핸드북 관찰 근거의 옛 문구 처리 기준이 없다 | lens-adversarial | u07 Step 3·4 | 반영(「이전 문구」 표시 줄 제외) | - |
| 새 기록 검사에 핵심 계약 표시 단계가 없다 | lens-adversarial | u05 | 반영 | - |
| main 없는 저장소 대체 동작은 실행되지 않는 분기 | lens-adversarial | Review Focus | 반영(삭제) | - |
| 우선순위 문장 근거를 둘 조항 ID 가 없다 | lens-adversarial | u02 Step 5 | 반영(`ROLES` 행) | - |
| 우선순위 고정 문구가 spec 문구와 다르다 | lens-grounding | u02 Interfaces | 반영(「설계와 다른 점」에 이유 명시) | - |
| 층 범위 최소 목록에서 이름 지정 위임 등 세 규칙이 빠졌다 | lens-grounding | u02 Interfaces | 반영(지정 위임 문장 추가, 나머지 둘은 기존 문장이 맡음을 명시) | - |
| 출력 스타일의 결론 먼저·짧게·합쇼체가 빠졌다 | lens-grounding | u06 | 반영 | - |
| 「read 가 빈 렌즈」가 spec 의 「기준 파일을 읽지 못한 렌즈」보다 좁다 | lens-grounding | u06 | 반영 | - |
| u02 가 바꾼 문장의 참조를 u07 까지 미룬다 | lens-grounding | u02 Files, u07 | 반영(단위마다 참조 정리) | - |
| 살아 있는 참조 검사를 drift 에 두지 않고 옛 문장 목록이 모자란다 | lens-grounding | u07 | 반영 | - |
| 이 세션 문서의 턴마다 재차단 시험이 없다 | lens-grounding | u04 Step 1 | 반영 | - |
