# Tornado Escape

[![Play on Roblox](https://img.shields.io/badge/play_on-Roblox-black?logo=roblox)](https://www.roblox.com/games/120154332613700)
[![Version](https://img.shields.io/github/v/tag/sergeytkachenko/tornado-escape?label=version&color=blue)](https://github.com/sergeytkachenko/tornado-escape/tags)
[![Visits](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fgames.roblox.com%2Fv1%2Fgames%3FuniverseIds%3D10788270022&query=%24.data%5B0%5D.visits&label=visits&color=blue)](https://www.roblox.com/games/120154332613700)
[![Playing now](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fgames.roblox.com%2Fv1%2Fgames%3FuniverseIds%3D10788270022&query=%24.data%5B0%5D.playing&label=playing%20now&color=brightgreen)](https://www.roblox.com/games/120154332613700)
[![Favorites](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fgames.roblox.com%2Fv1%2Fgames%3FuniverseIds%3D10788270022&query=%24.data%5B0%5D.favoritedCount&label=favorites&color=orange)](https://www.roblox.com/games/120154332613700)
[![Likes](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fgames.roblox.com%2Fv1%2Fgames%2Fvotes%3FuniverseIds%3D10788270022&query=%24.data%5B0%5D.upVotes&label=likes&color=orange)](https://www.roblox.com/games/120154332613700)
[![Build](https://img.shields.io/github/actions/workflow/status/sergeytkachenko/tornado-escape/deploy.yml?branch=main&label=build)](https://github.com/sergeytkachenko/tornado-escape/actions/workflows/deploy.yml)
[![Secret scan](https://img.shields.io/github/actions/workflow/status/sergeytkachenko/tornado-escape/secrets.yml?branch=main&label=secret%20scan)](https://github.com/sergeytkachenko/tornado-escape/actions/workflows/secrets.yml)

A Roblox game: train your speed on a treadmill and run from the tornado. Whoever reaches the finish gets cups, and cups buy trails, pets and new worlds. The tornado gets stronger with every win.

In Roblox the game is called `убегайте от тарнада і палучяйте кубкі` ("run from the tornado and get cups", in the son's own spelling). The game speaks English; a player whose Roblox language is Ukrainian sees it in Ukrainian. The English title and description for the game page are in [docs/STORE_PAGE.md](docs/STORE_PAGE.md).

The son came up with the game, and he builds it together with his dad and Claude. It is made for children aged 5–8.

![Game cover](art/out/tornado-thumbnail.png)

## How to play

1. Stand on a treadmill in the lobby. No need to walk: your speed grows by itself.
2. Press **E** (or the on-screen button) on the beat to build a combo. At full combo your speed grows three times faster.
3. Step off the treadmill before the countdown ends, and you are moved to the start. Run to the finish.
4. On the track, collect speed boosts, shields and cups, and jump over barriers.
5. Spend cups in the shop (key **B**) on trails, pets and worlds.

Whoever stays on the treadmill skips the race and keeps training.

## What is where

| Path | Contents |
| --- | --- |
| `src/` | All game code, in Luau |
| `test/` | Self-test that plays the game by itself and counts failures |
| `build.py` | Builds `TornadoEscape.rbxlx`, which Roblox Studio opens |
| `build_test.py` | Builds the test version. It must never be published |
| `default.project.json` | The same tree for Rojo, if you prefer to work through it |
| `tools/` | Checks without Studio, change classification, publishing through the Roblox API |
| `tests/` | Balance rules and the cloud test for the factory |
| `factory/` | Night agent rules, reports, pause switch |
| `IDEAS.md` | Idea list the factory takes its work from |
| `.github/workflows/` | Pipeline: checks, publishing, rollback |
| `art/` | Script that draws the icon and thumbnail, plus the finished images |
| `docs/` | Documentation |

## Quick start

You need Python 3 and Roblox Studio.

```bash
python build.py
```

This creates `TornadoEscape.rbxlx`. Open it in Roblox Studio (File → Open from File) and press Test.

Check the code without Studio:

```bash
python tools/check.py
```

Nobody placed the map by hand in Studio: the lobby, track, treadmills and tornado are built by code at startup. That is why the repository holds the whole game, not just part of it.

## Documentation

- [Principles](docs/PRINCIPLES.md): the rules we follow when we add something to the game
- [Game rules and balance](docs/GAME_DESIGN.md)
- [How the code works](docs/ARCHITECTURE.md)
- [Development and testing](docs/DEVELOPMENT.md)
- [Update factory](docs/FACTORY.md): how the game updates every night without a person
- [Idea list](IDEAS.md)
- [Publishing to Roblox](docs/PUBLISHING.md)
- [Store page](docs/STORE_PAGE.md): the page title, description and Creator Hub steps
- [Admin commands](docs/ADMIN.md)
- [Changelog](CHANGELOG.md)
- [Rules for AI assistants](AGENTS.md)

## Versions

Git tags match Roblox version numbers. The pipeline tags every version it publishes, starting with `v18`, so the latest `vNN` tag is the live version. Versions up to `v17` were published from Studio and have no tags on GitHub: `v17` is commit `4cd31cd` (recorded in `factory/roblox.json`).

```bash
git checkout v18 && python build.py   # build an older version
git checkout main
```

## Before making the repository public

`src/Admin.server.luau` holds the admins' Roblox UserIds. The repository has no passwords, keys or emails, and none may be added.
