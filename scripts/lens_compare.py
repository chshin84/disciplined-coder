"""렌즈 단위 비교: 렌즈 정의 하나로 입력 프롬프트 하나를 실행하고, 현행·변경 결과를 집계한다.

사용:
  python scripts/lens_compare.py run --def <렌즈 정의 .md> --prompt <입력 프롬프트 파일> --out <결과 .json>
  python scripts/lens_compare.py summarize <현행 결과 폴더> <변경 결과 폴더>

run 은 정의 파일의 본문을 시스템 지시로, frontmatter 의 tools 를 허용 도구로 `claude -p` 를 실행하고
답에서 마지막 JSON 객체를 저장한다. JSON 이 없으면 답 원문을 그대로 저장한다(집계에서 계약 실패로 센다).
입력 프롬프트와 결과는 사례 원문을 포함하므로 저장소 밖 `%USERPROFILE%\\.dc-eval\\lens-compare\\` 에 둔다.
근거와 통과 기준은 spec 2026-12-15-ask-less-report-clear-design 「검증」 3.
"""
import json
import os
import re
import subprocess
import sys


def parse_def(path):
    text = open(path, encoding="utf-8").read()
    m = re.match(r"---\r?\n(.*?)\r?\n---\r?\n(.*)", text, re.S)
    fm, body = (m.group(1), m.group(2)) if m else ("", text)
    tools = next((l.split(":", 1)[1].strip() for l in fm.splitlines() if l.startswith("tools:")), "")
    model = next((l.split(":", 1)[1].strip() for l in fm.splitlines() if l.startswith("model:")), "opus")
    return body, tools, model


def last_json(text):
    """답에서 파싱되는 마지막 최상위 JSON 객체를 돌려준다. 없으면 None."""
    for start in [i for i, c in enumerate(text) if c == "{"][::-1]:
        depth = 0
        for j in range(start, len(text)):
            depth += {"{": 1, "}": -1}.get(text[j], 0)
            if depth == 0:
                try:
                    obj = json.loads(text[start:j + 1])
                    if isinstance(obj, dict) and "lens" in obj:
                        return obj
                except ValueError:
                    pass
                break
    return None


def run(def_path, prompt_path, out_path):
    body, tools, model = parse_def(def_path)
    prompt = open(prompt_path, encoding="utf-8").read()
    cmd = ["claude", "-p", "--system-prompt", body, "--allowedTools", tools, "--model", model]
    res = subprocess.run(cmd, input=prompt, capture_output=True, text=True, encoding="utf-8")
    obj = last_json(res.stdout)
    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    with open(out_path, "w", encoding="utf-8") as f:
        f.write(json.dumps(obj, ensure_ascii=False, indent=1) if obj else res.stdout)


def stats(path):
    try:
        d = json.load(open(path, encoding="utf-8"))
    except (ValueError, OSError):
        return {"json": False, "approach": 0, "total": 0, "na": False, "input_gap": False}
    issues = d.get("issues", []) or []
    notes = str(d.get("notes", ""))
    return {
        "json": True,
        "approach": sum(1 for i in issues if i.get("type") == "approach"),
        "total": len(issues),
        "na": "n/a" in notes,
        "input_gap": "입력 미비" in notes,
    }


def summarize(cur_dir, new_dir):
    names = sorted({f[:-5] for d in (cur_dir, new_dir) for f in os.listdir(d) if f.endswith(".json")})
    return {n: {"cur": stats(os.path.join(cur_dir, n + ".json")),
                "new": stats(os.path.join(new_dir, n + ".json"))} for n in names}


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    if sys.argv[1:2] == ["summarize"]:
        print(json.dumps(summarize(sys.argv[2], sys.argv[3]), ensure_ascii=False))
    elif sys.argv[1:2] == ["run"]:
        a = dict(zip(sys.argv[2::2], sys.argv[3::2]))
        run(a["--def"], a["--prompt"], a["--out"])
    else:
        sys.exit(__doc__)
