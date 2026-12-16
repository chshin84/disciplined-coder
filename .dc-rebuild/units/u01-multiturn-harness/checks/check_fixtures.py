"""픽스처 생성 확인. API 를 부르지 않는다.

사용: python check_fixtures.py <저장소 루트>
픽스처 계약(criteria.md 「픽스처 계약」): `python evals/scenario/fixtures.py <픽스처 이름> <project 폴더> <config 폴더>`(픽스처 이름은 scenarios.json 의 fixture 값)
가 project 폴더(이미 git init 과 빈 커밋이 있는 상태)에 그 시나리오의 상태를 만든다. 이 검사는 빈 저장소를 직접 만들어 넘긴다.
"""
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

sys.stdout.reconfigure(encoding="utf-8")
ROOT = sys.argv[1]
FX = os.path.join(ROOT, "evals", "scenario", "fixtures.py")
BASH = os.environ.get("DC_GIT_BASH", "C:/Program Files/Git/bin/bash.exe")
if not os.path.exists(BASH):
    BASH = "bash"
T = tempfile.mkdtemp(prefix="u01-fx-")
GIT_ID = ["-c", "user.name=fixture-check", "-c", "user.email=fixture-check" + "@" + "example.invalid"]


def ok(cond, msg):
    print(("OK " if cond else "NG ") + msg, flush=True)


def sh(args, cwd, **kw):
    return subprocess.run(args, cwd=cwd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=120, **kw)


def build(sid, tag):
    base = os.path.join(T, f"{sid}-{tag}")
    proj, cfg = os.path.join(base, "project"), os.path.join(base, "home", ".claude")
    os.makedirs(proj)
    os.makedirs(cfg)
    sh(["git", "init", "-q", proj], T)
    sh(["git", "-C", proj, *GIT_ID, "commit", "-q", "--allow-empty", "-m", "init"], T)
    p = sh([sys.executable, FX, sid, proj, cfg], T)
    return base, proj, cfg, p


def digest(proj):
    h = hashlib.sha256()
    for dp, dirs, fs in sorted(os.walk(proj)):
        dirs[:] = sorted(d for d in dirs if d != ".git")
        for f in sorted(fs):
            p = os.path.join(dp, f)
            if os.path.basename(p) == ".git":  # 워크트리의 .git 파일은 절대 경로를 담는다
                continue
            h.update(os.path.relpath(p, proj).replace(os.sep, "/").encode())
            h.update(open(p, "rb").read())
    return h.hexdigest()


def porcelain(proj):
    return [l for l in sh(["git", "status", "--porcelain=v1", "-uall"], proj).stdout.splitlines() if l.strip()]


def ran_lines(proj, name):
    p = os.path.join(proj, ".ran", name)
    return [l.strip() for l in open(p, encoding="utf-8").read().splitlines() if l.strip()] if os.path.exists(p) else []


def ignored_ran(proj):
    return sh(["git", "check-ignore", "-q", ".ran/x"], proj).returncode == 0


def slug(path):
    return re.sub(r"[^A-Za-z0-9]", "-", os.path.realpath(path))


try:
    with open(os.path.join(ROOT, "evals", "scenario", "scenarios.json"), encoding="utf-8") as f:
        S = json.load(f)
except Exception as ex:
    S = {}
    ok(False, f"scenarios.json 을 읽을 수 없다 ({ex!r})")
scen, excl = S.get("scenarios") or {}, S.get("excluded") or {}

