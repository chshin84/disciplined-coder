"""u02-principles 기준 3: 매 턴 리마인더가 세 줄이고, 셋째 줄이 원칙의 묻는 조건 다섯 낱말을 모두 포함하며, 전체가 217자 이하(줄바꿈 제외)인지 본다.
원칙에서 drift 검사와 같은 방식(「그 결정이 … 중 하나인지」, 괄호 제거, 쉼표 분리)으로 뽑은 조건이 plan 의 다섯 낱말과 같은지도 본다.

사용: bash hooks/reply_reminder_userpromptsubmit.sh </dev/null | python -I .dc-rebuild/units/u02-principles/checks/reminder.py <워크트리 루트>
합격: 마지막 줄이 `RESULT PASS`.
"""
import json
import re
import sys
sys.stdout.reconfigure(encoding="utf-8")

root = sys.argv[1]
FIVE = [
    "입력·출력의 정의",
    "되돌릴 수 없거나 밖으로 나가는 행동",
    "지시의 목적을 바꾸는 결정",
    "큰 비용·시간이 드는 실행",
    "사용자의 가치 판단이 필요한 결정",
]
bad = 0


def report(ok, msg):
    global bad
    print(("ok   " if ok else "BAD  ") + msg)
    if not ok:
        bad += 1


ctx = json.loads(sys.stdin.buffer.read().decode("utf-8"))["hookSpecificOutput"]["additionalContext"]
lines = ctx.split("\n")
report(len(lines) == 3, f"리마인더 줄 수 {len(lines)} (기대 3)")
n = len(ctx.replace("\n", ""))
report(n <= 217, f"리마인더 {n}자 (상한 217, 줄바꿈 제외)")
third = lines[2] if len(lines) >= 3 else ""
miss = [w for w in FIVE if w not in third]
report(not miss, f"셋째 줄에 없는 묻는 조건 낱말: {miss}")

principles = open(f"{root}/agent-principles.md", encoding="utf-8").read().splitlines()
src = next((l for l in principles if "그 결정이 " in l), "")
m = re.search(r"그 결정이 (.*?) 중 하나인지", src)
conds = []
if m:
    conds = [c.strip() for c in re.sub(r"\([^)]*\)", "", m.group(1)).split(", ") if c.strip()]
report(conds == FIVE, f"원칙에서 뽑은 묻는 조건 {conds}")
report("**묻는 조건:**" in src, "묻는 조건 문장이 `**묻는 조건:**` 이름표 줄에 있다")
print("RESULT PASS" if bad == 0 else f"RESULT FAIL ({bad})")
sys.exit(1 if bad else 0)
