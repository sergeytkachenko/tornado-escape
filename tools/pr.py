#!/usr/bin/env python3
"""Pull request для фабрики: відкрити, дочекатись перевірок, злити малу зміну, глянути на публікацію.

    python tools/pr.py open "Заголовок" body.md     # відкрити PR з поточної гілки в main
    python tools/pr.py wait 12                      # чекати перевірок PR №12 (до 15 хв)
    python tools/pr.py merge 12                     # злити, якщо зміна мала й усе зелене
    python tools/pr.py deploy                       # чекати на публікацію останнього коміта main

Працює через REST API (`gh api`): у сесіях Claude команди `gh pr ...` недоступні.
`merge` відмовляє, якщо PR прийшов із форку, на ньому мітка needs-ok, немає мітки small
або хоч одна перевірка не зелена.
"""
import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPO = "sergeytkachenko/tornado-escape"
CHECKS = {
    "Збірка, синтаксис, правила балансу",
    "Типи Luau",
    "Безпека workflow",
    "Секрети в історії",
    "Мала чи велика зміна",
}


def die(message):
    print("ПОМИЛКА: " + message)
    sys.exit(1)


def gh(*args, check=True):
    r = subprocess.run(["gh", "api", *args], cwd=ROOT, capture_output=True, text=True)
    if r.returncode != 0:
        if check:
            die(f"gh api {' '.join(args[:3])}: {(r.stderr or r.stdout).strip()[:400]}")
        return None
    return json.loads(r.stdout) if r.stdout.strip() else {}


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()


def cmd_open(title, body_file):
    branch = git("rev-parse", "--abbrev-ref", "HEAD")
    if branch == "main":
        die("ти на гілці main. PR відкривають з окремої гілки.")
    body = Path(body_file).read_text(encoding="utf-8")
    pr = gh(f"repos/{REPO}/pulls", "-f", f"title={title}", "-f", f"head={branch}", "-f", "base=main", "-f", f"body={body}")
    print(f"PR #{pr['number']}: {pr['html_url']}")


def pr_state(number):
    pr = gh(f"repos/{REPO}/pulls/{number}")
    sha = pr["head"]["sha"]
    runs = gh(f"repos/{REPO}/commits/{sha}/check-runs")["check_runs"]
    latest = {}
    for run in runs:  # якщо перевірку перезапускали, беремо останній запуск
        if run["name"] not in latest or run["id"] > latest[run["name"]]["id"]:
            latest[run["name"]] = run
    labels = {label["name"] for label in gh(f"repos/{REPO}/issues/{number}/labels")}
    return pr, latest, labels


def cmd_wait(number):
    deadline = time.time() + 900
    while True:
        pr, checks, labels = pr_state(number)
        done = CHECKS <= set(checks) and all(c["status"] == "completed" for c in checks.values())
        if done:
            break
        if time.time() > deadline:
            die("перевірки не завершились за 15 хвилин")
        time.sleep(20)
    for name, run in sorted(checks.items()):
        print(f"  {run['conclusion']:<10} {name}")
    size = "needs-ok" if "needs-ok" in labels else ("small" if "small" in labels else "без мітки")
    print(f"Мітка: {size}")
    if any(c["conclusion"] != "success" for c in checks.values()):
        sys.exit(1)


def cmd_merge(number):
    pr, checks, labels = pr_state(number)
    if pr["state"] != "open":
        die(f"PR #{number} не відкритий ({pr['state']})")
    if pr["base"]["ref"] != "main":
        die("PR має йти в main")
    if (pr["head"]["repo"] or {}).get("full_name") != REPO:
        die("PR прийшов із чужого форку: такий зливає лише власник")
    if "needs-ok" in labels:
        die("на PR мітка needs-ok: велику зміну зливає власник, а не фабрика")
    if "small" not in labels:
        die("на PR немає мітки small: перевірка «Мала чи велика зміна» ще не відпрацювала")
    missing = CHECKS - set(checks)
    if missing:
        die("ще немає перевірок: " + ", ".join(sorted(missing)))
    bad = [name for name, c in checks.items() if c["status"] != "completed" or c["conclusion"] != "success"]
    if bad:
        die("не зелені перевірки: " + ", ".join(sorted(bad)))
    result = gh("-X", "PUT", f"repos/{REPO}/pulls/{number}/merge", "-f", "merge_method=squash", "-f", f"sha={pr['head']['sha']}")
    if not result.get("merged"):
        die(f"GitHub не злив PR: {json.dumps(result, ensure_ascii=False)[:300]}")
    print(f"PR #{number} злито: {result['sha']}")


def cmd_deploy():
    """Дочекатись workflow «Публікація» для останнього коміта main і сказати, чим він скінчився."""
    git("fetch", "--quiet", "origin", "main")
    sha = git("rev-parse", "origin/main")
    deadline = time.time() + 1500
    while True:
        runs = gh(f"repos/{REPO}/commits/{sha}/check-runs")["check_runs"]
        run = next((r for r in runs if r["name"] == "Перевірити й опублікувати"), None)
        if run and run["status"] == "completed":
            break
        if time.time() > deadline:
            die("публікація не завершилась за 25 хвилин")
        time.sleep(20)
    tags = [t["name"] for t in gh(f"repos/{REPO}/tags") if t["commit"]["sha"] == sha]
    print(f"Публікація для {sha[:7]}: {run['conclusion']}")
    print("Тег версії: " + (", ".join(tags) if tags else "немає (гравцям нічого не опубліковано)"))
    print("Подробиці: " + run["html_url"])
    if run["conclusion"] != "success":
        sys.exit(1)


def main():
    args = sys.argv[1:]
    if len(args) == 3 and args[0] == "open":
        cmd_open(args[1], args[2])
    elif len(args) == 2 and args[0] == "wait":
        cmd_wait(int(args[1]))
    elif len(args) == 2 and args[0] == "merge":
        cmd_merge(int(args[1]))
    elif args == ["deploy"]:
        cmd_deploy()
    else:
        die(__doc__)


if __name__ == "__main__":
    main()
