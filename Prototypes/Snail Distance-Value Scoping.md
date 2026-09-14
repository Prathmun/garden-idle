# Snail Distance-Value — Scoping Note

Scope assessment for the upgrade where pollen becomes more valuable the farther the snail carries it. Design intent (from V2+ / playtest-3): optimal play should spread the garden out and make the snail take real journeys — "optimal play = pretty garden."

**Verdict: small build, medium tune.** The mechanic itself is ~25–35 lines across 4 files with no architectural changes. The upgrade system is fully data-driven, so a new entry in `UPGRADES` gets shop rendering, cost scaling, gating, and save persistence for free. The real work is the value formula tuning and the on-snail visual communication — which is exactly what the shell/tumble prototypes explore.

## How the code receives it

- `Snail.pickUp()` already has the moment where a pollen becomes `carried` — stamp the pickup position there (2 lines).
- `Snail.deposit()` already iterates each carried pollen calling `addPollen(1, 'snail')` — swap the `1` for a computed value (a few lines).
- `economy.js` — add a `snail_value` entry to `UPGRADES` with `requires: 'snail'` (hidden until snail hired, like speed/pouch), plus a `getSnailPollenValue(distance)` helper.
- `config.js` — two dials: per-level multiplier rate, max multiplier cap.
- `save.js` — **no changes.** `state.upgrades` persists as a dict; unknown keys cost nothing, no version bump needed. (Carried pollen isn't saved — only grounded/falling — so mid-carry value is lost on reload. Pre-existing behavior.
- `Snail.render()` — already has a carried-pollen indicator (gold dot above shell). This is the hook the tumble-animation prototypes replace.

## Decisions needed (your call)

1. **What is "distance"?** Recommendation: **straight-line distance from pickup point to the pollen box**, stamped at pickup. It's deterministic, placement-based, and directly rewards planting far from the box — the design goal. The alternative (odometer of actual path traveled) interacts badly with Snail Speed (faster snail ≠ different path, but wander patterns would inflate value) and rewards nothing the player controls.
2. **Formula.** Recommendation: `value = 1 + level × RATE × (d / CANVAS_W)`, summed per carried pollen, `Math.round` at deposit (bank is integer). With RATE = 1, a level-3 upgrade and a far-corner pickup (~870px) yields ~3.7× — feels meaningful without breaking the economy.
3. **Cost curve.** Recommendation: `logCost` (like beetle sub-upgrades — linear benefit, log2 cost). The V2+ balance note already flags snail sub-upgrades as too expensive early; don't repeat that with the default 1.8× exponential.
4. **Pouch interaction.** Each pollen keeps its own pickup distance; sum individually at deposit. Pouch and distance-value multiply naturally — big pouch + long hauls = jackpot deliveries, which is the fantasy. No special-casing needed.

## Risks / notes

- **Fractional pollen:** round per-deposit, not per-pollen, so small values don't vanish to 0× rounding. (Confirmed)
- **Prestige:** wiped with all other upgrades by `doPrestige()` clearing `state.upgrades`. Correct by default. (Confirmed)
- **The tell is load-bearing:** without a visible "the snail is hauling something valuable" signal, the upgrade is invisible — a number that gets bigger off-screen. The shell/tumble prototypes (this folder) are the design work for that signal. - I'm considering having the pack show the pollen literally stacking on top of the snail and wobbling, and then the snail itself changing color/swirl cadence as it charges up.
- **Shop copy:** `effect` text should express the idea in one line, e.g. `lvl => '+${lvl}× value over a full-field haul'`. (Confirmed)

## Effort

| Piece | Size |
|---|---|
| Core mechanic (stamp, compute, upgrade entry, dials) | ~30 lines, one sitting |
| Value/cost tuning | a playtest loop or two |
| Visual tell on the snail | the larger half — see prototypes |

## Charge Model — settled (2026-08-24 review)

Supersedes "Decisions needed" above. The stamped-distance multiplier is out (could return as a separate upgrade someday); the snail now **charges up as he travels**, indirectly incentivizing far-edge journeys.

**Accrual: distance-stepped, not time-based.** Every `STEP_PX` pixels the snail actually walks since his last deposit = one charge step, capped at max charge. Time-based accrual was rejected because charge would build while he idles at the box, decoupling charge from journeys and killing the spread incentive. Distance-stepping also turns Snail Speed into a clean synergy (walks the meter up faster) instead of an exploit.

**Charge is snail-level, not per-pollen.** One meter, one tell. Deposit pays `pack × (1 + steps × stepValue)`, rounded at deposit; charge resets to 0.

**Numbers:** stepValue starts at 0.1 (deliberately small). Two upgrades — **max charge** (raises the step cap) and **charge effectiveness** (raises stepValue) — both exponential cost. Pack proposed as linear cost to complement (also answers the existing "pouch too expensive early" balance note).

**Return rule:** the snail heads home when the pack is full, OR when charge crosses the return threshold *and* he's carrying at least one grain. The carrying-≥1 clause keeps pack and charge upgrades from fighting (he never walks home empty-handed at max charge).

**Return threshold as buyable UI element:** default is "at max charge," but the threshold itself could be a purchasable control the player adjusts — lower it for frequent small deposits, raise it for jackpot hauls. Gives the player agency and means we only need to ship a good default, not find the one right number.

**Two-channel tell** (from the note above, now settled): wobbling pollen stack on his back = pack contents; shell tumble/shimmer cadence = charge meter. Both run live in `distance-value-sandbox.html`, which now implements this whole model with every number above as a dial.

**Open fork (found in sandbox): does the homeward leg charge?** If the walk back to the box also accrues charge, far pickups arrive hot — distance-to-box matters again for free, but the return threshold stops mapping cleanly to the deposit multiplier (a 50% threshold still paid ×max in testing, because the trip home topped him off). If charge freezes when he turns for home, the threshold dial becomes exact and predictable. Both behaviors are a toggle in the sandbox ("charge on homeward leg") — feel them and pick.
