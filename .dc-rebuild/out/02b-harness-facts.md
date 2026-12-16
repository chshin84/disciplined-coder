# 2단계 하네스 사실 확인 (2026-12-16, 공식 문서 기준, 서브에이전트 조사 후 리더 요약)

- 플러그인은 출력 스타일을 배포할 수 있다: `output-styles/<name>.md`, 프런트매터 `name`·`description`·`keep-coding-instructions`. `force-for-plugin: true` 를 주면 플러그인이 켜져 있을 때 사용자의 `outputStyle` 설정을 덮어쓴다(여러 플러그인이 설정하면 먼저 로드된 것). 출처 https://code.claude.com/docs/en/output-styles.md , plugins/components.md
- 사용자 정의 출력 스타일은 기본적으로 시스템 프롬프트의 소프트웨어 엔지니어링 지시 절을 빼고 적용된다. `keep-coding-instructions: true` 로 유지한다.
- 미확인: 플러그인 스타일을 settings 의 `outputStyle` 에 쓰는 정확한 문자열(`<plugin>:<name>` 추정). 시나리오 시험에서 force-for-plugin 으로 우회해 확인한다.
- `claude -p` 여러 턴: `--session-id <UUID>` 로 첫 턴 id 를 정하고 `--resume <id>` 로 다음 사용자 메시지를 보낸다. 훅은 `--bare` 가 아니면 동작한다. `--settings`, `--append-system-prompt` 있음. `--output-style` 플래그는 없고 settings 의 `outputStyle` 로 지정한다.
- `-p` 에서 권한 모드를 정하지 않으면 Manual 이고 승인이 필요한 호출은 거부된다. 시험은 실제 사용 환경에 맞춰 권한 모드를 지정한다.
- 플러그인이 권한·기본 권한 모드를 배포하는 근거는 문서에서 찾지 못했다. 권한 강제는 PreToolUse 훅만 근거가 있고, 기본 모드는 사용자 설정(`~/.claude/settings.json`)이나 관리 설정에서 정한다. 프로젝트 설정의 `auto`·`bypassPermissions` 는 적용되지 않는다.
