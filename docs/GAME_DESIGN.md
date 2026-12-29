# Game rules and balance

Always look up the exact numbers in [`src/Config.luau`](../src/Config.luau). This file explains what they mean and why.

## Game loop

```
train on the treadmill → escape the tornado → get cups and speed
        ↑                                              ↓
   stronger tornado  ←  buy trails, pets, worlds
```

The server repeats forever: a 20-second intermission in the lobby, then a race of up to 150 seconds.

## Speed

A player has **speed points** (⚡). Running speed is computed from them:

```
running speed = 16 + 7 × points^0.29 + trail boost     (at most 400)
```

The first points give a lot, later ones less and less. For example, 1,000 points give a running speed of about 68, and a million about 400.

Where points come from:

| Action | How many |
| --- | --- |
| Standing on a treadmill | 20 every half second |
| Just running | 1 every half second |
| Being caught by the tornado | 1 for every 20 studs you managed to run |
| Reaching the finish | 80 × tornado level, plus 200 for the meters of the whole track |
| Daily reward | 300 × days in a row (up to 7) |

All of this is multiplied by the **gain multiplier**:

```
(1 + 0.1 × all cups ever earned) × (1 + rebirths) × pet multiplier
```

It counts every cup the player has ever earned, even spent ones.

## Rhythm training

Every second and a half a beat sounds on the treadmill. Press **E** or the button on time (you may be off by 0.28 seconds), and the combo grows by 1, up to 5. Each combo level adds 40% to the gain, so a full combo gives ×3.

Press off the beat, step off the treadmill or miss several beats, and the combo is lost. Pressing nonstop does not help: the server accepts one press per beat.

## Race

- The track is 4000 studs long and 90 wide. Every 150 studs there are two heavy obstacles, and every 80 studs one or two light things: smash them, jump over them or run around.
- The tornado appears 120 studs behind and speeds up over 10 seconds.
- Whoever gets into the tornado is tossed and returns to the lobby. There they can train on a treadmill right away, while the others are still running.
- Whoever was standing on a treadmill when the countdown ended skips the race.
- Once per race, when the tornado is less than 30 studs from catching a runner, the runner gets a speed burst by itself: running ×1.25 for 2 seconds. It is weaker than a speed boost from the track and does not start while a boost or a slowdown is on.

### Hitting obstacles

Crates, rocks, ice blocks and cars on the road are not walls. A runner who hits one sends it flying, does a funny somersault with stars over the head and runs on after 0.6 seconds. For one more second the next obstacle does not knock them down. Jumping over works as before, and a shield saves from the fall.

**Light things** are there for fun: cardboard boxes, bowling pins, hay, watermelons, barrels, pots, cacti, snowmen, presents, traffic cones and trash bins, a different set for each theme. They fall to pieces on impact, do not knock the runner down and do not spend a gem charge or a shield.

Flying obstacles push nobody: they are drawn by each device and do not take part in the physics.

### Gems of power

A gem changes what happens to heavy obstacles. Gems stand on the track in rows of three different ones, 120, 1500 and 2850 studs after the start, each row halfway between two rows of heavy obstacles, so no crate stands right in front of a gem. Run through one: it works for the next 3 heavy obstacles, and the runner does not fall. Only one gem can be taken from a row, and a new one replaces the old. Small stones of the same color circle around the runner, one for each hit left. The hits last until the end of the race.

| Gem | Sign | What the obstacle does |
| --- | --- | --- |
| Strength, red | 💪 | A flaming fist sends it over the horizon |
| Jelly, green | 🐸 | Becomes a jelly trampoline and throws the runner about 23 studs up with a double somersault, without losing speed |
| Ice, blue | ❄️ | Freezes, slides 230 studs ahead and knocks down everything in its lane |
| Gravity, purple | 🎈 | Floats up into a tiny space with planets and disappears |
| Magic, yellow | 🐔 | Turns into five chickens that run along for a while |
| Rainbow | 🌈 | One of the five powers, a different one each time, under a rainbow |

### Bot runners

When fewer than 4 players run, the race is filled up to 4 with bot runners: simple figures with a 🦊, 🐸 or 🤖 above the head. A child alone on a server has someone to beat.

- A bot runs at a share of the average running speed of the players in this race: 🦊 0.94, 🐸 0.82, 🤖 1.06. It jumps over obstacles by itself.
- Bots take nothing from players: no pickups, no cups, and they do not change the tornado level.
- The tornado tosses a bot it catches, like the trees and houses.
- Bots take places at the finish, so a player who beats them sees a place and a medal. The extra cups for first place still need at least two players.

