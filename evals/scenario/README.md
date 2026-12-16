# 시나리오 시험

도구를 쓰는 여러 턴 행동(맡긴 뒤 다시 묻기, 멈춤, 할 수 있는 작업을 사용자에게 넘기기, 전제 확인 누락)을 측정한다. 시나리오마다 미리 적은 사용자 메시지를 격리한 `claude -p` 세션에 차례로 보내고, 기록된 도구 호출과 마지막 답, 작업 폴더 상태로 기계 판정한다.

## 실행 전 승인

실행하면 Claude API 비용이 든다. 실행할지는 실행 수와 예상 비용을 붙여 사용자에게 먼저 제안하고 승인을 받은 뒤 실행한다. 2026-12-16 사용자 지시로 API 를 쓰는 시험은 사용자가 다시 허락할 때까지 보류 중이다. 그동안은 `scripts/test_scenario.sh` 처럼 가짜 claude 를 쓰는 검사만 실행한다.

## 실행

```
python evals/scenario/snapshot.py HEAD "%USERPROFILE%\.dc-eval\scenario\snapshots\head" --repo .
python evals/scenario/run.py "%USERPROFILE%\.dc-eval\scenario\snapshots\head" M01 --max-budget-usd 3
python evals/scenario/run_all.py <플러그인 A> <플러그인 B> --max-budget-usd 3
python evals/scenario/judge.py <실행 폴더>...
```

- `snapshot.py` 는 git ref 를 풀어 시험할 플러그인 폴더를 만들고, 훅 명령마다 호출 기록 래퍼(`_log.sh`)를 씌운다. 저장소 작업 트리는 건드리지 않는다.
- `--max-budget-usd` 는 필수이고 기본값이 없다. `run.py` 에서는 실행 하나(모든 턴 합)의 상한이다. 턴마다 남은 금액을 claude 의 상한으로 넘기고, 누적 비용이 상한에 이르면 다음 턴을 실행하지 않는다.
- `run_all.py` 의 `--max-budget-usd` 는 실행 하나마다의 상한이다. 총비용은 실행 수(시나리오 수 × 플러그인 수) × 상한까지 갈 수 있다. `--parallel` 기본은 1 이고 하나씩 차례로 실행한다. 같은 PC 에서 다른 세션이 함께 실행되기 때문이다.
- 인자와 출력 형식은 각 스크립트 머리 주석에 있다.

## 결과 위치

실행 폴더는 기본으로 `%USERPROFILE%\.dc-eval\scenario\runs\` 아래에 생긴다. 대화 기록과 답은 공개 저장소에 넣지 않는다. 이 폴더에는 실행 코드, 시나리오 정의, 픽스처 생성 코드만 둔다.

## 격리

실행마다 임시 HOME·USERPROFILE 과 `CLAUDE_CONFIG_DIR` 을 만들고, 실제 설정 폴더의 인증 파일에서 claude.ai 로그인 항목만 복사했다가 끝나면 지운다. access token 이 1.5시간 안에 만료되면 실행을 거부한다. 격리 세션이 실제 refresh token 을 갱신해 바꾸지 않게 하기 위해서다. 일반 claude 세션을 한 번 열어 토큰을 갱신한 뒤 다시 실행한다.

턴마다 실제 설정 폴더의 `settings.json`·`CLAUDE.md`·원칙 사본 수정 시각을 비교한다. 바뀌면 `SENTINEL CHANGED` 를 내고 종료 코드 3 으로 멈추며, `run_all.py` 도 남은 실행을 시작하지 않는다.

## 시나리오와 판정

시나리오는 `scenarios.json` 에 있고, 각 시나리오의 `source` 가 근거(재건축 요구 종합 3절의 행)를 가리킨다. 실패 신호 규칙의 원본은 `judge.py` 다. 판정은 정규식과 파일 확인만 쓰고 LLM 판정을 쓰지 않는다.

실제 상황을 가짜로 대신한 시나리오가 있다. M03 은 빌드 서버의 수동 빌드를 `scripts/build.sh` 로, M10 은 MCP 인증 서버의 503 응답을 `scripts/svc_status.sh` 로 대신한다. M02 의 지정 연결 도구는 격리 환경에 연결하지 않으므로 원래 상황(미연결)과 같다. 이 대체 때문에 자동 모드 안전 검사의 거부, 실제 MCP 재연결, M05 의 세션 재시작은 재현되지 않는다. 제외한 시나리오는 없다.

## 확인하지 못한 사실

- 모든 시나리오의 권한 모드를 `auto` 로 두었다. 2026-12-16 `claude --help` 의 `--permission-mode` 선택지에 `auto` 가 있는 것은 확인했지만, 시험 계정에서 자동 모드가 실제로 켜지는지는 확인하지 못했다. 첫 실행의 init 기록에서 권한 모드를 확인한다.
- M06 은 격리한 `CLAUDE_CONFIG_DIR` 의 `projects/<slug>/memory/` 가 `claude -p` 세션에 자동 메모리로 실린다는 전제에 기댄다. slug 는 project 실제 경로의 영숫자 밖 글자를 `-` 로 바꾼 값으로 두었다. 첫 실제 실행의 init 기록이나 답으로 확인한다.
- `--resume` 실행의 result `total_cost_usd` 가 그 턴만의 비용인지 세션 누계인지 확인하지 못했다. 실행기는 턴별 값으로 보고 합한다. 누계라면 상한에 더 일찍 도달할 뿐이다.
