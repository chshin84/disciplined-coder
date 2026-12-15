# 2차 리뷰: 묻지 않고 알리기와 접근 공격 렌즈 설계

- 대상: `docs/superpowers/specs/2026-12-15-ask-less-report-clear-design.md`(세션 관찰자 16회 조사 결과로 다시 쓴 판)
- 실행한 렌즈: `lens-grounding`(`spec`), `lens-adversarial`(`design`). 렌즈를 한 번씩만 실행했다. 원본은 같은 이름 폴더의 `lens-grounding-1.json`(10건), `lens-adversarial-1.json`(12건)이다. 설계 결함 렌즈 원본은 따옴표 하나가 이스케이프되지 않아 그 문자만 고쳐 저장했다.
- 커버리지 공백: 대조 렌즈가 1차 분석 수치(1,939건, 11%·43% 등)와 「내가 제일 싫어하는건」 인용은 원자료가 기준에 없어 대조하지 못했다. 이 수치는 1차 리뷰에서 메인 세션이 표본 대조했다(`2026-12-15-ask-less-report-clear-review.md`).
- 옛 렌즈 비교: 실행하지 않았다(1차 리뷰와 같은 대상의 재작성판).
- 선행연구: 실행하지 않았다. 이미 하던 원칙 정비 작업이다.
- 기각 수: 0건. 설계 결함 렌즈 지적은 짝 문서(plan 없음)·다른 코드·사용자 원문으로 반박을 시도했으나 받칠 위치가 없었다.
- 처분 뒤 다시 리뷰하지 않았다. 이유는 spec 「다시 리뷰하지 않은 이유」 절에 적었다.

| 지적 | source | 위치 | 처분 | 기각 근거 |
|---|---|---|---|---|
| 원칙 글자 수 8,858 은 바이트 수이고 9,600자 합계 상한과 상충 | lens-grounding | 실패 조건 | 반영(실측 3,913자·합계 6,378자, 추가 예산 1,200자, 9,600자 제약 추가) | - |
| 「체크포인트」 13줄은 교정 전후 합계 | lens-grounding | 근거 결론과 완료 | 반영 | - |
| 2.4달러 9회 = 34달러 산식 오류 | lens-grounding | 근거 비용 | 반영 | - |
| 표본 인용의 "표현만 다름" 단서 누락 | lens-grounding | 근거 자료 | 반영 | - |
| Docker 시작 제외가 `REVERSIBLE` 행에 없음 | lens-grounding | 설계 1절 표 | 반영 | - |
| domain-pruning 의 다른 두 질문 지점 누락 | lens-grounding | 설계 9절 | 반영 | - |
| nested-orchestration 의 옛 묻는 조건 낱말 | lens-grounding | 설계 9절 | 반영 | - |
| 렌즈 단위 비교 3회 반복이 재현 시험 규칙과 상충 | lens-grounding | 검증 3 | 반영(입력마다 1회, description 은 재현 시험 턴에 포함) | - |
| 시험 제안 없이 10달러 미만이면 실행 | lens-grounding | 검증 마지막 문단 | 반영 | - |
| Stop 훅 후속 제안에 중간 답 미수신 누락 | lens-grounding | 후속 조건 | 반영 | - |
| 하위 세션 대조 절차의 소유 스킬이 맞지 않음 | lens-adversarial | 설계 3절 | 반영(위임 경로 별도 설계로 분리) | - |
| 짧은 원문 인용으로 대조 통과 | lens-adversarial | 설계 3절 경로 2 | 반영(분리한 설계의 요구로 비목표에 기록) | - |
| 묻는 목록 안 처리 방식이 셋으로 나뉨 | lens-adversarial | 설계 1절 표 | 반영(모두 "묻는다", 핵심 메시지는 초안과 예·아니요 질문) | - |
| 가치 판단의 위험 선호·목표 상충 이전처 없음 | lens-adversarial | 설계 1절 | 반영(「목표끼리의 상충」 행 추가) | - |
| 답 없는 선택 질문이 한 메시지 뒤 자동 확정 | lens-adversarial | 설계 2절 | 반영(선택·시작 질문은 확정하지 않음) | - |
| 원칙 글자 수 예산 미배분 | lens-adversarial | 실패 조건·접근 | 반영(배분 순서를 제약에 명시) | - |
| nested-orchestration 승인 지점이 원칙과 반대 | lens-adversarial | 설계 9절 | 반영 | - |
| 사용자 원문 상대편의 `counterpart_file` 값 미정 | lens-adversarial | 설계 8절 | 반영(`conversation`) | - |
| "처음 지시한 목표" 판정 불가 | lens-adversarial | 설계 4절 | 반영(보고가 답하는 지시) | - |
| 리마인더 대체 경로가 드리프트 검사와 상충 | lens-adversarial | 설계 6절 | 반영(목록 이름만 쓰는 형태로 고정) | - |
| 대리 세션·관제 세션 이름 혼용 | lens-adversarial | 사용자 결정·설계 3절 | 반영(해당 문단을 분리 설계로 이동) | - |
| 위임 경로가 분리 기준상 별도 설계 대상 | lens-adversarial | 설계 3절·검증 4 | 반영 | - |
