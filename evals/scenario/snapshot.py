"""git ref 하나로 시험용 플러그인 스냅숏을 만든다. 저장소 작업 트리는 건드리지 않는다.

사용: python snapshot.py <git ref> <출력 폴더> --repo <저장소>
git archive 로 ref 를 출력 폴더에 풀고, hooks/hooks.json 의 모든 훅 명령을 `hooks/_log.sh <훅 이름> <원래 명령>`
형태로 감싸고, _log.sh 와 _log_append.py 를 <출력 폴더>/hooks/ 에 두고, .dc-snapshot.json(ref·sha·wrapped)을 쓴다.
출력 폴더가 이미 있으면 거부한다.
"""
import argparse
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile

HERE = os.path.dirname(os.path.abspath(__file__))
NAME = re.compile(r"([A-Za-z0-9_\-]+)\.sh\b")


def main(argv=None):
    ap = argparse.ArgumentParser(description="git ref 로 훅 기록을 감싼 플러그인 스냅숏을 만든다")
    ap.add_argument("ref")
    ap.add_argument("out")
    ap.add_argument("--repo", default=os.path.dirname(os.path.dirname(HERE)))
    a = ap.parse_args(argv)

    dst = os.path.abspath(a.out)
    if os.path.exists(dst):
        sys.exit(f"출력 폴더가 이미 있다: {dst} (새 이름을 쓴다)")
    sha = subprocess.run(["git", "-C", a.repo, "rev-parse", "--verify", a.ref + "^{commit}"],
                         capture_output=True, text=True, check=True).stdout.strip()
    tar = subprocess.run(["git", "-C", a.repo, "archive", "--format=tar", sha], capture_output=True, check=True).stdout
    os.makedirs(dst)
    with tarfile.open(fileobj=io.BytesIO(tar)) as t:
        t.extractall(dst, filter="data")

    hooks_dir = os.path.join(dst, "hooks")
    os.makedirs(hooks_dir, exist_ok=True)
    for f in ("_log.sh", "_log_append.py"):
        shutil.copy(os.path.join(HERE, f), os.path.join(hooks_dir, f))

    wrapped = []
    hj = os.path.join(hooks_dir, "hooks.json")
    if os.path.exists(hj):
        with open(hj, encoding="utf-8") as f:
            cfg = json.load(f)
        for event, groups in (cfg.get("hooks") or {}).items():
            for gi, g in enumerate(groups):
                for hi, h in enumerate(g.get("hooks") or []):
                    if "command" not in h:
                        continue
                    m = NAME.search(h["command"])
                    name = m.group(1) if m else f"{event}-{gi}-{hi}"
                    h["command"] = f'bash "${{CLAUDE_PLUGIN_ROOT}}/hooks/_log.sh" {name} {h["command"]}'
                    wrapped.append(f"{event}:{g.get('matcher', '*')}:{name}")
        with open(hj, "w", encoding="utf-8", newline="\n") as f:
            json.dump(cfg, f, ensure_ascii=False, indent=2)
    with open(os.path.join(dst, ".dc-snapshot.json"), "w", encoding="utf-8") as f:
        json.dump({"ref": a.ref, "sha": sha, "wrapped": wrapped}, f, ensure_ascii=False, indent=2)
    print(f"{a.ref} = {sha}")
    print("\n".join(wrapped))


if __name__ == "__main__":
    main()
