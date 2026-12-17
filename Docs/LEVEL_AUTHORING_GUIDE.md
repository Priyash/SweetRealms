# Level Authoring and Validation Guide

## Required level brief
Each level definition should specify unique ID, realm/chapter, move budget, objectives, blocker positions and hit points, mechanics introduced/combined, intended player lesson, difficulty intent and validation across representative deterministic seeds.

## Authoring rules
1. Introduce no more than one major mechanic in a teaching level.
2. Never place blockers so a required objective is unreachable.
3. Preserve enough movable cells for at least one legal move.
4. Avoid requiring one exact random sequence; offer multiple plausible solutions.
5. Do not use score targets as a substitute for a meaningful objective.
6. Justify move counts through simulation and playtesting.
7. Explain special-gem rules before they become essential.
8. Record intentional difficulty spikes and the recovery level that follows.

## Validation checklist
- [ ] Board is 8×8 and blocker coordinates are in bounds.
- [ ] No starting matches.
- [ ] At least one legal move exists.
- [ ] Each objective can be advanced by a legal action.
- [ ] Gravity segments and blocker hit rules match the design.
- [ ] Special-gem combinations have deterministic expected outcomes.
- [ ] Move budget tested across multiple seeds.
- [ ] Human playtest notes include completion, retries and confusing moments.
- [ ] No solution depends on a paid booster or rewarded ad.
- [ ] Difficulty is consistent with the curriculum band.

## Metrics for tuning
Use completion rate, median attempts, moves remaining on win, objective progress on loss, invalid move rate and time-to-first-valid-move. Do not tune solely to maximise session length or monetisation.