### Ghost of your best run

After the first escape a see-through light blue figure runs next to the player in every race, exactly as fast as their fastest escape on average. The sign above it shows that time. Only the player sees their own ghost.

- It runs through everything and takes nothing. Beating it gives a "New record" message and a faster ghost next time, but no cups: a growing child beats it often, so cups would add up too fast.
- A rebirth clears the record, because speed starts from zero.

### Your best run

For a player who has not escaped yet, the goal is to get further than last time. The game remembers the furthest point the tornado caught them at, in meters from the start, and saves it between visits.

- Before each race a message says "🚩 Your best run: 850 m. Beat it!", and a 🚩 on the race bar at the top of the screen marks that spot next to the tornado, the runner and the finish.
- Caught further than ever: a "⭐ New best run" message, and a ⭐ next to the distance in the results table. The first race only sets the mark. No cups or speed are given for it: the speed for the meters is already the reward.
- After the first escape the best run is the whole track, so the message and the flag are gone; from then on the goal is the ghost with the best time.
- A rebirth clears it together with the time record. A runner who resets their character or falls off the track sets no mark.

### Tornado

| | Formula | Level 1 | Level 5 |
| --- | --- | --- | --- |
| Starting speed | 20 + 3 × level | 23 | 35 |
| Top speed | 60 + 18 × level | 78 | 150 |

The level is shared by the whole server. It goes up by 1 when at least half the runners escaped, and down by 1 when nobody did.

### Tornado hats

The stronger the tornado, the sillier it looks. Whoever escapes it gets the same hat for good and wears it at once. The Trophies tab of the shop puts a hat on or takes it off. Hats give no speed.

| Hat | From tornado level |
| --- | --- |
| Sunglasses | 3 |
| Pirate hat (the tornado keeps the sunglasses on) | 5 |
| Royal crown (the tornado keeps the sunglasses on) | 10 |

### Finish reward

- Cups: as many as the tornado level. Twice as many in a golden race.
- First place gets one and a half times as many cups, if at least two players ran. Bots do not count for this.
- One more cup if a Roblox friend is on the same server, for both of them. They do not have to run in the same race. The reward is for playing together, not for sending an invite.
- Speed: 80 × tornado level, plus 1 for every 20 studs of the track (200 for the whole track), the same rate a caught runner gets. So escaping never gives less speed than being caught.

### Results table

When the race is over, everyone who ran sees a small table in the lobby for 9 seconds: place, name, time (or the distance for those who did not finish) and cups. Bots are in it too. First come those who finished, then the rest by distance. The player's own row is highlighted, and a new record has a ⭐. If the player is below fifth place, their row is shown last with its real place. On a phone the table stands at the left under the buttons.

### Track pickups

| Pickup | Where | What it gives |
| --- | --- | --- |
| Speed boost | 22 of them, every 170 studs on one of three lanes | Running ×1.6 for 2.5 seconds. Each player takes each one once |
| Shield | 7 of them | Saves you from one hit by lightning, a rock or a twister. Goes to whoever gets there first. A runner who already holds a shield does not take another one: it stays for those behind |
| Cup | 3 at the edges of the track | +1 cup. Goes to whoever gets there first |

A pickup is never put where a heavy obstacle stands (a crate, a rock, an ice block or a car closer than 10 studs sideways and 14 along the track): a boost or a shield takes another lane, a cup another spot. Light things do not count: they do not knock a runner down.

An unused shield disappears as soon as your own race is over: at the finish, when the tornado catches you, or when you reset your character in the middle of a race. It is not carried into the lobby. Unused gem charges go the same way.

### Events

A race may get one event:

| Event, as the game shows it | What happens |
| --- | --- |
| ⚡ Lightning: stay out of the red circles | Lightning strikes the red circles. If it hits you, you slow down |
| 💨 Side wind | Gusts push you sideways |
| ☄️ Rocks falling from the sky | Rocks fall around you |
| 🌪️ Little twisters on the road | They cross the track and slow you down |
| 🌫️ Thick fog | Hard to see |
| ✨ Golden race: cups ×2 | Twice as many cups |

A slowed player runs at 0.35 of their speed for a few seconds.

### Track themes

The meadow is always there. Desert, winter and city appear once someone on the server has bought that world.

## Shop

Opens with the shop button or the **B** key. Everything is bought with cups.

**Trails** add to running speed:

| Trail | Price | Boost |
| --- | --- | --- |
| White | 1 | +2 |
| Fire | 3 | +4 |
| Ice | 5 | +7 |
| Toxic | 8 | +10 |
| Rainbow | 12 | +15 |
| Gold | 20 | +22 |
| Star | 35 | +30 |
| Candy | 60 | +40 |

