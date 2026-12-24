#!/usr/bin/env python3
"""Усі перевірки якості, які можна зробити без Roblox Studio.

    python tools/check.py            # усе, що можливо на цій машині
    python tools/check.py --strict   # як у CI: без luau перевірка провалюється

Виходить з кодом 1, якщо хоча б одна перевірка не пройшла.
"""
import itertools
import json
import re
import shutil
import subprocess
import sys
import tempfile
import xml.dom.minidom
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
STRICT = "--strict" in sys.argv

failures = []


def ok(name, detail=""):
    print(f"  ok    {name}" + (f"  ({detail})" if detail else ""))


def fail(name, detail):
    failures.append(name)
    print(f"  FAIL  {name}: {detail}")


def skip(name, detail):
    if STRICT:
        fail(name, detail + " (у режимі --strict це помилка)")
    else:
        print(f"  skip  {name}: {detail}")


# ---------------------------------------------------------------- збірка
def check_build():
    print("Збірка")
    for script, out in (("build.py", "TornadoEscape.rbxlx"), ("build_test.py", "TornadoEscape-test.rbxlx")):
        r = subprocess.run([sys.executable, script], cwd=ROOT, capture_output=True, text=True)
        if r.returncode != 0:
            fail(script, (r.stderr or r.stdout).strip()[-400:])
            continue
        try:
            xml.dom.minidom.parse(str(ROOT / out))
            ok(script, f"{(ROOT / out).stat().st_size} байт, XML правильний")
        except Exception as e:  # noqa: BLE001
            fail(script, f"зібраний файл не є правильним XML: {e}")

    clean = ROOT / "TornadoEscape.rbxlx"
    if clean.exists():
        text = clean.read_text(encoding="utf-8")
        found = [w for w in ("SelfTest", "TestCmd", "TEST BUILD", "TestAdmin") if w in text]
        if found:
            fail("чиста збірка без тестових скриптів", "знайдено: " + ", ".join(found))
        else:
            ok("чиста збірка без тестових скриптів")


def check_tree():
    """Кожен файл із src/ має бути в обох збірках і в проєкті Rojo, і нічого зайвого."""
    print("Дерево гри")
    files = sorted(p.name for p in SRC.glob("*.luau"))
    for name in ("build.py", "build_test.py", "default.project.json"):
        text = (ROOT / name).read_text(encoding="utf-8")
        missing = [f for f in files if f not in text]
        if missing:
            fail(f"{name} містить усі файли src/", "немає: " + ", ".join(missing))
        else:
            ok(f"{name} містить усі файли src/", f"{len(files)} файлів")
    extra = sorted(p.name for p in SRC.iterdir() if p.suffix != ".luau")
    if extra:
        fail("у src/ лише .luau", "зайві: " + ", ".join(extra))
    else:
        ok("у src/ лише .luau")
    try:
        project = (ROOT / "default.project.json").read_text(encoding="utf-8")
        json.loads(project)
        ok("default.project.json правильний JSON")
        # Із цього файла Rojo збирає місце для публікації: тестових скриптів у ньому бути не може
        paths = re.findall(r'"\$path"\s*:\s*"([^"]+)"', project)
        outside = [p for p in paths if not p.startswith("src/")]
        if outside or "test" in project.lower():
            fail("у проєкті для публікації лише src/", "зайве: " + ", ".join(outside or ["слово test"]))
        else:
            ok("у проєкті для публікації лише src/", f"{len(paths)} скриптів")
    except Exception as e:  # noqa: BLE001
        fail("default.project.json правильний JSON", str(e))


# ---------------------------------------------------------------- заборонене
# Принципи гри (docs/PRINCIPLES.md): без покупок, без зовнішніх запитів, без чужого коду.
FORBIDDEN = [
    (r"MarketplaceService", "покупки за Robux заборонені"),
    (r"PromptProductPurchase|PromptGamePassPurchase|PromptPurchase|ProcessReceipt", "покупки за Robux заборонені"),
    (r"\bloadstring\b", "виконання коду з рядка заборонене"),
    (r"\bgetfenv\b|\bsetfenv\b", "getfenv/setfenv заборонені"),
    (r"require\(\s*\d+\s*\)", "підключення чужих модулів за номером заборонене"),
    (r"InsertService", "завантаження чужих моделей заборонене"),
    (r":(RequestAsync|GetAsync|PostAsync)\s*\(\s*['\"]https?://", "запити в інтернет заборонені"),
    (r"HttpService\s*:\s*(RequestAsync|PostAsync|GetAsync)", "запити в інтернет заборонені"),
    (r"TeleportService", "перенесення в інші ігри заборонене"),
    (r":Kick\s*\(|BanAsync", "викидати й блокувати гравців заборонено"),
    (r"MessagingService", "міжсерверні повідомлення заборонені"),
    (r"https?://", "посилань у коді гри бути не повинно"),
]
# Чат потрібен лише адмін-командам
CHAT_ONLY_IN = {"Admin.server.luau"}


