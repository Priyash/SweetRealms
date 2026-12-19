# Campaign Simulation and Regression Harness

## Purpose

CampaignSimulationTests runs every authored launch level against a fixed seed matrix. It checks deterministic engine mechanics and board stability over the complete configured move budget. The XCTest attachment records per-level average score, average target-colour collection, objective completion count and maximum observed cascade.

The harness deliberately uses the engine's first legal hint for repeatability. It is a mechanical stress policy, **not** a human-like strategy and not a difficulty rating. Objective completion under this policy must not be interpreted as player win rate.

## Seed matrix

The launch campaign is exercised with seeds 1, 7, 19, 42, 73, 101, 2026 and 20261218. A representative level is run twice to verify identical metrics and failure output.

## Per-turn invariants

- A hinted move is accepted and consumes one turn.
- The engine does not hit its cascade safety cutoff.
- The completed board has no immediate matches and has at least one legal move.
- TurnResult.boardPlayable agrees with the engine's playable state.
- Every event snapshot retains 8×8 geometry.
- The final event is turnCompleted.
- Blocker count never increases.

Booster regressions independently cover hammer target validation, prism collection, blocker damage on blast paths, and convergence of the final event snapshot with the authoritative engine state.

## How to use the report

Use the generated XCTest attachment as a deterministic baseline. A level with poor objective progress is a candidate for manual playtesting, not an automatic reason to change its move budget. Tune difficulty only after human playtests record completion rate, retries, moves remaining, objective progress on loss, invalid move rate and time-to-first-valid-move. Do not tune solely to maximise session length or monetisation.


## Policy comparison experiment

`CampaignPolicySimulationTests` adds a second, objective-aware move policy alongside the original first-legal stress policy. The engine now exposes `legalMoves()` in stable row-major order, and `hint()` delegates to the first element so hints and simulations share one move-validity implementation.

The objective-greedy policy evaluates each legal move on a copied engine and uses a transparent immediate-value heuristic: score, target-colour collection, blockers cleared, cascade count and special-gem creation. Stable move order breaks ties. It is intentionally a shallow heuristic, not a search algorithm or a model of human decision-making.

The policy report records:
- Completed objectives per run and normalized objective progress at the end.
- Remaining moves when a simulated run completes its objectives.
- Score, target-colour collection, blockers remaining and cascade metrics.
- Invalid move submissions and cascade safety cutoffs.

The current matrix is four fixed seeds × 30 campaign levels × two policies. The report is useful for comparing deterministic engine behaviour and identifying levels that merit human playtesting. It does **not** estimate real-player completion probability, retry count, retention, or perceived difficulty. The greedy policy has no booster usage and no look-ahead beyond one move.

Before changing campaign targets, collect moderated playtest observations including retries, move surplus on wins, objective progress on losses, booster use, invalid swaps and time-to-first-valid-move.
