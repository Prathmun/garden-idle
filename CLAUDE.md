# Garden Idle: guide for agents

A browser idle game in plain JavaScript (ES modules) and canvas, with no build step and no dependencies. The design notes live in this repo next to the code, and they're the spec.

## Run and test

- **Play:** `python -m http.server 8765` from the repo root, then open <http://localhost:8765>. Modules won't load from `file://`.
- **Test:** `npm test` (Node 22+, no installs). The game logic modules don't touch the DOM when imported, so the tests run in plain Node. Run them before and after every change.
- **Add tests** for any rule you change or add, in `tests/*.test.js`. `tests/helpers.js` has `resetState()` and `groundPollen()`.
- Visual work (layering, effects, the shop slide) can't be fully checked headless. Say what you couldn't verify.
- **Debug panel:** press D in game to see snail pack, charge and garden health. Ctrl+R resets the save.

## Code map

- `js/config.js`: tuning dials. Upgrade costs and text are in `UPGRADES` in `js/economy.js`, not config.
- `js/economy.js`: pollen bank, upgrades, prestige. Pollen is kept to one decimal: always go through `addPollen`/`spendPollen`, and use `formatPollen` for display.
- `js/input.js`: `pickClickTarget(x, y)` is the single click-priority order (AFIDs, petals, pollen, growing flowers, grass, sky). Clicks and the hover cursor both use it.
- `js/renderer.js`: draw order. The pollen box and effects draw last, on top of everything.
- `js/effects.js`: short visual effects (the snail turn-in crit).
- `js/entities/`: one class per thing on the field, each with `update(dt)` and `render(ctx)`.
- `js/main.js`, `js/shop.js`, `index.html`: game loop, shop UI, page and CSS.
- `godot/`: the Godot 4 port (a desktop build to share as a download). It mirrors the JS file by file. From 1.2 new work lands in Godot first, and the JS game stays at 1.1.1. See `godot/README.md`.

## Rules

- **Saves must keep loading.** Don't change the save format (`js/save.js`, version 6) without a migration.
- **No real names, places or outside file paths** in anything committed: code, notes, commit messages or PR text. Game characters (the snail name options, the Ladybug Court) are fine. Vault-routing notes like "routed from Journal" are fine.
- **Playtest notes are collected, not built,** unless the user asks for a specific one.
- **Quote the user's playtest words as written.** Fixing typos is fine in build docs.
- **Keep each file's existing line endings.** The repo has a mix of LF and CRLF, so don't convert a file you only touch a line of.
- Keep the snail unobtrusive: "The snail is going to be working in the background like the whole game so he can't be too obtrusive."

## Notes

- `Design Philosophy.md`: what the game is protecting (simple rules, emergent complexity, the cozy vista).
- `Garden Idle Game.md`: V1 design reference.
- `Garden Idle V1.1.md`, `Garden Idle v1.1.1.md`, `Garden Idle v 1.2.md`: per-version design and build docs. Each build doc has "Done when" and "Agent can test" lines, plus an "As built" section.
- `Garden Idle V2+.md`: the longer backlog.
- `Sessions/`: `playtest-N_date.md` (the user's playtest notes) and `session-N_date.md` (build session records).
- `Prototypes/`: standalone HTML sandboxes from design work.
- `CHANGELOG.md`: player-facing patch notes. Add an entry under "Unreleased" with each player-visible change.
- `[[Note name]]` links are Obsidian wikilinks to other notes in this repo, by file name.

## Workflow

- `main` is the current playable game. Work on a branch and open a PR into `main`.
- Commit messages: a short summary line, then what changed and why.
