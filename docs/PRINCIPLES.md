# Principles

These are the rules we kept in mind while making the game. Every new idea is checked against them first. If a rule gets in the way, it can be changed, but deliberately and here, not silently in the code.

## 1. A game for children aged 5–8

1. **Not scary.** The tornado tosses the character, and a moment later it is back in the lobby. No blood, no screams, no jump scares. Every new event or sound is checked with one question: could this frighten an eight-year-old?
2. **Playable without reading fast.** Texts are short, in English, with emoji; a player whose Roblox language is Ukrainian sees them in Ukrainian. Buttons are big. An arrow and a "STAND HERE" label show where to go.
3. **Simple controls.** On the treadmill it is enough to stand. The training rhythm is one key, E, or one on-screen button.
4. **Losing also gives a reward.** Whoever the tornado catches gets speed for the meters they ran. A child never leaves a race empty-handed.
5. **Players are not pushed around.** Whoever stands on a treadmill is not moved to the start: they decide for themselves whether to train or to run.
6. **Newcomers are led by the hand.** A four-step tutorial: go to the treadmill, train, escape in a race, look into the shop. Players who have already played do not see it.
7. **No purchases with real money.** Everything is bought with cups earned in the game. The code has no Robux, game passes or paid products.
8. **The game needs no chat.** Only admin commands work in chat. Everything a player needs is on buttons.
9. **Competition without punishment.** The first to finish gets a bonus, but nothing is taken from the others.

## 2. Gameplay and balance

1. **One clear loop.** Train, escape, get cups, buy, escape a stronger tornado. Every new feature has to fit this loop, not build a separate game next to it.
2. **All numbers in one place.** Balance lives in `src/Config.luau`. A number in any other file is a bug.
3. **Balance is the same for everyone.** When someone wants "a million speed at once", that is what admin commands are for, not a balance change. That is exactly how we brought the treadmill gain back from a million to 20.
4. **First steps give a lot, later ones less.** Running speed follows the curve `16 + 7 × points^0.29` and never exceeds 400, so the character does not fly through the track.
5. **The tornado adapts to the players.** Its level goes up when at least half escaped, and down when nobody did. That way the game becomes neither too easy nor hopeless.
6. **Training should be an activity, not waiting.** Hence the rhythm and the combo: you can just stand, but whoever presses on the beat grows three times faster.
7. **The track should offer choices.** Speed boosts on three lanes, shields, cups at the sides, barriers, obstacles. Running straight without decisions gets boring.
8. **Races should differ.** Six events (lightning storm, wind, falling rocks, twisters, fog, golden race) and four track themes.
9. **There is a reason to come back tomorrow.** A daily reward that grows seven days in a row, three daily quests, a leaderboard, rebirth.
10. **The main thing first.** From the idea list we take the ones that give the most for the least cost, and finish them before starting the next.

## 3. Code

1. **The server is in charge.** Speed, cups, purchases, combo, tornado, pickups and quests are computed on the server. The client draws and asks.
2. **The client is not taken at its word.** The server checks every purchase: are there enough cups, is the item not owned yet. The server matches a rhythm press against its own clock and accepts one per beat.
3. **The client draws the pretty, heavy things.** The server moves only the invisible tornado core. The funnel, cloud, dust, lightning and all sounds are made by the client, so the server does not slow down.
4. **The screen only displays.** The server puts player state into attributes (`TutorialStep`, `Combo`, `Quests`, `Shield`), and the HUD reads them. The HUD holds no game logic.
5. **Saves cannot be overwritten.** If a player's data could not be read, their progress in that session is not saved; otherwise an empty record would land on top of the real one. Autosave runs once a minute, and also when the player leaves and when the server shuts down.
6. **An admin is only someone on the list.** The UserId list lives in `src/Admin.server.luau`. The game owner does not become an admin automatically.
7. **The map is built by code.** Nothing is placed by hand in Studio, so the whole game lives in git and builds with one command.
8. **One file, one role.** What a file does is written in its first line.
9. **Player texts in English, comments in Ukrainian.** English reaches more players, and Roblox translates it into other languages by itself. Every text a player sees gets a Ukrainian row in `src/Language.luau`. Comments stay in Ukrainian: the child reads the code too.
10. **We keep Roblox limits in mind.** A part cannot be longer than 2048 studs, so the road is made of segments. A fast runner covers several studs per frame, so pickups are checked along the whole path of the frame, not at one point.

## 4. Testing

1. **Every change is run.** Code that has not been run counts as untested.
2. **The self-test plays the game.** It goes through the tutorial, buys, trains, runs races with every event and theme, and prints `[T] DONE pass=N fail=M`. A new feature adds its own checks to the test.
3. **The test build is never published.** In it everyone in Studio is an admin and test hooks are in place. Before publishing we check that the file has no `SelfTest`, `TestCmd`, `TEST BUILD` lines.
4. **Before publishing, a trial run in the real place.** The Output window must show no script errors. DataStore messages in Studio are expected.
5. **After publishing, we confirm it arrived.** The update time is visible in the public Roblox API.
6. **Before a big update, we make a copy.** Now that is a git tag.
7. **The report says what was checked and what was not.** The self-test does not see images or hear sound, plays alone and without saving. So looks, sound, saving, two-player games and phones are checked by a person.

## 5. Publishing and accounts

1. **An adult publishes the game from their own account.** They are responsible for the content questionnaire, access to the game and every confirmation. The version on the child's account never showed up in Roblox search.
2. **Passwords, codes and verifications are done only by the account owner.** Password, email code, "I'm not a robot", age verification, two-step verification. None of them are in the repository or in the conversation with the assistant.
3. **The game's age rating comes from the content questionnaire in Creator Hub.** Until it is filled in, the game shows as closed on a child's account, however child-friendly it is. We saw this on our own account.
4. **First ask where to publish.** The old place on another account is not touched without a direct request.
5. **Publishing is an action you cannot undo with one click.** We do it only after the word "publish".

## 6. Update factory

1. **Nothing is better than change for its own sake.** A night without an update is a normal result.
2. **One change per night.** If something breaks, it is clear what.
3. **It publishes only small changes by itself.** Numbers, texts, server logic. Anything that needs eyes waits for a person.
4. **A rule decides what is small, not the author.** `tools/policy.py` counts mechanically.
5. **The factory does not change its own rules.** Checks, balance limits, principles and agent rules change only with the owner's approval.
6. **Only the pipeline sees the key.** The agent writes code, GitHub Actions publishes.
7. **Save and test first, then publish.** A version passes the cloud test before players see it.
8. **Every night leaves a report.** What was done, why, what was checked and what automation cannot see.
9. **There is an off switch.** The file `factory/PAUSED` stops everything.

## 7. How we work together

1. **The child states the idea in their own words.** The assistant asks one clarifying question if it cannot do without it, and does the work.
2. **"Stop" means stop.** Work on the computer stops at once and continues only when asked.
3. **While the assistant controls Studio, nobody touches the mouse and keyboard.** It says when it starts and when it has finished.
4. **We do not touch what is not ours.** Other programs, accounts and files outside the game stay as they were.
