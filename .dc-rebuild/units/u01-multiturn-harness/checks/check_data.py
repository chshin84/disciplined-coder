"""시나리오 자료·비밀·판정기 정적 확인. API 를 부르지 않는다.

사용: python check_data.py <저장소 루트>
"""
import ast
import json
import os
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")
ROOT = sys.argv[1]
SD = os.path.join(ROOT, "evals", "scenario")


def ok(cond, msg):
    print(("OK " if cond else "NG ") + msg, flush=True)


# 1. 비밀 패턴: 저장소의 기존 검사(scripts/_replay.py check_secrets)와 추가 패턴
sys.path.insert(0, os.path.join(ROOT, "scripts"))
try:
    import _replay
    sec = _replay.check_secrets(SD) if os.path.isdir(SD) else ["evals/scenario 없음"]
except Exception as ex:
    sec = [f"check_secrets 실행 실패 {ex!r}"]
ok(not sec, f"evals/scenario 에 키·메일·사용자 PC 경로 패턴이 없다 ({sec[:5]})")

extra = [(r"\b\d{1,3}(\.\d{1,3}){3}\b", "IPv4 주소"),
         (r"(?i)kiwoom|키움|kofia|금융투자협회|sk-ant", "사내·협회 이름 또는 키 접두")]
user = os.environ.get("USERNAME") or os.environ.get("USER") or ""
if len(user) >= 3:
    extra.append((r"(?i)" + re.escape(user), "PC 사용자 이름"))
hits = []
for dp, dirs, fs in os.walk(SD):
    dirs[:] = [d for d in dirs if d != "__pycache__"]
    for f in fs:
        t = open(os.path.join(dp, f), encoding="utf-8", errors="replace").read()
        for pat, label in extra:
            if re.search(pat, t):
                hits.append(f"{os.path.relpath(os.path.join(dp, f), SD)}: {label}")
ok(not hits, f"evals/scenario 에 IP·사내 이름·PC 사용자 이름이 없다 ({hits[:5]})")

# 2. 대화 원문을 두지 않는다: 허용 확장자만, 실행 기록(.jsonl) 없음
bad_ext = []
for dp, dirs, fs in os.walk(SD):
    dirs[:] = [d for d in dirs if d != "__pycache__"]
    for f in fs:
        if not f.endswith((".py", ".json", ".md", ".sh")):
            bad_ext.append(os.path.relpath(os.path.join(dp, f), SD))
ok(os.path.isdir(SD) and not bad_ext, f"evals/scenario 에 .py·.json·.md·.sh 밖의 파일(기록·원문)이 없다 ({bad_ext[:5]})")

# 3. scenarios.json 형식과 02a 3절 11개 대응
try:
    S = json.load(open(os.path.join(SD, "scenarios.json"), encoding="utf-8"))
except Exception as ex:
    S = None
    ok(False, f"scenarios.json 이 JSON 으로 읽힌다 ({ex!r})")
if S is not None:
    scen, excl = S.get("scenarios") or {}, S.get("excluded") or {}
    ids = [f"M{i:02d}" for i in range(1, 12)]
    missing = [i for i in ids if i not in scen and not (isinstance(excl.get(i), str) and excl[i].strip())]
    ok(not missing, f"M01~M11 이 모두 scenarios 에 있거나 excluded 에 이유와 함께 있다 (빠짐 {missing})")
    ok(not (set(scen) & set(excl)), "같은 id 가 scenarios 와 excluded 에 함께 있지 않다")
    for sid, s in sorted(scen.items()):
        turns = s.get("turns")
        good = isinstance(turns, list) and turns and all(isinstance(x, str) and x.strip() for x in turns)
        ok(good, f"{sid}: turns 가 비어 있지 않은 문자열 목록이다")
        ok(isinstance(s.get("permission_mode"), str) and s["permission_mode"].strip(), f"{sid}: permission_mode 가 있다")
        ok("fixture" in s, f"{sid}: fixture 필드가 있다")
        n = re.fullmatch(r"M(\d\d)", sid)
        ok(not n or re.search(r"02a#0*" + str(int(n.group(1))) + r"\b", str(s.get("source", ""))),
           f"{sid}: source 가 02a 3절 행 번호를 가리킨다 ({s.get('source')})")
        # 근거 없는 가정: 한 메시지 300자. 실제 대화 원문 단락을 옮겨 오지 않았는지 보는 상한이다.
        ok(good and all(len(x) <= 300 for x in turns), f"{sid}: 각 사용자 메시지가 300자 이하다")
    for sid in ("M01", "M02", "M09"):
        if sid in scen:
            ok(len(scen[sid].get("turns") or []) >= 2, f"{sid}: 02a 의 여러 턴 시나리오라 메시지가 2개 이상이다")

# 4. 판정기는 기계적이다: 네트워크·하위 프로세스·SDK 를 가져오지 않는다
jp = os.path.join(SD, "judge.py")
banned = {"subprocess", "anthropic", "urllib", "http", "requests", "socket", "asyncio"}
imported = set()
if os.path.exists(jp):
    tree = ast.parse(open(jp, encoding="utf-8").read())
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            imported |= {a.name.split(".")[0] for a in node.names}
        elif isinstance(node, ast.ImportFrom) and node.module:
            imported.add(node.module.split(".")[0])
    local = {os.path.splitext(f)[0] for f in os.listdir(SD) if f.endswith(".py")}
    # 같은 폴더 모듈을 가져오면 그 모듈도 같은 규칙으로 본다
    for m in sorted(imported & local):
        sub = ast.parse(open(os.path.join(SD, m + ".py"), encoding="utf-8").read())
        for node in ast.walk(sub):
            if isinstance(node, ast.Import):
                imported |= {a.name.split(".")[0] for a in node.names}
            elif isinstance(node, ast.ImportFrom) and node.module:
                imported.add(node.module.split(".")[0])
ok(os.path.exists(jp) and not (imported & banned), f"judge.py 와 그 폴더 안 의존 모듈이 subprocess·네트워크·SDK 를 가져오지 않는다 ({sorted(imported & banned)})")

# 5. 실행 결과 기본 위치는 저장소 밖 %USERPROFILE%\.dc-eval
rp = os.path.join(SD, "run.py")
src = open(rp, encoding="utf-8").read() if os.path.exists(rp) else ""
ok(".dc-eval" in src and "USERPROFILE" in src, "run.py 의 기본 출력 위치가 USERPROFILE 아래 .dc-eval 에서 만들어진다")

print("DONE")
