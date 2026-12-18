# Campaign playtest and balancing protocol

## Purpose

The 30-stage campaign has deterministic mechanics simulations, but those simulations do not measure human difficulty, enjoyment, comprehension, retry tolerance or perceived fairness. This protocol separates mechanical diagnostics from human outcomes and prevents synthetic move policies from being reported as player win rates.

## Current mechanical evidence

- The campaign simulation harness evaluates 30 authored levels over fixed seeds and a full move budget.
- The policy experiment compares first-legal and one-ply objective-greedy choices.
- Metrics include objective completion, normalized progress, remaining moves on simulated completion, cascades, invalid moves and safety cutoffs.
- These metrics can identify brittle layouts and unreachable objectives; they cannot predict a person's likelihood to win.

## Human sample and session design

Recruit 12–20 participants across three self-reported experience bands (new to match-3, occasional, frequent). Use an informed-consent script and a test build with seeded level selection. Do not collect identifying information. Each participant plays:
- A tutorial/early onboarding level (1–3).
- A standard progression level (4–10).
- A blocker or collection objective level (11–20).
- A late-campaign challenge level (21–30).

Counterbalance level order where feasible. Give no hints in the first attempt. Record whether the player understands the objective, first-move latency, attempts, remaining moves, booster use, abandonment, perceived fairness (1–5), perceived fun (1–5), and qualitative confusion. Record only aggregate, pseudonymous session IDs.

## Balancing thresholds (initial hypotheses, not facts)

Use these as review triggers, not automatic difficulty targets:
- Tutorial levels: at least 80% of first-time participants should understand the objective without coaching.
- Early levels 1–5: target 70–90% first-attempt completion among new/casual players.
- Mid campaign 6–20: target 45–75% first-attempt completion, with retries remaining viable without purchase.
- Late campaign 21–30: target 25–60% first-attempt completion among frequent players, while avoiding forced booster purchases.
- Flag a level if more than 20% of sessions report unclear objectives, if any seed repeatedly produces no legal move, or if a level requires a paid booster to make progress.
- Review any level with high variance across seeds; do not tune only to the average.

Thresholds should be revisited after the first moderated cohort. Do not optimize monetization pressure by increasing frustration or creating pay-to-win blockers.

## Change loop

1. Capture a baseline using the same build SHA and level definitions.
2. Identify the top three level-specific friction points.
3. Change one or two parameters per level (moves, score target, collection target, blocker HP/layout, or refill constraints).
4. Re-run deterministic campaign simulations over the fixed seed matrix.
5. Conduct a second human cohort or a within-subject comparison.
6. Compare completion, attempts, fairness and fun; keep or revert the change.
7. Record each decision in a versioned balance log with rationale and evidence.

## Balance log template

| Build SHA | Level | Change | Mechanical evidence | Human sample | Outcome | Decision |
|---|---:|---|---|---|---|---|
| TBD | TBD | TBD | Seed matrix/report link | n=0 until tested | Not measured | Pending |

## Release gate

No claim of human-tested balance is allowed until actual sessions are completed and results reviewed. Simulator/policy outputs are labelled mechanical simulations only.