**Pets** multiply speed gain:

| Pet | Price | Multiplier |
| --- | --- | --- |
| Puppy | 5 | ×1.5 |
| Kitty | 15 | ×2 |
| Bunny | 40 | ×3 |
| Husky | 65 | ×4 |
| Baby dragon | 100 | ×5 |
| Ice dragon | 160 | ×6 |
| Unicorn | 250 | ×8 |

**Worlds** unlock stronger treadmills in the lobby and their own track theme:

| World | Price | Treadmill |
| --- | --- | --- |
| Desert | 10 | ×3 |
| Winter | 40 | ×8 |
| City | 120 | ×20 |

**Trophies** are golden statues in the lobby for players who already have everything. They give no speed and no multiplier, only fame:

| Trophy | Price |
| --- | --- |
| Golden cup | 300 |
| Golden tornado | 600 |
| Golden crown | 1200 |

**Rebirth** resets speed points but permanently adds +100% to the gain. The first one needs 100,000 points, the second 200,000, and so on. Cups and purchases stay.

## Every day

- **Daily reward.** For the first visit of the day: cups and speed. The more days in a row, the bigger it is (up to 7 days).
- **Gifts for playing.** Three a day: after 5 minutes in the game, 5 more and 5 more. They hold 1, 2 and 3 cups. The count of opened gifts is kept until the next day; the timer starts again on every visit. There are only three on purpose: the game should not reward a child for sitting in it for long.
- **Gifts window.** The 🎁 button shows the time to the next gift and turns gold when it is ready. The window has the seven-day calendar, the three gifts and a button to invite a friend. The invite window is Roblox's own; a player who may not send invites does not see the button.
- **Daily quests.** Three of six quests. 2 cups for each, 3 more for all three.

| Quest, as the game shows it | Goal |
| --- | --- |
| Escape the tornado 2 times | 2 times |
| Run 6000 m in races | 6000 m |
| Train on a treadmill for 60 s | 60 s |
| Grab 8 pickups in races | 8 |
| Get a x3 combo on a treadmill | 1 time |
| Escape in a race with an event | 1 time |

## Sticker album

The 📒 button opens an album of 20 stickers. Each one is earned once and stays forever. A sticker the player does not have yet is pale; a tap shows how to get it. A full row of four gives 5 cups, so the whole album gives 25.

| Row | Stickers |
| --- | --- |
| First steps | Train, run in a race, escape, buy something |
| Track | Speed boost, shield, block a hit with a shield, cup on the track |
| Events | Escape in lightning, wind, falling rocks, little twisters |
| Themes | Escape on the Meadow, Desert, Winter, City |
| Champion | x3 combo, 1st place (bots count as rivals), level 5 tornado, rebirth |

Players from before the album get the shop and rebirth stickers at once, if they have earned them.

## Newcomer tutorial

A newcomer is someone who has not finished the tutorial. A child who leaves in the middle of it sees it again from the first step on the next visit. Cups do not count as "already played": the daily reward gives one on the very first visit. (Saves made before the tutorial existed have no such mark; there a player with cups, a rebirth or 1,000 speed points is not a newcomer.) Four steps guide them:

1. Go to a treadmill (an arrow and a label show which one).
2. Stand on it for 6 seconds.
3. Escape in a race. The step counts even if the tornado caught you.
4. A tip about the shop. It disappears by itself after 14 seconds.

The cross button hides the tutorial until the end of this visit.

## Look

A bright cartoon: a sunny day, saturated colours, soft shadows, white clouds. Each track theme has its own ground, road and air colours. While the tornado is on the map the sky clouds over and the colours cool down a little, but it never gets dark or scary. New objects should follow this look.

## Lobby

Something to do and look at while waiting for the race. None of it gives speed or cups, so training stays the way to grow.

- **Race arch.** Shows where the track is. Nobody has to walk through it: the race takes players to the start by itself, and the sign says so.
- **Shop stand.** A button next to the counter opens the shop, the same one as the 🛒 button and the **B** key.
- **Three trampolines.** They throw the player about 18 studs up.
- **Lookout tower.** Rainbow steps lead to a platform with a view of the track.
- **Trophy plaza.** Three statues. While nobody on the server owns a trophy, its statue is grey and see-through and the sign shows the price. When someone does, it turns golden and the sign shows the names of up to three owners who are on the server now.

## Leaderboard

The lobby has a board of the players with the most cups earned.

## Ideas not done yet

The list lives in [IDEAS.md](../IDEAS.md), under "Big ideas".
