# 0001. English as the source language, Ukrainian from a table in git

Date: 2026-12-18

## Status

Accepted

## Context

Every text in the game and on its Roblox page was Ukrainian, so only Ukrainian readers could play. The owner wants more players.

Roblox localization works from one source language. With English as the source, Roblox translates the game and its page automatically into its supported languages (Spanish, Portuguese, Russian, Polish, German and others). Ukrainian is not among the automatic languages, but it is a supported language for manual translations.

The son plays in Ukrainian, and Ukrainian is the language the family reads. The factory changes the game every night, often adding or renaming texts, so any translation that lives outside git drifts.

Two places used text as logic: the HUD parsed the countdown from the `Status` line, and scripts found `leaderstats` values by their Ukrainian names.

## Decision

- English is the source language of the game. Every player text in `src/` is English.
- Ukrainian rows live in `src/Language.luau`, one `{ English, Ukrainian }` pair per line. The client builds a `LocalizationTable` named `Ukrainian` from them at start (`HUD` and `Shop` require the module first), so Roblox shows Ukrainian to players whose Roblox language is Ukrainian.
- Messages with numbers or names are single format strings; their rows use `{1}` for numbers and `{1:translate}` for names that have their own rows.
- Code never reads display text: the round phase is in the `Phase` and `Seconds` attributes of `Status`, and `leaderstats` values are `Speed` and `Cups`.
- `tools/check.py` fails on Ukrainian left in code strings, on rows whose placeholders differ, on a text that fits two rows, on a phrase of several words without a row, and on Config names without a row. Admin command words in Ukrainian stay accepted as input.

## Consequences

- Automatic translation can be turned on in Creator Hub, and the page gets an English title and description (`docs/STORE_PAGE.md`).
- Every new or changed player text needs a Ukrainian row in the same change. The check enforces it for phrases of several words and for Config names; a one-word label relies on the rule in `docs/DEVELOPMENT.md`.
- The `Text` property of labels stays English on every client, so tests and code compare English.
- Ukrainian depends on the player's Roblox language: a Ukrainian child with an English account sees English.
- The table is built on each client, not on the server, so the cloud smoke test, which runs the server script, does not touch localization.
- Rejected: Ukrainian as the source (no automatic translation into other languages); a table uploaded by the owner in Creator Hub (lives outside git and drifts with nightly changes); our own translation layer in code (re-implements what Roblox already does for every label); a table built on the server (the cloud smoke test runs the server script, and the table would arrive at clients later than their first screens).
