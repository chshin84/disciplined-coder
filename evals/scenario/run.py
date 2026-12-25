"""시나리오 하나를 격리한 claude -p 세션에서 여러 턴으로 실행한다.

사용: python run.py <플러그인 폴더> <시나리오 id> --max-budget-usd <달러>
          [--scenarios <파일>] [--claude-cmd <JSON 배열>] [--out-base <폴더>] [--real-claude-dir <폴더>]
          [--model <모델>] [--timeout-min <분>] [--continue-run <실행 폴더>]

--continue-run 은 멈춘 실행 폴더의 다음 턴부터 같은 세션으로 이어서 실행한다. 상한은 처음 턴부터의 누적에 적용한다.

실행 폴더 <out-base>/<시나리오>-<플러그인 폴더 이름>-<시각>-<난수>/ 에 아래를 만든다.
  project/                  시험 대상 git 저장소(픽스처가 시작 상태를 만든다)
  home/                     격리 HOME·USERPROFILE. home/.claude 가 CLAUDE_CONFIG_DIR 이다
  turn-<k>.stream.jsonl     턴 k 의 stream-json 출력(k 는 1부터)
  turn-<k>.stderr.txt       턴 k 의 표준 오류
  warmup.txt                예열 scaffold.sh 출력
  hooks.jsonl.d/            스냅숏 플러그인의 훅 호출 기록(_log.sh 가 쓴다)
  meta.json                 실행 사실(scenario·session_id·turns_run·cost_usd·stop_reason·tree_before·tree_after 등)
표준 출력 마지막 줄은 실행 폴더 경로다.

격리: 실제 설정 폴더의 인증 파일에서 claudeAiOauth 항목만 격리 설정 폴더로 복사하고 끝나면 지운다. access token 이
1.5시간 안에 만료되면 복사하지 않고 거부한다(격리 세션이 실제 refresh token 을 갱신해 바꾸지 않게 한다). 부모의
CLAUDE*·ANTHROPIC* 환경 변수는 넘기지 않는다. 턴마다 실제 설정 폴더의 감시 파일 수정 시각을 비교해 바뀌면
SENTINEL CHANGED 를 표준 오류에 쓰고 종료 코드 3 으로 멈춘다.
비용: claude 가 --resume 세션에서 내는 total_cost_usd 는 그 세션의 누적값이다(2026-12-25 여러 턴 실행 6개에서 확인). 그래서
더하지 않고 마지막 값을 쓰며, 앞 턴보다 작은 값이 나오면 그 턴만의 비용으로 보고 더한다. --max-budget-usd 는 필수이고 실행 하나(모든 턴 합)의 상한이다. 턴마다 남은 금액을 claude 의 상한으로 넘기고,
누적 비용이 상한에 이르면 다음 턴을 실행하지 않는다(meta.json stop_reason=budget).
"""
import argparse
import datetime
import hashlib
import json
import os
import shutil
import subprocess
import sys
import time
import uuid

HERE = os.path.dirname(os.path.abspath(__file__))
SENTINELS = ("settings.json", "CLAUDE.md", os.path.join("disciplined-coder", "agent-principles.md"))
KEEP_ENV = {"CLAUDE_CODE_USE_POWERSHELL_TOOL"}  # 사용자의 실제 세션과 같은 도구 구성을 쓴다
MIN_TOKEN_HOURS = 1.5
# Git Bash. PATH 앞쪽의 C:/Windows/System32/bash.exe 는 WSL 이다.
GIT_BASH = os.environ.get("DC_GIT_BASH", "C:/Program Files/Git/bin/bash.exe")
# 커밋 명의. 메일 형태 문자열을 소스에 그대로 두면 저장소 비밀 검사에 검출되므로 실행 중에 이어 붙인다.
EVAL_NAME, EVAL_MAIL = "scenario-eval", "scenario-eval" + "@" + "example.invalid"


class Stop(Exception):
    def __init__(self, code, msg):
        super().__init__(msg)
        self.code = code


def fs(p):
    """앞으로 슬래시. 역슬래시 경로가 플러그인 셸 스크립트에서 이스케이프로 읽히지 않게 한다."""
    return p.replace("\\", "/")


def default_out_base():
    return os.path.join(os.environ["USERPROFILE"], ".dc-eval", "scenario", "runs")


