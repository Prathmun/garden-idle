Several feature changes and tweeks. Continuing to iterate.


- Firstly the snail, it's opalescence and the pollen distance scaling.
	- Snail distance-value upgrade — pollen worth more the farther snail travels, makes optimal play less obvious. Avoids "Saddle Point" of placing all plants right next to the box.'
	 - can plants have collision? Meaning you can't stack all the plants in one spot?

**Status (2026-09-14):** designed, prototyped and built. Code is on the `v1.1` git branch in this folder (the V1.1 code commit; `main` holds the pre-V1.1 baseline). **Next step: playtest** → `Sessions/playtest-4`.

**Status (2026-09-20):** playtested → `Sessions/playtest-4_2026-09-20.md`.



Yoinked from 2.0 doc

### Designed (ready to build)
- ~~**Snail opalescent upgrade** — tier break that adds click-to-charge verb. Clicking speeds snail, charge decays, diminishing returns to hard cap with visual feedback, short cooldown. Shell whirls with charge level. Changes relationship from "thing I bought" to "thing I tend."~~
	- **Dropped (2026-09-14):** "I do not want the click to charge verb anymore." The opalescent look lives on as the look he gets with the Homesick Heart upgrade (below).

  Opalescent Shell Palette:

  | Swatch | Hex | Role |
  |---|---|---|
  | Seafoam | #B8E4CC | Shell base, dominant tone |
  | Peach | #E8C49A | Warm accent spots |
  | Rose | #E87BA0 | Central orb / highlight |
  | Ice blue | #8FBDD4 | Cool iridescent shimmer |
  | Deep teal | #3A5C5E | Shell crease / shadow |
## Snail Distance-Value (Design Note)

