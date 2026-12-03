# Patch notes

## Unreleased

- **A desktop version is on the way.** The game has been rebuilt in Godot, in the `godot` folder, so it can be shared as a program you download. It plays the same as the browser version. Saves from the browser don't carry over, and the desktop version also saves when you close the window. It writes a playtest log for each session, ready to attach to an email.
- **Grass grows faster when you click it.** Each click on a growing tuft takes 15% off its remaining time, and Green Thumb now helps grass too.

## 1.1.1 — 2026-11-26

Fixes and polish from playtest 4.

- **The shop actually hides now.** It used to slide off the edge but stay visible beside the game. If you catch it with the mouse while it's sliding away, it comes back from where it is.
- **The pollen box stays on top.** You can always read your count, even with plants in front of it.
- **Clicks reach flowers first.** Clicking a flower that has petals harvests it, even when pollen is drifting in front of it. AFIDs still come first, so you can squash one sitting on a flower.
- **Clearer Homecoming Pride text.** It now says exactly what each level adds.
- **The snail starts close to home.** A new snail only fetches pollen in the nearest fifth of the garden. Each Homesick Heart level lets him wander one band farther. Homesick Heart now has 4 levels, and the last one reaches the far edge. When there's nothing to fetch, he waits by his box, where he feels safe.
- **The distance bonus always pays.** Snail deliveries now pay to one decimal: a pack of 3 at ×1.4 pays 4.2. Before, rounding often swallowed the bonus.
- **Turn-in sparkle.** When the snail brings home a distance bonus, a small burst at the box shows what he earned, for example "+1.2 ×1.4". Longer trips get a bigger burst.

## 1.1 — 2026-09-14

- **Homesick snail.** The farther the snail wanders from the box on a trip, the more his whole pack is worth when he gets home. Two new upgrades: **Homesick Heart** unlocks distance bands, and **Homecoming Pride** makes each band worth more. Upgrading him gives him an opalescent shell with a moonlight spiral that fills as he wanders. Flags in the soil mark the bands.
- **The snail always fills his pack**, and stacks the pollen in a wobbly tower on his back.
- **Room to grow.** Seeds that land too close to another plant slide to a clear spot. Crowded plants grow, bloom and drop petals more slowly, and look drab and striped while they're crowded. The **Elbow Room** upgrade eases crowding.
- **Shop polish.** Upgrades show their level and max, and hovering one shows its flavour text.

## 1.0 — 2026-04-26

The first complete version.

- Plant seeds, grow daisies, and harvest their petals for pollen. Grass grows on its own as a little rescue trickle.
- An upgrade shop with garden plots, petal count, click power, Green Thumb and growth speed.
- AFIDs arrive once the garden grows, and get tougher as your flowers do.
- Hire a snail to collect fallen pollen, and a dung beetle to hunt AFIDs.
- Prestige resets the garden for a new tier. Flowers start to seed themselves.
