# 30-Level Launch Campaign Design

## Product intent

The first thirty levels are the opening chapter of a 300-level roadmap. They should teach the core loop, create a sense of growing mastery, and end with a satisfying capstone. They are not intended to be a compressed endgame. Difficulty should rise through strategic variety and mechanic combinations, not relentless reductions in moves or inflated objectives.

## Pacing map

| Levels | Player experience | Objective design |
|---|---|---|
| 1–3 | Welcome and confidence | Score/matching only; no blockers or collection quota |
| 4–5 | Learn colour collection | One collection objective at a time; open board |
| 6 | Learn blocker interaction | Blockers introduced without a colour quota |
| 7–9 | Guided combination | Add one learned objective at a time; include an open-board breather |
| 10 | First chapter finale | First combined challenge, with a generous move budget |
| 11–14 | Build planning skill | Gradually raise collection and blocker complexity |
| 15 | Recovery | Open board and comfortable move budget |
| 16–19 | Mastery | Tougher blocker layouts and larger collection goals |
| 20 | Second chapter finale | Combined objectives with more moves than ordinary stages |
| 21–24 | Strategic variety | Vary layouts and target colours; avoid monotonically shrinking moves |
| 25 | Recovery | Open board before the final stretch |
| 26–29 | Final preparation | Combine learned mechanics with measured increases |
| 30 | Launch capstone | A memorable, fair exam with a generous move budget |

## Difficulty contract

- Teach a mechanic in isolation before asking players to combine it with another.
- Keep early levels free of simultaneous collection and blocker requirements.
- Use recovery levels after dense sequences; not every level must be harder than the previous one.
- Preserve at least 20 moves in the authored launch campaign. Finale levels receive extra room.
- Keep collection targets close to the available move budget; the player should have room to make setup moves and recover from imperfect cascades.
- Do not require boosters, purchases, rewarded ads, a specific random refill, or one exact move sequence.
- Score is a baseline objective in the current game model. It should remain a modest threshold rather than a hidden third difficulty wall.
- Keep the 300-level endless progression separate from the authored first chapter. Its scaling must not retroactively make launch levels punishing.

## Chapter structure

The 30-level chapter has three acts of ten levels. Each act follows teach → practice → combine → challenge → recover. Levels 10, 20 and 30 are milestone encounters. Levels 15 and 25 deliberately reduce blocker pressure to let players regain confidence and enjoy the core matching loop.

## Validation before release

Automated seeded simulation verifies board stability and objective reachability under repeatable move policies; it does not estimate human win rate. The first-legal-hint policy is a mechanical stress test only. Human playtests must measure:

- first-attempt completion rate and median attempts per level;
- moves remaining on wins;
- collection and blocker progress on losses;
- whether players understand the objective and the blocker damage rule;
- whether players can identify more than one plausible strategy;
- frustration reports and voluntary retry intent.

Tune a level only when simulation and player evidence agree. Do not create artificial near-wins or tune the campaign to force booster purchases.

## 300-level expansion principles

Keep chapter themes, objective recipes and difficulty metadata data-driven. Future chapters should introduce at most one new major mechanic per teaching beat, reuse familiar mechanics in new spatial layouts, and add occasional optional mastery goals rather than making every level longer or harder. Each 30-level chapter should have a distinct visual identity, a clear narrative restoration milestone and a predictable recovery cadence.


## World-map implementation direction

The launch campaign has three acts of ten levels. Present them as a connected, scrollable realm journey rather than a flat level grid: Verdant Kingdom (1–10), Frostspire Highlands (11–20), and Emberfall Citadel (21–30). Use a winding luminous trail, jewel-like numbered nodes, locked gates, checkmarked completed stages, and special crown nodes at 10/20/30. The active stage is the brightest focal point; future levels remain visible but not selectable.

The map must read as a world, not as a shop menu: soft terrain silhouettes, layered realm colour, distant landmarks, subtle star/particle details and clear spatial progression. Each level keeps its authored name and remains reachable by a comfortable tap target. The scroll position opens near the player's current stage. The world map must not reset an in-progress board merely because the player opens it and chooses the current stage.
