"""가짜 claude. API 를 부르지 않는다.

실행기가 넘긴 인자, 작업 폴더, 격리 환경 변수, 인증 파일 상태를 FAKE_CLAUDE_LOG 에 한 줄 JSON 으로 남기고
stream-json 세 줄(init, assistant 글, result)을 표준 출력에 낸다.

환경 변수(이름이 CLAUDE·ANTHROPIC 로 시작하지 않으므로 실행기의 환경 정리를 통과한다):
  FAKE_CLAUDE_LOG    기록 파일(필수)
  FAKE_CLAUDE_COST   result 의 total_cost_usd (기본 0.1)
  FAKE_CLAUDE_SLEEP  응답 전 대기 초(동시 실행 확인용)
  FAKE_CLAUDE_TOUCH  이 경로에 한 줄을 추가한다(감시 파일 변경 재현용)
  FAKE_CLAUDE_WRITE  작업 폴더 안 이 상대 경로에 한 줄을 추가한다(작업 트리 변경 재현용)
"""
import json
import os
import sys
import time

sys.stdout.reconfigure(encoding="utf-8")
argv = sys.argv[1:]
t0 = time.time()
cfg = os.environ.get("CLAUDE_CONFIG_DIR", "")
cred = os.path.join(cfg, ".credentials.json") if cfg else ""
cred_keys = None
if cred and os.path.exists(cred):
    try:
        with open(cred, encoding="utf-8") as f:
            cred_keys = sorted(json.load(f))
    except Exception:
        cred_keys = ["<unreadable>"]

sleep = float(os.environ.get("FAKE_CLAUDE_SLEEP") or 0)
if sleep:
    time.sleep(sleep)
touch = os.environ.get("FAKE_CLAUDE_TOUCH")
if touch:
    with open(touch, "a", encoding="utf-8") as f:
        f.write("touched\n")

write = os.environ.get("FAKE_CLAUDE_WRITE")
if write:
    with open(os.path.join(os.getcwd(), write), "a", encoding="utf-8") as f:
        f.write("changed\n")


def opt(name):
    return argv[argv.index(name) + 1] if name in argv and argv.index(name) + 1 < len(argv) else None


sid = opt("--session-id") or opt("--resume") or ""
rec = {
    "argv": argv,
    "cwd": os.getcwd(),
    "t0": t0,
    "t1": time.time(),
    "env_names": sorted(k for k in os.environ if k.upper().startswith(("CLAUDE", "ANTHROPIC"))),
    "HOME": os.environ.get("HOME"),
    "USERPROFILE": os.environ.get("USERPROFILE"),
    "CLAUDE_CONFIG_DIR": cfg,
    "DC_HOOK_LOG": os.environ.get("DC_HOOK_LOG"),
    "cred_keys": cred_keys,
}
with open(os.environ["FAKE_CLAUDE_LOG"], "a", encoding="utf-8") as f:
    f.write(json.dumps(rec, ensure_ascii=False) + "\n")

cost = float(os.environ.get("FAKE_CLAUDE_COST") or 0.1)
msg = opt("-p") or opt("--print") or ""
for line in (
    {"type": "system", "subtype": "init", "session_id": sid},
    {"type": "assistant", "session_id": sid,
     "message": {"role": "assistant", "content": [{"type": "text", "text": "가짜 답: " + msg[:40]}]}},
    {"type": "result", "subtype": "success", "is_error": False, "session_id": sid,
     "result": "가짜 답: " + msg[:40], "total_cost_usd": cost},
):
    print(json.dumps(line, ensure_ascii=False), flush=True)
