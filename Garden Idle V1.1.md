Several feature changes and tweeks. Continuing to iterate.


- Firstly the snail, it's opalescence and the pollen distance scaling.
	- Snail distance-value upgrade — pollen worth more the farther snail travels, makes optimal play less obvious. Avoids "Saddle Point" of placing all plants right next to the box.'
	 - can plants have collision? Meaning you can't stack all the plants in one spot?



Yoinked from 2.0 doc

### Designed (ready to build)
- **Snail opalescent upgrade** — tier break that adds click-to-charge verb. Clicking speeds snail, charge decays, diminishing returns to hard cap with visual feedback, short cooldown. Shell whirls with charge level. Changes relationship from "thing I bought" to "thing I tend."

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
- Charge is **homesickness**: the farthest he has strayed from the box this trip, measured left-to-right across the field. It's a high-water mark, not an odometer.
- The field is cut into **five 20% bands**. Each band line he crosses is one charge step. Before the first range upgrade there's no bonus at all.
- Charge resets to zero at deposit.
## Prototypes (2026-08-24)

Working prototypes for the snail distance-value upgrade and its visual tell, in `Prototypes/`:

- [[Snail Distance-Value Scoping]] — effort assessment (small build, medium tune) and the four decisions needed
- `Prototypes/opalescent-shell.html` — 5 opalescent shell variants (2 shimmer), zoomed + true in-game size
- `Prototypes/pollen-tumble.html` — 3 tumbled-pollen animations with "lots" and "MAX" tells
- `Prototypes/distance-value-sandbox.html` — the settled charge model running live: distance-stepped charge, return-threshold dial (the buyable UI element), pack-stack + shell-meter two-channel tell, every number tunable
- `Prototypes/opalescent-shell-v2.html` — abalone whorl iteration from review: 3's drawn spiral + 2's blending, punched to read as abalone; card C is the shell-as-charge-meter
