# Update factory

Every night the factory prepares one small game update, checks it and publishes it to Roblox without a person. A large update it only prepares, and then waits for the owner.

The night shift starts at 02:43 Warsaw time: it is the scheduled Claude task `Нічна зміна фабрики tornado-escape` ("tornado-escape factory night shift"). The time and the run itself are changed in the settings of Claude's scheduled tasks, not in the repository.

## How it works

The workflows are named in Ukrainian in GitHub Actions: `Перевірки` is checks (`ci.yml`), `Публікація` is publishing (`deploy.yml`), `Відкат` is rollback (`rollback.yml`).

```
IDEAS.md ──▶ night agent (Claude on a schedule)
                │  picks one change, writes code, docs and a report
                ▼
          pull request ──▶ GitHub Actions ci.yml
                │              build, syntax, balance rules, forbidden code,
                │              label small or needs-ok
                │
     small and all green                needs-ok
                │                           │
        agent merges into main       waits for the owner
                ▼                           │ owner merges
          GitHub Actions deploy.yml ◀───────┘
                │  1. the same checks
                │  2. Rojo builds the place; save the version in Roblox without publishing
                │  3. cloud test of that version
                │  4. publish
                │     (Roblox must confirm isPublished)
                ▼  5. vNN tag in git
            game updated, report in factory/reports/
```

The agent never sees the Roblox key and never publishes by itself. Only the GitHub Actions pipeline publishes, and only what is already merged into `main`.

This is now the only way into the game: both night changes and what we do during the day in chat go through `main`. Publishing from Studio is no longer needed; otherwise git and the game drift apart.

## What the factory publishes by itself

A small change. It is not the agent that calls a change small, but `tools/policy.py`:

- at most 150 lines changed in `src/`, and fewer in the screen files (HUD 80, shop 60, tornado and sounds 40);
- no game files added or deleted;
- player saves, shop purchases, client–server communication, player join and leave, new sounds and images are untouched;
- protected files are unchanged: admin commands, checks, the pipeline, the principles, the factory's own rules;
- `CHANGELOG.md` is updated.

Everything else is large. Such a pull request gets the `needs-ok` label and waits until the owner merges it.

This is a rule for the agent, not a lock: the agent writes to the repository on the owner's behalf, so GitHub cannot tell its merge from yours. If you need a lock, turn on protection for the `main` branch with a required approval. Then small changes will wait for you too.

## What is checked automatically

| Check | Where | What it catches |
| --- | --- | --- |
| Build | `tools/check.py` | The place file builds and is valid XML |
| Clean build | `tools/check.py`, `tools/roblox_cloud.py` | The game has no test scripts |
| Game tree | `tools/check.py` | Every file from `src/` made it into the build |
| Forbidden code | `tools/check.py` | Robux purchases, internet requests, third-party code, chat outside the admin commands, kicking players |
| Saving | `tools/check.py` | Store names and old save fields are in place |
| Luau syntax | GitHub Actions | The code compiles |
| Luau types | GitHub Actions, `luau-lsp` | Misspelled names, missing fields and arguments of the wrong type |
| Secrets | GitHub Actions, `gitleaks`, on every push to every branch | No keys, passwords or `.env` files anywhere in the git history, including Roblox and ElevenLabs keys |
| Workflow safety | GitHub Actions, `actionlint` and `zizmor` | The pipeline files are valid and safe for a public repository |
| Foreign pull requests | `tools/pr.py` | The factory does not merge a pull request from a fork |
| Balance rules | `tests/unit/balance_spec.luau` | Numbers are within reasonable limits, prices go up, a newcomer can escape the first tornado after a short training |
| Cloud test | `tests/cloud/smoke.luau` | In real Roblox: the game tree, Config, the server starts without errors, builds the map and runs the countdown |

Both builds, the clean one and the one with the self-test, can be downloaded from the `Перевірки` run of every pull request and opened in Studio. The self-test build must never be published.

Every three hours the `Статистика гри` workflow (`stats.yml`) adds visits, players online, favorites, likes and dislikes to `stats.csv` in the `stats` branch.

## What automation does not see

This is the main limitation, and it is an honest one:

- **A race with players.** The cloud test has neither players nor physics. It does not check rounds, the tornado, pickups or the shop in action.
- **Looks and sound.** Nobody looks at the screen.
- **Client scripts.** Only their syntax is checked.
- **Whether players are better off.** The factory sees only the public numbers in the `stats` branch, not retention or session time.

That is why small changes are deliberately limited to numbers, texts and server logic. The full game self-test (`test/`) works only in Studio: it is worth running for large changes and from time to time for `main`. Ask Claude in chat while the computer is on.

## One-time setup

### 1. Roblox key

The game owner does this. The key must not be shown to anyone, Claude included.

