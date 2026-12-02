# Garden Idle — Design Philosophy

Reference material for design decisions across all versions.

## Core Loop

After a short manual ramp-up, the player has a small garden economy that runs itself. Through active interaction, you can empower different parts of it — a lively garden economy if you're engaged, a ticking-over one if you're not. The economy outputs value that slowly feeds upgrades: quantitative most of the time, occasionally qualitative. Periodically the system resets to zero with a new twist via prestige.

Three engagement tiers: idle baseline (it runs), active tending (it thrives), and prestige (it transforms).

## Principles

- **Optimal play should be the most fun play.** The efficient path should also be the most engaging. If the player is doing something tedious because it's optimal, that's a design failure — not a player failure.
- **Simple rules, emergent complexity.** Individual mechanics should be precisely calculable. Richness comes from their interaction, not from any single system being complicated. Before adding system N+1, audit what N systems are already doing to each other — the next interesting thing may already be latent in existing connections.

## The Cozy Vista

The game is strongest when you watch flowers in various growth states while Snailtholomew busily collects pollen. A cozy sight. This is the feeling the game wants to protect — the idle baseline should be visually alive and emotionally warm. Design and polish decisions should be evaluated against whether they serve or undermine this.

## How Playtest Notes Feed Design

Settled Nov 2026. "The design documents are not a lens to critique the play test notes from they are both valid in their own way." "play test notes aren't design choices."

Playtest notes improve the design intents below, and the build plan follows from the intents. Each note is worked through in four steps: what happened (or the desire under an idea), what it touches in intent, the tension (no pick yet), and possible rewordings of intent (no features). Decide on intent after that; plan after deciding.

## Intents

Settled Nov 28 to Dec 2, 2026, from the Nov 29 notes. Quotes are the designer's words.

### World

- **World as motivation.** A likable bug society whose roles explain behavior. "a social order that makes sense and can motivate. Our world is very useful to us."
- **Cozy by tone, not by absence of threat.** "the coziness can be maintained by the aesthetic being warm and friendly and the actual gameplay being pretty chill."
- **History as a quarry.** Take liberties with the sources, "because I want the ladybug court to be quite likable". Change whatever would make the court less likable.
- **Cast.**
  - The Ladybug Court: roughly Carolingian-era nobility.
  - Aphids: raiding Vikings.
  - Ants: peasant levies who cultivate grass and arm temporarily for raids.
  - Wendell (the snail): a house crest drawn from the wacky snails of illuminated manuscripts.
- **Cozy with consequences.** "Cozy for me does not mean consequenceless." Aphids should have more impact. "I want the afids to have more impact and anything we can do to make protagonists more expressive is usually a win."
- **Feeling protagonists.** Wendell cowers during aphid raids, and that should be a penalty. "The more our characters can feel about the world, the more chances there will be for the players too resonate with it."

### Currencies and Prestige

- **Two currencies.** "pollen is for in run upgrades, favor is for cross run upgrades. You prestige resetting in run upgrades but netting you favor based on the amount of pollen you earned for the court."
- **Prestige as standing with the court.** Favor is your growing relationship with people you like.
- **Game changers first, multipliers as support.** The favor tree is mainly where new rules come from. Multipliers (Homesick Heart's, for example) live there too, to smooth the climb.
- **The favor tree is the pacing knob.** What favor buys and what it costs tunes how fast runs feel, including where surprise rewards (intermittent reinforcement) show up.
- **Pollen is the garden's currency.** Plants and the garden are bought with pollen; bug things come from the court. This also keeps the currencies legible. Wendell's upgrades move from pollen to favor.
- **Focus shifts across the campaign.** Early, the run itself is the game, so early changes stay small. Later, the prestige cycle is the game, with bigger changes and wider possibility.
- **Room to choose within a run.** Each run lets you pick a slice of what's possible.
- **A hope for emergence.** Enough pieces interact that runs with the same shape should rarely play out the same. This is a hope to aim for, not a promise.
- **Favor unlocks capacity, pollen buys within it.** For example, favor raises the plot-count ceiling and pollen buys plots each run. New plants and techs come from favor.
- **Aphid waves.** About five boss or swarm waves a run. Each gives one unit of a finite per-run currency, spent on upgrades you can't all get in one run. The favor tree raises the waves' value and danger, and those upgrades are reversible. After the first prestige you can prestige any time.
- **Waves as the run's milestones.** Experimentation is invited: "experimentation is generally something I want the player to feel invited into." Punishing only if you choose it: "The game isn't supposed to be punishing but you can make it be so if you want it to be."

These replace the V1 principle "Prestige changes the rules, not just the numbers" ([[Garden Idle Game]]). Prestige is still where most new rules come from, but through the favor tree, with multipliers there as support.

### Open and Parked

Not decided. Recorded so they aren't lost.

- **Homesick Heart:** do its upgrades carry over between runs, or does favor raise a cap you fill each run? "This may be a feel question."
- **Wendell as the first prestige:** leaning toward it, not formally decided. "we want a pure plant farm to put them through the first prestige anyway."
- **First prestige with three options:** "Could be fun to have the first prestige give you three options. A planter, a defender and wendall. Each could lock you out of the others for a little while or something? Iunno something to comeback to"
- **Planting on aphid corpses:** a raid leaving growth behind. Parked: "not something I think I want to build just yet though. I want to solidify the early game a bit more first."
- **Background constraints:** clustering near the box (snail-motivated; not solved directly). Costs vs income point to a better pollen economy on its own merits, tested first in the pre-snail plant farm.
