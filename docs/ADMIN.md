# Admin commands

Commands are typed in the game chat. They work only for admins. An admin has a 👑 admin badge above their head.

A command can start with `/` or with `;`:

```
/speed 500
;speed 500
```

## Player commands

Without a name, a command acts on the admin. To make it act on someone else, add their name at the end.

| Command | What it does |
| --- | --- |
| `/admin` | Shows the command list |
| `/fly` | Turns flying on and off: WASD flies where the camera looks, Space goes up, Ctrl down |
| `/speed 500` | Sets speed points |
| `/cups 10` | Adds cups |
| `/jump 120` | Sets jump power (up to 500) |
| `/tp finish` | Teleport: `finish`, `start` or `lobby` |

Who to name instead of a name:

| Word | Who it targets |
| --- | --- |
| a name or its beginning | One player. Both the name and the display name work. `@` is allowed |
| `all`, `всі` | Everyone on the server |
| `others`, `інші` | Everyone except the admin |
| `me`, `я` | The admin |

```
/speed 500 Petro
/fly Petro
/cups 10 all
/tp lobby others
```

If the beginning of a name matches several players, the game lists them and asks you to be more precise. The word order can be mixed up: `/speed Petro 500` works too.

## Server commands

| Command | What it does |
| --- | --- |
| `/level 3` | Sets the tornado level (1 to 100) |
| `/event lightning` | Event for the next races: `lightning`, `wind`, `debris`, `twister`, `fog`, `golden`, `none`. To go back to random ones: `random` |
| `/theme winter` | Track for the next races: `meadow`, `desert`, `winter`, `city`. To go back to a random one: `random` |

Replies come in English. Events and themes can also be typed in Ukrainian: `гроза`, `вітер`, `каміння`, `смерч`, `туман`, `золото`, `нічого`, `випадково`, `луг`, `пустеля`, `зима`, `місто`.

The event and the theme stay until the admin resets them or the server shuts down.

## How to add an admin

Admins are defined by the UserId list in [`src/Admin.server.luau`](../src/Admin.server.luau):

```lua
local EXTRA_ADMINS = { 9224384879, 5359084825 }
```

1. Find the player's UserId: it is the number in the address of their profile on roblox.com.
2. Add the number to the list, separated by a comma.
3. Build and publish the game.

The game owner does not become an admin automatically: their UserId has to be on the list too. A username does not work, because it can be changed, while the UserId stays the same.

## Why this exists

Admin commands are for testing the game and playing around with friends without breaking the balance for everyone. We do not change the numbers in `Config.luau` for "I want a million speed".

## Testing

The self-test runs the commands through a test hook, because Studio has no chat. A person checks them in the real game chat.
