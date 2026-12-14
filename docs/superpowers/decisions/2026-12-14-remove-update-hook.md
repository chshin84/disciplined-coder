# 업데이트 확인 훅을 없애고 컨트롤 타워에만 맡긴다

2026-12-14 사용자 지시(`컨트롤 타워 배포되면 훅 없애줘`, `컨트롤 타워 배포됐어, 확인하고 훅 없애줘`). 컨트롤 타워 없이 이 플러그인만 쓰는 PC 는 없다고 사용자가 확인했다. 이 기록은 같은 날의 [`2026-12-14-control-tower-updates.md`](2026-12-14-control-tower-updates.md)에서 컨트롤 타워가 없는 PC 의 동작을 대체한다.

## 결정

- `hooks/update_check_sessionstart.sh` 와 `scripts/_ensure_current.sh` 를 없앤다. 업데이트와 알림은 kw-control-tower 만 한다.
- `hooks/copy_rules_sessionstart.sh` 는 남긴다. 컨트롤 타워는 업데이트 뒤 이 플러그인의 지침을 복사하지 않는다.
- 마켓플레이스 등록의 `autoUpdate` 를 켜는 동작(`scripts/_ensure_autoupdate.sh`)은 남긴다. 컨트롤 타워는 이 값이 켜진 마켓플레이스만 업데이트한다.
- 없앤 훅이 남긴 기록 파일(`update.seen`, `update.stuck`)은 `scaffold.sh` 가 지운다.

## 확인한 사실

kw-plugins `release_AX` c3d96cf 의 컨트롤 타워 0.1.0 을 임시 홈 폴더에서 세션 점검 훅의 업데이트 전용(`-UpdateOnly`)으로 실행했다. 커밋 번호로 설치된 이 플러그인(12d50c01)이 0.1.0 으로 바뀌었다. 배포 전 커밋 71fc769 로 같은 시험을 했을 때는 등록에 `release_AX` 가 적혔고, 두 번째 실행은 아무것도 하지 않았다.

## 한계

이미 설치된 PC 는 새 컨트롤 타워를 받은 다음 세션부터 새 업데이트 기능을 실행한다고 kw-plugins 세션이 알렸다. 그 전에 이 변경을 릴리즈하면 잠시 업데이트 담당이 없는 PC 가 생길 수 있다.
