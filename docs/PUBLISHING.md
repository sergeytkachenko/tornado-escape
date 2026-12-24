# Publishing to Roblox

## Where the game lives

| | |
| --- | --- |
| Name | `убегайте от тарнада і палучяйте кубкі` |
| Owner | Dad's account, Bombascter |
| Game ID (experience) | 10788270022 |
| Place ID | 120154332613700 |
| Page | https://www.roblox.com/games/120154332613700 |
| Genre | Simulation |
| Published version | see the latest `vNN` tag in git (the first through the pipeline: v18 on 2026-12-16) |

An old copy of the game is left on another account (ID 10787703390). We do not update it or touch it.

## Two ways to publish

1. **Through git (the main way since 2026-12-16).** A change lands in `main`, and GitHub Actions checks it and publishes it through the Roblox API. Details: [FACTORY.md](FACTORY.md). Since the first successful publish this way we no longer publish from Studio; otherwise git and the game drift apart.
2. **Through Studio (as before the factory).** Described below. It stays as a fallback in case the pipeline does not work.

## Who does what

The adult account owner publishes. Only they:

- sign in to the account, enter the password and codes;
- pass "I'm not a robot", age verification, two-step verification;
- fill in the content questionnaire and accept the terms;
- say "publish".

Passwords and codes are written neither into the repository nor into the chat with the assistant.

## Before publishing

- [ ] The self-test passed: `fail=0`, no errors in Output ([DEVELOPMENT.md](DEVELOPMENT.md)).
- [ ] The clean version is built: `python build.py`.
- [ ] The built file has no test scripts (`SelfTest`, `TestCmd`, `TEST BUILD`).
- [ ] The changes are committed.
- [ ] The owner said to publish, and said to which game.

## How we publish through Studio

The game in Roblox is a cloud place. We do not replace it with a file; we update the scripts inside it, so the game settings stay as they were.

1. Open the cloud place in Studio: File → Open from Roblox or File → Recent, the game `убегайте от тарнада і палучяйте кубкі`.
2. For each changed file in `src/`, open the script with the same name (Ctrl+P, the name, Enter), select all (Ctrl+A) and paste the new text. Scripts in Studio are named like the files without the extension: `Config`, `Hats`, `Ui`, `GameManager`, `Admin`, `HUD`, `TornadoFX`, `Shop`, `TreadmillFX`, `Trampoline`, `Stickers`, `Ghost`, `Gifts`, `Results`, `Smash`, `ShiftLock`, `Fly`.
3. If a new file was added, create a script in the same place in the tree as in `build.py`.
4. Check the paste: the last line number in the editor must match the file's line count, and the first line must be its header.
5. Trial run: Test → Start Test Session → Test, a minute and a half of play. Output must show no script errors. The DataStore warning from `GameManager` is expected: in Studio saving is disabled for this place.
6. Stop the test and press File → Publish (Alt+P).
7. Output must show "Place published. Eligible players can now play this place in Roblox." and the version number.

## After publishing

1. Check that the update arrived. Open in a browser:

   ```
   https://games.roblox.com/v1/games?universeIds=10788270022
   ```

   The `updated` field must show the time just now (in UTC).
2. Tag git with the version number Studio showed:

   ```bash
   git tag -a vNN -m "Published to Roblox as vNN"
   ```
3. Add the version to `CHANGELOG.md`.
4. Join the game from a regular account and look with your own eyes at what the self-test does not see.

Roblox assigns the version numbers, and they come with gaps: after v15 came v17. It seems to count intermediate saves too.

## If something went wrong

An old version can be brought back in two ways:

- Roblox keeps the place's version history, and an earlier version can be restored in Creator Hub. We have not used this yet.
- Or build an old version from git and paste its scripts the same way as new ones:

  ```bash
  git checkout v18
  python build.py
  git checkout main
  ```

A code rollback does not touch players' speed, cups or purchases. But the old version does not know the new fields and will not write them on the next save. For example, rolling back to a version before v17 loses the daily quest progress.

## Game page

- The icon and thumbnail are in `art/out/`. They are uploaded in Creator Hub in the game settings.
- The page title and description, their Ukrainian versions and the Creator Hub steps are in [STORE_PAGE.md](STORE_PAGE.md).

## So that children can join the game

The game is made for children aged 5–8, but Roblox sets the age rating from the content questionnaire. On a child's account we saw the game as closed.

What the owner still has to do in Creator Hub (not done as of 2026-12-16):

- [ ] Fill in the content questionnaire for this game. Answer by what the game really has: no blood, no weapons, no gambling and no purchases with real money; there is a tornado that tosses the character, and lightning and rocks that slow you down.
- [ ] If Roblox asks, verify age and turn on two-step verification.
- [ ] On the child's account, check parental controls: whether a game with this rating is allowed.

Roblox age rules change, so reread the Creator Hub help before filling it in.