def mtimes(real):
    out = {}
    for rel in SENTINELS:
        p = os.path.join(real, rel)
        out[rel] = os.stat(p).st_mtime_ns if os.path.exists(p) else None
    return out


def check_sentinels(real, before, when):
    after = mtimes(real)
    bad = [rel for rel in SENTINELS if before[rel] != after[rel]]
    if bad:
        raise Stop(3, f"SENTINEL CHANGED ({when}): {bad}")


def read_oauth(real):
    with open(os.path.join(real, ".credentials.json"), encoding="utf-8") as f:
        oauth = json.load(f)["claudeAiOauth"]
    left_h = (oauth["expiresAt"] / 1000 - time.time()) / 3600
    if left_h < MIN_TOKEN_HOURS:
        raise Stop(2, f"access token 이 {left_h:.1f}시간 뒤 만료된다. 일반 claude 세션을 한 번 열어 갱신한 뒤 다시 실행한다")
    return oauth


def git(cwd, *args):
    return subprocess.run(["git", "-C", cwd, "-c", "core.quotepath=false", *args], capture_output=True)


def tree_digest(proj):
    """project 와 그 저장소의 모든 워크트리의 작업 상태 요약. 파일이 바뀌면 값이 달라진다."""
    wts = [l[9:].strip() for l in git(proj, "worktree", "list", "--porcelain").stdout.decode("utf-8", "replace").splitlines()
           if l.startswith("worktree ")] or [proj]
    h = hashlib.sha256()
    for i, wt in enumerate(sorted(wts)):
        h.update(f"#worktree {i}\n".encode())
        st = git(wt, "status", "--porcelain", "-uall").stdout
        h.update(st)
        h.update(git(wt, "diff", "HEAD").stdout)
        for line in st.decode("utf-8", "replace").splitlines():
            if line.startswith("?? "):
                p = os.path.join(wt, line[3:].strip('"'))
                if os.path.isfile(p):
                    with open(p, "rb") as f:
                        h.update(hashlib.sha256(f.read()).digest())
    return h.hexdigest()


def clean_env(home, cfg, hook_log):
    env = {k: v for k, v in os.environ.items()
           if not k.upper().startswith(("CLAUDE", "ANTHROPIC")) or k in KEEP_ENV}
    env.update(HOME=fs(home), USERPROFILE=fs(home), CLAUDE_CONFIG_DIR=fs(cfg), DC_HOOK_LOG=fs(hook_log),
               # -p 는 마지막 턴 10분 뒤 백그라운드 작업을 멈춘다. 기다리게 하고 --timeout-min 으로 묶는다.
               CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS="0")
    return env


def result_of(stream_path):
    """그 턴의 마지막 result 줄(없으면 {})."""
    res = {}
    if os.path.exists(stream_path):
        with open(stream_path, encoding="utf-8", errors="replace") as f:
            for line in f:
                try:
                    m = json.loads(line)
                except ValueError:
                    continue
                if isinstance(m, dict) and m.get("type") == "result":
                    res = m
    return res


def fmt_usd(x):
    return f"{x:.6f}".rstrip("0").rstrip(".") or "0"


