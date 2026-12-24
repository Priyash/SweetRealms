# SweetRealms design specification

Measured from the two reference pictures (Home, and the board with Atlas, Level 31, Level Complete, Shop, Collections and Events). Sizes are points on a 390-point-wide phone. The tokens live in `tailwind.config.js`; the same page is inside the app under the gear button.

## Colour

| Role | Values, light to dark | Where |
|---|---|---|
| Primary button | `#BDF56A` gloss, `#7FE03E`, `#43B51F` face, `#1F8A12`, `#0E5A0A` edge | Play, Next Level, prices, counts |
| Royal plum | `#D24BE0` lit, `#A42BB4` ribbon, `#6D1A93`, `#41106A`, `#2A0D4A` night | Ribbons, capsules, tabs, shop wall |
| Gold frame | `#FFF3B0` shine, `#FFD95E`, `#F0A92A`, `#C0701A`, `#7A3A0C` line | Every frame, ring and star |
| Parchment | `#FFF1D8`, `#F6DDB6` card, `#E6BD8A`, `#B4734C` edge | Panels, plaques, goals bar |
| Ink | `#4A1526` | Text on parchment, never black |
| Ruby | `#FF7A5C`, `#E23F35`, `#9C1220` | Close, badges, Best Value |
| Board | `#2B1C4E` tray, `#5A4A92` grid, `#F0BCC4` rim | Play field |
| Sky and forest | `#5452C0`, `#D9A6EE`, `#34242E` | Home by day, every other screen by night |

Rule: one saturated plum field, gold around it, green only for "go". Every panel stands in front of a painted scene with a warm glow behind its head; a flat background is what made earlier screens look dull.

## Lettering

Alegreya Sans ExtraBold: rounded, warm, upright. Never thin, never all capitals.

| Style | Size | Treatment |
|---|---|---|
| Title | 33 to 36 | White, 1.4 plum line, 2 solid drop, soft shadow, set along the ribbon's arc |
| Button | 17 / 22 / 29 / 43 | White, dark green line, 2 solid drop |
| Counts | 16 to 45 | Ink with a 1-point cream light underneath |

## Shape

- Buttons are full pills: 3-point gold rim, dark inner line, a white gloss over the top 40%, shade over the bottom 5 points.
- Cards have 18-point corners, windows 30. Card edge: cream line, tan line, short brown shadow.
- Ribbons are curved cloth with folded tails. Titles never sit in a plain rectangle.
- Candies are inflated gel: one hot highlight top left, a soft window band, a glow opposite the light, a dark coloured rim.
- The board is a stepped tray with a pink rim. Ice and crates fill their cells edge to edge; candies fill 90%.

## Framing

Windows carry a garland, an emblem and a ribbon on top, a round red close button on the right shoulder, and flowers with a gem at the foot. Icons are full painted objects that overlap the edge of their button by about a third.

## Motion

| Moment | What happens | Time |
|---|---|---|
| Press | Sinks 3 points and flattens, sparks | 0.12 s |
| Window | Drops, overshoots 14 points, settles; cards dealt 70 ms apart | 0.72 s |
| Match | Candy breaks into chunks of its own picture that tumble, bounce and fade | 0.55 to 1.05 s |
| Special made | Candies pour into one cell, then ring and flash | 0.17 s |
| Prism | Swells to three cells, one ray per candy, then bursts | 0.5 s plus 58 ms per candy |
| Level Complete | Stars, ribbon, fox, score, treasure that piles up | 3.5 s |

Characters are single paintings on a bending mesh (`src/fx/rigs.ts`): breathing, head, ears, hat tip, tail and arms on springs, with real eyelids. All motion stops under the reduced-motion setting.

## Around the board

What reading about the genre suggested, and what was built from it:

- Animation is how Royal Match explains its interface ([Funovus](https://funovus.com/blogs/royal-match-dominates-match-3-what-can-all-designers-learn)). Collected candies therefore fly to their goal and bump the number.
- Royal Match keeps power-up animations short ([case study](https://medium.com/@abhisekh.nath11/case-study-on-royal-match-by-dream-games-80ebc8b8d877)). Only the prism is allowed more than half a second.
- "Juiciness" means extra feedback to one action ([Hicks thesis](https://core.ac.uk/download/492524999.pdf)). Each element beside the board answers play rather than decorating it.

| Element | Its job |
|---|---|
| Fox in the goals bar | Follows the finger, cheers cascades, droops under six moves. The ring around him charges with matches; tap it when full and he turns four candies into specials |
| Baby dragon on the tray | Hops at every big moment, can be petted |
| Lantern in the notch | Burns brighter as goals fill |
| Twelve buds on the rim | Open one by one with goal progress, so the forest is in bloom when the level is won |
| Score road | Three stars light as they are passed |
| Moves shield | Reddens and beats for the last five moves |
