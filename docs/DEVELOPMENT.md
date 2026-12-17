# Development and testing

## Requirements

- **Python 3** for building. No extra packages needed.
- **Roblox Studio** for running and publishing.
- Optionally **Rojo**: `default.project.json` describes the same tree as `build.py`.
- For images: `pip install cairocffi`.

## Building

```bash
python build.py          # TornadoEscape.rbxlx: the clean game
python build_test.py     # TornadoEscape-test.rbxlx: the game with the self-test
```

`build.py` takes the files from `src/` and assembles an XML place file from them. Built files do not go into git (see `.gitignore`).

These files are for Studio. The Roblox cloud does not accept them, so for publishing the pipeline builds the place with Rojo: `rojo build default.project.json --output TornadoEscape.rbxl`. The tree in `build.py` and in `default.project.json` must match; `tools/check.py` watches that.

Without `luau-compile` on your machine nothing compiles the Luau locally, so a syntax error shows up only in Studio or in the GitHub Actions checks on the pull request. That is why every change has to be run.

## Checks without Studio

```bash
python tools/check.py                 # build, forbidden code, saving; with luau also syntax and balance
python tools/policy.py origin/main    # small or large change compared with main
```

`tools/check.py` does everything that can be checked without running the game. If the machine has `luau` and `luau-compile` (the `luau-ubuntu.zip` archive or its equivalent from the luau-lang/luau releases page), it also compiles every file and runs the balance rules from `tests/unit/balance_spec.luau`. In GitHub Actions this is mandatory (`--strict`).

The balance rules are limits for the numbers in `Config.luau`. To go past a limit, you have to change the rules file too, and such a change counts as large.

How the nightly factory is built from these: [FACTORY.md](FACTORY.md).

## Self-test in Studio

The test build adds two scripts from `test/`:

- `SelfTest.server.luau` shortens the break between races to 5 seconds and gives the test a `TestCmd` hook (set speed, force an event and a theme).
- `SelfTestClient.client.luau` plays the game by itself: goes through the newcomer tutorial, buys and equips trails and pets, unlocks worlds, rebirths, trains on the beat, completes quests, checks the screen and sounds, runs eight races with every event and theme, collects pickups, lets itself get caught, runs admin commands.

`build_test.py` also changes `Admin` in the test build: in Studio everyone becomes an admin, and a `TestAdmin` hook appears, because Studio has no chat.

### How to run it

1. `python build_test.py`
2. Open `TornadoEscape-test.rbxlx` in Studio.
3. Test → Start Test Session → Test.
4. Wait a few minutes and look at the Output window.

### How to read the result

The test prints lines tagged `[T]`:

```
[T] ok <check name> | <details>
[T] FAIL <check name> | <details>
[T] info <reference data>
[T] DONE pass=248 fail=0 failed:
```

Type `DONE` in the Output filter field to see the summary, or `FAIL` to see only the failures. In the message type list, check that there are zero errors (Error).

The last run before version `v17`: 248 checks passed, no errors or warnings.

### What the self-test does not see

- How everything looks and sounds.
- Real saving and the leaderboard: a local file has no DataStore.
- Multiplayer: finish places and the first-place bonus.
- Real chat.
- Quests changing the next day.
- Phones and tablets.

A person checks these in the published game.

### Test build rule

`TornadoEscape-test.rbxlx` **must never be published or saved to the cloud place**. Before publishing, make sure the file or place contains no test scripts:

```bash
grep -c "SelfTest\|TestCmd\|TEST BUILD" TornadoEscape.rbxlx    # must be 0
```

The same in PowerShell (the command must print nothing):

```powershell
Select-String -Path TornadoEscape.rbxlx -Pattern "SelfTest|TestCmd|TEST BUILD"
```

## Code changes

- Indent with tabs, like the rest of the code.
- The first line of a file says what the file does. Keep it true.
- Balance numbers only in `Config.luau`.
- Player-facing texts short and in English. Each new or changed text gets a row `{ "English", "Українською" }` in `src/Language.luau`: numbers become `{1}`, `{2}`, and a name that has its own row (item, quest, event, theme, medal) becomes `{1:translate}`.
- One message is one format string, never glued from pieces, so its Ukrainian row can match it. `python tools/check.py` fails when Ukrainian is left in the code, when a row's `{}` places differ between the two languages, when one text fits two rows, when a phrase of several words has no row, or when a Config name has no row. A one-word label is not checked, so add its row by hand.

`tools/patchlib.py` helps make exact replacements in large files from a script: it finds a fragment, checks that it occurs in the file exactly once, and replaces it. If the fragment is missing or occurs several times, it stops with an error.

```python
from tools.patchlib import Doc
d = Doc("src/Config.luau")
d.rep("TREADMILL_GAIN = 20,", "TREADMILL_GAIN = 25,")
d.save()
```

## Images

```bash
python art/draw.py art/out
```

Draws `tornado-icon.png` (512×512) and `tornado-thumbnail.png` (1920×1080).

## Workflow for an update

1. Write the idea down and check it against the [principles](PRINCIPLES.md).
2. Change the code, add checks to the self-test.
3. `python tools/check.py`. For a large change, also `python build_test.py` and a run in Studio: `fail=0` and zero errors.
4. `python build.py`.
5. Update `docs/GAME_DESIGN.md` and `CHANGELOG.md`.
6. Commit.
7. Pull request into `main`. After the merge the pipeline publishes and tags by itself ([FACTORY.md](FACTORY.md)). If the pipeline is down, the fallback is publishing from Studio by [PUBLISHING.md](PUBLISHING.md).

## When an AI assistant controls Studio

In the new Roblox Studio the assistant's screenshots do not show the 3D viewport, the ribbon, Explorer or Studio's own dialogs. Visible are the menus (File, Edit, View, Plugins, Test, Window, Help), the Output window, Properties, the script editor and the system file dialogs. So the work goes "blind", through the self-test and Output:

- Open a file: Ctrl+O and the full path.
- Run: Test menu → Start Test Session → Test. Stop: Test → Stop.
- Read the result through the Output filter.
- Open a script: Ctrl+P, the name, Enter. Go to a line: Ctrl+G.
- We do not use the Studio command bar: pasting code there opens a trust dialog the assistant does not confirm.
