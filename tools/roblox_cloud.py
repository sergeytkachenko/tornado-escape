#!/usr/bin/env python3
"""Робота з Roblox Open Cloud: зберегти версію місця, перевірити її в хмарі, опублікувати.

    python tools/roblox_cloud.py save TornadoEscape.rbxl       # зберегти, не публікуючи
    python tools/roblox_cloud.py smoke 18                      # хмарний тест версії 18
    python tools/roblox_cloud.py publish TornadoEscape.rbxl    # опублікувати
    python tools/roblox_cloud.py verify                        # що Roblox знає про гру (довідка)
    python tools/roblox_cloud.py smoke-script                  # показати скрипт хмарного тесту

Ключ береться зі змінної середовища ROBLOX_API_KEY і ніде не друкується.
ID гри й місця лежать у factory/roblox.json.
"""
import json
import os
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
IDS = json.loads((ROOT / "factory" / "roblox.json").read_text(encoding="utf-8"))
UNIVERSE, PLACE = IDS["universeId"], IDS["placeId"]
API = "https://apis.roblox.com"


def die(message):
    print("ПОМИЛКА: " + message)
    sys.exit(1)


def output(name, value):
    """Передати значення наступним крокам GitHub Actions."""
    path = os.environ.get("GITHUB_OUTPUT")
    if path:
        with open(path, "a", encoding="utf-8") as f:
            f.write(f"{name}={value}\n")


