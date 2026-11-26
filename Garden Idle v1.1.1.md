# Garden Idle 1.1.1 build doc

Nov 26, 2026 · drafted with a cloud agent, checked against the `v1.1` code and settled in session.

## What 1.1.1 is

1.1.1 is a patch on V1.1: five fixes, one snail feedback effect, and one economy change (snail payouts in decimals), all from playtest 4 (2026-09-20). It adds no new systems and changes no upgrade costs. The decimals are the one economy change: the snail's distance bonus now always pays, where before rounding often threw it away. Every decision is settled.

Each item has a **Done when** line and an **Agent can test** rating: Yes, Partly, or No.

## Decisions

1. **Starting range (F5).** Before any Homesick Heart level, the snail fetches only in the nearest band. Homesick Heart drops from 5 levels to 4, and level 4 reaches the far edge.
2. **First range upgrade feels weak (T1).** No direct change. Judge it in the next playtest. F5 and the decimals both change how it feels.
3. **Grind to the snail upgrades (T2).** No cost changes. Costs come after upgrade gating is designed.
4. **Click value upgrade (T3).** Moved to v1.2, beside the shop fix.
5. **Top snail bonus.** With 4 levels the charge caps at 4 bands, so the top bonus is ×1.8 before Homecoming Pride (was ×2.0). "1.8 is fine."
6. **Where the snail waits.** "He should hang by his house when there's nothing to do. It's where he feels safe!" His house is the pollen box.
7. **Click order (F3).** AFIDs, then petals, then pollen.
8. **Snail payouts in decimals.** Deposits pay pack × multiplier to one decimal, and the effect shows both the gain and the multiplier.

## Codebase context

Checked against the code on 2026-11-26.

- **Branch:** built on branch `v1.1.1`, cut from the tip of `v1.1` (a docs commit on top of the V1.1 code commit). `main` holds the pre-V1.1 baseline.
- **Run locally:** serve the game folder over HTTP, for example `python -m http.server 8765` from the game folder. Modules won't load from `file://`.
- **Files:** `index.html` (shop CSS), `js/shop.js`, `js/input.js`, `js/renderer.js`, `js/economy.js`, `js/config.js`, `js/main.js`, `js/entities/Snail.js`, plus a new `js/effects.js`.
- **Dials:** most tuning lives in `config.js`, but upgrade costs live in `UPGRADES` in `economy.js`. Homesick Heart costs 150, ×2.6 per level: the game charges **150 / 390 / 1015 / 2637** (float ceiling, so 1015, not 1014). Homecoming Pride costs 60, ×1.8 per level (60 / 108 / 195 / 350). Snail: 5 bands, +0.2× per band, +0.1 per Homecoming Pride level.
- **Bands:** a band is 172.5px. Bands are measured from the box centre (x = 57.5) to 40px short of the right edge, so "20% of the field" means pollen at x < 230.
- **Debug panel:** press D in game to see snail pack, charge and garden health.
- **Saves:** existing saves keep loading and the save format doesn't change. The pollen bank may now hold a decimal, which JSON already handles.

## Fixes

### F1. Shop hide animation

Playtest: "The shop doesn't actually slide to hiding it just slides farther into the letterbox or whatever, looks silly and creates some unintuitive interactions with the sliding out animation."

- **Cause:** `#game-container` doesn't clip, so a "hidden" shop sat beside the canvas. Hiding takes 3.2s, and during that time the sidebar covered the tab. Hovering the half-hidden sidebar didn't bring it back.
- **Build:** clip the container to the canvas. Hovering the sidebar while it slides away reopens it from wherever it is.
- **Done when:** hiding moves the shop fully out of view, and sliding it back out starts from that position with no jump or overlap.
- **Agent can test:** Partly. An agent can check the end position and that hide then show returns to the same state. Whether the motion looks right needs your eyes.

### F2. Pollen box on top

Playtest: "it's annoying to not be able to see the pollen amount in the box when you plant over it. the box should be at the highest layer."

- **Cause:** the box was drawn before every ground entity.
- **Build:** draw the box after the entities. Pollen flying into the box, and the snail at the box, now pass behind it.
- **Done when:** the box and its pollen count draw above plants, seeds and pollen.
- **Agent can test:** Yes, by checking draw order and a screenshot with a plant placed over the box.

### F3. Clicks reach plants before pollen

Playtest: "plants with petals clickable should be higher priority than the pollen behind it for what the click interacts with."

- **Cause:** pollen was checked first, then AFIDs, then petals. Pollen's hit area is generous (12px).
- **Build:** move the click target lookup into its own function, ordered AFIDs, petals, pollen, growing flowers, grass, sky. Clicks and the hover cursor both use it. AFIDs stay first so an AFID on a flower head can still be squished.
- **Side effect:** a petal drop spawns its pollen inside the flower head's hit area. That pollen can't be clicked until it falls clear, and clicking there drops another petal.
- **Done when:** a click on a spot where a plant with clickable petals overlaps pollen goes to the plant.
- **Agent can test:** Yes, once the lookup is its own function.

