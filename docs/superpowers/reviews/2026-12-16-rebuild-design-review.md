# 재건축 설계 리뷰 기록

대상: `docs/superpowers/specs/2026-12-16-rebuild-design.md`

실행한 렌즈는 대조(`lens-grounding`, `spec`)와 설계 결함(`lens-adversarial`, `design`)이다. 렌즈를 한 번씩만 실행했고 서브에이전트 동시 실행 제한(1개)에 따라 차례로 실행했다. 커버리지 공백은 없다. 짝 plan 이 아직 없어 설계 결함 렌즈는 plan 연결을 판정하지 않았다. 옛 렌즈 비교 기록이 이미 3건을 넘어(5건) 옛 렌즈는 실행하지 않았다. 선행연구는 실행하지 않았다. 이미 하던 원칙 작업을 다시 구성하는 설계이기 때문이다. 렌즈 원본은 같은 이름 폴더에 있다.

지적 32건(대조 11, 설계 결함 21) 중 중복을 합쳐 27건이고, 기각은 0건이다. 대조 렌즈 지적은 인용 위치를 열어 확인했다(`scripts/test_docs_drift.sh` 137-138행, `02a-requirements.md` 9·52행, `reading-docs.md` 19행). 설계 결함 지적은 짝 문서(12-15 설계, 1단계 정체성, 핸드북)로 반박을 시도했으나 반박이 서는 지적이 없었다.

| 지적 | source | 위치 | 처분 | 기각 근거 |
|---|---|---|---|---|
| 근거 포인터를 핸드북으로 바꾸면 drift 검사 두 줄 실패 | lens-grounding | 원칙 8번 | 반영(8번 삭제, 포인터 유지) | - |
| 6번 시험 여부 모순 | lens-grounding, lens-adversarial(A2) | 원칙 6번 | 반영(REVERSIBLE 변경 삭제) | - |
| 새 요구 넷째 누락 | lens-grounding | 요구 | 반영(대리자 방식 제외 이유 명시) | - |
| 시나리오 2 출처 | lens-grounding, lens-adversarial(A11) | 측정 | 반영(출처·추정 명시, 실사용 행으로 재작성) | - |
| 비용 산술과 근거 | lens-grounding | 시험 보류 | 반영(산정식·가정 명시, 상한 2달러) | - |
| 만드는 사람용 분리를 승인 없이 변경 | lens-grounding | 범주와 구성 | 사용자 | - |
| 조건부 리마인더가 1단계 승인 수단과 다르고 늦은 턴에 작용 안 함 | lens-grounding, lens-adversarial(A7) | 조건부 리마인더 | 반영(세션 표식으로 맡긴 뒤 매 턴 싣기) | - |
| 「쭉 진행」 활용형 누락, 목록과 측정 입력이 같음 | lens-grounding, lens-adversarial(A8) | 표현 목록 | 반영(시나리오 밖 실사용 행, 정규식) | - |
| 스크립트 이동 시 다른 문서 경로 | lens-grounding, lens-adversarial(A16) | 실험실 | 반영(이동 삭제) | - |
| CLAUDE.md 절 이름 | lens-grounding | 실험실 | 반영 | - |
| `###` 소제목 | lens-grounding | 상시 규율 | 반영(굵은 문단 머리) | - |
| 3,000자 목표와 추가 변경 모순 | lens-adversarial(A1) | 원칙 | 반영(현행 이하로) | - |
| REVERSIBLE 확장이 12-15 사용자 승인과 반대 | lens-adversarial(A3) | 원칙 6번 | 반영(변경 삭제) | - |
| 10달러 승인 기준 삭제 | lens-adversarial(A4) | 원칙 1번 | 반영(10달러 유지) | - |
| 거부 우회 위험 | lens-adversarial(A5) | 원칙 4번 | 반영(안전 검사·보호 훅 거부 제외) | - |
| 사내 지침을 덮음 | lens-adversarial(A6) | 원칙 7번 | 반영(사내 지침 제외) | - |
| 가장 큰 무리 주장 | lens-adversarial(A9) | 요구 | 반영 | - |
| 시나리오 반복과 유의성 | lens-adversarial(A10) | 측정 | 반영(피셔 정확 검정, 반복 이유 명시) | - |
| 묶음 측정과 번호 단위 되돌리기 | lens-adversarial(A12) | 측정 | 반영(나눠 재측정 안을 사용자에게) | - |
| 출력 스타일 측정 공백 | lens-adversarial(A13) | 출력 스타일 | 반영(영어 답 신호, 시험 시 outputStyle) | - |
| 측정 없이 배포 경로 | lens-adversarial(A14) | 완료 기준 | 반영(행동 묶음은 측정 없이 배포 안 함) | - |
| 두 묶음 분리 | lens-adversarial(A15) | 범위 | 반영(「묶음」 절) | - |
| 참고서 축소 포인터 | lens-adversarial(A17) | 실험실 | 반영(포인터 대조 요건) | - |
| 기각 수 보고 | lens-adversarial(A18) | 검증 범주 | 반영(보고에 한 줄 유지) | - |
| 접근 공격 조건 드리프트 | lens-adversarial(A19) | 검증 범주 | 반영(12-15 조건) | - |
| supersedes 없음 | lens-adversarial(A20) | 머리 | 반영(supersedes 줄, 12-15 표시) | - |
| nested-orchestration 삭제 실행자 | lens-adversarial(A21) | 큰 작업 운영 | 반영 | - |

다시 리뷰는 하지 않는다. 반영으로 바뀐 동작은 지적이 제안한 방향으로 좁힌 것이고, 설계를 틀리게 만드는 지적이 남지 않았다고 판단했다. 사용자에게 올린 항목은 만드는 사람용 스킬 분리 여부 하나다.