def call(method, url, body=None, content_type=None, need_key=True, timeout=120):
    headers = {"Accept": "application/json"}
    if need_key:
        key = os.environ.get("ROBLOX_API_KEY", "")
        if not key:
            die("немає ROBLOX_API_KEY. Додайте секрет у налаштуваннях репозиторію (docs/FACTORY.md).")
        headers["x-api-key"] = key
    if content_type:
        headers["Content-Type"] = content_type
    req = urllib.request.Request(url, data=body, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            text = resp.read().decode("utf-8")
            return json.loads(text) if text.strip() else {}
    except urllib.error.HTTPError as e:
        detail = e.read().decode("utf-8", "replace")[:600]
        hint = ""
        if e.code in (401, 403):
            hint = " Перевірте права ключа й чи він не прострочений (docs/FACTORY.md)."
        elif e.code == 429:
            hint = " Забагато запитів, спробуйте за хвилину."
        die(f"{method} {url.split('?')[0]} -> HTTP {e.code}.{hint}\n{detail}")
    except urllib.error.URLError as e:
        die(f"{method} {url.split('?')[0]} -> немає зв'язку: {e.reason}")


def upload(path, published):
    """Завантажити файл місця через Assets API. Повертає номер нової версії."""
    data = Path(path).read_bytes()
    binary = str(path).endswith(".rbxl")
    if "test" in Path(path).name.lower():
        die(f"{path} схожий на тестову збірку. Тестову збірку публікувати не можна.")
    # У текстовому файлі тестовий код видно прямо. Двійковий стиснутий, тому за нього відповідають
    # tools/check.py (дерево проєкту без test/) і хмарний тест (у місці немає тестових скриптів).
    if not binary:
        for word in (b"SelfTest", b"TestCmd", b"TEST BUILD", b"TestAdmin"):
            if word in data:
                die(f"у файлі {path} є тестовий код ({word.decode()}). Тестову збірку публікувати не можна.")

    boundary = "----tornado" + uuid.uuid4().hex
    request = json.dumps({"assetId": PLACE, "assetType": "Place", "published": bool(published)})
    body = b"".join([
        f"--{boundary}\r\n".encode(),
        b'Content-Disposition: form-data; name="request"\r\n\r\n',
        request.encode("utf-8"), b"\r\n",
        f"--{boundary}\r\n".encode(),
        f'Content-Disposition: form-data; name="fileContent"; filename="place.{"rbxl" if binary else "rbxlx"}"\r\n'.encode(),
        f'Content-Type: {"application/octet-stream" if binary else "application/xml"}\r\n\r\n'.encode(),
        data, b"\r\n",
        f"--{boundary}--\r\n".encode(),
    ])
    started = call("PATCH", f"{API}/assets/v1/assets/{PLACE}", body=body,
                   content_type=f"multipart/form-data; boundary={boundary}", timeout=300)
    operation = started.get("path")
    if not operation:
        die(f"Roblox не повернув операцію: {json.dumps(started)[:300]}")

    # Roblox обробляє файл не одразу: чекаємо, поки операція завершиться
    deadline = time.time() + 300
    status = started
    while not status.get("done"):
        if time.time() > deadline:
            die("Roblox не обробив файл місця за 5 хвилин")
        time.sleep(3)
        status = call("GET", f"{API}/assets/v1/{operation}")
    if status.get("error"):
        error = status["error"]
        die(f"Roblox відхилив файл місця: {error.get('code', '')} {error.get('message', '')}")
    response = status.get("response") or {}
    version = response.get("revisionId")
    if not version:
        die(f"Roblox не повернув номер версії: {json.dumps(status)[:300]}")
    is_published = bool(response.get("isPublished"))
    if published and not is_published:
        die(f"Roblox не підтвердив публікацію версії {version} (isPublished={response.get('isPublished')})")
    # Однаковий вміст Roblox не зберігає вдруге: на запит «зберегти» він може повернути версію,
    # яка вже опублікована. Це не помилка, просто публікувати нема чого нового.
    return int(version), is_published


def cmd_save(path):
    version, is_published = upload(path, False)
    if is_published:
        print(f"Такий самий вміст уже опубліковано як версію {version}: нової версії Roblox не створив")
    else:
        print(f"Збережено версію {version} (не опубліковано)")
    output("version", version)
    output("already_published", "yes" if is_published else "no")


def cmd_publish(path):
    version, _ = upload(path, True)
    print(f"Опубліковано версію {version}")
    output("version", version)


def smoke_script():
    """Скрипт хмарного тесту: каркас із tests/cloud/smoke.luau, у який вставлено код сервера гри."""
    template = (ROOT / "tests" / "cloud" / "smoke.luau").read_text(encoding="utf-8")
    server = (ROOT / "src" / "GameManager.server.luau").read_text(encoding="utf-8")
    marker = "--[[GAMEMANAGER_SOURCE]]"
    if template.count(marker) != 1:
        die("у tests/cloud/smoke.luau має бути рівно одна мітка " + marker)
    return template.replace(marker, server)


def cmd_smoke(version):
    url = f"{API}/cloud/v2/universes/{UNIVERSE}/places/{PLACE}/versions/{version}/luau-execution-session-tasks"
    body = json.dumps({"script": smoke_script(), "timeout": "180s"}).encode("utf-8")
    task = call("POST", url, body=body, content_type="application/json")
    path = task.get("path")
    if not path:
        die(f"Roblox не повернув шлях завдання: {json.dumps(task)[:300]}")
    print(f"Хмарний тест версії {version} запущено")

    deadline = time.time() + 420
    while True:
        time.sleep(5)
        task = call("GET", f"{API}/cloud/v2/{path}")
        state = task.get("state")
        if state in ("COMPLETE", "FAILED", "CANCELLED"):
            break
        if time.time() > deadline:
            die(f"хмарний тест не завершився за 7 хвилин (стан {state})")

    logs = call("GET", f"{API}/cloud/v2/{path}/logs")
    print("--- журнал хмарного тесту ---")
    for entry in logs.get("luauExecutionSessionTaskLogs", []):
        for message in entry.get("messages", []):
            print(message)
    print("--- кінець журналу ---")

    if state != "COMPLETE":
        error = task.get("error", {})
        die(f"хмарний тест упав ({state}): {error.get('code', '')} {error.get('message', '')}")

    results = (task.get("output") or {}).get("results") or []
    summary = results[0] if results and isinstance(results[0], dict) else {}
    passed, failed = summary.get("pass"), summary.get("fail")
    print(f"Хмарний тест: pass={passed} fail={failed}")
    for name in summary.get("failed", []):
        print("  FAIL " + str(name))
    if failed != 0 or not passed:
        die("хмарний тест не пройшов, публікації не буде")


def cmd_verify():
    """Показати, що Roblox знає про гру. Це довідка, а не перевірка публікації.

    Поле updated міняється, коли в місці з'являється нова збережена версія, а не коли її публікують,
    тому судити за ним про публікацію не можна. Що версію опубліковано, підтверджує сама операція
    завантаження: upload() зупиняється, якщо Roblox не повернув isPublished=true.
    """
    data = call("GET", f"https://games.roblox.com/v1/games?universeIds={UNIVERSE}", need_key=False)
    game = (data.get("data") or [{}])[0]
    print(f"Гра: {game.get('name')}")
    print(f"Місце востаннє змінювалось: {game.get('updated')}")
    print(f"Відвідувань: {game.get('visits')}, зараз грають: {game.get('playing')}, у вподобаних: {game.get('favoritedCount')}")


def main():
    args = sys.argv[1:]
    if not args:
        die(__doc__)
    command = args[0]
    if command == "save" and len(args) == 2:
        cmd_save(args[1])
    elif command == "publish" and len(args) == 2:
        cmd_publish(args[1])
    elif command == "smoke" and len(args) == 2:
        cmd_smoke(int(args[1]))
    elif command == "verify":
        cmd_verify()
    elif command == "smoke-script":
        sys.stdout.write(smoke_script())
    else:
        die(__doc__)


if __name__ == "__main__":
    main()
