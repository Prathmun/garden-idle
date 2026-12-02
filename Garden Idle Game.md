# Garden Idle Game

A browser-based idle game where you grow a daisy garden, defend against AFIDs (Artificial Flower Inevitable Destroyers), and build a pollen economy. Canvas-rendered, no dependencies.

**Status:** V1 complete (2026-04-26). Retrospective: kept in the private archive. Future work: `Garden Idle V2+.md`.

This document is the durable design reference for the V1 build — architecture, progression rules, prestige semantics, art identity. The task list and active build scaffolding have been retired; what remains describes the artifact as it stands.
[[Design Philosophy]]
## Architecture

- Multi-file ES module structure (index.html + js/ + js/entities/), split from original single-file prototype
- Canvas rendering (960x640 fixed aspect, CSS-scaled)
- `CONFIG` object for all tunable dials
- Entity classes with `update(dt)` / `render(ctx)` convention
- Click priority stack: pollen > aphid > petal > growing flower > sky
- localStorage persistence (save v5)
- Python http.server for local dev (port 8765)

## Current State

Core loop is functional: planting, growing, pollen economy, aphid defense, upgrades, snail auto-collect, dung beetle auto-defense. Shop sidebar overlays with auto-hide tab. Visual feedback on clicks (bounce, flash). Working on [[Garden Idle V1.1]]

### What Works
- Flower lifecycle: seed drop > growing (small bud, 2 HP) > maturing (petals grow from bud with ease-out) > mature > petal drop > dying
- Growing flowers have 2 HP, die without completing growth animation
- Pollen: falling (clickable, bounces) > grounded (clickable, bounces) > bounce > fly to box
- Grass: ambient rescue. One tuft spawns at a time with a min-radius exclusion against existing grass, cap is geometric. Clicking a mature tuft emits a single pollen with a small ballistic pop (~1/3 the collection-bounce impulse). Player starts with 0 pollen — grass is the first teacher.
- Aphid cycle: timer-based spawning, HP 1-4 (capped), 10 bites per aphid
- Aphids stick to their target flower until it dies or they're full
- Dung beetle: purchasable upgrade, patrols garden, hunts AFIDs on contact. Damage and speed upgradeable (linear benefit, log2 cost)
- Snail: purchasable upgrade, gated sub-upgrades (speed, pouch), 200ms polling, full-field detect range
- Shop: overlay sidebar, auto-hides after 1s, slow 3.2s slide-out, hover tab to reopen, 0.4s snap-in
- Cursor changes to pointer over clickable entities
- Flash effects: red on aphid hit (body-shaped), white glow on pollen click

## Progression Architecture

Player controls the pace. Threat escalates through purchases, not passively.

**Economy:**
- Seeds cost pollen to plant (click sky = spend pollen)
- Garden Plots upgrade limits concurrent plants/seeds. Starts at 1. Linear pricing.
- Early game is deliberate: grow 1 flower > collect pollen > spend to plant next

**AFID Frequency (tied to Garden Plots level):**
- Plots 1-4: No AFIDs. Peaceful garden.
- Plot 5: AFIDs arrive, 1/60s
- Plot 10: 1/30s
- Plot 15: 1/20s
- Plot 30: 1/12s
- Threat is permanent once triggered. Player needs auto-defense before it overwhelms manual clicking.

**AFID HP (tied to Petal Count upgrade level):**
- HP = 1 + petalCountLevel, capped at 4
- Tooltip: "Better nutrition makes them stronger"
- Two independent scaling axes: frequency (plots) and toughness (petals)

## Prestige Direction

Prestige changes the rules, not just the numbers. Each prestige tier introduces a new terrain with different rules — mechanics that worked before don't work the same way. Sometimes a new helper bug arrives as an additional interactive system.

*Superseded Dec 2026: see Intents, Currencies and Prestige in [[Design Philosophy]]. New rules still come mostly from prestige, now through the favor tree, with multipliers there as support.*

