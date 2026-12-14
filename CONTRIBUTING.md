# 변경을 릴리즈하는 법

`main` 에 병합한 변경은 어느 PC 에도 가지 않습니다. 사내 플러그인 kw-control-tower 가 각 PC 에서 `release_AX` 브랜치만 받고, 버전이 올라갔을 때만 업데이트합니다. 이렇게 정한 이유는 [`docs/superpowers/decisions/2026-12-14-version-release.md`](docs/superpowers/decisions/2026-12-14-version-release.md)에 있습니다.

## 평소 작업

변경은 `main` 에 병합합니다. 버전은 건드리지 않습니다. 병합한 변경을 릴리즈 전에 써 보려면 그 세션에서만 저장소의 플러그인을 실행합니다.

```text
claude --plugin-dir <저장소 폴더>
```

이 세션은 원칙과 금지 표현 목록의 PC 전역 사본(`~/.claude/disciplined-coder/`)을 저장소의 내용으로 덮어씁니다. 설치된 플러그인으로 새 세션을 열면 릴리즈된 내용으로 돌아갑니다.

## 릴리즈

1. `main` 에서 `.claude-plugin/marketplace.json` 의 `version` 만 올린 커밋을 만들어 `main` 에 병합합니다. 다른 변경을 섞지 않습니다.
2. `release_AX` 브랜치를 그 커밋으로 옮깁니다. 이 push 가 배포입니다. 두 번째 명령이 실패하면 `release_AX` 가 뒤로 가는 push 이므로 멈춥니다.

```text
git fetch origin
git merge-base --is-ancestor origin/release_AX <커밋>
git push origin <커밋>:release_AX
```

Claude 에게 릴리즈를 맡기면 Claude 는 먼저 "지금까지 main 에 병합된 업데이트로 <새 버전> 을 릴리즈하겠습니다"라고 알립니다.

## 버전 규칙

- 버전은 `0.1.0` 처럼 숫자 세 개로 적고, `marketplace.json` 에만 둡니다. `plugin.json` 에 적으면 그 값이 우선하므로 적지 않습니다.
- 새 버전은 `git show origin/release_AX:.claude-plugin/marketplace.json` 의 버전보다 높게 정합니다.
- 되돌릴 때도 버전을 낮추거나 이미 쓴 번호를 다시 쓰지 않습니다. 이전 내용을 다시 넣고 번호를 올려 릴리즈합니다.
- `release_AX` 에는 강제 push(`--force`)를 하지 않습니다.

## 긴급 수정

`main` 에 아직 릴리즈하지 않을 변경이 있으면 `release_AX` 에서 브랜치를 만듭니다. 수정 커밋과 버전 커밋을 따로 넣어 `release_AX` 에 병합한 뒤, `release_AX` 를 `main` 에 병합합니다.
