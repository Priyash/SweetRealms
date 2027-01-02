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

Every power in a wave gets its own stage. Columns wait for the last blow, so nothing flies over a jewel without clearing it, and pour while its light goes out. Reduce Motion replaces every sequence with a short glow.

## Rare rewards

- **Prismatic Surge.** Big matches and cascades charge a 100-point meter, at most 60 points per turn. A full meter opens a galaxy over the board and plants three to five power jewels.
- **Heartlight Overdrive.** Three or more power-ups in one turn start a score multiplier (x2, x3, x4) for three moves. When it starts, and each time it climbs a tier, a heart of light clears its shape, new jewels fall in, and one to three power jewels are planted.
- **Named pairs.** Lightning with a Blast Gem is a Cross Blast (three rows, three columns). Two of Color Bomb or Rainbow Gem are a Color Storm (the whole board).

`ColorBloom.swift` adds colour over all of this: light in the jewels' own hues, cut stones, rainbow rings and confetti in a particle field of its own. It is timed by the same plan and changes no rule.

`PowerBloom.swift` and `JewelSwarm.swift` tell every clear as one story, on the timing of the same plan:

1. **Warning.** The cells that will be cleared light up in the colour of their jewel.
2. **Gathering.** Cut stones and motes run round a firing power gem on three tilted rings that tighten.
3. **Vanish.** A glowing copy of the jewel's own shape springs open; the jewel comes apart into motes that spiral away and small stones that fall.
4. **Handover.** The open cells stay lit while the light of what vanished flies up its column. Nothing stands still: columns begin to pour 0.14 s after a match, and 0.16 s after the last blow of a power-up, then 0.03 s apart from where it went off outwards.
5. **Fall.** New jewels pour in with a tail of light in their colour, and glint and push loose stones aside when they land.

The jewels go the way of the force that takes them. A beam sweeps them along its line, a blast throws them outwards, a heart makes them beat and bursts them outwards, a Color Bomb pulls them in, and a hammer presses its jewel flat. In a Color Storm the whole board is lifted, carried round on a whirl under it and swallowed by the eye. Shuffle stirs the board the same way and lets it out again.

`LightFlow.swift` simulates the great effects. There is no film and no finished picture of a storm or a heart: a few hundred grains of light, the elements of the owner's effects sheet (`SheetRing1`, `SheetWing` and so on) and pieces of crystal are pulled by springs towards places that move. Every effect goes through the stages of the sheet: a spark, the form grows, full power, the burst, the last sparks.

| Effect | What is simulated |
|---|---|
| Color Storm; smaller for Color Bomb, Rainbow Gem and Wand | seven arms of light with rainbow arcs and stones run round the eye, are swallowed, and burst out |
| Heartlight, Heartlight Overdrive | thirteen pieces of a crystal heart fly together and lock, golden wings unfold and strike with each beat, and the heart shatters |
| Prismatic Surge | rings on the ground, pillars of light, and a rainbow crystal that builds itself and shatters. `SurgeRide.swift` carries every free jewel: they shake loose, circle the crystal behind it and in front of it, the chosen ones come out of its heart as power gems, all are thrown over the top and pour back down their own columns. The board itself changes only by the planted power gems |
| Cross Blast | light races along four arms with beams, spikes and dotted rays, and ends in a flare |
| Boosters | three comets of light circle the booster behind and in front of it, follow it exactly, and are let go when it acts |
| Heart Potion, wave of Overdrive | a heart drawn by running light, which opens and beats |
| Meteor Shower | a comet's tail for each rock and a burst where it lands |

The whole crowd feels every effect. Whatever gathers its power draws the jewels round it (`Tug` in `GameScene.swift`), beams push aside what stands beside them, butterflies stir what they fly over, and every blow is a shock wave. This works from the first move on, also when a booster is used on an untouched board.

There is no smoke in a match or a power-up. With Low Power Mode, or when much is going on, there are fewer grains; with Reduce Motion there are none.

The stones are a simulation, not a film: 120 steps a second in three dimensions, with orbits that conserve spin, thick air that lets a crowd draw a shape and hang, gravity, bouncing on the frame and on each other, pressure waves, and stones that are steered to a goal and arrive on the beat. At most 260 are in the air, half of that in Low Power Mode, none with Reduce Motion.

| What goes off | What the stones draw |
|---|---|
| Row, Column Lightning | a beam both ways along the line |
| Blast Gem | a round blast in ruby and gold, with embers |
| Star Gem | a five-pointed star |
| Color Bomb | they fly to every jewel of the chosen colour and arrive as it is hit |
| Rainbow Gem | a whirl of all seven colours |
| Butterfly | wings |
| Heartlight Jewel | a heart, with embers that rise |
| Cross Blast, Color Storm | a cross; a whirlpool as wide as the board |
| Prismatic Surge | four fountains of crystal |
| Heartlight Overdrive | a great heart that is shaken by every beat |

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

| Booster | Effect | Coins for one |
|---|---|---|
| Hammer | Breaks any one jewel | 1,800 |
| Bomb | Explodes a 3 × 3 area | 2,600 |
| Line Blaster | Clears a row and a column | 3,000 |
| Rainbow Wand | Turns a jewel into a Color Bomb | 4,800 |
| Butterfly Swarm | Seven butterflies help where it matters | 3,600 |
| Surprise Gift | Hides a Star, a Bomb and a Butterfly. Always these three: App Review rule 3.1.1 asks for odds when what is bought is random | 4,000 |
| Color Bomb | Clears the most common colour | 3,200 |
| Shuffle | Mixes every free jewel | 1,200 |
| Extra Moves | Adds five more moves | 2,800 |
| Golden Key | Opens every lock and cracks every obstacle | 3,400 |
| Meteor Shower | Five meteors fall. You aim the first | 4,400 |
| Heart Potion | Starts Heartlight Overdrive at once | 5,000 |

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
