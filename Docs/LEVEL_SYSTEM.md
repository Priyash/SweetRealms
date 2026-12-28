# Level system

Levels are data. `levels.json` (in `Packages/GameCore/Sources/GameCore/Resources`) holds 150 measured levels: three journeys of fifty, ten levels in each kingdom on every journey. After level 150 the last thirty return with other colours and new boards, but their difficulty is not balanced one by one: before levels 91 to 150 were balanced, a boss there was won 85 % of the time and a warm-up 60 %.

| File (in `Packages/GameCore/Sources/GameCore`) | Job |
|---|---|
| `LevelConfig.swift` | The level format, the catalogue with `schemaVersion` and `tuningBucket`, and the store for a downloaded one |
| `DifficultyCurve.swift` | Roles, targets, when each mechanic arrives, which shape and how many colours |
| `DifficultyModel.swift` | Difficulty score, par and move buffer as formulas, with measured constants |
| `LevelGenerator.swift` | Turns a plan into a level; same number and seed, same level |
| `LevelValidator.swift` | Checks the data, plays levels with simulated players, and balances them |
| `BoardShape.swift`, `SpawnRules.swift` | Outlines; colours, weights and the pity rule |

`GameScene` picks the panel for the outline, keeps falling jewels out of the gaps and ignores touches there. `GameSession` builds each board with `LevelDefinition.makeEngine(attempt:)`.

## The curve

Each kingdom is one chapter of ten levels: relief, lesson, two levels of practice, wall, relief, lesson, two of practice, boss. The first chapter opens more gently and has no wall before its boss. A level brings at most one new mechanic. A new obstacle stays alone for two more levels before it meets an older one. Goals and outlines carry no rule to remember, so they may join earlier.

## Realm Masters

The boss level that ends each stretch of a kingdom belongs to its master: Oakheart (Emerald, levels 10, 60, 110), Glacira (Aurora, 20, 70, 120), Astrion (Celestial, 30, 80, 130), Coralyn the seahorse (Sapphire Reef, 40, 90, 140) and Ignar the dragon (Emberpeak, 50, 100, 150). The master stands in the free strip between board and shelf. Its heart bar is what is still missing from the level's goals, averaged over the goals, so it is empty exactly when the level is won. Rules, goals and moves of these levels are unchanged.

A master beaten for the first time leaves boosters in the Inbox, once per level: Golden Keys from Oakheart, Heart Potions from Glacira, Meteor Showers from Astrion, Butterfly Swarms from Coralyn, Blasts from Ignar; one on the first journey, two on the second, three on the third. It joins the Companions in the Collection and smiles on the map. Code: `RealmMaster.swift`.

See [The cast](CAST.md) for how the characters live.

Win bands for the simulated average player, first try, no boosters: lesson 92–100 %, warm-up and relief 86–99 %, standard 64–84 %, gatekeeper 36–52 %, boss 42–58 %.

**These are bots, not people.** They compare levels with each other. Real win rates need real players.

## Campaign

| Level | Role | New | Board | Colours | Goals | Moves | Bot wins | With 2 boosters |
|---|---|---|---|---|---|---|---|---|
| 1 | tutorial | matching | square | 5 | score 18,500 | 16 | 97 % | 97 % |
| 2 | warmUp | collecting a colour | square | 5 | score 14,500, amethyst 47 | 17 | 96 % | 99 % |
| 3 | tutorial | ice | square | 5 | score 19,500, obstacles 4 | 18 | 96 % | 98 % |
| 4 | standard |  | square | 6 | score 16,000, obstacles 8 | 21 | 77 % | 90 % |
| 5 | standard |  | square | 6 | score 9,000, sapphire 34, obstacles 8 | 21 | 84 % | 94 % |
| 6 | standard |  | square | 6 | score 9,000, emerald 34, obstacles 8 | 19 | 79 % | 89 % |
| 7 | relief |  | square | 5 | score 14,500, ruby 47 | 17 | 95 % | 99 % |
| 8 | tutorial | shaped boards | clover | 5 | score 10,500, amethyst 36 | 18 | 97 % | 100 % |
| 9 | standard |  | leaf | 6 | score 7,500, citrine 31 | 20 | 78 % | 94 % |
| 10 | boss |  | butterfly | 6 | score 10,000, pearl 37 | 25 | 55 % | 75 % |
| 11 | relief |  | gemstone | 5 | score 12,000, emerald 45, obstacles 4 | 19 | 97 % | 99 % |
| 12 | tutorial | honey | square | 5 | score 19,500, obstacles 4 | 18 | 97 % | 98 % |
| 13 | standard |  | icicles | 6 | score 14,000, obstacles 8 | 21 | 76 % | 92 % |
| 14 | standard |  | hourglass | 6 | score 7,000, citrine 29, obstacles 6 | 24 | 82 % | 95 % |
| 15 | gatekeeper |  | snowflake | 6 | score 8,500, pearl 31, obstacles 10 | 20 | 51 % | 74 % |
| 16 | relief |  | twinPrisms | 5 | score 8,000, sapphire 28 | 18 | 95 % | 100 % |
| 17 | tutorial | crates | square | 5 | score 23,500, obstacles 6 | 18 | 97 % | 98 % |
| 18 | standard |  | lantern | 6 | score 13,000, obstacles 8 | 20 | 78 % | 90 % |
| 19 | standard |  | crystal | 6 | score 4,500, amethyst 23, obstacles 6 | 15 | 82 % | 92 % |
| 20 | boss |  | palace | 6 | score 10,000, citrine 37, obstacles 10 | 21 | 55 % | 68 % |
| 21 | relief |  | cloud | 5 | score 11,500, sapphire 44, obstacles 4 | 19 | 97 % | 98 % |
| 22 | tutorial | chained jewels | square | 5 | score 16,500, held jewels 4 | 17 | 97 % | 98 % |
| 23 | standard |  | crown | 6 | score 13,500, held jewels 8 | 23 | 74 % | 92 % |
| 24 | standard |  | halo | 6 | score 5,500, amethyst 22, held jewels 4 | 22 | 76 % | 96 % |
| 25 | gatekeeper |  | star | 6 | score 6,500, citrine 27, obstacles 4, held jewels 4 | 20 | 50 % | 68 % |
| 26 | relief |  | heart | 4 | score 42,500, pearl 89 | 19 | 95 % | 98 % |
| 27 | tutorial | two-layer ice | square | 5 | score 19,500, obstacles 4 | 17 | 96 % | 98 % |
| 28 | standard |  | twinIsles | 6 | score 12,000, obstacles 8 | 22 | 77 % | 92 % |
| 29 | standard |  | sunburst | 6 | score 6,000, ruby 26, obstacles 8 | 21 | 79 % | 94 % |
| 30 | boss |  | throne | 6 | score 10,000, amethyst 37, obstacles 10 | 26 | 55 % | 75 % |