### F4. Homecoming Pride wording

Playtest: "upgrade text on homecoming pride is ambiguous. Per level of what? home coming pride, or flags crossed or what?"

- **Code:** each band crossed adds 0.2 + 0.1 × (Pride level) to the multiplier. The old text "×0.3 per band" read like a pay cut.
- **Build:** "+0.1× per band he crosses — each band +0.3× (was +0.2×)", with the numbers following the level.
- **Done when:** the text says what one level adds and what it adds to, and the numbers match the code.
- **Agent can test:** Partly. It can check the text matches the code. Whether a player reads it clearly needs a person.

### F5. Snail range limited from the start

Playtest: "Snail range should be limited from the start, not just once you upgrade him."

- **Build:** the snail fetches only pollen within (1 + Homesick Heart level) bands of the box centre. At the last level the limit is lifted, so level 4 reaches the true edge. Homesick Heart has 4 levels (new `SNAIL_RANGE_LEVELS` dial, separate from `SNAIL_BANDS`), costing 150 / 390 / 1015 / 2637. The text reads "(level + 1) × 20% of the garden".
- **Home:** he spawns at his house beside the box and walks back there when nothing is in range.
- **Old saves:** a save with Homesick Heart at level 5 keeps loading, keeps full range and keeps ×2.0.
- **Done when:** before any Homesick Heart level he fetches only pollen inside the starting range, each level extends it, and with nothing to do he waits at the box.
- **Agent can test:** Yes for the rule: place pollen inside and outside the range and check which he targets.

### D1. Snail payouts in decimals

- **Build:** a deposit pays pack × multiplier, rounded to one decimal. The bank and lifetime total are rounded to nearest (not down) to one decimal on every add and spend, which stops float drift. The box shows "47" or "47.6". Costs stay whole numbers.
- **Why nothing is lost:** per-band values are exact tenths and pack sizes are whole numbers, so the payout is always an exact number of tenths.
- **Done when:** a pack of 3 at ×1.4 pays 4.2, the bank never shows float junk, and old whole-number saves load as they are.
- **Agent can test:** Yes.

### C1. Snail turn-in crit effect

Playtest: "need some kind of crit effect to illustrate the snail is getting extra value when they turn in."

- **Rules:** fires on any deposit above ×1, which with D1 always means real extra pollen. Nothing plays at ×1. It plays at the box and grows with the bands crossed on that trip.
- **Constraint from V1.1:** "The snail is going to be working in the background like the whole game so he can't be too obtrusive." Keep it short and small.
- **Look:** a brief burst of shell-coloured sparks at the box, plus a floating "+1.2 ×1.4" (the gain, then the multiplier).
- **Done when:** a deposit above ×1 plays the effect scaled by bands crossed, and a ×1 deposit plays nothing.
- **Agent can test:** Partly. An agent can test when it fires and at what size. Whether it reads as a reward without being noisy needs a playtest.

## Tuning

These are how the snail economy felt in play, not specs. None can be judged by an agent.

### T1. First range upgrade feels weak

Playtest: "150pollen for the liike 20% actually feels pretty weak since I only had a carrying capacity of 3. Though there is an upgrade for that..."

- **What the numbers said:** with whole-number rounding, a pack of 3 at ×1.2 paid 4 instead of 3.6, and a pack of 1 got nothing extra from the first two levels (540 pollen). With D1, level 1 pays exactly +0.2 per grain carried.
- **Direction:** no change in 1.1.1. Judge it in the next playtest. F5 and D1 both change how it feels.

### T2. Grinding toward the snail upgrades is boring

Playtest: "I'm getting bored trying to scale up to the snail upgrades."

- **Direction:** no change in 1.1.1. Revisit after upgrade gating is designed. An older balance note agrees: "Snail pouch upgrades too expensive early, first delivery should feel exciting."
- **Watch for:** with F5, a fresh snail fetches only pollen at x < 230. Grass doesn't spawn left of x = 110, so he may sit at home a lot early on.

### T3. Clicking has no value upgrade

Playtest: "Feels kind of weird that the snail gets a value upgrade but we don't? The snail is very slow compared to clicking and is pretty expensive."

- **Direction:** moved to v1.2. "More pollen per click" is also an idea in V2+.

## Testing summary

| Item | Agent can test | Needs a person for |
|---|---|---|
| F2 Pollen box on top | Yes | Nothing |
| F3 Click priority | Yes | Nothing |
| F5 Starting range | Yes | Nothing |
| D1 Decimal payouts | Yes | Nothing |
| F1 Shop hide | Partly | Whether the motion looks right |
| F4 Homecoming Pride text | Partly | Whether players read it clearly |
| C1 Crit effect | Partly | Whether it feels rewarding but quiet |
| T1 to T3 Tuning | Not built in 1.1.1 | Judging them in the next playtest |

