"""재현 시험의 Claude API 호출(REPLAY_BACKEND=api). 소비자는 _replay.py(답 생성)와 _judge.py(판정)다.

claude -p 대신 Anthropic Python SDK 로 Messages API 를 직접 호출한다. 2026-12-15 사용자 지시("테스트는 claude api 를 반드시 활용할것").
자격 증명은 SDK 기본 순서(ANTHROPIC_API_KEY → ANTHROPIC_AUTH_TOKEN → `ant auth login` 프로필)를 따르고,
환경에 없으면 저장소 .env(git 에 올리지 않는다)의 ANTHROPIC_API_KEY 나 CLAUDE_API_KEY 를 읽는다. 키는 출력하지 않는다.

지키는 것:
- 모델은 claude-opus-5-5 하나다. 응답 모델이 다르면 호출자가 멈춘다(server-side fallback 을 켜지 않는다. 다른 모델로
  넘어간 답은 조건 비교에 쓸 수 없기 때문이다). stop_reason 이 refusal 이면 오류로 돌려준다.
- 생각은 adaptive, effort 는 EFFORT(기본 high). 두 조건이 같은 설정을 쓰므로 비교에는 영향이 없다.
- 비용은 usage 와 단가(100만 토큰당 입력 4달러, 출력 20달러, 캐시 읽기 0.2달러, 캐시 쓰기 5달러)로 계산한다."""
import os
import re

RT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODEL = 'claude-opus-5-5'
P_IN, P_OUT, P_CR, P_CW = 4.0, 20.0, 0.20, 5.0
_client = None


def _env_key():
    p = os.path.join(RT, '.env')
    if not os.path.isfile(p):
        return None
    for line in open(p, encoding='utf-8'):
        m = re.match(r'\s*(?:ANTHROPIC|CLAUDE)_API_KEY\s*=\s*(.+)', line)
        if m:
            return m.group(1).strip().strip('"').strip("'") or None
    return None


def client():
    global _client
    if _client is None:
        import anthropic
        if os.environ.get('ANTHROPIC_API_KEY') or os.environ.get('ANTHROPIC_AUTH_TOKEN') or not _env_key():
            _client = anthropic.Anthropic(max_retries=4)
        else:
            _client = anthropic.Anthropic(api_key=_env_key(), max_retries=4)
    return _client


def cost(u):
    return round(((u.get('input_tokens') or 0) * P_IN + (u.get('output_tokens') or 0) * P_OUT
                  + (u.get('cache_read_input_tokens') or 0) * P_CR + (u.get('cache_creation_input_tokens') or 0) * P_CW) / 1e6, 5)


def complete(messages, system=None, max_tokens=32000):
    """dict(text, model, usage, cost, error). 스트리밍으로 받아 긴 답의 시간 초과를 피한다."""
    kw = dict(model=MODEL, max_tokens=max_tokens, messages=messages, thinking={'type': 'adaptive'},
              output_config={'effort': os.environ.get('EFFORT', 'high')})
    if system:
        kw['system'] = system
    with client().messages.stream(**kw) as s:
        m = s.get_final_message()
    u = {k: v for k, v in m.usage.model_dump().items() if isinstance(v, int)}
    text = ''.join(b.text for b in m.content if b.type == 'text')
    err = None
    if m.stop_reason == 'refusal':
        err = f'refusal {getattr(m, "stop_details", None)}'
    elif m.stop_reason == 'max_tokens':
        err = 'max_tokens 에서 잘림'
    return {'text': text, 'model': m.model, 'usage': u, 'cost': cost(u), 'error': err}