1. Creator Hub → Open Cloud API keys → create a key. Create it under your own account, not under a group.
2. Grant permissions only for the game `убегайте от тарнада і палучяйте кубкі`:
   - `universe-places`: **write** (save and publish the place);
   - `universe`: **publish** (the newer way to publish, kept in reserve);
   - `universe.place.luau-execution-session`: **write** (cloud test).
3. If the form asks for IP addresses, enter `0.0.0.0/0`: GitHub Actions addresses differ every time.
4. Set an expiry date and write it down: an expired key stops publishing.

### 2. GitHub secret

Repository → Settings → Secrets and variables → Actions → New repository secret. Name `ROBLOX_API_KEY`, value the key.

### 3. First run under supervision

The first publish through the API replaces the place in Roblox with a file built from git. Until then we had published from Studio, so the first time is done by hand, watching:

1. Actions → `Публікація` (`deploy.yml`) → Run workflow → `check`. The pipeline saves a version **without publishing** and runs the cloud test. Players notice nothing.
2. If it is green: Run workflow → `deploy`. Join the game and check that everything is in place.
3. If all is well, delete the file `factory/PAUSED`. The factory is on.

All of this was done on 2026-12-16: a dry run (version 18 saved without publishing, cloud test 46 of 46), then version 18 published through the pipeline and tagged `v18`. The pause was lifted by a separate pull request that the owner merged.

What the dry run revealed:

- The Roblox cloud rejects the file `build.py` builds as corrupt, although Studio opens it. So for publishing the place is built by Rojo from `default.project.json`, and `build.py` stays for Studio.
- The old upload path (`/universes/v1/.../versions`) answers with error 500. The Assets API works, so that is what we use.
- The game's update time in the public Roblox API changes when a version is saved, not when it is published. So publishing is confirmed by Roblox's own response (`isPublished`), not by that time.
- Roblox does not save identical content twice: a repeated upload returns the same version number.
- Git tags are not pushed from a Claude session. The pipeline itself tags new versions. The old tags `v12`–`v17` were made in an earlier local copy and are not on GitHub; if you still have them, push them with `git push origin --tags`.

## How to control it

| I want to | What to do |
| --- | --- |
| Add an idea | A line in `IDEAS.md` under "Our ideas", or tell Claude in chat |
| Stop the factory | Create the file `factory/PAUSED` (any content). To keep the agent itself from running, turn off the scheduled task in Claude |
| Start it again | Delete `factory/PAUSED` |
| Approve a large change | Merge the pull request labeled `needs-ok` |
| Reject a change | Close the pull request |
| See what happened at night | `factory/reports/`, the Actions tab, `CHANGELOG.md` |
| Undo a night change | `git revert` its commit in `main`: the pipeline publishes the fixed state |
| Urgently bring back an old version | Actions → `Відкат` (`rollback.yml`) → a tag or commit hash. Then pause and `git revert` |

## Rollback

The normal way: `git revert` the bad commit. That is a new small change; it goes through the same pipeline and gets published.

The emergency way: the `Відкат` workflow (`rollback.yml`). It takes the game code from an old tag or commit and publishes it without the cloud test. Version v17, the last one published from Studio, is commit `4cd31cd6dd6d1955ff9d5acbe7ac27c963579c70` (recorded in `factory/roblox.json`). `main` does not change, so pause the factory right away, or the next publish brings the bad code back.

A code rollback does not touch saved player data. But the old version does not know the new fields and will not write them on the next save.

## What can go wrong

| Symptom | Cause | What to do |
| --- | --- | --- |
| "Публікації не було: немає секрету" (no publish: no secret) | `ROBLOX_API_KEY` not added | Section "One-time setup" |
| HTTP 401 or 403 from Roblox | The key expired or lacks permissions | Renew the key and the secret |
| The cloud test fails at the `server` stage | The game server crashes on start | Read the log in the step, fix the code |
| The cloud test does not finish | The Roblox cloud did not answer in time | Run again; if it repeats, pause |
| Several nights "without an update" | Small ideas ran out | Add ideas to `IDEAS.md` |
| Many open `needs-ok` | The factory is waiting for you | Merge or close them |

## What it is made of

| File | Purpose |
| --- | --- |
| `factory/PROMPT.md` | Night agent rules |
| `IDEAS.md` | Idea list |
| `tools/check.py` | All checks without Studio |
| `tools/policy.py` | Small or large change |
| `tools/roblox_cloud.py` | Save, test in the cloud, publish |
| `tools/pr.py` | Pull requests for the agent: open, wait for checks, merge a small change |
| `default.project.json` | Game tree Rojo builds the place for publishing from |
| `tests/unit/balance_spec.luau` | Balance rules |
| `tests/cloud/smoke.luau` | Cloud test |
| `.github/workflows/ci.yml` | Checks on pull requests |
| `.github/workflows/secrets.yml`, `.gitleaks.toml` | Secret scan on every push, and its rules |
| `.github/workflows/deploy.yml` | Publishing after a merge into `main` |
| `.github/workflows/rollback.yml` | Emergency rollback |
| `factory/roblox.json` | Game and place IDs |
