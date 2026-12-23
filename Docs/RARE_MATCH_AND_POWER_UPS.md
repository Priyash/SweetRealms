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

## Finishing a match

- A swap that moves a power jewel **and** completes a line clears both in the same wave. Before this, only the power jewel fired and the line usually fell apart.
- Prism with another power jewel gives that power to every jewel of the partner's colour, then all of them fire. Rockets alternate direction; a Heartlight partner spreads bombs.
- A level won with moves left ends in a finale: up to 10 leftover moves become power jewels and every power jewel on the board fires. It adds score only. Stars, coins and the win are settled first, and a tap skips it.

## Physics

- `JewelPhysics` moves all 64 jewels as one simulation at 240 steps per second: gravity, terminal speed, contact between jewels, bounce, squash, tilt, and springs for blast recoil. A jewel holds up its column until the moment an effect clears it, so columns fall while the effect is still travelling. The rules alone decide where each jewel ends; `JewelPhysicsTests` checks that.
- `DebrisField` moves up to 260 solid pieces from a fixed pool: jewel fragments, opal, ice, stone, wood splinters, honey, leaves, stars, sparks, fairy dust, and ray-marched fire, smoke and plasma. Each has its own gravity, drag, spin, bounce and friction against the frame.
- Each power-up clears its own way: rockets tear jewels along the line, bombs throw them outward and shove the neighbours, Heartlight freezes and shatters them upward, prism lightning charges them until they burst.
- Reduce Motion replaces all of this with short fades. Power Saving halves the frame rate and the number of pieces.

## Balance

`RareMatchBalanceTests` plays every campaign level with two scripted players.

| Player | Levels completed before blocker behaviours | After |
|---|---|---|
| Casual | 93 of 120 | 81 of 120 |
| Careful | 86 of 90 | 84 of 90 |

These are simulations without fair recovery, not measurements of real players.
