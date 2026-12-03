# Garden Idle in Godot

The browser game in the repo root, rebuilt in Godot 4 so it can be exported as a program and shared as a download. Each script names the JS file it was ported from. Up to 1.1.1 the two played the same. From 1.2 new work lands here first, so this version has rules the browser game doesn't (see `Garden Idle v 1.2.md` in the repo root).

## Open and play

1. Install Godot 4.4 (the standard build, not .NET).
2. In the project manager, choose Import and pick `godot/project.godot`.
3. Press F5 to play.

Keys are the same as the browser game: D toggles the debug panel, Ctrl+R resets the save (with a confirm).

The save is a JSON file in the game's data folder (`user://garden-idle-save.json`), version 7. A save from before 1.2 is copied aside, untouched, to `garden-idle-save.pre-1.2.json`, and the game starts a fresh 1.2 run. Browser saves live in the browser's storage, so they don't carry over. The game also saves when the window closes.

The data folder is:

- Windows: `%APPDATA%\Garden Idle\`
- macOS: `~/Library/Application Support/Garden Idle/`
- Linux: `~/.local/share/Garden Idle/`

## Playtest logs

Every time the game starts it writes a new file to `playtests/` in the data folder, named like `playtest_2026-12-02_21-46-31.jsonl`. Testers attach that file to their email. There's nothing to turn on.

Each line is one JSON object with `t` (seconds since the game started) and `ev` (what happened): clicks and what they hit, plantings, purchases, snail deliveries, AFID spawns, bites and kills, every pollen earned or spent, and a snapshot every 15 seconds of pollen, pollen per minute, every plant, the snail, AFIDs, grass and upgrade levels. The full list is at the top of `scripts/game_log.gd`. Lines are written to disk as they happen, so a crash doesn't lose the log. A busy hour comes to about 1 MB.

Godot writes its own engine log to `logs/` in the same folder; it's handy if something crashes.

## Export a program

Project, then Export, then add a preset for Windows (or macOS, Linux). Godot will offer to download the export templates the first time. Export to a folder named `export/` here; it's ignored by git.

## Tests

From the repo root:

```
godot --headless --path godot res://tests/test_runner.tscn
```

It exits 0 when everything passes. It runs the JS tests from `tests/`, ported, plus:

- the 1.2 rules: costs on the 1.2 curve, the Petal Count text, the hidden snail and beetle, Blue Petals and Blue Pollen Value, Chain Lightning and its upgrades, clicks on maturing flowers, and the run ending at 1,000 pollen;
- save round trips, and setting aside a save from before 1.2;
- a bot that plays 15 simulated minutes and must earn pollen and buy upgrades (it also logs, to check the log's size; add `-- --keep-log` to keep its log for a look);
- the playtest log: every event type, flushing, and snapshot timing.

The costs and shop text used to be checked against the JS game. They differ from 1.2 on, so the tests now check the 1.2 numbers directly.

## How the code maps

- `scripts/config.gd`, `economy.gd`, `click_rules.gd`, `spacing.gd`, `spawner.gd`, `effects.gd`, `save_game.gd`: the game rules, one per JS module.
- `scripts/entities/`: one class per thing on the field, each with `update(dt)` and `render(pen)`.
- `scripts/pen.gd`: a small stand-in for the canvas 2D calls the JS art uses (ellipses, arcs, curves, glows), so the drawing code reads almost line for line like the JS.
- `scripts/renderer.gd`, `field.gd`: draw order. Everything on the field is drawn by one node, sorted by depth.
- `scripts/main.gd`, `shop.gd`: game loop, input, debug panel and the shop sidebar.
- `scripts/chain.gd`: chain lightning (1.2): picking targets, hops and the charge.
- `scripts/game_log.gd`: the playtest log.

## Comparing screenshots

`tools/` draws one fixed garden scene in both versions:

- `python3 godot/tools/make_showcase.py` writes `tools/showcase.json`.
- `godot --path godot res://tools/showcase.tscn -- --shot=godot.png [--shop]` saves the Godot picture (needs a display; use `xvfb-run` on a server).
- `node godot/tools/js_showcase.mjs js.png js-ambassador.png` draws the same scene with the JS render code (needs `@napi-rs/canvas`; see the file header).
