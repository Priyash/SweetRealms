# Campaign playtest and balancing protocol

The 30-stage campaign has deterministic mechanics simulations, but these do not measure human difficulty, enjoyment, comprehension, retry tolerance or perceived fairness. Keep mechanical diagnostics separate from human outcomes; never report policy simulation as player win rate.

## Existing mechanical evidence

The simulation harness evaluates 30 authored levels over fixed seeds and full move budgets. The policy experiment compares first-legal and one-ply objective-greedy choices, recording objective completion, normalized progress, remaining moves on simulated completion, cascades, invalid moves and safety cutoffs. These identify brittle layouts and unreachable objectives; they do not predict human win likelihood.

## Human sample

Recruit 12–20 participants across new, occasional and frequent match-3 experience bands. Use informed consent and seeded test builds. Do not collect identifying information. Each participant plays one level from each band: tutorial/early (1–3), standard (4–10), blocker/collection (11–20), late challenge (21–30). Counterbalance order where possible and do not coach first attempts.

Record objective comprehension, first-move latency, attempts, remaining moves, booster use, abandonment, fairness (1–5), fun (1–5) and qualitative confusion. Use pseudonymous session IDs and report aggregate results only.

## Initial balancing hypotheses (not measured facts)

- Tutorial: >=80% of new players understand the objective without coaching.
- Early 1–5: 70–90% first-attempt completion among new/casual players.
- Mid 6–20: 45–75% first-attempt completion, with retry viable without purchase.
- Late 21–30: 25–60% first-attempt completion among frequent players, without forced booster purchase.
- Flag >20% unclear-objective feedback, any seed repeatedly producing no legal move, or any level requiring paid booster use.
- Review high seed variance; never tune only to average.

Revisit thresholds after the first cohort. Do not optimize monetization pressure by increasing frustration or introducing pay-to-win blockers.

## Change loop

1. Capture a baseline with build SHA and level definitions.
2. Identify the top three level-specific friction points.
3. Change one or two parameters per level.
4. Re-run deterministic simulations over the fixed seed matrix.
5. Run a second human cohort or within-subject comparison.
6. Compare completion, attempts, fairness and fun; keep or revert.
7. Record the decision and evidence in a versioned balance log.

| Build SHA | Level | Change | Mechanical evidence | Human sample | Outcome | Decision |
|---|---:|---|---|---|---|---|
| TBD | TBD | TBD | Seed report | n=0 until tested | Not measured | Pending |

Human testing is not yet performed. No human-balanced campaign claim is permitted until sessions are completed and reviewed.