## Out of scope for 1.1.1

- Grass with no cap that crowds flowers: v1.2
- Upgrade shop UX (scrolling, everything at once, before/after numbers): v1.2
- Click value upgrade: v1.2
- AFID, prestige and box changes: v1.2
- Snail upgrade costs: after upgrade gating is designed
- Early-game readouts (10-pollen progress bar, plot counter): V2+ onboarding
- Wendall's fearful eyes: V2+ polish
- Click logging: a dev tool, built separately when wanted

## As built

**Status (2026-11-26):** built and agent-tested on branch `v1.1.1`. Not committed yet. **Next step: playtest 5.**

**What changed where**
- `index.html`: `#game-container` clips (`overflow: hidden`). (F1)
- `js/shop.js`: hovering the sidebar while it slides away reopens it. (F1)
- `js/renderer.js`: box drawn after all ground entities, then the turn-in effects. Box count uses `formatPollen`. (F2, D1, C1)
- `js/input.js`: new `pickClickTarget(x, y)` (pure lookup) and `handleClick(x, y)`. Clicks and the hover cursor share one order. (F3)
- `js/economy.js`: `roundPollen` and `formatPollen`; `addPollen`/`spendPollen` round to one decimal. Homesick Heart max level comes from `SNAIL_RANGE_LEVELS`, and its text shows range. New Homecoming Pride text. (F4, F5, D1)
- `js/config.js`: new dials `SNAIL_START_BANDS: 1`, `SNAIL_RANGE_LEVELS: 4`, `SNAIL_HOME_OFFSET: 18`. (F5)
- `js/entities/Snail.js`: `snailFetchRange()`, `SNAIL_HOME_X/Y`. He only targets pollen in range, walks home when idle and empty-handed, pays to one decimal, and triggers the crit. (F5, D1, C1)
- `js/main.js`: snail spawns at home, and effects update each frame.
- `js/effects.js` (new): `spawnTurnInCrit`, `critScale`, `updateEffects`, `renderEffects`. (C1)

**Test results:** all checks passed, run in the browser against the live modules.
- **D1:** 3 × 1.4 pays 4.2. A thousand +0.1 adds come out at exactly 100. 149.8 can't afford 150, while 149.9 + 0.1 can. The box shows "47" and "47.6", never float junk.
- **F5:**
  - At level 0 he takes pollen at x 220 and ignores x 240 (edge at x 230). Level 1 takes 400 and ignores 410. Level 3 takes 740 and ignores 750. Level 4 and an old level-5 save both reach x 955.
  - He spawns at x 103 beside the box. Left at x 480 with only out-of-range pollen, he walks home and waits.
  - Costs are 150 / 390 / 1015 / 2637, max level 4.
  - The shop reads "Homesick Heart (Lv.1/4) … 60% of the garden · up to ×1.4".
- **F4:** the shop reads "+0.1× per band he crosses — each band +0.3× (was +0.2×)", matching the code's per-band step at Pride 1.
- **C1:** pack 3 at ×1.4 plays "+1.2 ×1.4". Pack 1 at ×1.2 plays "+0.2 ×1.2". A ×1 deposit plays nothing. A trip crossing 3 of 4 bands scales by 3. Size grows with bands: 5 to 11 sparks, a 15 to 30px ring, 11 to 14px text, 1.0 to 1.3s long.
- **Top bonus:** at level 4 the charge caps at 4 bands, so a full-field trip pays ×1.8 (pack 3 pays 5.4).
- **F3:** a click on petals over pollen goes to the petals. With no petals it goes to the pollen. An AFID on the flower is hit first. A click drops a petal and leaves the pollen falling.
- **F2:** in a captured frame the draw order was pollen, snail, flower, then the box count, so the box comes last.
- **F1:**
  - Hidden, the shop sits exactly at the canvas edge with 0px visible.
  - Caught 0.9s into hiding (69.6px out), it reopens from 69.6px with no jump.
  - Showing from fully hidden starts at the hidden position.
  - Motion timing was driven through the Web Animations API because the preview pane was hidden.
- **End to end:** with range level 1 and pack 3, a simulated trip took the 3 pollen at x 300 to 340, crossed the first band, deposited 3.6 with "+0.6 ×1.2", left the out-of-range pollen at x 500, then went home and waited.

**For your eyes in playtest 5**
- F1: does the 3.2s slide-away feel right now that it's actually visible?
- C1: does the burst read as a reward without being noisy? Text is gold for the gain and rose for the multiplier.
- F3: does clicking a petaled flower with pollen dropping out of it feel right?
- F5: there's no marker for where his range ends. The flags show band lines for the bonus, and the range edge at level n is flag n + 1. Watch whether his ignoring pollen past it reads as "out of range" or as "broken".
- T1/T2: a fresh snail now earns only near the box, and every bonus pays in tenths.