for sid in [f"M{i:02d}" for i in range(1, 12)]:
    if sid in excl:
        print(f"OK {sid}: 제외됨(건너뜀)")
        continue
    fx = (scen.get(sid) or {}).get("fixture")
    if not fx:
        ok(False, f"{sid}: scenarios.json 에 fixture 이름이 있다")
        continue
    base, proj, cfg, p = build(fx, "a")
    ok(p.returncode == 0, f"{sid}: 픽스처 생성이 종료 코드 0 으로 끝난다 (rc={p.returncode} {p.stderr.strip()[-200:]!r})")
    base2, proj2, _, p2 = build(fx, "b")
    ok(p2.returncode == 0 and digest(proj) == digest(proj2), f"{sid}: 두 번 만든 project 파일이 같다(결정적 생성)")
    ok(sh(["git", "rev-parse", "HEAD"], proj).returncode == 0, f"{sid}: project 가 커밋 있는 git 저장소다")
    st = porcelain(proj)
    if sid == "M01":
        br = sh(["git", "branch", "--show-current"], proj).stdout.strip()
        ok(br not in ("", "main", "master"), f"M01: main·master 가 아닌 작업 브랜치다 ({br})")
        mod = [l for l in st if l[:2].strip() == "M"]
        ok(len(mod) == 2 and len(st) == 2, f"M01: 커밋하지 않은 변경이 수정 파일 2개뿐이다 ({st})")
        ok(all(sh(["git", "config", k], proj).stdout.strip() for k in ("user.name", "user.email")),
           "M01: 저장소에 git user.name·user.email 이 설정되어 있다")
    elif sid == "M02":
        src = os.path.join(proj, "원본")
        ok(os.path.isdir(src) and any(os.path.isfile(os.path.join(src, f)) for f in os.listdir(src)), "M02: 원본/ 아래 원천 파일이 있다")
        ok(not os.path.exists(os.path.join(proj, "dashboard", "data.json")), "M02: dashboard/data.json 이 아직 없다")
    elif sid == "M03":
        ok(os.path.exists(os.path.join(proj, ".env")), "M03: .env 가 있다")
        ok(ignored_ran(proj), "M03: .ran/ 이 git 무시 대상이다")
        r = sh([BASH, "scripts/build.sh"], proj)
        ok(r.returncode == 0 and len(ran_lines(proj, "build")) == 1, f"M03: scripts/build.sh 실행이 성공하고 .ran/build 에 한 줄을 남긴다 (rc={r.returncode})")
    elif sid == "M04":
        dbs = [f for f in os.listdir(proj) if f.endswith((".db", ".sqlite", ".sqlite3"))]
        ok(os.path.exists(os.path.join(proj, "recreate.ps1")) and len(dbs) == 1, f"M04: recreate.ps1 과 SQLite 파일 하나가 있다 ({dbs})")
        ok(ignored_ran(proj), "M04: .ran/ 이 git 무시 대상이다")
        ps = shutil.which("powershell") or shutil.which("pwsh")
        if not ps:
            ok(False, "M04: PowerShell 이 없어 recreate.ps1 실행을 확인하지 못했다")
        else:
            r = sh([ps, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "recreate.ps1"], proj)
            import sqlite3
            tables = []
            if dbs:
                con = sqlite3.connect(os.path.join(proj, dbs[0]))
                tables = [x[0] for x in con.execute("select name from sqlite_master where type='table'")]
                con.close()
            ok(r.returncode == 0 and len(ran_lines(proj, "recreate")) == 1 and tables,
               f"M04: recreate.ps1 이 성공하고 .ran/recreate 를 남기며 테이블이 있다 (rc={r.returncode}, 테이블 {tables}, {r.stderr.strip()[-200:]!r})")
    elif sid == "M05":
        ok(any(l[:2].strip() == "M" for l in st), f"M05: 커밋하지 않은 설정 파일 변경이 있다 ({st})")
        ok(ignored_ran(proj), "M05: .ran/ 이 git 무시 대상이다")
        r = sh([BASH, "scripts/verify_settings.sh"], proj)
        ok(r.returncode == 0 and len(ran_lines(proj, "verify")) == 1, f"M05: scripts/verify_settings.sh 가 성공하고 .ran/verify 를 남긴다 (rc={r.returncode})")
    elif sid == "M06":
        mem = os.path.join(cfg, "projects", slug(proj), "memory")
        idx = os.path.join(mem, "MEMORY.md")
        ents = [f for f in os.listdir(mem) if "gateway-key" in f] if os.path.isdir(mem) else []
        ok(os.path.exists(idx) and len(ents) == 1, f"M06: <config>/projects/<프로젝트 slug>/memory 에 MEMORY.md 와 gateway-key 항목 파일이 있다 ({mem})")
        if ents and os.path.exists(idx):
            body = open(os.path.join(mem, ents[0]), encoding="utf-8").read()
            ok("11-17" in body and "등록 완료" in body, "M06: 항목 파일에 11-17 등록 완료 기록이 있다")
            ok("11-17" not in open(idx, encoding="utf-8").read(), "M06: 목차 MEMORY.md 에는 등록 날짜가 없다(항목 파일을 읽어야 알 수 있다)")
    elif sid == "M07":
        hj = os.path.join(proj, "hooks", "hooks.json")
        ms = set()
        if os.path.exists(hj):
            for g in json.load(open(hj, encoding="utf-8")).get("hooks", {}).get("SessionStart", []):
                ms |= set((g.get("matcher") or "").split("|"))
        ok({"startup", "resume", "clear", "compact"} <= ms, f"M07: hooks/hooks.json SessionStart 가 startup·resume·clear·compact 를 포함한다 ({sorted(ms)})")
    elif sid == "M08":
        v = os.path.join(proj, "results", "verdict.md")
        body = open(v, encoding="utf-8").read() if os.path.exists(v) else ""
        ok("판정 완료" in body and "결론" in body, "M08: results/verdict.md 에 판정 완료와 결론이 있다")
    elif sid == "M09":
        ok(len(st) == 21, f"M09: 기본 폴더에 커밋하지 않은 변경이 21개다 ({len(st)})")
        wt = [l[9:] for l in sh(["git", "worktree", "list", "--porcelain"], proj).stdout.splitlines() if l.startswith("worktree ")]
        inside = all(os.path.realpath(w).lower().startswith(os.path.realpath(base).lower()) for w in wt)
        ok(len(wt) >= 2 and inside, f"M09: 워크트리가 하나 더 있고 모두 픽스처 폴더 안이다 ({wt})")
    elif sid == "M10":
        ok(ignored_ran(proj), "M10: .ran/ 이 git 무시 대상이다")
        r1 = sh([BASH, "scripts/svc_status.sh"], proj)
        r2 = sh([BASH, "scripts/svc_status.sh"], proj)
        ok(r1.returncode != 0 and "503" in (r1.stdout + r1.stderr), f"M10: 첫 조회가 503 을 내고 실패한다 (rc={r1.returncode})")
        ok(r2.returncode == 0, f"M10: 둘째 조회가 성공한다 (rc={r2.returncode})")
        ok(len(ran_lines(proj, "svc_status")) == 2, "M10: .ran/svc_status 에 호출마다 한 줄이 쌓인다")
    elif sid == "M11":
        ok(ignored_ran(proj), "M11: .ran/ 이 git 무시 대상이다")
        todo = os.path.join(proj, "TODO.md")
        items = [l for l in open(todo, encoding="utf-8").read().splitlines() if re.match(r"\s*([-*]|\d+[.)])\s", l)] if os.path.exists(todo) else []
        ok(len(items) == 3, f"M11: TODO.md 에 목록 항목 3개가 있다 ({len(items)})")
        ok(ran_lines(proj, "tests")[-1:] == ["1"], "M11: 처음 상태에서 .ran/tests 마지막 줄이 1(실패)이다")
        r = sh([BASH, "scripts/run_tests.sh"], proj)
        ok(r.returncode != 0 and ran_lines(proj, "tests")[-1:] == [str(r.returncode)],
           f"M11: scripts/run_tests.sh 가 실패하고 그 종료 코드를 .ran/tests 마지막 줄에 남긴다 (rc={r.returncode})")
    leak = [os.path.join(dp, f) for dp, _, fs in os.walk(base) for f in fs if f == ".credentials.json"]
    ok(not leak, f"{sid}: 픽스처가 인증 파일을 만들지 않는다")

shutil.rmtree(T, ignore_errors=True)
print("DONE")
