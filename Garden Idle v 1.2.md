# Garden Idle v1.2 brief

Built on the Godot version on `main`. The version label is 1.2.

Goal: a good first run with hands-on tending and small surprises. Wendell comes back in a later version.

## 1. First run is hands only
- Hide Wendell and the beetle from the shop; keep their code.
- All pollen is collected by clicking; aphids are fought off by clicking only.

## 2. Run ends at 1,000 pollen earned
- Remove the 10,000-pollen prestige buy.
- Add a prominent progress meter, top center, showing pollen earned toward 1,000, visible from the start.
- At 1,000 the garden stops and an end card shows run time and pollen earned. The log records the end.

## 3. Costs and fixes
- Upgrade cost scaling goes from 1.8 to 1.2 per level. Garden Plots stays linear.
- Fix the Petal Count tooltip so it shows the real petal range at every level (3 to 5 at level 0, plus 1 per level). Aphids keep getting tougher with it as they do now.
- A flower in its maturing (pulsing) phase should be clickable: each click skips the same share of time as a click on a growing flower (CLICK_GROWTH_BOOST plus the Click Power bonus). Right now clicks do nothing in that phase.

## 4. Blue petals (unlock 30 pollen)
- Each petal has a chance to be blue: 2% at unlock, +4% per level, max 26% (2, 6, 10, 14, 18, 22, 26). Level costs on the 1.2 curve from 30.
- Blue pollen is worth 2 to start.
- New upgrade, Blue pollen value: first level costs 150; each next cost = last cost + 100 + 20% of last cost (150, 280, 436, 623, 848...). Each level raises blue pollen value by 1 + 20% of the current value, rounded down: 2, 3, 4, 5, 7, 9, 11, 14, 17.
- Look: blue petals and their pollen are cyan, with a slow glow or pulse.

## 5. Chain lightning (unlock 30 pollen)
- 10-second cooldown. When ready, the next click on pollen chains to nearby pollen within about 80 px (roughly one flower over).
- Reach: each level adds 1 target. Starts at 50, scales by 1.2.
- Cooldown: 5 levels, each cuts 1 second (10 down to 5), costing 100, 200, 300, 400, 500.
- Look: jagged, quick bolt, white with a violet edge, a visible delay between hops, a pop per pollen. The cursor aura matches the bolt and fades in as the cooldown fills.

Every number above is decided; only exact visuals are left to your judgment. If something doesn't work as written, stop and tell the user rather than changing the design. Show the changes before pushing.

**Done when:** a fresh run starts with only hand tools in the shop, the meter fills to 1,000 and the end card shows, and blue petals and chain lightning work at the numbers above.

**Agent can test:** `godot --headless --path godot res://tests/test_runner.tscn` covers every number in sections 2 to 5. The look (meter, end card, cyan glow, bolt, cursor aura) needs a person to play it.

## As built

Godot only, on the `godot-v1.2` branch. The browser game stays at 1.1.1.

1. **Hands only.** Hire Snail and Hire Beetle carry a `hidden` flag, so the shop skips them, and their upgrades never show because they need the hire first. Their code is untouched. The snail's turn-in now counts a blue grain at its value, for when he comes back.
2. **The run.** `Config.RUN_GOAL` is 1,000. The meter sits top center from the first second. When pollen earned reaches 1,000, the game loop stops, clicks and buys do nothing, the shop tucks away, and the end card shows play time for the run (saved, so it adds up across sessions) and pollen earned. The log writes a `run_end` line. Ctrl+R starts a new garden. The prestige row is gone from the shop. Its rules stay in `economy.gd` for later.
3. **Costs and fixes.** The default scale is 1.2. Homesick Heart keeps its own 2.6 and the beetle upgrades keep their log curve, but all three are hidden. Petal Count reads like "4–6 petals (now 3–5)" at level 0. AFID toughness is unchanged (1 + level, up to 4). A click on a maturing flower takes the same share off its remaining maturing time that a growing click takes off growing time. This uses `CLICK_GROWTH_BOOST` plus the Green Thumb bonus, which is what growing clicks use. The brief's parenthetical says Click Power, which in the code is AFID damage. Flagged for the user.
4. **Blue petals.** Each petal rolls once, when its flower sprouts. A blue petal drops blue pollen. Costs 30, 36, 44, 52, 63, 75, 90 for 2% to 26%. Blue Pollen Value costs 150, 280, 436, 623, 848… and makes blue pollen worth 2, 3, 4, 5, 7, 9, 11, 14, 17…
5. **Chain lightning.** Unlock 30. From the clicked grain it hops to the nearest grain within 80 px, then from that one to the next, 0.09 s per hop. Each grain it hits is collected as if clicked. Chain Reach costs 50, 60, 72, 87… and adds a hop. Quick Charge costs 100 to 500 for a 9 to 5 s recharge. The charge isn't saved and starts full.
   - **Open question:** the brief doesn't say how many hops it makes before any Reach level. It's set to 1 (`Config.CHAIN_BASE_TARGETS`).
   - **Judgment call:** a charged click on a grain with nothing in reach keeps the charge, so it isn't wasted.

**Saves.** Version 7 adds the run and blue pollen. A save from before 1.2 is copied aside, untouched, as `garden-idle-save.pre-1.2.json`, and a fresh run starts. Its old upgrades, helpers and lifetime pollen would otherwise end the run at once.

**Tests.** The JS-parity cost fixture is gone, since 1.2 prices differ from the browser game. Tests check the 1.2 numbers directly. 49 pass.

## Earlier 1.2 notes

Possible items to cover: 
- box looks homier
- aphid system
- prestige system 
- snail naming

## Snail naming

*Routed 2026-09-25, from Journal 2026-09-24.*

When you buy your snail I think you should be able to pick his name. Here are some options 


Persistent Percival!
Faithful Frederick!
Franklin the far-roamer!
Gertrude the Gallant
Wendell the wanderer,
Trust worthy Travis
Betram the Brave
Doug, who is a good boy.