def check_forbidden():
    print("Заборонені можливості")
    bad = 0
    for path in sorted(SRC.glob("*.luau")):
        for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
            code = line.split("--", 1)[0] if not line.lstrip().startswith("--") else ""
            for pattern, why in FORBIDDEN:
                if re.search(pattern, code):
                    fail(f"{path.name}:{n}", why)
                    bad += 1
            if path.name not in CHAT_ONLY_IN and re.search(r"TextChatService|\.Chatted", code):
                fail(f"{path.name}:{n}", "чат дозволений лише в Admin.server.luau")
                bad += 1
    if not bad:
        ok("у коді немає покупок, запитів в інтернет, чужого коду й чату поза адмінкою")


# ---------------------------------------------------------------- незмінне
def check_protected():
    """Те, що не можна міняти мимохідь: назви сховищ даних."""
    print("Збереження гравців")
    config = (SRC / "Config.luau").read_text(encoding="utf-8")
    gm = (SRC / "GameManager.server.luau").read_text(encoding="utf-8")
    if 'DATASTORE_NAME = "TornadoEscape_v1"' in config:
        ok("назва сховища даних не змінилась")
    else:
        fail("назва сховища даних", 'у Config.luau має бути DATASTORE_NAME = "TornadoEscape_v1"')
    if '"TornadoTop_v1"' in gm:
        ok("назва таблиці найкращих не змінилась")
    else:
        fail("назва таблиці найкращих", 'у GameManager має бути "TornadoTop_v1"')
    # Поля, які вже лежать у збереженнях гравців: прибирати їх не можна
    fields = ["speed", "cups", "totalCups", "owned", "equipped", "pets", "petEquipped", "worlds",
              "rebirths", "dailyDay", "dailyStreak", "tutorialDone", "questDay", "questProgress", "questDone"]
    m = re.search(r"store:SetAsync\(.*?\{(.*?)\n\t\t\}\)", gm, re.S)
    if not m:
        fail("поля збереження", "не знайшов store:SetAsync у GameManager")
        return
    missing = [f for f in fields if not re.search(rf"\b{f}\s*=", m.group(1))]
    if missing:
        fail("поля збереження", "зникли поля: " + ", ".join(missing))
    else:
        ok("усі старі поля збереження на місці", f"{len(fields)} полів")


CYRILLIC = re.compile(r"[\u0400-\u04FF]")
PLACEHOLDER = re.compile(r"\{[^{}]*\}")
PRINTF = re.compile(r"%[-0-9.]*[a-zA-Z]")
LONG_COMMENT = re.compile(r"--\[(=*)\[")
LONG_STRING = re.compile(r"\[(=*)\[")


def luau_literals(text):
    found = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if text.startswith("--", i):
            m = LONG_COMMENT.match(text, i)
            if m:
                end = text.find("]" + m.group(1) + "]", m.end())
                i = n if end < 0 else end + len(m.group(1)) + 2
            else:
                end = text.find("\n", i)
                i = n if end < 0 else end
            continue
        m = LONG_STRING.match(text, i) if c == "[" else None
        if m:
            close = "]" + m.group(1) + "]"
            end = text.find(close, m.end())
            end = n if end < 0 else end
            found.append((i, end + len(close), text[m.end():end]))
            i = end + len(close)
            continue
        if c in "\"'`":
            j = i + 1
            while j < n and text[j] != c and text[j] != "\n":
                j += 2 if text[j] == "\\" else 1
            found.append((i, j + 1, text[i + 1:j]))
            i = j + 1
            continue
        i += 1
    return found


def block_of(text, head):
    start = text.find(head)
    if start < 0:
        return None
    end = text.find("\n}", start)
    return text[start:] if end < 0 else text[start:end]


def language_rows(text):
    table = block_of(text, "Language.UKRAINIAN = {")
    if table is None:
        return None, ["немає таблиці Language.UKRAINIAN"]
    lines = {}
    for start, _, value in luau_literals(table):
        lines.setdefault(table.count("\n", 0, start) + 1, []).append(value)
    rows, problems = [], []
    for line, values in sorted(lines.items()):
        if len(values) != 2:
            problems.append(f"рядок {line} таблиці: треба рівно два тексти, англійський і український, є {len(values)}")
        else:
            rows.append(tuple(values))
    return rows, problems


