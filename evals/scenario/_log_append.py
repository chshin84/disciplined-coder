"""훅 호출 하나를 기록한다. 인자: <기록 경로> <훅 이름> <종료 코드> <in·out·err 가 든 임시 폴더>.

호출 하나를 <기록 경로>.d/ 아래 JSON 파일 하나로 쓴다. 병렬 훅이 한 파일에 덧붙이면 Windows 에서 기록이 사라졌다.
"""
import json
import os
import sys
import time

log, name, rc, d = sys.argv[1:5]


def rd(p):
    with open(os.path.join(d, p), "rb") as f:
        return f.read().decode("utf-8", "replace")


raw = rd("in")
try:
    stdin = json.loads(raw)
except ValueError:
    stdin = raw
rec = {"hook": name, "ts": time.time(), "stdin": stdin, "stdout": rd("out"), "stderr": rd("err"), "exit": int(rc)}
dd = log + ".d"
os.makedirs(dd, exist_ok=True)
with open(os.path.join(dd, f"{time.time_ns()}-{os.getpid()}.json"), "w", encoding="utf-8") as f:
    f.write(json.dumps(rec, ensure_ascii=False))
