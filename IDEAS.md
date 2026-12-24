# Game ideas

This is where we write what we want to add or fix. Every night the factory takes one idea from the top of the "Our ideas" section. If it is empty, the factory picks something small by itself.

Write however you like, in your own words. One idea, one line. You can also ask Claude in chat: "add an idea: ...".

## Our ideas

Write here. The higher up, the sooner it gets done.

## Big ideas

The factory does not publish these by itself. It can prepare a pull request, and the owner merges it.

- [ ] Forks and ramps on the track
- [ ] Boss races
- [ ] Watching the race for those the tornado caught
- [ ] Results table after the race
- [ ] Move the game rules out of `GameManager` into separate modules, so they can be tested in the cloud without Studio

## Factory ideas

Small ideas the factory noticed by itself and has not done yet.

- [ ] A seventh daily quest ("Run in 3 races"), so the three quests of the day stop alternating between the same two sets. Needs the owner: `tests/unit/balance_spec.luau` requires exactly six quests
- [ ] Decide whether a cup picked up on the track in a golden race should count double. The event says "cups ×2", but only the finish reward is doubled; a track cup still gives +1. A balance decision for the owner
- [ ] Something to save cups for after the Unicorn (250): the shop has nothing pricier, so a player with more cups has no goal left there. A new top pet or trail raises the highest multiplier in the game, so it is a balance decision for the owner
- [ ] The Ukrainian pet line in the shop says "в 5 рази", "в 6 рази", "в 8 рази" for the Baby dragon, the Ice dragon and the Unicorn, a grammar mistake. Change the row in `src/Language.luau` to "⚡ швидкість росте ×{1} швидше". It was ready on 2026-12-24 (PR #26) and reverted only because publishing failed on the Roblox key; redo it once publishing works
- [ ] Show the tutorial again to a child who left before finishing it. The daily reward gives 1 cup on the very first visit, and on the next visit "has cups" counts as "already played", so the tutorial never comes back. The fix is inside `onPlayerAdded` (player join and saved data), so it is a large change for the owner
- [ ] A runner who resets their character in the middle of a race keeps the 🛡️ mark in the lobby until the race ends for everyone: the `Died` handler marks them as out before the race loop can drop the shield. Shows only with two or more players; a small server fix for another night

## Done

Here the factory records what is already in the game, with the date.

- [x] 2026-12-23: (factory's own idea) Husky pet for 65 cups (×4), between the Bunny (40) and the Baby dragon (100), so the longest wait between two pets is shorter
- [x] 2026-12-22: (factory's own find, a bug) an unused shield is dropped the moment the player's own race ends (finish or caught), so the 🛡️ mark no longer stays on the screen in the lobby while friends are still running
- [x] 2026-12-21: (factory's own idea, evening out rewards) a runner who escapes also gets speed for the meters of the whole track, like a caught runner does, plus the finish bonus; before, on tornado levels 1 and 2 escaping gave less speed than being caught near the finish
- [x] 2026-12-20: (factory's own find, a bug) a player the tornado caught can train on a treadmill right after returning to the lobby; before, the treadmill gave nothing until the race was over for everyone
- [x] 2026-12-19: (factory's own find, a bug) a runner who already holds a shield no longer takes a second one from the track; before, it vanished for nothing and nobody else could get it
- [x] 2026-12-18: Ice dragon pet for 160 cups (×6), between the Baby dragon (100) and the Unicorn (250), so the price jump is no longer that big
- [x] 2026-12-18: English title and description for the game page, with Ukrainian versions, in `docs/STORE_PAGE.md`; the owner pastes them in Creator Hub
- [x] 2026-12-18: the game speaks English; Ukrainian stays for players whose Roblox language is Ukrainian (`src/Language.luau`)
- [x] 2026-12-17: Star trail for 35 cups (+30), pricier than the gold one, so there is something to save cups for after 20
