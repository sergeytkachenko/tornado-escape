#!/usr/bin/env python3
"""Чи мала це зміна? Малі зміни фабрика публікує сама, великі чекають схвалення власника.

    python tools/policy.py origin/main            # порівняти поточний стан із гілкою
    python tools/policy.py origin/main --json     # те саме у форматі JSON
    python tools/policy.py origin/main --require-small   # код 1, якщо зміна велика

Правила тут навмисно прості й механічні. Вони не оцінюють, чи зміна хороша: це роблять тести й люди.
Вони лише не дають великій або небезпечній зміні пройти під виглядом малої.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

MAX_SRC_LINES = 150        # усього змінених рядків у src/
MAX_FILE_LINES = {         # для окремих файлів, де помилку не видно без очей
    "src/TornadoFX.client.luau": 40,
    "src/HUD.client.luau": 80,
    "src/Shop.client.luau": 60,
}

# Файли, які фабрика сама не міняє: права, правила, перевірки й сама фабрика
PROTECTED = [
    (r"^src/Admin\.server\.luau$", "адмін-команди й список адмінів"),
    (r"^\.github/", "конвеєр GitHub Actions"),
    (r"^tools/", "інструменти перевірки й публікації"),
    (r"^tests/", "правила балансу й хмарний тест"),
    (r"^test/", "автотест для Studio"),
    (r"^factory/(?!reports/)", "правила, пауза й налаштування фабрики"),
    (r"^IDEAS\.md$", None),  # список ідей фабрика веде сама
    (r"^(AGENTS|CLAUDE)\.md$", "правила для помічників"),
    (r"^docs/(PRINCIPLES|FACTORY|PUBLISHING)\.md$", "принципи й правила публікації"),
    (r"^(build|build_test)\.py$", "збірка"),
    (r"^default\.project\.json$", "дерево гри"),
    (r"^\.gitignore$|^\.gitattributes$", "налаштування git"),
]

# Рядки, поява чи зникнення яких робить зміну великою
RISKY = [
    (r"DataStore|SetAsync|GetAsync|UpdateAsync|RemoveAsync|GetSortedAsync", "збереження гравців"),
    (r"RemoteEvent|RemoteFunction|OnServerEvent|OnServerInvoke|\bremote\(", "зв'язок клієнта й сервера"),
    (r"rbxassetid|SoundId|Config\.SOUNDS|^\s*\w+\s*=\s*\d{9,}\s*,", "нові звуки чи картинки, які не можна перевірити без очей і вух"),
    (r"canSave|saveData|loadData", "збереження гравців"),
    (r"DATASTORE_NAME|EXTRA_ADMINS|isAdmin", "права й сховище"),
    (r"PlayerAdded|PlayerRemoving|BindToClose", "вхід і вихід гравця"),
]


# Функції, будь-яка зміна всередині яких робить зміну великою
RISKY_FUNCTIONS = [
    (r"\b(saveData|loadData|initQuests)\b", "збереження й читання даних гравця"),
    (r"\bonPlayerAdded\b", "вхід гравця"),
    (r"\btryBuy\b|OnServerInvoke", "покупки в магазині"),
    (r"OnServerEvent", "прийом повідомлень від клієнта"),
]


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout


def classify(base):
    reasons = []
    merge_base = git("merge-base", base, "HEAD").strip()

    status = [line.split("\t") for line in git("diff", "--name-status", "-M", merge_base, "HEAD").splitlines() if line]
    numstat = [line.split("\t") for line in git("diff", "--numstat", merge_base, "HEAD").splitlines() if line]

    changed = []
    for row in status:
        kind, paths = row[0], row[1:]
        for path in paths:
            changed.append(path)
            for pattern, what in PROTECTED:
                if what and re.search(pattern, path):
                    reasons.append(f"змінено захищений файл {path} ({what})")
            if path.startswith("src/") and kind[0] in "ADR":
                word = {"A": "додано", "D": "видалено", "R": "перейменовано"}[kind[0]]
                reasons.append(f"{word} файл гри {path}")

    src_total = 0
    for added, deleted, path in numstat:
        if added == "-":  # двійковий файл
            if path.startswith("src/"):
                reasons.append(f"двійковий файл у src/: {path}")
            continue
        lines = int(added) + int(deleted)
        if path.startswith("src/"):
            src_total += lines
            limit = MAX_FILE_LINES.get(path)
            if limit and lines > limit:
                reasons.append(f"{path}: змінено {lines} рядків, для малої зміни межа {limit}")
    if src_total > MAX_SRC_LINES:
        reasons.append(f"у src/ змінено {src_total} рядків, для малої зміни межа {MAX_SRC_LINES}")

    diff = git("diff", "-U0", merge_base, "HEAD", "--", "src")
    seen = set()
    for line in diff.splitlines():
        if line.startswith("@@"):
            # Після другого @@ git пише рядок, з якого починається функція, де лежить зміна
            context = line.split("@@", 2)[-1]
            for pattern, what in RISKY_FUNCTIONS:
                if what not in seen and re.search(pattern, context):
                    seen.add(what)
                    reasons.append(f"зміна всередині: {what} ({context.strip()[:60]})")
            continue
        if not line or line[0] not in "+-" or line.startswith(("+++", "---")):
            continue
        code = line[1:]
        if code.lstrip().startswith("--"):
            continue
        for pattern, what in RISKY:
            if what not in seen and re.search(pattern, code):
                seen.add(what)
                reasons.append(f"зачеплено: {what} (рядок «{code.strip()[:70]}»)")

    game_changed = any(p.startswith("src/") for p in changed)
    if game_changed and "CHANGELOG.md" not in changed:
        reasons.append("код гри змінено, а CHANGELOG.md ні")

    return {
        "class": "large" if reasons else "small",
        "reasons": reasons,
        "base": merge_base,
        "files": changed,
        "src_lines": src_total,
        "game_changed": game_changed,
    }


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    base = args[0] if args else "origin/main"
    result = classify(base)
    if "--json" in sys.argv:
        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        name = "МАЛА" if result["class"] == "small" else "ВЕЛИКА"
        print(f"Зміна: {name}. Файлів: {len(result['files'])}, рядків у src/: {result['src_lines']}")
        for reason in result["reasons"]:
            print("  - " + reason)
    if "--require-small" in sys.argv and result["class"] != "small":
        sys.exit(1)


if __name__ == "__main__":
    main()
