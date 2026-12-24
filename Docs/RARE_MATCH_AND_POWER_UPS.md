# Rare matches, power-ups and blockers

Rules live in `Packages/GameCore`. Presentation lives in `BoardVFX.swift` and `PowerVFX.swift`. The renderer never decides a result: it plays the events the engine returns.

## Making and using power jewels

| Match | Reward | Effect | Stage length |
|---|---|---|---|
| Four in a line | Rocket | Clears its row or column. Jewels burst as the rockets pass. | 0.8 s |
| L corner | Bomb | Fuse, swell, blast. Jewels burst outward from the centre. | 0.8 s |
| T or plus | **Star Crystal** | Clears its row and its column. | see `PowerVFX.star` |
| Turn with four or more cascades | **Butterfly** | Planted on the board; flies to the three cells that help the goal most. | see `PowerVFX.butterflies` |
| 2 x 2 square, made by a swap | **Heartlight Wrapped Jewel** | Radius-two blast without corners. Two hits to blockers. | 1.6 s |
| Five in a line | Prism | One beam per jewel the engine cleared. | up to 1.6 s |
| Five in a line crossed by another line | **Swirl Orb** | Pulls in its own colour and the busiest other colour. With a prism or a second orb it clears the whole board. | up to 1.5 s |

Every power in a wave gets its own stage. Columns wait until the last effect has crossed them, so nothing flies over a jewel without clearing it. Reduce Motion replaces every sequence with a short glow.

## Rare rewards

- **Prismatic Surge.** Big matches and cascades charge a 100-point meter, at most 60 points per turn. A full meter opens a galaxy over the board and plants three to five power jewels.
- **Heartlight Overdrive.** Three or more power-ups in one turn start a score multiplier (x2, x3, x4) for three moves. A winged crown opens around a turning heart while twelve jewels orbit it in depth; three heartbeats throw coloured magic and gold rings, and the last one flings the jewels across the board. While it lasts, turning jewels and embers mark the frame's corners.

## Blockers

| Kind | Behaviour | First level |
|---|---|---|
| Frost Crystal | Cracks when a match clears beside it | 6 |
| Living Moss | Grows back one layer if untouched for a turn (two at most) | 9 |
| Chained Stone | Opens only to a clear of four or more jewels, or to a power-up | 11 |
| Thorn Knot | Bursts when cut and clears the jewels around it. Never wastes a power jewel. | 13 |
| Stone Blossom | A present: breaking it frees a butterfly | after 30 |
| Crystal Crate | A present: breaking it leaves a star or a bomb | after 30 |
| Creeping Honey | Spreads one cell if no honey was touched. At most four extra cells, and never a board without moves. | 21 |

## Held jewels

A held jewel cannot be swapped and does not fall, but it counts in a match. Matching it, or striking it with any power-up, always takes off one layer. A level is won only when every held jewel is free.

| Lock | Also opens when |
|---|---|
| Chain | nothing else: match the jewel itself |
| Ice | anything clears beside it |
| Honey | its own colour clears beside it |
| Briar | four or more jewels clear beside it |

Levels 8, 12, 14, 17, 19, 21, 23, 26, 28 and 30 use locks, and so do most levels after 30.

## Boosters

| Booster | Effect | Coins |
|---|---|---|
| Hammer | Breaks one jewel, or one layer of a lock or obstacle | 90 |
| Blast Bomb | 3 x 3 blast; breaks the lock it is aimed at | 130 |
| Twin Rockets | Row and column; breaks the lock it is aimed at | 150 |
| Magic Wand | Turns a free jewel into a prism | 240 |
| Butterfly Swarm | Seven butterflies go where the goal needs them | 180 |
| Surprise Gift | Hides a star, a bomb and a butterfly | 200 |
| Prism | Clears the most common colour | 160 |
| Moves Crate | Five more moves | 140 |
| Shuffle | Mixes every free jewel | 60 |

The shop sells packs of three for the price of two and a half, and a Value Bundle (three hammers, three bombs, three pairs of rockets) for a quarter less than those packs.

Before the first move the level card offers a rocket (60), a prism (160) and a star (100). They are planted on the board once per attempt. The bag is used before coins. Out of moves, a player can buy five more on the same board: 120 coins, then 240, then 360. The lost life comes back.

## Fair recovery

Two defeats in a row on one level add two moves to the next attempt, rising to six. From the third defeat the board also starts with a Heartlight jewel. A win resets this.

## Daily challenges

Three goals per calendar day, the same for every player. Progress comes from normal play. Rewards are 30 to 60 coins and can be claimed once.

## Events

`RealmEvent` runs three goals on the calendar: Blossom Festival (150 amethyst, 3 days), Crystal Rush (25 locks and obstacles, 2 days) and Royal Treasure (6 wins, 7 days). Each pays coins and one booster, once. A finished prize nobody collected is paid out when the run ends.

## Clearing review

`ClearingReviewTests` fires every power jewel from all 64 cells, swaps every pair, and aims every booster at every obstacle. It found and fixed:

- When a swap made two matches, the power jewel earned on the second side was lost. Both are kept now.
- Five in a line crossed by three gave only a bomb. It makes a Swirl Orb now.
- Star combinations cleared a single row and column. They clear three of each.
- A butterfly swapped with another power jewel did not carry it. It now carries that power to three useful cells.
- Hammer, Blast Bomb and Twin Rockets could not be aimed at obstacles, and Hammer, Swarm and Prism did not open chained stone or briar.

## Finishing a match

- A swap that moves a power jewel **and** completes a line clears both in the same wave. Before this, only the power jewel fired and the line usually fell apart.
- Prism with another power jewel gives that power to every jewel of the partner's colour, then all of them fire. Rockets alternate direction; a Heartlight partner spreads bombs.
- A level won with moves left ends in a finale: up to 10 leftover moves become power jewels and every power jewel on the board fires. It adds score only. Stars, coins and the win are settled first, and a tap skips it.

## Physics

- `JewelPhysics` moves all 64 jewels as one simulation at 240 steps per second: gravity, terminal speed, contact between jewels, bounce, squash, tilt, and springs for blast recoil. A jewel holds up its column until the moment an effect clears it, so columns fall while the effect is still travelling. The rules alone decide where each jewel ends; `JewelPhysicsTests` checks that.
- `DebrisField` moves up to 260 solid pieces from a fixed pool: jewel fragments, opal, ice, stone, wood splinters, honey, leaves, stars, sparks, fairy dust, and ray-marched fire, smoke and plasma. Each has its own gravity, drag, spin, bounce and friction against the frame.
- Each power-up clears its own way: rockets tear jewels along the line, bombs throw them outward and shove the neighbours, Heartlight freezes and shatters them upward, prism lightning charges them until they burst.
- `TreasurePhysics` moves the jewels and coins on the Level Complete card: they collide with each other, the chest and the realm's friend, roll, and come to rest. `Spring` makes the stars rock.
- Reduce Motion replaces all of this with short fades. Power Saving halves the frame rate and the number of pieces.

## Balance

`RareMatchBalanceTests` plays every campaign level with two scripted players.

| Player | Levels completed before blocker behaviours | After |
|---|---|---|
| Casual | 93 of 120 | 81 of 120 |
| Careful | 86 of 90 | 84 of 90 |

With held jewels, stars, butterflies, the Swirl Orb and the clearing fixes the same players complete 88 of 120 and 84 of 90.

These are simulations without fair recovery, not measurements of real players.