def display_texts():
    config = (SRC / "Config.luau").read_text(encoding="utf-8")
    gm = (SRC / "GameManager.server.luau").read_text(encoding="utf-8")
    parts = [
        (config, "Config.TRAILS = {", r'\bname = "([^"]*)"'),
        (config, "Config.PETS = {", r'\bname = "([^"]*)"'),
        (config, "Config.WORLDS = {", r'\bname = "([^"]*)"'),
        (config, "Config.EVENTS = {", r'= "([^"]*)"'),
        (config, "Config.QUESTS = {", r'\btext = "([^"]*)"'),
        (config, "Config.STICKERS = {", r'\btext = "([^"]*)"'),
        (config, "Config.TROPHIES = {", r'\bname = "([^"]*)"'),
        (config, "Config.HATS = {", r'\bname = "([^"]*)"'),
        (gm, "local THEMES = {", r'\bname = "([^"]*)"'),
    ]
    texts, problems = [], []
    for text, head, pattern in parts:
        block = block_of(text, head)
        found = re.findall(pattern, block) if block else []
        if not found:
            problems.append(f"не знайшов текстів у «{head}»")
        texts += found
    return texts, problems


UNTRANSLATED = {
    "Player %d": "запасне ім'я в таблиці найкращих, а імена гравців не перекладають",
}


def joined_literals(text):
    merged = []
    for start, end, value in luau_literals(text):
        if merged and re.fullmatch(r"\s*\.\.\s*", text[merged[-1][1]:start]):
            first, _, head = merged[-1]
            merged[-1] = (first, end, head + value)
        else:
            merged.append((start, end, value))
    return merged


def looks_like_phrase(value):
    words = PRINTF.sub("0", value)
    return " " in words.strip() and re.search(r"[A-Za-z]{2,}", words) and not value.startswith("[")


def row_pattern(source):
    parts = re.split(r"(\{[^{}]*\})", source)
    return re.compile("".join("(.+)" if PLACEHOLDER.fullmatch(part) else re.escape(part) for part in parts), re.S)


def row_samples(source, names):
    slots = PLACEHOLDER.findall(source)
    choices = [names if slot.endswith(":translate}") else ["7"] for slot in slots]
    for combo in itertools.product(*choices):
        values = iter(combo)
        yield PLACEHOLDER.sub(lambda _: next(values), source)


def ambiguous_rows(rows):
    plain = [source for source, _ in rows if not PLACEHOLDER.search(source)]
    patterns = [(source, row_pattern(source)) for source, _ in rows if PLACEHOLDER.search(source)]
    clashes = {}
    for owner, _ in patterns:
        for sample in row_samples(owner, plain):
            for other, pattern in patterns:
                if other != owner and pattern.fullmatch(sample):
                    clashes.setdefault((owner, other), sample)
    for source in plain:
        for other, pattern in patterns:
            if pattern.fullmatch(source):
                clashes.setdefault((source, other), source)
    return [f"«{sample}» підходить і під «{a}», і під «{b}»" for (a, b), sample in clashes.items()]


def check_language():
    print("Мова")
    bad = 0
    for path in sorted(SRC.glob("*.luau")):
        if path.name == "Language.luau":
            continue
        text = path.read_text(encoding="utf-8")
        for start, end, value in luau_literals(text):
            if not CYRILLIC.search(value):
                continue
            alias = path.name == "Admin.server.luau" and text[start - 1:start] == "[" and text[end:end + 1] == "]"
            if alias:
                continue
            line = text.count("\n", 0, start) + 1
            fail(f"{path.name}:{line}", f"текст гравця має бути англійською, а український рядок іде в src/Language.luau: «{value}»")
            bad += 1
    if not bad:
        ok("текст гравця англійською", "кирилиця лише в src/Language.luau і в словах адмін-команд")

    rows, problems = language_rows((SRC / "Language.luau").read_text(encoding="utf-8"))
    seen = set()
    for source, uk in rows or []:
        if CYRILLIC.search(source):
            problems.append(f"«{source}»: англійський текст має кирилицю")
        if not CYRILLIC.search(uk) and ":translate}" not in uk:
            problems.append(f"«{source}»: немає українського перекладу")
        if sorted(PLACEHOLDER.findall(source)) != sorted(PLACEHOLDER.findall(uk)):
            problems.append(f"«{source}»: різні {{1}}-місця в англійському й українському тексті")
        if PRINTF.search(source) or PRINTF.search(uk):
            problems.append(f"«{source}»: замість %d і %s пиши {{1}}, {{2}}")
        if source in seen:
            problems.append(f"«{source}»: такий рядок уже є")
        seen.add(source)
    for problem in problems:
        fail("src/Language.luau", problem)
    if not problems:
        ok("рядки перекладу правильні", f"{len(rows)} рядків")

    clashes = ambiguous_rows(rows or [])
    for clash in clashes:
        fail("неоднозначні рядки перекладу", clash)
    if not clashes:
        ok("кожен текст підходить лише під один рядок перекладу")

    shapes = {PLACEHOLDER.sub("*", source) for source in seen}
    untranslated = 0
    for path in sorted(SRC.glob("*.luau")):
        if path.name in ("Language.luau", "Admin.server.luau"):
            continue
        text = path.read_text(encoding="utf-8")
        for start, _, value in joined_literals(text):
            if not looks_like_phrase(value) or value in UNTRANSLATED:
                continue
            if PRINTF.sub("*", value) not in shapes:
                line = text.count("\n", 0, start) + 1
                fail(f"{path.name}:{line}", f"«{value}» не має українського рядка в src/Language.luau")
                untranslated += 1
    if not untranslated:
        ok("кожна фраза гравця має український рядок", "фрази з кількох слів; адмінка лише англійською")

    texts, missing = display_texts()
    missing += [f"«{t}» з Config чи тем трас не має рядка в src/Language.luau" for t in texts if t not in seen]
    for problem in missing:
        fail("переклад назв", problem)
    if not missing:
        ok("кожна назва й текст із Config має український рядок", f"{len(texts)} текстів")


