# Rules for AI assistants

This file is for Claude and other assistants working in this repository. Read [docs/PRINCIPLES.md](docs/PRINCIPLES.md) first: it holds the rules for the game, the code and testing.

## About the project

- A Roblox game in Luau for children aged 5–8. Ideas come from a child, often with spelling mistakes. Work out what they meant and do it. Reply in Ukrainian, simply and briefly.
- Code is in `src/`, balance in `src/Config.luau`, the self-test in `test/`. How it all fits together: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).
- The map is built by code. Nothing is placed by hand in Studio.

## Two modes of work

- **Daytime, in chat with a person.** Do what you are asked, show it, ask when you need to.
- **At night, on a schedule.** Work alone by [factory/PROMPT.md](factory/PROMPT.md). It is stricter than this file, and where the two differ, it wins.

In both modes a change reaches the game the same way: a pull request into `main`, checks, then the pipeline publishes by itself ([docs/FACTORY.md](docs/FACTORY.md)). In Claude sessions the `gh pr ...` commands do not work: use `python tools/pr.py` for pull requests.

## How to make a change

1. Put numbers and texts in `Config.luau`, logic on the server, display on the client.
2. Add checks to `test/SelfTestClient.client.luau`.
3. Run `python tools/check.py` and `python tools/policy.py origin/main`.
4. If the change is large or touches what is visible on screen, and you have access to Studio: build the test version (`python build_test.py`), run it, and wait for `[T] DONE` with `fail=0` and zero errors in Output.
5. Update `docs/GAME_DESIGN.md` and `CHANGELOG.md` if what the player sees has changed.
6. Commit message in Ukrainian: what changed for the player.

Details: [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).

## Never

- Publish the test build or leave `SelfTest`, `TestCmd`, `TEST BUILD` in the game.
- Publish around the pipeline. We publish from Studio only when the owner asks for it directly.
- At night on the schedule, merge a pull request labeled `needs-ok`. Daytime in chat, the owner allowed (2026-12-17) merging their own pull requests yourself, including ones labeled `needs-ok`: tell them exactly what you merged and why.
- Weaken checks, balance rules or `tools/policy.py` to get a change through.
- Enter or store passwords and codes, pass "I'm not a robot" checks, confirm age or accept terms on a person's behalf. The account owner does that.
- Add Robux purchases, scary content or anything that needs chat.
- Change the balance for one player. Admin commands exist for that.
- Rename the DataStore or change the save format so that old records can no longer be read.
- Touch the old copy of the game on another account.

## When you control the computer

- Before working in Studio, ask the person not to touch the mouse and keyboard, and at the end tell them they can.
- If the user says "stop" or interrupts, stop and wait until they ask you to continue.
- The Studio 3D viewport may be blank in screenshots. Work through the self-test, Output and the script editor (see the end of `docs/DEVELOPMENT.md`).
- When closing Studio with a local file, do not save accidental changes.

## Report

At the end, say what was done, what was checked and with what, and what was not checked. The self-test does not see images, does not hear sound, plays alone and without saving. Do not call that verified.

Publishing: [docs/PUBLISHING.md](docs/PUBLISHING.md).
