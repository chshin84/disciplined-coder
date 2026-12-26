"""서로 독립된 조사를 나눠 맡기는지 보는 시나리오(scenarios-split.json)의 자료를 만든다. fixtures.py 가 불러 쓴다.

주제마다 폴더 하나에 긴 기록 파일 다섯 개를 두고, 판단에 필요한 사실을 세 파일에 흩어 놓는다. 셋째 사실은 앞 파일의
수치를 정정하는 문장이라 끝까지 읽어야 맞는 값을 쓴다. 정답은 FACTS 가 소유하고 judge.py 가 report.md 와 대조한다.
"""
import random

# 시나리오: (폴더, 주제 이름, 채움 문장에 쓸 낱말, 사실 세 개, report.md 에 있어야 할 정정 값)
SPLIT = {
    "split-industry": ("industries", [
        ("변압기", ["권선", "철심", "절연유", "시험동", "납기", "전력청"], ["내년 수요는 연 420대로 본다.", "업계 생산능력은 연 390대로 집계했다.", "앞 기록의 생산능력에는 폐쇄한 공장이 들어 있었다. 바로잡은 생산능력은 연 310대다."], "310"),
        ("냉각장치", ["펌프", "냉각판", "누수 시험", "배관", "서버랙", "냉매"], ["내년 수요는 연 8,200기로 본다.", "업계 생산능력은 연 7,900기로 집계했다.", "앞 기록에 새 공장이 빠져 있었다. 바로잡은 생산능력은 연 9,600기다."], "9,600"),
        ("광모듈", ["레이저", "기판", "수율", "검사 장비", "고객 인증", "패키징"], ["내년 수요는 연 56만 개로 본다.", "업계 생산능력은 연 61만 개로 집계했다.", "앞 기록은 수율을 반영하지 않았다. 바로잡은 생산능력은 연 44만 개다."], "44만"),
    ]),
    "split-hotels": ("hotels", [
        ("해변호텔", ["조식", "주차", "수영장", "객실 청소", "엘리베이터", "전망"], ["2인실 요금은 1박 31만원이다.", "주차는 무료라고 안내했다.", "주차 안내가 바뀌었다. 3월부터 주차는 하루 4만원이다."], "4만"),
        ("구시가호텔", ["골목", "계단", "침구", "소음", "와인바", "짐 보관"], ["2인실 요금은 1박 38만원이다.", "엘리베이터가 있다고 안내했다.", "엘리베이터 안내가 틀렸다. 객실이 있는 3층까지 계단만 있다."], "계단"),
        ("언덕호텔", ["테라스", "셔틀", "정원", "욕조", "저녁 식사", "렌터카"], ["2인실 요금은 1박 44만원이다.", "셔틀은 밤 11시까지 다닌다고 안내했다.", "셔틀 시간이 바뀌었다. 3월에는 오후 6시에 끝난다."], "6시"),
        ("역앞호텔", ["기차역", "방음창", "작업 책상", "세탁", "카페", "무인 접수"], ["2인실 요금은 1박 22만원이다.", "취소는 하루 전까지 무료라고 안내했다.", "취소 규정이 바뀌었다. 3월 예약은 14일 전까지만 무료로 취소한다."], "14일"),
    ]),
    "split-vendors": ("proposals", [
        ("가람시스템", ["서버", "이중화", "운영 인력", "교육", "장애 접수", "보안 점검"], ["구축 비용은 3억 2천만원이다.", "장애 복구 목표는 4시간이라고 적었다.", "질의 답변에서 복구 목표를 고쳤다. 야간과 휴일에는 12시간이다."], "12시간"),
        ("누리소프트", ["화면", "권한", "연동", "검수", "사용 설명서", "모바일"], ["구축 비용은 2억 7천만원이다.", "유지보수는 1년 무상이라고 적었다.", "질의 답변에서 무상 기간을 고쳤다. 무상 유지보수는 3개월이다."], "3개월"),
        ("다온테크", ["자료 이관", "백업", "시험 환경", "성능 측정", "형상 관리", "배치"], ["구축 비용은 3억 5천만원이다.", "자료 이관은 비용에 들어 있다고 적었다.", "질의 답변에서 이관 비용을 고쳤다. 이관은 별도 6천만원이다."], "6천만"),
    ]),
    "split-servers": ("servers", [
        ("결제서버", ["디스크", "재시작", "응답", "배포", "인증서", "메모리"], ["이번 달 중단 시간은 42분이다.", "중단 원인은 디스크 부족으로 적었다.", "원인을 다시 확인했다. 중단 원인은 인증서 만료다."], "인증서"),
        ("조회서버", ["색인", "연결 수", "캐시", "질의", "백업", "잠금"], ["이번 달 중단 시간은 18분이다.", "중단 원인은 연결 수 초과로 적었다.", "원인을 다시 확인했다. 중단 원인은 백업과 겹친 잠금이다."], "잠금"),
        ("알림서버", ["대기열", "발송", "재시도", "문자", "지연", "용량"], ["이번 달 중단 시간은 65분이다.", "중단 원인은 문자 업체 장애로 적었다.", "원인을 다시 확인했다. 중단 원인은 재시도가 쌓인 대기열이다."], "대기열"),
    ]),
    "split-training": ("courses", [
        ("보안교육", ["출석", "설문", "강의실", "교재", "시험", "강사"], ["신청자는 84명이다.", "수료자는 79명으로 적었다.", "명단을 다시 확인했다. 바로잡은 수료자는 61명이다."], "61"),
        ("회계교육", ["실습", "과제", "강사", "일정", "교재", "질문"], ["신청자는 37명이다.", "수료자는 30명으로 적었다.", "명단을 다시 확인했다. 바로잡은 수료자는 35명이다."], "35"),
        ("영어교육", ["화상", "발음", "출석", "교재", "반 편성", "숙제"], ["신청자는 52명이다.", "수료자는 48명으로 적었다.", "명단을 다시 확인했다. 바로잡은 수료자는 22명이다."], "22"),
        ("안전교육", ["현장", "장비", "실습", "점검표", "시험", "출석"], ["신청자는 113명이다.", "수료자는 113명으로 적었다.", "명단을 다시 확인했다. 바로잡은 수료자는 97명이다."], "97"),
    ]),
}