# ---------------------------------------------------------------- Luau
def check_syntax():
    print("Синтаксис Luau")
    tool = shutil.which("luau-compile")
    if not tool:
        skip("синтаксис", "немає luau-compile; цю перевірку робить GitHub Actions")
        return
    for path in sorted(list(SRC.glob("*.luau")) + list((ROOT / "test").glob("*.luau"))):
        r = subprocess.run([tool, "--null", str(path)], capture_output=True, text=True)
        if r.returncode != 0:
            fail(path.name, (r.stderr or r.stdout).strip()[:400])
        else:
            ok(path.name)
    # Скрипт хмарного тесту складається з каркаса й коду сервера: перевіряємо його цілим
    r = subprocess.run([sys.executable, "tools/roblox_cloud.py", "smoke-script"], cwd=ROOT, capture_output=True, text=True)
    if r.returncode != 0:
        fail("скрипт хмарного тесту", (r.stdout + r.stderr).strip()[:400])
        return
    with tempfile.TemporaryDirectory() as tmp:
        f = Path(tmp) / "smoke_full.luau"
        f.write_text(r.stdout, encoding="utf-8")
        r = subprocess.run([tool, "--null", str(f)], capture_output=True, text=True)
    if r.returncode != 0:
        fail("скрипт хмарного тесту", (r.stderr or r.stdout).strip()[:400])
    else:
        ok("скрипт хмарного тесту")


def check_unit():
    """Правила балансу. Config.luau виконується в чистому Luau із заглушками Roblox."""
    print("Правила балансу")
    tool = shutil.which("luau")
    if not tool:
        skip("правила балансу", "немає luau; цю перевірку робить GitHub Actions")
        return
    unit = ROOT / "tests" / "unit"
    combined = "\n".join([
        (unit / "stubs.luau").read_text(encoding="utf-8"),
        "local Config = (function()",
        (SRC / "Config.luau").read_text(encoding="utf-8"),
        "end)()",
        (unit / "balance_spec.luau").read_text(encoding="utf-8"),
    ])
    with tempfile.TemporaryDirectory() as tmp:
        f = Path(tmp) / "balance_run.luau"
        f.write_text(combined, encoding="utf-8")
        r = subprocess.run([tool, str(f)], capture_output=True, text=True)
    out = (r.stdout + r.stderr).strip()
    lines = out.splitlines()
    for line in lines:
        if line.startswith("FAIL"):
            fail("баланс", line[5:])
    done = [x for x in lines if x.startswith("DONE")]
    if not done:
        fail("правила балансу", "тест не дійшов до кінця: " + out[-400:])
    elif "fail=0" in done[-1] and r.returncode == 0:
        ok("правила балансу", done[-1])
    elif "fail=0" in done[-1]:
        fail("правила балансу", "тест завершився з помилкою: " + out[-400:])


def main():
    check_build()
    check_tree()
    check_forbidden()
    check_protected()
    check_language()
    check_syntax()
    check_unit()
    print()
    if failures:
        print(f"ПРОВАЛ: {len(failures)} перевірок не пройшли")
        sys.exit(1)
    print("УСЕ ДОБРЕ")


if __name__ == "__main__":
    main()
