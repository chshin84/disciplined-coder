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
2. `main` 을 push 하고 GitHub 자동 검사가 통과하는지 확인합니다.
3. `main` 에서 `release_AX` 로 가는 배포 요청(PR)을 만들고, 검사가 통과하면 병합합니다. 이 병합이 배포입니다. GitHub 설정이 `release_AX` 에 직접 push 하는 것을 막으므로 PR 로만 바꿀 수 있습니다. `<커밋>` 에는 1번 커밋의 전체 번호를 적습니다. 그 사이 `main` 에 다른 커밋이 올라갔으면 병합되지 않습니다.

```text
gh pr create --base release_AX --head main --title "<새 버전> 배포" --body "<바뀐 내용>"
gh pr checks <PR 번호> --watch
gh pr merge <PR 번호> --merge --match-head-commit <커밋>
```

4. `release_AX` 의 내용이 릴리즈한 커밋과 같은지 확인합니다. 두 번째 명령이 아무것도 출력하지 않으면 같습니다.

```text
git fetch origin
git diff --stat <커밋> origin/release_AX
```

Claude 에게 릴리즈를 맡기면 Claude 는 먼저 "지금까지 main 에 병합된 업데이트로 <새 버전> 을 릴리즈하겠습니다"라고 알립니다.

## 버전 규칙

- 버전은 `0.1.0` 처럼 숫자 세 개로 적고, `marketplace.json` 에만 둡니다. `plugin.json` 에 적으면 그 값이 우선하므로 적지 않습니다.
- 새 버전은 `git show origin/release_AX:.claude-plugin/marketplace.json` 의 버전보다 높게 정합니다.
- 되돌릴 때도 버전을 낮추거나 이미 쓴 번호를 다시 쓰지 않습니다. 이전 내용을 다시 넣고 번호를 올려 릴리즈합니다.
- `release_AX` 에는 강제 push(`--force`)를 하지 않습니다.

## 긴급 수정

`main` 에 아직 릴리즈하지 않을 변경이 있으면 `release_AX` 에서 브랜치를 만듭니다. 수정 커밋과 버전 커밋을 따로 넣고 `release_AX` 로 가는 PR 을 만들어 병합한 뒤, `release_AX` 를 `main` 에 병합합니다.