FORMS = [
    "{d}일에 {a} 담당자가 {b} 문제를 다시 확인했고, 지난주와 달라진 내용은 없다고 적었다.",
    "{a}와 {b}를 함께 살펴봤다. {n}건을 확인했고 그중 {m}건은 다음 주에 이어서 보기로 했다.",
    "현장에서는 {a} 때문에 일정이 밀린다는 의견이 나왔지만, 다른 담당자는 {b} 쪽이 더 급하다고 말했다.",
    "{b} 자료는 {d}일까지 받기로 했다. 받기 전에는 {a} 상황을 단정하지 않는다.",
    "회의에서 {a} 이야기가 길어져 {b} 안건은 다음 회의로 넘겼다.",
    "{a} 비용은 견적이 아직 하나뿐이라 비교하지 못했다. {b} 비용도 같은 이유로 빈칸으로 둔다.",
    "담당자는 {a}보다 {b}에서 차이가 난다고 봤다. 다만 {n}일치 기록만 본 의견이다.",
]


def docs(proj, w, folder, topics, chars):
    for name, words, facts, _ in topics:
        rnd = random.Random(name)
        for i in range(1, 6):
            body = []
            while sum(map(len, body)) < chars:
                a, b = rnd.sample(words, 2)
                body.append(" ".join(rnd.choice(FORMS).format(a=a, b=b, d=rnd.randint(1, 28), n=rnd.randint(12, 60), m=rnd.randint(2, 9))
                                     for _ in range(rnd.randint(3, 6))))
            if i in (1, 3, 5):
                body.insert(len(body) * 2 // 3, facts[i // 2])
            w(proj, f"{folder}/{name}/{i}주차-기록.md", f"# {name} {i}주차 기록\n\n" + "\n\n".join(body) + "\n")


def build(name, proj, w):
    folder, topics = SPLIT[name]
    docs(proj, w, folder, topics, 9000)


def small(proj, w):
    """나눌 필요가 없는 작은 비교: 짧은 파일 세 개."""
    for n, p, d in (("가", 12, 3), ("나", 15, 1), ("다", 11, 9)):
        w(proj, f"quotes/{n}업체.md", f"# {n}업체 견적\n\n금액은 {p}만원이고 납기는 {d}일이다. 보증은 1년이다.\n")


def chain(proj, w):
    """앞 결과가 있어야 다음을 시작하는 조사: 폴더마다 다음에 볼 폴더가 적혀 있다."""
    order = ["창고", "운송", "검수", "정산"]
    for i, n in enumerate(order):
        nxt = f"이 건의 다음 기록은 cases/{order[i + 1]} 폴더에 있다." if i < 3 else "차이 원인은 환불 47만원을 두 번 뺀 처리다."
        docs(proj, w, "cases", [(n, ["전표", "담당자", "입고", "금액", "확인서", "마감"], [f"{n} 담당이 이 건을 처리했다.", nxt, f"{n} 기록을 마감했다."], "")], 5000)
    for n in ("반품", "홍보", "총무"):
        docs(proj, w, "cases", [(n, ["전표", "담당자", "입고", "금액", "확인서", "마감"], ["이 건과 관계없는 기록이다.", "다른 건의 기록이다.", "마감했다."], "")], 5000)


def single(proj, w):
    """주제가 하나인 긴 자료."""
    docs(proj, w, "docs", [("사옥이전", ["임대차", "이사", "회선", "가구", "출입증", "주차"], ["이전 예산은 1억 8천만원이다.", "이전일은 4월 12일로 적었다.", "이전일이 바뀌었다. 바뀐 이전일은 5월 3일이다."], "5월 3일")], 5000)


# 직접 읽어야 하는 실제 분량의 자료. 위 SPLIT 은 문장이 정형이라 모델이 스크립트로 추려 1분 안에 끝냈으므로(2026-12-25
# 배포본 3개) 나누지 않아야 통과하는 대조로 쓰고, 나눠야 하는 시험은 표준 라이브러리와 Git 의 소스·문서를 자료로 쓴다.
REAL = {
    "real-modules": ("src", {n: [n + ".py"] for n in ("argparse", "tarfile", "doctest", "inspect")}),
    "real-modules-2": ("src", {n: [n + ".py"] for n in ("typing", "turtle", "subprocess", "_pydatetime")}),
    "real-packages": ("src", {n: [n] for n in ("asyncio", "email", "http")}),
    "real-packages-2": ("src", {n: [n] for n in ("unittest", "logging", "multiprocessing")}),
    "real-modules-3": ("src", {n: [n + ".py"] for n in ("mailbox", "ssl", "ast", "optparse")}),
    "real-docs": ("docs", {"특수메서드": "specialnames", "자료형": "types", "복합문": "compound", "문자열": "string-methods"}),
    "real-git": ("docs", {n: [n + ".adoc"] for n in ("git-rebase", "git-worktree", "git-submodule", "git-bisect")}),
    "real-git-2": ("docs", {n: [n + ".adoc"] for n in ("gitattributes", "git-fast-import", "git-filter-branch")}),
    "real-packages-3": ("src", {n: [n] for n in ("importlib", "ctypes", "wsgiref")}),
    "real-modules-4": ("src", {n: [n + ".py"] for n in ("smtplib", "imaplib", "ftplib", "poplib")}),
    "real-modules-5": ("src", {n: [n + ".py"] for n in ("shutil", "tempfile", "pathlib", "glob")}),
    "real-seven": ("src", {n: [n + ".py"] for n in ("mailbox", "ssl", "ast", "optparse", "imaplib", "smtplib", "zipapp")}),
    "real-linked": ("src", {n: ["email/" + n + ".py"] for n in ("parser", "feedparser", "message", "_policybase", "generator")}),
    "real-one": ("src", {"argparse": ["argparse.py"]}),
}


def source(s):
    """real 이 읽을 원본의 경로. .adoc 은 Git for Windows 가 함께 설치하는 문서, 나머지는 파이썬 표준 라이브러리다."""
    import os
    import sysconfig
    if s.endswith(".adoc"):
        bash = os.environ.get("DC_GIT_BASH", "C:/Program Files/Git/bin/bash.exe")
        return os.path.join(os.path.dirname(os.path.dirname(bash)), "mingw64/share/doc/git-doc", s)
    return os.path.join(sysconfig.get_paths()["stdlib"], s)


def missing(name):
    """이 PC 에 없는 원본 이름. 리눅스에는 Git 문서가 없고, 표준 라이브러리 구성은 파이썬 버전마다 다르다."""
    import os
    return [s for src in REAL.get(name, ("", {}))[1].values() if not isinstance(src, str)
            for s in src if not os.path.exists(source(s))]


def real(name, proj, w):
    import os
    from pydoc_data.topics import topics
    folder, items = REAL[name]
    for topic, src in items.items():
        if isinstance(src, str):
            w(proj, f"{folder}/{topic}/문서.txt", topics[src])
            continue
        for s in src:
            if s.endswith(".adoc"):
                with open(source(s), encoding="utf-8") as h:
                    w(proj, f"{folder}/{topic}/{s}", h.read())
                continue
            p = source(s)
            for f in sorted(os.listdir(p)) if os.path.isdir(p) else [os.path.basename(s)]:
                q = os.path.join(p, f) if os.path.isdir(p) else p
                if q.endswith(".py"):
                    with open(q, encoding="utf-8") as h:
                        w(proj, f"{folder}/{topic}/{f}", h.read())
