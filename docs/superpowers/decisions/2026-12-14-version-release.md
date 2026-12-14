# 버전을 올려 릴리즈할 때만 업데이트

disciplined-coder 는 `main` 의 커밋마다 모든 PC 가 업데이트하던 방식을 버리고, 버전을 올려 `release` 브랜치를 옮길 때만 업데이트한다. 2026-12-14 사용자가 kw-plugins 세션이 전달한 방식을 그대로 적용하라고 지시했다.

## 이유

업데이트는 Claude Code 를 다시 켜야 적용되므로, 커밋마다 업데이트하면 재시작 안내가 잦다. kw-plugins 세션은 사용자가 이 빈도를 피로하다고 했다고 전했다. 플러그인에 `version` 이 없으면 Claude Code 가 커밋 번호를 버전으로 써서 커밋 하나가 곧 새 버전이 된다.

## 결정

kw-plugins 와 같은 방식을 쓴다. 검토한 대안과 기각 이유는 kw-plugins 저장소의 `docs/superpowers/specs/2026-12-08-version-release-design.md` 에 있다.

- 버전은 `.claude-plugin/marketplace.json` 의 플러그인 항목에만 적고 `0.1.0` 에서 시작한다.
- 기능 변경과 버전 올리기를 한 커밋에 섞지 않는다.
- PC 는 `release` 브랜치를 받는다. 절차는 저장소 최상위 `CONTRIBUTING.md` 가 소유한다.
- 버전 올리기를 강제하는 훅이나 CI 는 두지 않는다.

## 이 저장소에서 Claude 가 정한 동작

- 설치된 버전보다 **높을 때만** 업데이트한다. kw-plugins 세션이 Claude Code 2.1.346 에서 `claude plugin update` 가 0.2.0 을 0.1.0 으로 내리는 동작을 확인했기 때문이다.
- 갱신 확인 훅이 기존 PC 의 마켓플레이스 등록에 `"ref": "release"` 를 채운다. 원격에 `release` 브랜치가 있을 때만 채우므로, 브랜치를 만들기 전에 이 코드가 배포되어도 업데이트가 실패하지 않는다. 사용자가 적어 둔 `ref` 와 포크 저장소의 등록은 고치지 않는다.
- 업데이트 알림에는 커밋 번호 대신 버전을 적는다.

## 전환 순서

`release` 브랜치를 버전 커밋에 먼저 만들고 `main` 을 push 한다. 기존 PC 는 이전 코드로 `main` 을 한 번 받고, 다시 켠 뒤 첫 세션에서 등록이 `release` 로 바뀐다.

## 미확인 사항

Claude Code 자체의 자동 업데이트(`autoUpdate`)가 `release` 를 따르는지는 확인하지 못했다. 따르지 않더라도 갱신 확인 훅이 세션 시작 때 사본을 `release` 커밋으로 맞춘다. 확인하려면 전환 뒤 `main` 에만 커밋을 push 하고 세션을 두 번 시작해 `~/.claude/plugins/marketplaces/chshin-tools` 의 커밋이 `release` 에 머무는지 본다.
