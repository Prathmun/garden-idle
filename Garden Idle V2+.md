# Garden Idle — V2 and Beyond

Deferred design, systems, and polish from V1 scoping. Everything here was cut for scope, not quality — good ideas waiting for their project.

## Design Problems

### Discoverability

The game has good mechanics the player can't find or can't read. Seven distinct findings from Playtest 1 trace to the same root: there is no teaching structure. The Progression Architecture gates *economic* access (when AFIDs appear, what costs what), but there is no parallel structure for *teaching* — when does the player learn click-to-grow exists? When do they learn the seed limit is intentional?

Current stumbling points:
- 1 seed limit feels like broken controls at first
- Click-to-grow is not discoverable and fundamentally changes the early game
- Transition pulses losing interactivity (can't click to hurry them)
- AFID arrival is not signaled — surprising and scary
- AFID eating has no visual beyond fattening
- Nascent vs full dung ball indistinguishable

This needs an onboarding spine — a designed sequence of "player learns X" moments that parallels the economic progression. Not a tutorial, but a teaching arc built into the pacing.

### Softlock

If the player spends all pollen on upgrades and has no seeds growing, they're stuck. Extends beyond the original "come back broke" scenario — can happen mid-session through upgrade purchasing. Pollen persistence (save v4) covers some cases. Ideas: bird that drops pollen occasionally, discoverable "new game" option. Needs a decision.

### AFID Fattening

The fattening mechanic is poorly connected to bite count and unclear in what it communicates. Defense failure is already signaled by plant distress. What does fattening add? Needs either a clear communicative purpose or replacement with something that reads better.

### Aphid spawn pacing and meaningful play

*V1.2 idea, captured to Google Keep, routed 2026-09-07.*

Aphids spawn on variable counter driven by pollen turn ins. First 10-20 are bespoke and ramp up, then rng takes over. Upgrades can be capped/gated by upgrades that cost pollen and "cost" changes improvements to the enemies fed by the pollen counter.

> thinking about meaningful play and the aphids. Doesn't yet come into it, really only one choice with them. Click or don't and you should always click because they kill your stuff

#### Reproduction as mechanic

*Routed 2026-09-25, from Journal 2026-09-24.*

Afids reproduce two ways. Asexual reproduction by females during the summer and during the winter they use sexual reproduction, produce eggs to lie dormant over the winter. The asexual reproduction can lead to exponential growth. They are wingless until they are overcrowded and that they will morph or start generating winged variants to go find a new areas.

I think this speaks to how I want to engage with aphids mechanically in the game. Afids are slow moving, fragile and don't do much damage. But when they take a bite of something, they duplicate themselves. If they reach a certain density then they'll start randomly turning into winged barriers. That'll just jump to somewhere else on the map. If there are no more plants on the map, the aphids will path out of the screen/garden leaving behind one doormant egg per 10 afids or something.

## Design Work

- Onboarding / teaching sequence (see Discoverability above)
- Fertilizer verb rework — quick-attack-long-tail, not frenzied clicking. An item, a power bar, or a charge-and-release. The principle: verbs should have a satisfying input moment followed by a visible consequence, not sustained mashing.

## Build (Systems)

- General tuning pass (growth times, economy balance, upgrade costs)

## Build (Aesthetic)

- AFID visual overhaul — plates don't read as bolted-together metal yet
- Sound design (ambient, click feedback, aphid squish)
- Polish pass (see Polish Backlog below)

## Ideas Backlog

### Sketches (need design work)
- **Floating petal flowers** — flowers with petals that float upward. New helper bug, new enemy. Shape only.
- **Gardener bugs** — bugs that help grow plants. Ants? Automated production-side helpers, distinct from beetle (defense).
- **Tooltip lore system** — exhaustive entity tooltips, access gated by difficulty of viewing. Hand the scope to a writer. Access difficulty is part of the design.
- **Differing heights as a design space** — height variation across plant types, not a feature retrofitted onto current plants. Open vector.
- **Colored pollen variation** — lategame the ground is covered in pollen; color variety would help readability and aesthetics. Could tie to flower variety or pollen-kicking bug (already in playtest-3).
- **Edge boop** — "There could be an upgrade that puts a button or an incentive on the edge that'll push through the fear to boop."
- **Stacking patterns as upgrades** — "I'm curious about playing with stacking patterns as upgrades."
  - *Claude's suggestions:* leaning tower, balanced on the eyestalks, a sack/bindle, a trailing train behind him
- **A homier box** — "We should make a note about potentially making the box more homey for the snail."
- **Flavorful band markers** — "you buy the first upgrade and like an arch of flowers, or some flags, or some kind of small snail propoganda that encourages him to go past each new sector. They could all be the same at first, but would be a good place for flavorful different upgrades."
- **Snail specializations** —
  > thinking about eventually potentially having exclusive specializations for the snail. Maybe between having him help tend, or help defend? I am unsure. But I'm imagining flavor text like "Bertram want's to go to school, but since he's a snail and doesn't understand the education system he needs you to pick where he should go: Elegant Lady bug Fencing Institute, or the Ambitious Ants Agriculture Academy?

  - *Claude's suggestions:* Fencing (defend) must not duplicate the dung beetle, which hunts. Bertram could defend *where he is*: parry AFIDs that go for grounded pollen, homesickness turning to courage at high charge. Agriculture (tend): plants along his route get a brief health lift (visible through the crowding tell as they perk up), harvesting grass (Playtest 3 idea); far journeys tend more of the garden. Keep him unobtrusive: a tiny accessory (foil, straw hat), not another effect.

### Ready to Design
- **Individual seed purchasing** — early game buys individual seeds. Seeds-as-rare-drops become collectible. Tightens early loop. Must ensure no progression lockout once AFIDs arrive.
- **AFID exit behavior** — AFIDs leave by closest edge when full. Currently unclear what happens post-feeding.
- **Directional ball launch** — four quadrants on click, force from quadrant direction. Adds skill expression.
- **Ball clickable during beetle chase** — player shouldn't lose the verb while beetle catches up.



- **Named helper bugs** — randomly generated names from a table, renamable. Alpha-numeric + punctuation, length-limited.
- **Thorns** — temporary power-up, plants deal damage to biting AFIDs. Activates on purchase/pickup, fixed duration, fades. Panic button / burst window.

## Polish Backlog

- Grown flowers: subtle idle animation (sway, bounce, life)
- Pollen drop timing: visual representation (color draining from petals?)
- Petal click feedback: wiggle or center pulse — "flowers like to be clicked"
- Center fade-in to pulse size: smooth the transition, pulsing communicates progression
- Stem growth: curves back and forth (cartoony)
- Snail: excitement animation when picking up pollen
- **Snail homecoming beat** — potentially really valuable polish. When he gets back to the box: a pride wiggle, a little hop, the box wiggles back. The payoff for the homesickness charge. *(Claude's suggestion)*
- Snail eyestalks glance back toward the box more often as charge rises *(Claude's suggestion)*
- Snail charge visuals — "we might consider iterating again given that our metaphor has shifted"
- Pollen tower physics — "Always a tower." "might want to play with tower physics for snail anxiety levels or other indicator."
- Plant health tell (very low priority) — "Will probably rework it later but it does the job as a clear indicator of the thing happening."
- AFID death sparkle: already good, keep
- Artistic north star: Cuphead — wiggly cartooniness, not their fidelity

## Bugs / Code Smells

- **Ctrl+R hotkey overlap** — `main.js` binds Ctrl+R to "Reset all save data?" confirm + reload, with no `preventDefault()`. Plain Ctrl+R fires the page handler *and* the browser's own reload in parallel. Needs `preventDefault()` on the handler, or move reset to a different chord (Ctrl+Shift+Backspace, a debug-menu button, etc.).

## Balance Notes

- Snail pouch upgrades too expensive early — first delivery should feel exciting
- 60s AFID timer too predictable, stops being interesting by second spawn — needs variance or escalation
- Dung beetle 2x speed when chasing ball



## Horizontal Prestige (Design Note)

V1 prestige is purely vertical — each subsequent prestige adds +2% to seed chance and costs `base × n²`. V2 should explore *horizontal* prestige: branching terrain choices, different second-order mechanics per tier, snail/beetle interactions under changed ground rules. The V1 design doc names the principle ("prestige changes the rules, not just the numbers") but V1 only delivers the vertical case. Branching belongs in V2.

Dec 2026: the principle is now reworded in [[Design Philosophy]] (Intents, Currencies and Prestige): game changers first, multipliers as support, both in the favor tree.

