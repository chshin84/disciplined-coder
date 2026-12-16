"""u02-principles 기준 4: 참고서의 ROLES·RUN-IT·ANSWER-SCOPE 근거 절에 2026-12-16 재건축 근거가 들어갔는지 본다.

절은 `### `ID`` 제목 줄부터 다음 `### `·`## ` 제목 전까지다. 절마다 필수 낱말이 모두 있으면 ok.
사용: python -I .dc-rebuild/units/u02-principles/checks/ref_rows.py <워크트리 루트>
합격: 마지막 줄이 `RESULT PASS`.
"""
import re
import sys
sys.stdout.reconfigure(encoding="utf-8")

root = sys.argv[1]
COMMON = ["2026-12-16 재건축 설계", "HANDOFF-rebuild-measurements.md"]
TARGETS = [
    ("docs/domain-discipline.md", "ROLES", COMMON + ["우선순위", "묶"]),
    ("docs/domain-discipline.md", "RUN-IT", COMMON + ["거부"]),
    ("docs/domain-korean.md", "ANSWER-SCOPE", COMMON + ["알림"]),
]


def section(path, cid):
    lines = open(f"{root}/{path}", encoding="utf-8").read().splitlines()
    out, on = [], False
    for ln in lines:
        if ln.strip() == f"### `{cid}`":
            on = True
            continue
        if on and re.match(r"^#{2,3} ", ln):
            break
        if on:
            out.append(ln)
    return "\n".join(out) if on else None


bad = 0
for path, cid, words in TARGETS:
    body = section(path, cid)
    if body is None:
        print(f"BAD  {path} `{cid}` 절 없음")
        bad += 1
        continue
    miss = [w for w in words if w not in body]
    if miss:
        print(f"BAD  {path} `{cid}` 에 없는 낱말: {miss}")
        bad += 1
    else:
        print(f"ok   {path} `{cid}`")
print("RESULT PASS" if bad == 0 else f"RESULT FAIL ({bad})")
sys.exit(1 if bad else 0)
