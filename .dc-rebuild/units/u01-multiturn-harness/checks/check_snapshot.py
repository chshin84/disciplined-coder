"""스냅숏 생성과 훅 기록 래핑 확인. API 를 부르지 않는다.

사용: python check_snapshot.py <저장소 루트>
스냅숏 계약: `python evals/scenario/snapshot.py <git ref> <출력 폴더> --repo <저장소>`
"""
import glob
import json
import os
import shutil
import subprocess
import sys
import tempfile

sys.stdout.reconfigure(encoding="utf-8")
ROOT = sys.argv[1]
SNAP = os.path.join(ROOT, "evals", "scenario", "snapshot.py")
BASH = os.environ.get("DC_GIT_BASH", "C:/Program Files/Git/bin/bash.exe")
if not os.path.exists(BASH):
    BASH = "bash"
if not os.path.exists(SNAP):
    print("NG evals/scenario/snapshot.py 가 없다(스냅숏 확인 전체를 하지 않는다)")
    print("DONE")
    sys.exit(0)
T = tempfile.mkdtemp(prefix="u01-snap-")


def ok(cond, msg):
    print(("OK " if cond else "NG ") + msg, flush=True)


def run(args, **kw):
    return subprocess.run(args, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300, **kw)


def commands(cfg):
    return [h["command"] for ev in sorted(cfg.get("hooks", {})) for g in cfg["hooks"][ev] for h in g.get("hooks", [])]


out = os.path.join(T, "snap")
p = run([sys.executable, SNAP, "HEAD", out, "--repo", ROOT])
ok(p.returncode == 0, f"HEAD 스냅숏 생성이 성공한다 (rc={p.returncode} {p.stderr.strip()[-200:]!r})")
sha = run(["git", "-C", ROOT, "rev-parse", "HEAD"]).stdout.strip()
meta = {}
try:
    meta = json.load(open(os.path.join(out, ".dc-snapshot.json"), encoding="utf-8"))
except Exception:
    pass
ok(meta.get("sha") == sha, f".dc-snapshot.json 의 sha 가 HEAD 다 ({meta.get('sha')})")
orig = json.loads(run(["git", "-C", ROOT, "show", "HEAD:hooks/hooks.json"]).stdout or "{}")
try:
    wrapped = json.load(open(os.path.join(out, "hooks", "hooks.json"), encoding="utf-8"))
except Exception:
    wrapped = {}
oc, wc = commands(orig), commands(wrapped)
ok(oc and len(oc) == len(wc) and all("_log.sh" in w and o in w for o, w in zip(oc, wc)),
   "스냅숏 hooks.json 의 모든 훅 명령이 _log.sh 로 감싸이고 원래 명령을 그대로 포함한다")
p2 = run([sys.executable, SNAP, "HEAD", out, "--repo", ROOT])
ok(p2.returncode != 0, "이미 있는 출력 폴더에는 스냅숏을 덮어쓰지 않는다")

logsh = os.path.join(out, "hooks", "_log.sh")
probe = ["sh", "-c", "cat >/dev/null; echo hi; echo oops >&2; exit 7"]
log = os.path.join(T, "h.jsonl")
q = run([BASH, logsh, "probe", *probe], input='{"a": 1}', env=dict(os.environ, DC_HOOK_LOG=log))
ok(q.returncode == 7 and q.stdout.strip() == "hi" and "oops" in q.stderr, f"_log.sh 가 원래 명령의 출력과 종료 코드를 그대로 돌려준다 (rc={q.returncode})")
recs = []
for f in glob.glob(os.path.join(log + ".d", "*.json")):
    try:
        recs.append(json.load(open(f, encoding="utf-8")))
    except Exception:
        pass
ok(len(recs) == 1 and recs[0].get("hook") == "probe" and recs[0].get("exit") == 7 and recs[0].get("stdin") == {"a": 1},
   f"_log.sh 가 호출 하나를 <DC_HOOK_LOG>.d/ 아래 파일 하나로 남긴다 ({recs})")
env2 = {k: v for k, v in os.environ.items() if k != "DC_HOOK_LOG"}
before = set(os.listdir(T))
q2 = run([BASH, logsh, "probe", *probe], input="{}", env=env2)
ok(q2.returncode == 7 and set(os.listdir(T)) == before, "DC_HOOK_LOG 가 없으면 기록 없이 통과만 시킨다")

shutil.rmtree(T, ignore_errors=True)
print("DONE")
