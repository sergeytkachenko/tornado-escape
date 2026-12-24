# Game ideas

This is where we write what we want to add or fix. Every night the factory takes one idea from the top of the "Our ideas" section. If it is empty, the factory picks something small by itself.

Write however you like, in your own words. One idea, one line. You can also ask Claude in chat: "add an idea: ...".

## Our ideas

Write here. The higher up, the sooner it gets done.

## Big ideas

The factory does not publish these by itself. It can prepare a pull request, and the owner merges it.

- [ ] Sticker album: about 20 emoji stickers earned by playing (block a rock with a shield, escape in Winter, reach a x3 combo, beat tornado level 5), with a small reward for a full row. Needs a new screen and new save fields. Roblox badges give much of the same for less work and show on the child's profile, but need images from the owner
- [ ] Ghost of your best run: a see-through figure runs at the pace of your best escape; passing it is a new record. Overlaps with the bots: one bot could later run at your best pace. Needs a save field
- [ ] Something to save cups for after the Unicorn, as a trophy plaza: statues in the lobby for 300, 600 and 1200 cups. Only reaches players who are already at the end of the shop
- [ ] Tornado hats: the tornado wears sunglasses at level 3, a pirate hat at level 5, a crown at level 10, and escaping it unlocks the same hat for the player. Makes the tornado a funny rival, not a scary one. All looks, so someone has to see it
- [ ] Team boost and lobby piñata: runners close together get a small speed boost, and when two or more escape, a piñata in the lobby gives speed to everyone. Needs two players on a server, so it waits until the game has them
- [ ] Bonus cups when a friend is on the same server, and an invite button. No chat needed
- [ ] A gift for time played (every 5 minutes in a visit) and a visible 7-day reward calendar: the daily reward exists, but it is only a message that flashes by
- [ ] Your best distance, shown before each race, so there is a goal even when the tornado always wins
- [ ] Funnel analytics: joined, stood on a treadmill, first race, first purchase. Shows where newcomers leave; today we are guessing
- [ ] Landmarks along the track, two or three for each theme (a windmill on the meadow, a snowman in winter, a billboard in the city), and flags at the finish. More for the tornado to toss. Try it on a phone first: every tossed object costs frame rate
- [ ] A lighter tornado for weak phones: fewer smoke sources and funnel parts (now 53 smoke sources and more than 100 moving parts). First find out whether the game lags on a phone, because this changes the look
- [ ] A short phone vibration on a rhythm hit, a pickup and a stun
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
- [ ] A runner who resets their character in the middle of a race keeps the 🛡️ mark in the lobby until the race ends for everyone: the `Died` handler marks them as out before the race loop can drop the shield. Shows only with two or more players; a small server fix for another night
- [ ] Lucky cup: one of the three cups at the edge of the track is bigger and golden and gives 2 cups. Easy, adds little; goes together with the golden-race decision above

## Not in the game: for the owner

On 2026-12-24 the game had 23 visits in total, about 1 player a day and 0 new players in a week. Too few to judge the game itself: the first problem is that children do not reach it. These steps are done in Creator Hub or on a device, not by the factory.

- [ ] Creator Hub shows "Audience reach: Ages 16+" for a game made for children of 5–8. Check Publish settings → Manage audience and Content rating
- [ ] Paste the English title and description from `docs/STORE_PAGE.md`; the page still has the original title and a Ukrainian description, so English-speaking players cannot find it by search
- [ ] Play once on a phone or a tablet: most children of this age play there, and the game has never been checked on one. Look at the jump button, the rhythm button and the shop
- [ ] Turn on automatic translation in Creator Hub → Localization

## Looked at and set aside

Ideas from the 2026-12-24 brainstorm (Claude and Gemini) that we do not plan, with the reason, so they are not proposed again.

- Double treadmill gain in the last 5 seconds before a race. Whoever stands on a treadmill when the countdown ends skips the race, so this would teach children to miss it
- A 1.5× cup bonus for escaping alone, and a starter cup for a newcomer with 0 cups. The first doubles cups on tornado level 1; the bots solve the same loneliness without changing prices. The second never happens: the daily reward gives 1 cup on the first visit
- Pet evolution, three copies of a pet into one stronger. The shop does not sell a second copy and saves store a pet as owned or not, so it means a new save format for players already at the end
- A chase bar at the top of the screen. Already in the game since v17: the race progress bar shows you, the tornado and the finish
- Big touch buttons for jumping and rhythm. Roblox adds its own jump button on touch screens and the treadmill has an on-screen rhythm button. First the phone test above, then build only what it shows is missing
- Combo fireworks on the treadmill. The combo and the gain are already shown; the rest is looks that someone has to see

## Done

Here the factory records what is already in the game, with the date.

- [x] 2026-12-24: (from the phone audit) sound button away from the joystick, a big rhythm button for the thumb, bigger shop buttons, long shop descriptions on two lines
- [x] 2026-12-24: (asked by the owner) on a phone nothing covers the middle of the screen during a race: race info next to the Roblox icons, buttons hidden, quest list closes by itself
- [x] 2026-12-24: (seen by the owner on a phone) messages and panels no longer cover the middle of a phone screen, and the shop window fits it
- [x] 2026-12-24: lobby landmarks: a race arch, a shop stand that opens the shop, three trampolines and a lookout tower
- [x] 2026-12-24: friendly bot runners 🦊 🐸 🤖 fill a race up to 4 runners; beating them gives a place and a medal, but no extra cups, and they do not change the tornado level
- [x] 2026-12-24: close-call burst: once per race, when the tornado is about to catch a runner, a short speed burst (×1.25 for 2 seconds) and a "💨" message
- [x] 2026-12-24: a newcomer who left before finishing the tutorial sees it again on the next visit; the game decides by the saved "tutorial finished" mark, not by cups
- [x] 2026-12-24: (factory's own find, a text mistake) the Ukrainian pet line in the shop no longer says "в 5 рази", "в 6 рази", "в 8 рази" for the Baby dragon, the Ice dragon and the Unicorn; it now reads "швидкість росте ×N швидше" for every pet
- [x] 2026-12-23: (factory's own idea) Husky pet for 65 cups (×4), between the Bunny (40) and the Baby dragon (100), so the longest wait between two pets is shorter
- [x] 2026-12-22: (factory's own find, a bug) an unused shield is dropped the moment the player's own race ends (finish or caught), so the 🛡️ mark no longer stays on the screen in the lobby while friends are still running
- [x] 2026-12-21: (factory's own idea, evening out rewards) a runner who escapes also gets speed for the meters of the whole track, like a caught runner does, plus the finish bonus; before, on tornado levels 1 and 2 escaping gave less speed than being caught near the finish
- [x] 2026-12-20: (factory's own find, a bug) a player the tornado caught can train on a treadmill right after returning to the lobby; before, the treadmill gave nothing until the race was over for everyone
- [x] 2026-12-19: (factory's own find, a bug) a runner who already holds a shield no longer takes a second one from the track; before, it vanished for nothing and nobody else could get it
- [x] 2026-12-18: Ice dragon pet for 160 cups (×6), between the Baby dragon (100) and the Unicorn (250), so the price jump is no longer that big
- [x] 2026-12-18: English title and description for the game page, with Ukrainian versions, in `docs/STORE_PAGE.md`; the owner pastes them in Creator Hub
- [x] 2026-12-18: the game speaks English; Ukrainian stays for players whose Roblox language is Ukrainian (`src/Language.luau`)
- [x] 2026-12-17: Star trail for 35 cups (+30), pricier than the gold one, so there is something to save cups for after 20
