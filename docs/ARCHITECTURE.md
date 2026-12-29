# How the code works

## Files

| File | Runs on | What it does |
| --- | --- | --- |
| `src/Config.luau` | ReplicatedStorage, module | All balance: numbers, shop items, events, sounds, quests, formulas |
| `src/Language.luau` | ReplicatedStorage, module | Ukrainian rows for every player text; installs them on the client as a `LocalizationTable` |
| `src/Hats.luau` | ReplicatedStorage, module | The shapes of the hats, the same for the tornado and the player |
| `src/GameManager.server.luau` | Server | Builds the map, runs rounds and the tornado, computes speed and cups, shop, saving, newcomer tutorial, rhythm, pickups, quests, leaderboard |
| `src/Admin.server.luau` | Server | Admin chat commands |
| `src/HUD.client.luau` | Client | Round status, speed, distance to the tornado, messages, newcomer tutorial, race progress bar, countdown, rhythm widget, quest panel |
| `src/TornadoFX.client.luau` | Client | Draws the tornado funnel, sky, lightning. At the bottom of the file: all game sounds and the mute button |
| `src/Shop.client.luau` | Client | Shop window with tabs |
| `src/TreadmillFX.client.luau` | Client | Moves the stripes on the treadmills and turns on the running animation |
| `src/Ui.luau` | ReplicatedStorage, module | Shared helpers for on-screen windows; an opened window closes the others |
| `src/Results.client.luau` | Client | The results table after a race |
| `src/Gifts.client.luau` | Client | Gifts window: the seven-day calendar and the gifts for playing |
| `src/Stickers.client.luau` | Client | Sticker album window |
| `src/Ghost.client.luau` | Client | The ghost of the player's best run |
| `src/Smash.client.luau` | Client | Hitting track obstacles: the flying crate, the tumble, the gems and their effects |
| `src/Trampoline.client.luau` | Client | Throws the player up on the lobby trampolines |
| `src/ShiftLock.client.luau` | Client | Custom Shift Lock: the Shift key or an on-screen button |
| `src/Fly.client.luau` | Client | Flying for admins |

Server scripts live in ServerScriptService, client scripts in StarterPlayerScripts. The tree is described twice and the two must match: in `build.py` and in `default.project.json`.

## Who decides what

The server decides everything that affects the game. The client draws and sends requests.

```
client                         server
──────                         ──────
pressed E       ── TrainHit ──▶  checks against the server clock, updates combo
pressed "Buy"   ── Shop ──────▶  checks cups, deducts, saves
                ◀── Notify ────  message text
                ◀── Sfx ───────  sound name
                ◀── Flung ─────  tossed by the tornado
                ◀── Gust ──────  wind gust
                ◀── RoundStart ─ race started
reads attributes ◀═════════════  sets player attributes
```

## Server and client communication

Everything lives in ReplicatedStorage.

**`Remotes` folder:**

| Name | Type | Direction | Purpose |
| --- | --- | --- | --- |
| `Notify` | RemoteEvent | server → client | On-screen message (text, color) |
| `Sfx` | RemoteEvent | server → client | Play a sound by its name in `Config.SOUNDS` |
| `Flung` | RemoteEvent | server → client | The tornado tossed the player |
| `Gust` | RemoteEvent | server → client | A wind gust pushes sideways |
| `RoundStart` | RemoteEvent | server → client | Race start |
| `TrainHit` | RemoteEvent | client → server | A rhythm press |
| `Smash` | RemoteEvent | both ways | The client reports an obstacle it hit and draws it at once. The server checks the distance, spends a gem charge or a shield, and shows the hit to the others |
| `Shop` | RemoteFunction | client → server | Buy, equip, unequip, rebirth, open a gift. Returns the shop state |

**Values:**

| Name | Contents |
| --- | --- |
| `Status` | Round status line for the HUD. Only for showing: code reads the attributes below, never the text |
| attributes `Phase`, `Seconds` on `Status` | Round phase (`intermission`, `countdown`, `race`, `results`) and the seconds left in the intermission or countdown |
| `Level` | Tornado level |
| `RoundInfo` | Theme and event of the current race |
| attribute `RoundEvent` | Event code of the current race, or `none` |
| attribute `Results` | JSON with the results of the last race, best first |
| attributes `ForceEvent`, `ForceTheme` | Event and theme set by an admin |

**Player attributes** (set by the server, read by the client):

| Attribute | Meaning |
| --- | --- |
| `TrailBoost` | Speed boost from the equipped trail |
| `GainMult` | Speed gain multiplier |
| `OnTreadmill` | Standing on a treadmill: the client turns on the running animation |
| `Training` | Training: the client shows the rhythm bar |
| `Combo` | Combo level from 0 to 5 |
| `Quests` | Daily quests as JSON |
| `Stickers` | Ids of the stickers the player has, separated by commas |
| `BestTime` | The fastest escape in seconds, 0 if there is none yet |
| `BestMeters` | The furthest the player has run in a race, in meters from the start; the whole track after an escape, 0 if they have not raced yet |
| `DailyStreak` | Which day in a row it is, 1 to 7 |
| `Gifts`, `GiftAt` | Gifts for playing opened today; the server time the next one is ready, 0 if there are no more today |
| `FriendHere` | A Roblox friend is on the same server |
| `Shield` | Has a shield from the track |
| `Boosted` | A speed boost is active |
| `TutorialStep` | Tutorial step: 1 go to the treadmill, 2 train, 3 escape, 4 shop, 0 done |
| `TutorialProgress` | Progress bar of step two, from 0 to 1 |
| `PhoneRace` | Set by the HUD on the client, not by the server: a race is on and the screen is a phone, so buttons hide |
| `AdminFly` | The admin turned on flying |