Oiginally optimal flower placement is clustered by the pollen box. This makes the garden ugly and the snail boring. We added a value-distance upgrade. So distance adds charge/value to the pollen as the snail travels.  Flowers spread out, the snail starts making real journeys. 
- Charge is **homesickness**: the farthest he has strayed from the box this trip, measured left-to-right across the field. It's a high-water mark, not an odometer.
- The field is cut into **five 20% bands**. Each band line he crosses is one charge step. Before the first range upgrade there's no bonus at all.
- Charge resets to zero at deposit.
- Charge is **global**: at deposit the whole pack gets the same multiplier, however near or far each grain was picked up. Walking home never raises the peak, so the homeward leg is frozen by construction.
- **Range and value are separate upgrades.** "Buying the first range upgrade adds a multiplier and gives you the option to buy upgrades for the next distance upgrade of the finite set, or upgrade the charge indefinitely (exponentially increasing cost.)"
	- **Homesick Heart** (range): 5 levels, one band each. Level 5 reaches the far edge, the max multiplier.
	- **Homecoming Pride** (charge value): indefinite, exponential cost.
	- Range starts way more expensive than pack and scales faster. Early on a small pack is what limits his charge (it fills before he's wandered far); late game a big pack keeps him out long enough to hit his range cap. Range is the late-game lever.
	- Pack size progression stays the same.
- **Return rules:** "I want him to always collect to pack size, charge shouldn't send him home. (Though maybe keep the code for the toggle around)". If there's nothing left to fetch, he goes home with what he has.
- The last band line sits at the far edge on purpose: "pollen won't be totally random. In fact the point is to influence where the player puts the pollen." He usually tops out before the edge right now: "that's actually fine for now."
- **Look:** "The new look is an upgrade, not a straight replacement of the old model. The bright shell colors are concordant with the charge mechanic."
	- Banded opalescent shell (the drifting shimmer was dropped: "he's already got enough noise going on"), with a spiral charge meter in Moonlight inside it.
	- Pack contents: a single-line pollen tower on his back. "Always a tower." "the tower with the spiral effect is *sweet* we're keeping that. I kind of like the absurdity of it going off the screen. It's also at a pretty high upgrade threshold that players shouldn't be hitting in their first prestige."
	- "The snail is going to be working in the background like the whole game so he can't be too obtrusive."
	- Band markers: a subtle tell in the environment "so it's possible to tell where those bumps are by looking." Placeholder flags for now; flavorful versions are in V2+.
- **Name:** provisionally Bertram. Wendell is in the running; being polled.
	- **2026-09-24:** player picks the name on purchase — see [[Garden Idle v 1.2]] §Snail naming.
- **Tooltip (Homesick Heart):**
  > He's never liked leaving home. Every inch past the flowerbeds weighs a little heavier on his shell, and he frets the whole way out. But oh, the way back. The farther he strays from the box, the more he misses it, and the prouder he is of every grain he carries home. The Ladybug Court calls it devotion. He calls it being very, very brave.


### Anti- clumping

decided to make plant seeds avoid existing plants, and plants grow slower the more are concentrated in one area.
- "The seeds get nudged *some* distance away, but they can still stack pretty close, just not pixel close, and yes a visual sign that they're going to do be less healthy is important."
- **Nudge:** a seed that lands too close to another plant slides to the nearest clear spot. Covers seeds flowers drop on their own after prestige too.
- **Crowding → health:** each plant counts neighbours within a wider radius (closer ones count more) and loses health down to a floor. Health slows the whole life cycle: growth, maturing and petal drop (so pollen per minute, and plots stay occupied longer). "I like the slower growing as a penalty for crowding, punishing but only mildly."
- **Live:** re-checked every frame; a plant perks up when its neighbour dies. "Makes the whole space feel a little more dynamic. It also lets us establish plant health early on a relatively inoffensive way."
- **Depth counts less than left-right:** "particularly since the y axis is random. We want to punish the player less for decisions they didn't make."
- **Tell:** drab colours (petals desaturate, stems go olive, centres dull) plus striated stems that darken as the plant nears its health floor. "I like this representation. Will probably rework it later but it does the job as a clear indicator of the thing happening."
- **Elbow Room** upgrade reduces crowding strength. In V1.1 scope.


## As Built (2026-09-14)

- New `js/spacing.js` (nudge + crowding). Changed: `Snail.js`, `Seed.js`, `Flower.js`, `Pollen.js` (carried pollen drawn as the tower), `economy.js`, `shop.js` (level/max display, hover flavor text), `renderer.js` (band flags, debug readouts), `main.js`, `config.js`, `index.html`
- All dials live in `config.js`. Starting values:
	- Snail: 5 bands, +0.2× per band, +0.1 per Homecoming Pride level
	- Homesick Heart cost 150 ×2.6 per level (150 / 390 / 1014 / 2637 / 6854); Homecoming Pride 60 ×1.8; pack unchanged
	- Spacing: nudge radius 14px, crowd radius 55px, crowd strength 0.25, health floor 40%, depth weight 0.5; Elbow Room 30 ×1.8, 5 levels at −15% crowding each, appears after the first Garden Plots upgrade
	- Old return rule kept behind `SNAIL_CHARGE_SENDS_HOME` (off)
- Placeholders to confirm: the names **Homecoming Pride** and **Elbow Room**; all costs; the band flags
- Press **D** in game for the debug panel: snail pack and charge, garden health
- Run locally: `python -m http.server 8765` from the game folder (ES modules won't load from `file://`)
- Saves carry over; no save changes


## Playtest (next session)

- Do crowded seedlings get picked off by AFIDs? They stay in the 2-HP growing phase longer, so "mildly punishing" could turn sharp once AFIDs arrive
- Do crowded flowers hold their plots too long?
- Do the far bands pull planting outward?
- Range cost feel; Homecoming Pride value
- Tower readability at large pack sizes


## References

- `Sessions/session-6_2026-09-14.md` — the design + build session
- `Prototypes/distance-value-sandbox.html` — snail charge sandbox
- `Prototypes/plant-collision-sandbox.html` — nudge + crowding sandbox
- [[Snail Distance-Value Scoping]] — earlier scoping; its charge-model sections are superseded by this doc
- [[Garden Idle V2+]] — out-of-scope ideas from this round (specializations, stacking patterns, homier box, edge boop, flavorful band markers, homecoming beat)