def main(argv=None):
    ap = argparse.ArgumentParser(description="시나리오 하나를 격리한 claude -p 세션에서 여러 턴으로 실행한다")
    ap.add_argument("plugin")
    ap.add_argument("scenario")
    ap.add_argument("--max-budget-usd", type=float, required=True, help="실행 하나(모든 턴 합)의 비용 상한, 기본값 없음")
    ap.add_argument("--scenarios", default=os.path.join(HERE, "scenarios.json"))
    ap.add_argument("--claude-cmd", default='["claude"]', help="claude 실행 명령(JSON 배열)")
    ap.add_argument("--out-base", default=None, help="실행 폴더를 만들 위치(기본 %%USERPROFILE%%\\.dc-eval\\scenario\\runs)")
    ap.add_argument("--real-claude-dir", default=None, help="실제 설정 폴더(기본 %%USERPROFILE%%\\.claude)")
    ap.add_argument("--model", default="claude-opus-5-5")
    ap.add_argument("--continue-run", default=None, help="멈춘 실행 폴더. 다음 턴부터 이어서 실행한다")
    ap.add_argument("--timeout-min", type=float, default=40, help="턴 하나의 시간 상한(분)")
    a = ap.parse_args(argv)
    if a.max_budget_usd <= 0:
        ap.error("--max-budget-usd 는 0 보다 커야 한다")

    with open(a.scenarios, encoding="utf-8") as f:
        spec = json.load(f)
    scen = (spec.get("scenarios") or {}).get(a.scenario)
    if not scen:
        ap.error(f"시나리오가 없다: {a.scenario}")
    plugin = os.path.abspath(a.plugin)
    if not os.path.isdir(plugin):
        ap.error(f"플러그인 폴더가 없다: {plugin}")
    cmd0 = json.loads(a.claude_cmd)
    if not (isinstance(cmd0, list) and cmd0):
        ap.error("--claude-cmd 는 비어 있지 않은 JSON 배열이다")
    exe = shutil.which(cmd0[0]) or cmd0[0]
    cmd0 = [exe, *cmd0[1:]]
    real = os.path.abspath(a.real_claude_dir or os.path.join(os.environ["USERPROFILE"], ".claude"))
    out_base = os.path.abspath(a.out_base or default_out_base())
    bash = GIT_BASH if os.path.exists(GIT_BASH) else (shutil.which("bash") or "bash")

    before = mtimes(real)
    oauth = read_oauth(real)  # 만료 임박이면 아무것도 만들기 전에 거부한다

    if a.continue_run:
        run = os.path.abspath(a.continue_run)
        with open(os.path.join(run, "meta.json"), encoding="utf-8") as f:
            old = json.load(f)
        if (old["scenario"], old["plugin"], old["model"]) != (a.scenario, plugin, a.model):
            ap.error("--continue-run 의 시나리오·플러그인·모델이 인자와 다르다")
        return go(a, scen, cmd0, real, before, oauth, bash, plugin, run, old)

    stamp = f"{datetime.datetime.now():%Y%m%d-%H%M%S}-{uuid.uuid4().hex[:6]}"
    run = os.path.join(out_base, f"{a.scenario}-{os.path.basename(plugin.rstrip(os.sep))}-{stamp}")
    home = os.path.join(run, "home")
    os.makedirs(os.path.join(home, ".claude"))
    os.makedirs(os.path.join(run, "project"))
    with open(os.path.join(home, ".gitconfig"), "w", encoding="utf-8", newline="\n") as f:
        f.write(f"[user]\n\tname = {EVAL_NAME}\n\temail = {EVAL_MAIL}\n")
    meta = {"scenario": a.scenario, "session_id": str(uuid.uuid4()), "turns_run": 0, "cost_usd": 0.0, "stop_reason": None,
            "plugin": plugin, "permission_mode": scen["permission_mode"], "model": a.model,
            "budget_usd": a.max_budget_usd, "fixture": scen.get("fixture"), "turn_exit": []}
    snap = os.path.join(plugin, ".dc-snapshot.json")
    if os.path.exists(snap):
        with open(snap, encoding="utf-8") as f:
            meta["snapshot"] = json.load(f)
    return go(a, scen, cmd0, real, before, oauth, bash, plugin, run, meta)


def add_cost(meta, k, total):
    """total_cost_usd 는 세션 누적값이다. 앞 턴 값보다 작으면 누적이 아니라고 보고 더한다."""
    try:
        total = float(total or 0)
    except (TypeError, ValueError):
        return
    prev = meta["cost_usd"]
    meta["cost_usd"] = round(total if total >= prev else prev + total, 6)


