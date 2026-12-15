"""렌즈 단위 비교: 렌즈 정의 하나로 입력 프롬프트 하나를 실행하고, 현행·변경 결과를 집계한다.

사용:
  python scripts/lens_compare.py run --def <렌즈 정의 .md> --prompt <입력 프롬프트 파일> --out <결과 .json>
  python scripts/lens_compare.py summarize <현행 결과 폴더> <변경 결과 폴더>

run 은 정의 파일의 본문을 시스템 지시로, frontmatter 의 tools 를 허용 도구로 Claude API(`_claude_api.py`)를 호출하고
답에서 마지막 JSON 객체를 저장한다. Read·Grep·Glob 은 이 스크립트가 읽기 전용으로 실행하고(허용 폴더 READ_ROOTS 안만),
WebSearch·WebFetch 는 서버 도구로 준다. LENS_BACKEND=cli 이면 예전처럼 `claude -p` 를 실행한다(2026-12-15 사용자 지시로 API 가 기본). JSON 이 없으면 답 원문을 그대로 저장한다(집계에서 계약 실패로 센다).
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


READ_ROOTS = [os.path.normcase(os.path.abspath(p)) for p in
              ("D:/projects", os.path.join(os.environ.get("USERPROFILE", ""), ".dc-eval"),
               os.path.join(os.environ.get("USERPROFILE", ""), ".claude", "disciplined-coder"))]
LOCAL_TOOLS = {
    "Read": {"description": "파일 하나를 읽는다. 줄 번호를 붙여 돌려준다.", "input_schema": {"type": "object", "properties": {
        "file_path": {"type": "string"}, "offset": {"type": "integer"}, "limit": {"type": "integer"}}, "required": ["file_path"]}},
    "Grep": {"description": "정규식으로 파일 내용을 검색해 '경로:줄번호:내용'을 돌려준다.", "input_schema": {"type": "object", "properties": {
        "pattern": {"type": "string"}, "path": {"type": "string"}, "glob": {"type": "string"}}, "required": ["pattern", "path"]}},
    "Glob": {"description": "글롭 패턴에 맞는 파일 경로를 돌려준다.", "input_schema": {"type": "object", "properties": {
        "pattern": {"type": "string"}, "path": {"type": "string"}}, "required": ["pattern"]}},
}


def _allowed(path):
    a = os.path.normcase(os.path.abspath(path))
    return any(a == r or a.startswith(r + os.sep) for r in READ_ROOTS)


def tool_exec(name, inp):
    """읽기 전용 도구 실행. 허용 폴더 밖이면 오류 글을 돌려준다."""
    import fnmatch, glob as G
    path = inp.get("file_path") or inp.get("path") or "D:/projects"
    if not _allowed(path):
        return f"오류: 허용 폴더 밖이다: {path}", True
    try:
        if name == "Read":
            lines = open(path, encoding="utf-8", errors="replace").read().splitlines()
            off = max(int(inp.get("offset") or 1), 1); lim = int(inp.get("limit") or 2000)
            return "\n".join(f"{i}\t{l}" for i, l in enumerate(lines[off - 1:off - 1 + lim], off)) or "(빈 파일)", False
        if name == "Glob":
            hits = G.glob(os.path.join(path, inp["pattern"]), recursive=True)
            return "\n".join(sorted(hits)[:300]) or "(없음)", False
        if name == "Grep":
            rx, out = re.compile(inp["pattern"]), []
            files = [path] if os.path.isfile(path) else [os.path.join(d, f) for d, _, fs in os.walk(path)
                                                         if ".git" not in d for f in fs]
            for f in files:
                if inp.get("glob") and not fnmatch.fnmatch(os.path.basename(f), inp["glob"]):
                    continue
                try:
                    for i, l in enumerate(open(f, encoding="utf-8", errors="strict"), 1):
                        if rx.search(l):
                            out.append(f"{f}:{i}:{l.rstrip()[:300]}")
                except (UnicodeDecodeError, OSError):
                    continue
                if len(out) >= 300:
                    break
            return "\n".join(out) or "(없음)", False
    except Exception as e:
        return f"오류: {e!r}"[:500], True
    return f"오류: 모르는 도구 {name}", True


def api_run(body, tools, prompt, max_iter=40):
    """Messages API 수동 도구 루프. (마지막 답 글, 비용)."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import _claude_api as CA
    names = [t.strip() for t in tools.split(",") if t.strip()]
    spec = [dict(name=n, **LOCAL_TOOLS[n]) for n in names if n in LOCAL_TOOLS]
    if "WebSearch" in names:
        spec.append({"type": "web_search_20260318", "name": "web_search"})
    if "WebFetch" in names:
        spec.append({"type": "web_fetch_20260318", "name": "web_fetch"})
    msgs, cost, text = [{"role": "user", "content": prompt}], 0.0, ""
    for _ in range(max_iter):
        kw = dict(model=CA.MODEL, max_tokens=64000, system=body, messages=msgs, thinking={"type": "adaptive"},
                  output_config={"effort": os.environ.get("EFFORT", "high")})
        if spec:
            kw["tools"] = spec
        with CA.client().messages.stream(**kw) as st:
            m = st.get_final_message()
        if m.model != CA.MODEL:
            sys.exit(f"모델이 다르다: {m.model}")
        cost += CA.cost({k: v for k, v in m.usage.model_dump().items() if isinstance(v, int)})
        msgs.append({"role": "assistant", "content": m.content})
        text = "".join(b.text for b in m.content if b.type == "text")
        if m.stop_reason == "pause_turn":
            continue
        if m.stop_reason != "tool_use":
            break
        results = []
        for b in m.content:
            if b.type == "tool_use":
                out, err = tool_exec(b.name, b.input)
                results.append({"type": "tool_result", "tool_use_id": b.id, "content": out[:60000], "is_error": err})
        msgs.append({"role": "user", "content": results})
    return text, round(cost, 4)


def run(def_path, prompt_path, out_path):
    body, tools, model = parse_def(def_path)
    prompt = open(prompt_path, encoding="utf-8").read()
    if os.environ.get("LENS_BACKEND") == "cli":
        cmd = ["claude", "-p", "--system-prompt", body, "--allowedTools", tools, "--model", model]
        stdout = subprocess.run(cmd, input=prompt, capture_output=True, text=True, encoding="utf-8").stdout
    else:
        stdout, cost = api_run(body, tools, prompt)
        print(f"{os.path.basename(out_path)} 비용 {cost}달러", flush=True)
    res = type("R", (), {"stdout": stdout})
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