Speed and cups are visible to everyone in `leaderstats` (`Speed`, `Cups`; before 2026-12-18 they were `Швидкість` and `Кубки`, saves never used these names). The player also holds `TotalCups` and `Rebirths` separately.

## Newcomer statistics

The server tells Roblox when a player reaches a step for the first time (`Config.FUNNELS`): joined, trained, raced, escaped, and separately joined, bought something. The owner sees the share of players at each step in Creator Hub → Analytics → Funnel. Nothing is sent anywhere else, and players do not see it.

- A step is counted together with its sticker, so once per player.
- Roblox counts a skipped step as done: whoever races without training is also counted as trained.
- Purchases are a separate line, because a newcomer can buy something with the daily cup before the first escape.
- Studio sends nothing. A failure is ignored, so the game never waits for statistics.

## Round

1. Intermission of `Config.INTERMISSION` seconds. The status line counts down to the race.
2. The server takes every living player who is not standing on a treadmill. If there are none, there is no race.
3. It picks a theme and an event (or takes the ones an admin set), builds scenery and pickups.
4. It moves the runners to the start, counts down, the gates open.
5. Every frame it moves the tornado core, knocks down scenery, and checks who was caught, who finished and who collected a pickup.
6. The race ends when everyone has finished or been caught, or after `ROUND_MAX_TIME`.
7. The tornado level goes up or down, the tornado keeps going for 5 more seconds and disappears.

## Map

`GameManager` builds the map at startup in the `Workspace.Map` folder: lobby, road, distance markers, gates, a finish with a big cup, treadmills, leaderboard, and lobby landmarks (race arch, shop stand, trampolines, lookout tower) in the `Landmarks` folder, and the trophy statues in the `TrophyPlaza` folder.

- The road and the ground are made of segments, because a part in Roblox cannot be longer than 2048 studs.
- Theme scenery (`Map.Scenery`) and pickups with hazards (`Map.Hazards`) are rebuilt before every race.
- `StreamingEnabled` is off, so the client gets the whole map at once. Client scripts rely on this when they look for treadmills and the tornado core.

## Languages

English is the source language. Once automatic translation is on in Creator Hub ([STORE_PAGE.md](STORE_PAGE.md)), Roblox translates the English text into its supported languages by itself. Ukrainian is not one of them, so the Ukrainian rows live in git, in `src/Language.luau`. Why it is built this way: [ADR 0001](adr/0001-english-source-with-ukrainian-table.md).

- `HUD` and `Shop` call `Language.install()` before they build any screen. It puts a `LocalizationTable` named `Ukrainian` (source `en-us`) into `LocalizationService` on that client, and Roblox then shows Ukrainian in every text label for a player whose Roblox language is Ukrainian. The `Text` property stays English, so code and tests compare English.
- A message with numbers is one format string. Its row uses `{1}`, `{2}` for numbers and `{1:translate}` for a name that has its own row: an item, quest, event, theme or medal.
- Player names on the leaderboard sit in a label with `AutoLocalize = false`, so Roblox neither captures nor translates them.
- Admin replies are English only; the Ukrainian command words still work.
- `python tools/check.py`, section "Мова", fails when Ukrainian is left in a code string (admin command words aside), when a row's `{}` places differ between English and Ukrainian, when a row still has `%d` or `%s`, when one text fits two rows, when a phrase of several words in the code has no row, and when a Config name or text or a track theme has no row. One-word labels are not checked: add their rows by hand.
- The self-test checks that the table is installed and that a Ukrainian translator turns sample messages into the expected Ukrainian.

## Saving

DataStore `TornadoEscape_v1`, key `u_<UserId>`. The leaderboard uses the OrderedDataStore `TornadoTop_v1` with the number of cups earned.

What is saved:

```
speed, cups, totalCups, rebirths
owned, equipped            trails
pets, petEquipped          pets
worlds                     bought worlds
dailyDay, dailyStreak      daily reward
tutorialDone               tutorial finished
questDay, questProgress, questDone   daily quests
bestTime, bestMeters       records: fastest escape, furthest run
```

Rules:

- If the data could not be read, `canSave` stays `false` and this player is not saved in this session. That way a read error cannot overwrite the real record.
- Saving happens every `AUTOSAVE_INTERVAL` seconds, after a purchase, when the player leaves and when the server shuts down.
- In Studio, saving is disabled for the cloud place, so `GameManager` prints a warning in Output. That is expected.
- A new field is added so that an old record without it still reads.
- If the format changes incompatibly, we change the store name in `Config.DATASTORE_NAME`. Then every player starts from zero, so we only do it deliberately.

## Admin commands

`Admin.server.luau` registers every command as a `TextChatCommand` (`/speed`) and listens for messages that start with `;` (`;speed`). Before running anything, it checks that the player's UserId is in the `EXTRA_ADMINS` list. More in [ADMIN.md](ADMIN.md).

## How to add something new

1. Put numbers and names in `Config.luau`.
2. Write the logic on the server in `GameManager`. Hand state to the screen through a player attribute.
3. Draw the screen in `HUD` or in a separate client file. If the file is new, add it to `build.py`, `build_test.py` and `default.project.json`.
4. If it has to be saved, add a field to `saveData` and reading it to `onPlayerAdded`.
5. Add checks to `test/SelfTestClient.client.luau`.
6. Update `docs/GAME_DESIGN.md` and `CHANGELOG.md`.
