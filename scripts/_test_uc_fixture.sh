#!/usr/bin/env bash
# 공유: 갱신 확인 훅(hooks/update_check_sessionstart.sh)을 스텁으로 실행하는 픽스처. 소비자는 scripts/test_scaffold.sh 와
# scripts/test_hooks.sh 다. 호출자가 $HERE(저장소 뿌리)를 정한다.
# 원격은 로컬 git 저장소 $1/origin 으로 흉내 낸다. claude 와 curl 은 스텁을 주입한다. claude 스텁은 받은 인자를
# args.txt 에 적고 실제 CLI 처럼 사본과 설치 기록을 옮긴다. curl 스텁은 origin 의 브랜치를 git smart HTTP 의
# pkt-line 형식으로 낸다.
run_uc() { CLAUDE_HOME_DIR="$1/.claude" DISCIPLINED_CODER_CLAUDE_BIN="$1/claude-stub" DISCIPLINED_CODER_CURL_BIN="$1/curl-stub" CLAUDE_PLUGIN_ROOT="${2:-}" bash "$HERE/hooks/update_check_sessionstart.sh" < /dev/null; }
UC_M=".claude/plugins/marketplaces/chshin-tools"
# claude 스텁. $1/nomove 가 있으면 plugin update 가, $1/noclone 이 있으면 marketplace update 가 0 으로 끝나도
# 옮기지 않는다 — 명령은 성공했는데 그대로인 상황이다. $3 은 먼저 실행할 셸 줄이다.
uc_stub() {  # $1=HOME $2=종료 코드 $3=끼워 넣을 줄
  cat > "$1/claude-stub" <<STUB
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$1/args.txt"
${3:-}
[ "$2" = 0 ] || exit $2
case "\$1 \$2 \$3" in
  "plugin marketplace update")
    [ -f "$1/noclone" ] && exit 0
    r=HEAD; grep -q '"ref": "release_AX"' "$1/.claude/plugins/known_marketplaces.json" && r=release_AX
    git -C "$1/$UC_M" fetch -q origin "\$r" && git -C "$1/$UC_M" reset -q --hard FETCH_HEAD ;;
  "plugin update "*)
    [ -f "$1/nomove" ] && exit 0
    v="\$(sed -n 's/.*"version": "\([^"]*\)".*/\1/p' "$1/$UC_M/.claude-plugin/marketplace.json")"
    sed -i "s/\"scope\": \"user\", \"version\": \"[^\"]*\"/\"scope\": \"user\", \"version\": \"\$v\"/" "$1/.claude/plugins/installed_plugins.json" ;;
esac
STUB
  chmod +x "$1/claude-stub"
}
uc_commit() {  # $1=HOME $2=버전. origin 의 main 에 그 버전을 적은 커밋을 만든다.
  mkdir -p "$1/origin/.claude-plugin"
  printf '{ "name": "chshin-tools", "plugins": [ { "name": "disciplined-coder", "version": "%s" } ] }\n' "$2" > "$1/origin/.claude-plugin/marketplace.json"
  git -C "$1/origin" add -A; git -C "$1/origin" -c user.email=t@t -c user.name=t commit -q --allow-empty -m "$2"
}
# $1=HOME $2=설치된 버전이자 사본의 버전 $3=claude 스텁 종료 코드 $4=release_AX 의 버전(비면 release_AX 브랜치가 없다)
# $5=등록의 ref(비면 없음). main 에는 release_AX 뒤에 릴리즈하지 않은 커밋이 하나 더 있다.
uc_fixture() {
  local ref=""
  mkdir -p "$1/.claude/plugins/marketplaces"
  [ -z "${5:-}" ] || ref=", \"ref\": \"$5\""
  git init -q "$1/origin"; git -C "$1/origin" symbolic-ref HEAD refs/heads/main
  uc_commit "$1" "$2"
  git clone -q "$1/origin" "$1/$UC_M"
  if [ -n "${4:-}" ]; then [ "$4" = "$2" ] || uc_commit "$1" "$4"; git -C "$1/origin" branch release_AX; fi
  uc_commit "$1" "${4:-$2}"
  printf '{ "version": 2, "plugins": { "disciplined-coder@chshin-tools": [ { "scope": "user", "version": "%s" } ] } }\n' "$2" > "$1/.claude/plugins/installed_plugins.json"
  printf '{ "chshin-tools": { "source": { "source": "github", "repo": "chshin84/disciplined-coder"%s } } }\n' "$ref" > "$1/.claude/plugins/known_marketplaces.json"
  uc_stub "$1" "$3"
  # 실제 응답처럼 길이 접두사 4자와 NUL 이 섞인 줄을 낸다. $1/offline 이 있으면 원격을 못 읽는다.
  cat > "$1/curl-stub" <<STUB
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$1/curl-args.txt"
[ ! -f "$1/offline" ] || exit 22
printf '001e# service=git-upload-pack\n0000015b%s HEAD\0multi_ack side-band\n' "\$(git -C "$1/origin" rev-parse HEAD)"
git -C "$1/origin" for-each-ref --format='003f%(objectname) %(refname)' refs/heads
printf '0000'
STUB
  chmod +x "$1/curl-stub"
}
