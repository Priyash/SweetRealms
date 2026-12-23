# Rare matches, power-ups and blockers

Rules live in `Packages/GameCore`. Presentation lives in `BoardVFX.swift` and `PowerVFX.swift`. The renderer never decides a result: it plays the events the engine returns.

## Making and using power jewels

| Match | Reward | Effect | Stage length |
|---|---|---|---|
| Four in a line | Rocket | Clears its row or column. Jewels burst as the rockets pass. | 0.8 s |
| T or L | Bomb | Fuse, swell, blast. Jewels burst outward from the centre. | 0.8 s |
| 2 x 2 square, made by a swap | **Heartlight Wrapped Jewel** | Radius-two blast without corners. Two hits to blockers. | 1.6 s |
| Five in a line | Prism | One beam per jewel the engine cleared. | up to 1.6 s |

Overlapping stages in one wave are capped at 2.4 s. Reduce Motion replaces every sequence with a short glow.

## Rare rewards

- **Prismatic Surge.** Big matches and cascades charge a 100-point meter, at most 60 points per turn. A full meter opens a galaxy over the board and plants three to five power jewels.
- **Heartlight Overdrive.** Three or more power-ups in one turn start a score multiplier (x2, x3, x4) for three moves.

## Blockers

| Kind | Behaviour | First level |
|---|---|---|
| Frost Crystal | Cracks when a match clears beside it | 6 |
| Living Moss | Grows back one layer if untouched for a turn (two at most) | 9 |
| Chained Stone | Opens only to a clear of four or more jewels, or to a power-up | 11 |
| Thorn Knot | Bursts when cut and clears the jewels around it. Never wastes a power jewel. | 13 |
| Creeping Honey | Spreads one cell if no honey was touched. At most four extra cells, and never a board without moves. | 21 |

## Fair recovery

Two defeats in a row on one level add two moves to the next attempt, rising to six. From the third defeat the board also starts with a Heartlight jewel. A win resets this.

## Daily challenges

Three goals per calendar day, the same for every player. Progress comes from normal play. Rewards are 30 to 60 coins and can be claimed once.

## Physics

Falls use constant gravity: duration grows with the square root of the drop, then the jewel squashes, hops and settles. Fragments are pooled rigid bodies, capped at 72, and bounce off the board frame. Each material has its own profile: jewel, blast, crystal, stone, honey and leaf.

## Balance

`RareMatchBalanceTests` plays every campaign level with two scripted players.

| Player | Levels completed before blocker behaviours | After |
|---|---|---|
| Casual | 93 of 120 | 81 of 120 |
| Careful | 86 of 90 | 84 of 90 |

These are simulations without fair recovery, not measurements of real players.