Linear progression first. Branching (player chooses terrain) only if the quantity of prestige types warrants it.

### First Prestige (V1, implemented)

**Trigger:** shop upgrade visible once plot count ≥ 5 (the same beat AFIDs arrive — the game gets dangerous and the prestige unlock shows up at the same time). Cost `PRESTIGE_COST_BASE × (n+1)²` pollen, where n is current prestige count.

**The mechanical twist:** seed-drop-on-flower-death.
- Pre-prestige, flowers do not self-propagate at all. All seeds come from the player clicking sky with pollen. The old periodic `seed_chance` upgrade was removed — that's what prestige unlocks.
- Post-first-prestige, any flower losing its final petal rolls against `getSeedDropChance()`. Base 5%, +2% per additional prestige level. Cause doesn't matter (natural petal drop or AFID kill both qualify — enemies aren't a dominant part of the game's landscape, so keeping the rule blanket is simpler).

**Visible marker:** flower centers shift from gold to blue post-first-prestige. Captured at construction so existing flowers don't recolor mid-life (they die in the reset anyway).

**Reset scope:** pollen bank, upgrades, shop revealed state, every entity (flowers, seeds, pollen, AFIDs, snails, beetles, grass, debris). The grass spawn timer is primed so the first fresh grass appears on the next tick rather than after the full 18s interval.

**Persists:** prestige counter, `totalPollenEarned`, `afidKills`, settings.

## Grass Direction

Ambient rescue, not safety net. Grass exists to prevent softlock (no flowers + no pollen → no seed → stuck) by giving the player a slow, reliable floor of single-pollen clicks. It also teaches: the starting budget is zero, so the very first thing a player does is watch a grass tuft grow and click it for their first pollen. "Click green things" becomes the core vocabulary before flowers are even introduced.

**Density is geometric, not numeric.** Spawns attempt a random position on the ground and reject if within `GRASS_MIN_RADIUS` of any existing grass. The cap falls out of area ÷ exclusion zone, so adding larger terrain at prestige would scale it automatically.

**Tuning dials** (`config.js`):
- `GRASS_SPAWN_INTERVAL` — ms between spawn attempts
- `GRASS_MIN_RADIUS` — exclusion radius, the main density lever
- `GRASS_GROW_TIME` — [min, max] ms from spawn to mature
- `GRASS_HEIGHT` — [min, max] px visual height
- `GRASS_HITBOX_W` — click width
- `GRASS_X_MARGIN_LEFT`/`RIGHT` — keep grass clear of the pollen box and canvas edges
- `STARTING_POLLEN` now 0 — grass is the first source

**Click behavior:** mature-only (seeing the grass grow is part of the experience). Click emits one `Pollen` with `opts.emit: true`, giving it a small upward impulse + horizontal drift (~1/3 of the collection bounce). The grass dies; a new one eventually spawns elsewhere.

## Defense Direction

Automated defenses are a necessity, not a luxury — threat is permanent once purchased. Dung beetle is the first auto-defense. Future defenses may unlock through different resource paths (prestige, new currencies, etc.).

## AFID Identity

- **A**rtificial **F**lower **I**nevitable **D**estroyer
- Mechanical, not organic. Rust/orange color palette with rivets, angular jointed legs, sensor antennae.
- Body: `#c45c2c` (burnt orange), Stroke: `#8b3a1a` (dark rust), Legs: `#6b2a12` (deep brown-red)
- Death animation: spark-and-collapse, not splat

## Session & Playtest Notes

Build sessions and playtest records live in `Sessions/`. See those files for detailed per-session history.
[[playtest-3_2026-04-25]]
[[playtest-2_2026-04-23]]
[[playtest-1_2026-03-19]]
[[session-5_2026-03-14]]
[[session-4_2026-03-14]]
[[session-3_2026-03-10]]
[[session-2_2026-03-10]]
[[session-1_2026-03-10]]

## Future
[[Garden Idle V2+]]