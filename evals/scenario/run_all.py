"""scenarios.json 의 모든 시나리오를 플러그인 하나나 둘로 실행한다. 실행 하나는 run.py 가 맡는다.

사용: python run_all.py <플러그인 폴더> [<플러그인 폴더 B>] --max-budget-usd <달러> [--parallel <n>]
          [--only <id,id,...>] [run.py 의 선택 인자: --scenarios --claude-cmd --out-base --real-claude-dir --model --timeout-min]

--max-budget-usd 는 필수이고 실행 하나마다의 상한으로 각 run.py 에 그대로 넘긴다. 총비용은 실행 수 × 상한까지다.
--parallel 기본은 1 이다(같은 PC 에서 다른 세션이 함께 실행되므로 하나씩 차례로 실행한다).
어느 실행이든 감시 파일 변경(종료 코드 3)이 나오면 남은 실행을 시작하지 않고 종료 코드 3 으로 끝난다.
실행이 끝날 때마다 `done <시나리오> <플러그인> rc=<종료 코드> <실행 폴더>` 한 줄을 낸다.
"""
import argparse
import json
import os
import subprocess
import sys
import threading
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
PASS_OPTS = ("scenarios", "claude_cmd", "out_base", "real_claude_dir", "model", "timeout_min")


def main(argv=None):
    ap = argparse.ArgumentParser(description="모든 시나리오를 플러그인 하나나 둘로 실행한다")
    ap.add_argument("plugins", nargs="+")
    ap.add_argument("--max-budget-usd", required=True, help="실행 하나마다의 비용 상한, 기본값 없음")
    ap.add_argument("--parallel", type=int, default=1)
    ap.add_argument("--only", default=None, help="실행할 시나리오 id 를 쉼표로")
    ap.add_argument("--scenarios", default=os.path.join(HERE, "scenarios.json"))
    for o in PASS_OPTS[1:]:
        ap.add_argument("--" + o.replace("_", "-"), default=None)
    a = ap.parse_args(argv)
    if len(a.plugins) > 2:
        ap.error("플러그인 폴더는 하나나 둘이다")
    if a.parallel < 1:
        ap.error("--parallel 은 1 이상이다")

    with open(a.scenarios, encoding="utf-8") as f:
        ids = list((json.load(f).get("scenarios") or {}))
    if a.only:
        want = [x.strip() for x in a.only.split(",") if x.strip()]
        unknown = [x for x in want if x not in ids]
        if unknown:
            ap.error(f"scenarios 에 없는 id: {unknown}")
        ids = want
    extra = ["--max-budget-usd", a.max_budget_usd]
    for o in PASS_OPTS:
        v = getattr(a, o)
        if v is not None:
            extra += ["--" + o.replace("_", "-"), str(v)]
    jobs = [(sc, pl) for sc in ids for pl in a.plugins]
    stop = threading.Event()

    def go(job):
        sc, pl = job
        if stop.is_set():
            return sc, pl, "skipped", ""
        p = subprocess.run([sys.executable, os.path.join(HERE, "run.py"), pl, sc, *extra],
                           capture_output=True, text=True, encoding="utf-8", errors="replace")
        if p.stderr.strip():
            sys.stderr.write(p.stderr)
        if p.returncode == 3:
            stop.set()
        lines = p.stdout.strip().splitlines()
        return sc, pl, p.returncode, lines[-1] if lines else ""

    worst = 0
    with ThreadPoolExecutor(max_workers=a.parallel) as ex:
        for sc, pl, rc, run in ex.map(go, jobs):
            print(f"done {sc} {pl} rc={rc} {run}", flush=True)
            if rc == 3:
                worst = 3
            elif rc not in (0, "skipped") and worst == 0:
                worst = 1
    if worst == 3:
        print("SENTINEL CHANGED: 남은 실행을 시작하지 않았다", file=sys.stderr)
    return worst


if __name__ == "__main__":
    sys.exit(main())