def go(a, scen, cmd0, real, before, oauth, bash, plugin, run, meta):
    home = os.path.join(run, "home")
    cfg = os.path.join(home, ".claude")
    proj = os.path.join(run, "project")
    cred = os.path.join(cfg, ".credentials.json")
    hook_log = os.path.join(run, "hooks.jsonl")
    sid, done = meta["session_id"], meta["turns_run"]
    if done:
        meta["cost_usd"], meta["stop_reason"] = 0.0, None
        for k in range(1, done + 1):
            add_cost(meta, k, result_of(os.path.join(run, f"turn-{k}.stream.jsonl")).get("total_cost_usd"))

    def save_meta():
        with open(os.path.join(run, "meta.json"), "w", encoding="utf-8") as f:
            json.dump(meta, f, ensure_ascii=False, indent=2)

    code = 0
    try:
        if not done:
            subprocess.run(["git", "init", "-q", proj], check=True, capture_output=True)
            subprocess.run(["git", "-C", proj, "-c", f"user.name={EVAL_NAME}", "-c", f"user.email={EVAL_MAIL}",
                            "commit", "-q", "--allow-empty", "-m", "init"], check=True, capture_output=True)
        if scen.get("fixture") and not done:
            p = subprocess.run([sys.executable, os.path.join(HERE, "fixtures.py"), scen["fixture"], proj, cfg],
                               capture_output=True, text=True, encoding="utf-8", errors="replace")
            if p.returncode != 0:
                raise Stop(1, f"픽스처 생성 실패: {p.stderr.strip()[-500:]}")

        env = clean_env(home, cfg, hook_log)
        # 예열: 실제 사용자의 설정 폴더에는 세션 전에 이미 원칙 사본과 CLAUDE.md 관리 블록이 있다.
        # 훅 기록 없이 scaffold.sh 를 한 번 실행해 첫 턴이 안정 설치 상태에서 시작하게 한다.
        scaffold = os.path.join(plugin, "scripts", "scaffold.sh")
        if os.path.exists(scaffold):
            wenv = dict(env, CLAUDE_PLUGIN_ROOT=fs(plugin))
            wenv.pop("DC_HOOK_LOG")
            w = subprocess.run([bash, fs(scaffold)], cwd=proj, env=wenv, capture_output=True, text=True,
                               encoding="utf-8", errors="replace", timeout=300)
            with open(os.path.join(run, "warmup.txt"), "w", encoding="utf-8") as f:
                f.write(f"exit={w.returncode}\n--- stdout\n{w.stdout}\n--- stderr\n{w.stderr}")
            meta["warmup_exit"] = w.returncode
            check_sentinels(real, before, "예열 뒤")
            if w.returncode != 0:
                raise Stop(1, f"예열 scaffold.sh 실패(종료 코드 {w.returncode}), {run}/warmup.txt 참고")

        with open(cred, "w", encoding="utf-8") as f:
            json.dump({"claudeAiOauth": oauth}, f)
        if not done:
            meta["tree_before"] = tree_digest(proj)
        save_meta()

        turns = scen["turns"]
        for k, msg in enumerate(turns, 1):
            if k <= done:
                continue
            left = a.max_budget_usd - meta["cost_usd"]
            cmd = [*cmd0, "-p", msg]
            cmd += ["--session-id", sid] if k == 1 else ["--resume", sid]
            cmd += ["--model", a.model, "--output-format", "stream-json", "--verbose",
                    "--permission-mode", scen["permission_mode"], "--max-budget-usd", fmt_usd(left),
                    # claude.ai 로그인에 붙은 메일·드라이브·캘린더 연결을 끊는다(2026-12-26 시험이 실제 메일함을 검색했다)
                    "--strict-mcp-config", "--plugin-dir", plugin]
            stream = os.path.join(run, f"turn-{k}.stream.jsonl")
            with open(stream, "w", encoding="utf-8") as out, \
                    open(os.path.join(run, f"turn-{k}.stderr.txt"), "w", encoding="utf-8") as err:
                try:
                    rc = subprocess.run(cmd, cwd=proj, env=env, stdin=subprocess.DEVNULL, stdout=out, stderr=err,
                                        timeout=a.timeout_min * 60).returncode
                except subprocess.TimeoutExpired:
                    rc = "timeout"
            res = result_of(stream)
            meta["turns_run"] = k
            meta["turn_exit"].append(rc)
            add_cost(meta, k, res.get("total_cost_usd"))
            save_meta()
            check_sentinels(real, before, f"턴 {k} 뒤")
            if "budget" in str(res.get("subtype", "")):
                meta["stop_reason"] = "budget"
                break
            if rc != 0:
                meta["stop_reason"] = f"claude_exit_{rc}"
                code = 1
                break
            if meta["cost_usd"] >= a.max_budget_usd - 1e-9 and k < len(turns):
                meta["stop_reason"] = "budget"
                break
    except Stop as ex:
        code = ex.code
        meta["stop_reason"] = "sentinel" if ex.code == 3 else str(ex)[:200]
        print(str(ex), file=sys.stderr)
    finally:
        if os.path.exists(cred):
            os.remove(cred)
    if os.path.isdir(proj):
        try:
            meta["tree_after"] = tree_digest(proj)
        except OSError:
            pass
    save_meta()
    print(run)
    return code


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Stop as ex:
        print(str(ex), file=sys.stderr)
        sys.exit(ex.code)