## Boards

Twenty outlines: the square and nineteen shapes, none used in two kingdoms. Emerald: clover, leaf, butterfly. Crystal: gemstone, icicles, hourglass, snowflake, twin prisms, lantern, crystal, palace. Celestial: cloud, crown, halo, star, heart, twin isles, sunburst, throne.

A new shape needs a case in `BoardShape` and a panel: `blender_kit/board_rim.py OUT name`, then `board_panel.py Assets.xcassets RIM.png name`. The validator refuses an outline without a panel.

## Stations on the map

One frame for every level: the number inside, and below it three places that only stars the player has won fill. `LevelMark` reads the level's data:
a crown above the frame for a boss, a gem for a milestone (a new idea begins, or a round ten). The mark never says how well a level was played.

## Knobs, and what they really do

Measured on level 15 (tuned to 51 %) and level 20 (55 %) with 400 runs each: `LevelForge levers 15`.

| Knob | Where | Level 15 | Level 20 |
|---|---|---|---|
| Three moves fewer / more | `moves` | 32 % / 71 % | 32 % / 71 % |
| One colour fewer | `colorCount`, `spawnWeights` | 97 % | 99 % |
| Goal colour weight 0.7 / 1.3 | `spawnWeights` | 28 % / 76 % | 22 % / 87 % |
| Square board, obstacles in the middle / at the edge | `gridMask`, `obstacles` | 73 % / 73 % | 86 % / 71 % |
| Without the pity rule | `pity` | 39 % | 42 % |

- Colour count is a sledgehammer. Never change it to fix a level that is a little off.
- Moves are the fine tool: about six to eight points each.
- Where obstacles stand matters less than expected. For level 20 the edge was even harder.
- A shaped board costs 15 to 30 points against the square.

## Guardrails

- **No moves left:** found after every turn; the same jewels are shuffled until a move exists.
- **Pity:** with three moves left, or when at most four jewels of the goal colour are on the board, that colour falls more often (1.8 and 1.6 times). It changes odds only and never plants a match.
- **Booster hint:** after two defeats at a wall the shelf lights up a suitable booster. It never touches the board or its random numbers.
- **Repeatable:** a player's first try uses the level's own seed, later tries a seed worked out from it. The same try always gives the same board.
- **Stars** come from spare moves or from a high score, both measured on the level itself. See [SCORING_AND_PROGRESSION.md](SCORING_AND_PROGRESSION.md).

## Changing levels without an update

Hand a file to `SweetRealmsApp.levelStore.install(data)`. It is checked as a whole, stored, and used from the next launch. Another `tuningBucket` marks an A/B variant, a higher `revision` a correction. A level already begun keeps the goals it started with. **Still to do:** the app has no server to download from yet.

## Commands

```
cd Packages/GameCore
swift run -c release LevelForge calibrate            # measure yields again after a rule change
swift run -c release LevelForge tune levels.json 400  # build and balance all levels
swift run -c release LevelForge level levels.json 15  # one level again
swift run -c release LevelForge report                # measure the levels in the app
swift run -c release LevelForge levers 15             # what each knob does
```
