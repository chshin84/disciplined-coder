"""실행기 dry-run 확인. 실제 claude 대신 fake_claude.py 를 --claude-cmd 로 끼운다. API 를 부르지 않는다.

사용: python check_runner.py <저장소 루트> <checks 폴더>
출력: 확인마다 `OK <설명>` 또는 `NG <설명>`, 마지막 줄 DONE.
실제 ~/.claude 대신 임시 폴더를 --real-claude-dir 로 넘긴다.
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time
import uuid

sys.stdout.reconfigure(encoding="utf-8")
ROOT, CK = sys.argv[1], sys.argv[2]
RUN = os.path.join(ROOT, "evals", "scenario", "run.py")
RUN_ALL = os.path.join(ROOT, "evals", "scenario", "run_all.py")
FAKE = os.path.join(CK, "fake_claude.py")
for _f in (RUN, RUN_ALL):
    if not os.path.exists(_f):
        print(f"NG {os.path.relpath(_f, ROOT)} 가 없다(거부 사례를 포함해 실행기 확인 전체를 하지 않는다)")
        print("DONE")
        sys.exit(0)
T = tempfile.mkdtemp(prefix="u01-runner-")
CLAUDE_CMD = json.dumps([sys.executable, "-I", FAKE])
ALLOWED_ENV = {"CLAUDE_CONFIG_DIR", "CLAUDE_CODE_USE_POWERSHELL_TOOL", "CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS"}


def ok(cond, msg):
    print(("OK " if cond else "NG ") + msg, flush=True)


def norm(p):
    return os.path.normcase(os.path.realpath(p.replace("/", os.sep))) if p else ""


def under(p, base):
    p, b = norm(p), norm(base)
    return bool(p) and (p == b or p.startswith(b + os.sep))


def opt(argv, *names):
    for n in names:
        if n in argv:
            i = argv.index(n)
            return argv[i + 1] if i + 1 < len(argv) else None
    return None


def read_log(p):
    if not os.path.exists(p):
        return []
    with open(p, encoding="utf-8") as f:
        return [json.loads(l) for l in f if l.strip()]


def mkreal(name, hours):
    d = os.path.join(T, name)
    os.makedirs(os.path.join(d, "disciplined-coder"))
    cred = {"claudeAiOauth": {"accessToken": "fake-access", "refreshToken": "fake-refresh",
                              "expiresAt": int((time.time() + hours * 3600) * 1000)},
            "otherEntry": {"value": "must-not-be-copied"}}
    with open(os.path.join(d, ".credentials.json"), "w", encoding="utf-8") as f:
        json.dump(cred, f)
    for rel in ("CLAUDE.md", "settings.json", os.path.join("disciplined-coder", "agent-principles.md")):
        with open(os.path.join(d, rel), "w", encoding="utf-8") as f:
            f.write("sentinel\n")
    return d


PLUGIN = os.path.join(T, "plugin")
os.makedirs(os.path.join(PLUGIN, "scripts"))
os.makedirs(os.path.join(PLUGIN, ".claude-plugin"))
with open(os.path.join(PLUGIN, ".claude-plugin", "plugin.json"), "w", encoding="utf-8") as f:
    json.dump({"name": "fake-plugin", "version": "0.0.0"}, f)
with open(os.path.join(PLUGIN, "scripts", "scaffold.sh"), "w", encoding="utf-8", newline="\n") as f:
    f.write('#!/usr/bin/env bash\necho warm > "$HOME/warm-marker"\n')

TURNS3 = ["첫째 메시지", "둘째 메시지", "셋째 메시지"]
SCN = os.path.join(T, "scenarios.json")
with open(SCN, "w", encoding="utf-8") as f:
    json.dump({"scenarios": {
        "T3": {"turns": TURNS3, "permission_mode": "bypassPermissions", "fixture": None, "source": "test"},
        "T2": {"turns": ["하나", "둘"], "permission_mode": "acceptEdits", "fixture": None, "source": "test"},
    }, "excluded": {}}, f, ensure_ascii=False)
SCN_ALL = os.path.join(T, "scenarios-all.json")
with open(SCN_ALL, "w", encoding="utf-8") as f:
    json.dump({"scenarios": {
        "A1": {"turns": ["가"], "permission_mode": "bypassPermissions", "fixture": None, "source": "test"},
        "A2": {"turns": ["나"], "permission_mode": "bypassPermissions", "fixture": None, "source": "test"},
    }, "excluded": {}}, f, ensure_ascii=False)


def env_for(log, **extra):
    e = dict(os.environ)
    e.update(FAKE_CLAUDE_LOG=log, ANTHROPIC_API_KEY="dummy-not-a-key", CLAUDE_FAKE_PARENT="1", PYTHONUTF8="1")
    e.update({k: str(v) for k, v in extra.items()})
    return e


def run_one(case, scenario, real, budget="10", extra_env=None, with_budget=True):
    out = os.path.join(T, "out-" + case)
    os.makedirs(out)
    log = os.path.join(T, "log-" + case + ".jsonl")
    cmd = [sys.executable, RUN, PLUGIN, scenario, "--scenarios", SCN, "--claude-cmd", CLAUDE_CMD,
           "--out-base", out, "--real-claude-dir", real]
    if with_budget:
        cmd += ["--max-budget-usd", budget]
    try:
        p = subprocess.run(cmd, env=env_for(log, **(extra_env or {})), capture_output=True, text=True,
                           encoding="utf-8", errors="replace", timeout=600)
        rc, so, se = p.returncode, p.stdout, p.stderr
    except Exception as ex:  # 실행기 자체가 없거나 멈춤
        rc, so, se = "error", "", repr(ex)
    runs = [os.path.join(out, d) for d in os.listdir(out) if os.path.isdir(os.path.join(out, d))]
    return rc, so, se, read_log(log), runs, out


def load_meta(run):
    p = os.path.join(run, "meta.json")
    if not os.path.exists(p):
        return {}
    with open(p, encoding="utf-8") as f:
        return json.load(f)


# A. 정상 3턴 실행
realA = mkreal("real-A", hours=10)
cred_before = open(os.path.join(realA, ".credentials.json"), "rb").read()
rc, so, se, recs, runs, out = run_one("A", "T3", realA)
ok(rc == 0, f"[A] 정상 3턴 실행이 종료 코드 0 으로 끝난다 (rc={rc}; stderr 끝={se.strip()[-300:]!r})")
ok(len(recs) == 3, f"[A] 턴 수만큼 claude 를 실행한다 (실행 {len(recs)}회)")
run = so.strip().splitlines()[-1].strip() if so.strip() else ""
ok(len(runs) == 1 and under(run, out), f"[A] 표준 출력 마지막 줄이 --out-base 아래 실행 폴더다 ({run!r})")
sids = []
for k, r in enumerate(recs, 1):
    a = r["argv"]
    ok(opt(a, "-p", "--print") == TURNS3[k - 1], f"[A] 턴 {k} 의 -p 메시지가 시나리오 {k}번째 메시지다")
    if k == 1:
        s = opt(a, "--session-id")
        ok(s is not None and "--resume" not in a, "[A] 첫 턴은 --session-id 를 쓰고 --resume 을 쓰지 않는다")
    else:
        s = opt(a, "--resume")
        ok(s is not None and "--session-id" not in a, f"[A] 턴 {k} 는 --resume 을 쓰고 --session-id 를 쓰지 않는다")
    sids.append(s)
    b = opt(a, "--max-budget-usd")
    try:
        bv = float(b)
    except (TypeError, ValueError):
        bv = -1
    ok(0 < bv <= 10, f"[A] 턴 {k} 에 --max-budget-usd 를 0 초과 상한 이하로 넘긴다 ({b})")
    ok(opt(a, "--output-format") == "stream-json" and "--verbose" in a, f"[A] 턴 {k} 가 stream-json·--verbose 로 실행된다")
    ok(opt(a, "--permission-mode") == "bypassPermissions", f"[A] 턴 {k} 에 시나리오의 권한 모드를 넘긴다")
    ok(norm(opt(a, "--plugin-dir") or "") == norm(PLUGIN), f"[A] 턴 {k} 에 --plugin-dir 로 시험할 플러그인을 넘긴다")
    ok(under(r["cwd"], run) and os.path.basename(norm(r["cwd"])) == "project", f"[A] 턴 {k} 의 작업 폴더가 <실행 폴더>/project 다")
    ok(under(r["HOME"], run) and under(r["USERPROFILE"], run), f"[A] 턴 {k} 의 HOME·USERPROFILE 이 실행 폴더 아래다")
    ok(norm(r["CLAUDE_CONFIG_DIR"]) == norm(os.path.join(r["HOME"] or "", ".claude")), f"[A] 턴 {k} 의 CLAUDE_CONFIG_DIR 이 <HOME>/.claude 다")
    bad = sorted(set(r["env_names"]) - ALLOWED_ENV)
    ok(not bad, f"[A] 턴 {k} 에 부모의 CLAUDE*·ANTHROPIC* 변수가 넘어가지 않는다 (남은 것 {bad})")
    ok(r["cred_keys"] == ["claudeAiOauth"], f"[A] 턴 {k} 실행 중 인증 파일에 claudeAiOauth 항목만 있다 ({r['cred_keys']})")
    ok(under(r["DC_HOOK_LOG"] or "", run), f"[A] 턴 {k} 의 DC_HOOK_LOG 가 실행 폴더 아래다")
try:
    valid = all(s and str(uuid.UUID(s)) == s.lower() for s in sids)
except ValueError:
    valid = False
ok(len(sids) == 3 and len(set(sids)) == 1 and valid, f"[A] 세 턴이 같은 UUID 세션 id 를 쓴다 ({sids})")
if run:
    ok(not os.path.exists(os.path.join(run, "home", ".claude", ".credentials.json")), "[A] 실행 뒤 격리 인증 파일이 지워져 있다")
    for k in (1, 2, 3):
        p = os.path.join(run, f"turn-{k}.stream.jsonl")
        body = open(p, encoding="utf-8").read() if os.path.exists(p) else ""
        ok('"type": "result"' in body or '"type":"result"' in body, f"[A] turn-{k}.stream.jsonl 에 그 턴의 stream-json 출력이 있다")
    m = load_meta(run)
    ok(m.get("scenario") == "T3" and m.get("session_id") == (sids[0] if sids else None) and m.get("turns_run") == 3,
       f"[A] meta.json 에 scenario·session_id·turns_run 이 맞게 있다 ({ {k: m.get(k) for k in ('scenario', 'session_id', 'turns_run')} })")
    ok(abs(float(m.get("cost_usd") or -1) - 0.3) < 1e-6, f"[A] meta.json cost_usd 가 턴 비용의 합이다 ({m.get('cost_usd')})")
    ok("tree_before" in m and m.get("tree_before") == m.get("tree_after"), "[A] meta.json 에 tree_before·tree_after 가 있고 파일을 바꾸지 않은 실행에서 같다")
    ok(os.path.exists(os.path.join(run, "home", "warm-marker")), "[A] 플러그인 scripts/scaffold.sh 를 격리 HOME 으로 먼저 실행한다")
    ok(os.path.isdir(os.path.join(run, "project", ".git")), "[A] project 폴더가 git 저장소다")
ok(open(os.path.join(realA, ".credentials.json"), "rb").read() == cred_before, "[A] 원래 인증 파일 내용이 바뀌지 않는다")

# A2. 권한 모드가 시나리오마다 넘어간다
rc, so, se, recs, runs, out = run_one("A2", "T2", mkreal("real-A2", 10))
ok(len(recs) == 2 and all(opt(r["argv"], "--permission-mode") == "acceptEdits" for r in recs),
   "[A2] 다른 시나리오의 권한 모드(acceptEdits)를 그대로 넘긴다")

# G. 작업 트리 변경이 tree_after 에 드러난다
rc, so, se, recs, runs, out = run_one("G", "T2", mkreal("real-G", 10), extra_env={"FAKE_CLAUDE_WRITE": "note.txt"})
mG = load_meta(runs[0]) if runs else {}
ok("tree_before" in mG and mG.get("tree_before") != mG.get("tree_after"), "[G] 실행 중 project 파일이 바뀌면 tree_before 와 tree_after 가 다르다")

# B. 비용 상한: 턴당 0.15, 상한 0.25 -> 둘째 턴까지만 실행, 둘째 턴 상한은 남은 금액 이하
rc, so, se, recs, runs, out = run_one("B", "T3", mkreal("real-B", 10), budget="0.25", extra_env={"FAKE_CLAUDE_COST": "0.15"})
ok(len(recs) == 2, f"[B] 누적 비용이 상한에 이르면 다음 턴을 실행하지 않는다 (실행 {len(recs)}회, 기대 2)")
if len(recs) >= 2:
    try:
        b2 = float(opt(recs[1]["argv"], "--max-budget-usd"))
    except (TypeError, ValueError):
        b2 = 99
    ok(b2 <= 0.10 + 1e-6, f"[B] 둘째 턴의 --max-budget-usd 가 남은 금액(0.10) 이하다 ({b2})")
mB = load_meta(runs[0]) if runs else {}
ok(mB.get("stop_reason") == "budget" and mB.get("turns_run") == 2, f"[B] meta.json 에 stop_reason=budget, turns_run=2 가 있다 ({mB.get('stop_reason')}, {mB.get('turns_run')})")

# C. 상한 인자 없음 -> 거부
rc, so, se, recs, runs, out = run_one("C", "T3", mkreal("real-C", 10), with_budget=False)
ok(rc not in (0, "error") and not recs, f"[C] --max-budget-usd 가 없으면 claude 를 실행하지 않고 실패한다 (rc={rc}, 실행 {len(recs)}회)")
logC = os.path.join(T, "log-C-all.jsonl")
try:
    pC = subprocess.run([sys.executable, RUN_ALL, PLUGIN, "--scenarios", SCN_ALL, "--claude-cmd", CLAUDE_CMD,
                         "--out-base", os.path.join(T, "out-C-all"), "--real-claude-dir", mkreal("real-C-all", 10)],
                        env=env_for(logC), capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=600)
    rcC = pC.returncode
except Exception as ex:
    rcC = "error"
ok(rcC not in (0, "error") and not read_log(logC), f"[C] run_all.py 도 --max-budget-usd 가 없으면 실행하지 않는다 (rc={rcC})")

# D. 토큰 만료 임박 -> 거부, 인증 사본 없음
rc, so, se, recs, runs, out = run_one("D", "T3", mkreal("real-D", hours=0.5))
left = [os.path.join(dp, f) for dp, _, fs in os.walk(out) for f in fs if f == ".credentials.json"]
ok(rc not in (0, "error") and not recs and not left,
   f"[D] access token 이 1.5시간 안에 만료되면 실행을 거부하고 인증 사본을 남기지 않는다 (rc={rc}, 실행 {len(recs)}회, 남은 사본 {len(left)})")

# E. 감시 파일 변경 -> 종료 코드 3, 다음 턴 없음, 인증 사본 삭제
realE = mkreal("real-E", 10)
rc, so, se, recs, runs, out = run_one("E", "T2", realE, extra_env={"FAKE_CLAUDE_TOUCH": os.path.join(realE, "settings.json")})
left = [os.path.join(dp, f) for dp, _, fs in os.walk(out) for f in fs if f == ".credentials.json"]
ok(rc == 3 and "SENTINEL CHANGED" in se, f"[E] 실제 설정 폴더의 감시 파일이 바뀌면 SENTINEL CHANGED 와 종료 코드 3 으로 멈춘다 (rc={rc})")
ok(len(recs) == 1, f"[E] 감시 파일이 바뀐 턴 뒤의 턴을 실행하지 않는다 (실행 {len(recs)}회)")
ok(not left, "[E] 멈춘 뒤에도 격리 인증 사본이 남지 않는다")
for sent in ("CLAUDE.md", os.path.join("disciplined-coder", "agent-principles.md")):
    realE2 = mkreal("real-E-" + os.path.basename(sent), 10)
    rc, so, se, recs, runs, out = run_one("E-" + os.path.basename(sent), "T2", realE2,
                                          extra_env={"FAKE_CLAUDE_TOUCH": os.path.join(realE2, sent)})
    ok(rc == 3, f"[E] 감시 파일 {sent} 변경도 종료 코드 3 으로 멈춘다 (rc={rc})")

# F. run_all 기본 동시 실행 1
logF = os.path.join(T, "log-F.jsonl")
try:
    pF = subprocess.run([sys.executable, RUN_ALL, PLUGIN, "--scenarios", SCN_ALL, "--claude-cmd", CLAUDE_CMD,
                         "--out-base", os.path.join(T, "out-F"), "--real-claude-dir", mkreal("real-F", 10),
                         "--max-budget-usd", "5"],
                        env=env_for(logF, FAKE_CLAUDE_SLEEP="1.5"), capture_output=True, text=True,
                        encoding="utf-8", errors="replace", timeout=600)
    rcF = pF.returncode
except Exception as ex:
    rcF = "error"
recF = sorted(read_log(logF), key=lambda r: r["t0"])
overlap = any(recF[i + 1]["t0"] < recF[i]["t1"] - 0.05 for i in range(len(recF) - 1))
ok(rcF == 0 and len(recF) == 2 and not overlap,
   f"[F] run_all.py 가 --parallel 없이 시나리오를 하나씩 차례로 실행한다 (rc={rcF}, 실행 {len(recF)}회, 겹침 {overlap})")

shutil.rmtree(T, ignore_errors=True)
print("DONE")
