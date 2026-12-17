# Sweet Realms — Product Specification

**Product direction:** a skill-first fantasy match-3 adventure. The board is the product; progression, collection and monetisation should amplify the puzzle rather than interrupt or manipulate it.

## Product promise
A polished, readable, one-handed puzzle experience with satisfying cascades, learnable special-gem interactions and a fantasy world worth restoring. Players should understand why a move worked, why a level was won or lost, and what they can do differently next time.

## Design principles
1. **Frictionless core loop.** Portrait-first, thumb-reachable controls, fast board response, readable objectives and clear move count.
2. **Skill before randomness.** Boards must have legal moves, no accidental starting matches, and understandable special-gem rules.
3. **Readable cause and effect.** Show swap → clear → gravity → refill → cascade as distinct, coherent beats.
4. **Fair challenge and recovery.** Difficulty should test planning, not hidden rules or unavoidable luck. Avoid engineered near-misses and deceptive wins.
5. **Autonomy and competence.** Players choose whether to use boosters or rewarded ads; mechanics are taught progressively.
6. **Short-session friendly.** Save progression reliably; never require constant check-ins to protect progress.

## Core loop
1. Read the level goal and remaining moves.
2. Scan the board and choose a legal adjacent swap.
3. Animate and validate the swap.
4. Resolve matches, special gems, blocker damage, gravity and refill.
5. Present score/objective progress and cascade feedback.
6. Continue, win, or lose with a clear explanation and fair next action.

## Cognitive design and player motivation

Match-3 should reward learnable in-game skills, not make claims about raising general intelligence or improving memory outside play.

- **Fast visual scanning:** make gem silhouettes, colours and legal swaps easy to parse at a glance.
- **Deliberate planning:** create optional deeper decisions around L/T setups, special-gem creation, cascades and blocker sequencing.
- **Working-memory support:** keep move counts, objectives, booster charges and blocker health visible; do not force players to memorize hidden state.
- **Spatial reasoning:** use gravity lanes and blocker-separated segments only when their rules are visually legible.
- **Player variety:** support quick intuitive clears, thoughtful multi-move planning and mastery challenges. Do not assume unverified market archetype percentages are universal audience facts.

Use variable outcomes only as a by-product of transparent board rules and seeded/random refill. Cascades and lucky drops may delight, but never tune the generator to manufacture repeated near-wins or disguise a loss. Difficulty should follow teach → practice → combine → challenge → recovery, with breathing-room levels after demanding sequences.

Self-Determination Theory is a useful design lens: build competence through understandable early wins and mastery feedback; autonomy through optional boosters, hints and rewarded ads; relatedness through later opt-in social features. Do not penalize players for declining social features or missing daily attendance.

## Engagement and retention measurement

The first-session goal is a playable board immediately, with in-board teaching and no front-loaded walls of text. Optimize for portrait ergonomics, fast restart/resume and a complete short-session unit of progress. Realm restoration, collections and story milestones should provide long-horizon meaning; daily/weekly events are optional layers after core gameplay is robust.

Measure D1/D7/D30 cohorts, tutorial completion, level-fail spikes, session duration, move surplus, retries, objective progress, voluntary ad opt-in and crash-free sessions. A D7 retention figure above 20% may be used as an external stretch reference for mature match-3 products, not a guaranteed benchmark, universal pass/fail threshold or reason to add pressure mechanics. Segment by acquisition source, geography, platform/version and cohort maturity; interpret retention alongside player-reported fairness and qualitative playtests.

## First 60 seconds / onboarding
- Start directly in a playable, low-complexity level.
- Teach one action at a time: swap adjacent gems, make three, observe gravity/refill.
- Introduce a four-match line gem only after the basic match.
- Explain special-gem effects in-place with short, skippable callouts.
- Do not introduce blockers, multiple objectives, boosters, shop, lives and subscriptions simultaneously.
- Keep the first level forgiving; persist tutorial completion.

## First 30-level curriculum
This is a design curriculum, not a claim that all 30 levels are already authored or playtested.

| Level band | Teaching / challenge | Guardrail |
|---|---|---|
| 1–3 | Basic swaps, score, collection; one blocker type | One new rule at a time |
| 4–6 | Four-match line gem | Provide a clear setup and space to see the effect |
| 7–10 | Five-match prism and colour collection | Avoid dependence on rare colour distributions |
| 11–15 | Bomb gem and blocker hit points | Teach area effects and blocker semantics |
| 16–20 | Mixed objectives and special combinations | Keep objective priorities legible |
| 21–25 | Segmented gravity and denser blockers | Avoid layouts that make regions unreachable |
| 26–30 | Multi-step planning and combined mechanics | Increase decisions, not opacity or randomness |

Every level must be validated for no starting matches, at least one legal move, reachable objectives, blocker access, move-budget rationale and repeatable simulation/playtest evidence.

## Difficulty and level authoring
- Introduce a mechanic, give a low-pressure practice, then combine it with a learned mechanic.
- Use difficulty waves: teach, consolidate, challenge, recovery.
- Tune from completion rate, move surplus/deficit, retry count and objective progress.
- Keep objectives achievable with more than one viable strategy where possible.
- A shuffle must preserve blocker topology and produce a match-free, playable board; otherwise surface a clear recovery state.
- Do not call a level fair until tested across multiple seeds and by human players.

## Progression and fantasy metagame
- Add a realm map with chapter/level nodes and visible restoration milestones.
- Use original characters, realm guardians and story fragments as optional progression rewards.
- Collections should reward play without requiring daily attendance.
- Daily quests and weekly events remain optional and transparent.
- Social features are later-stage work, not prerequisites for core progression.

## Monetisation principles
- Rewarded ads are opt-in, labelled and grant the stated reward only after verified completion.
- Purchases are explicit, restore-capable where applicable, and tested in StoreKit sandbox.
- No forced interstitials, hidden pricing, deceptive countdowns, engineered near-misses or paid progression walls.
- Free play must remain coherent; monetisation must not control the puzzle outcome.

## Analytics and privacy
Analytics must be purposeful, minimal and documented. Do not collect precise location, contacts or free-form personal data for puzzle tuning. Define consent, retention and deletion policies before enabling a provider. The event catalogue below is a proposed contract; no analytics SDK or collection is enabled by this document.

| Event | When | Properties |
|---|---|---|
| tutorial_step_viewed | Tutorial step appears | step_id, level_id |
| tutorial_step_completed | Step completed/skipped | step_id, completion_method |
| level_started | Board becomes playable | level_id, attempt_number, board_seed_version |
| move_submitted | Player attempts swap | level_id, valid, move_index |
| move_resolved | Engine finishes turn | level_id, score_delta, cascade_count, blockers_damaged, specials_created |
| objective_progressed | Objective changes | level_id, objective_type, progress_delta |
| level_completed | Win reached | level_id, moves_remaining, duration_bucket |
| level_failed | Loss reached | level_id, failure_reason, objective_progress_bucket |
| booster_used | Booster applied | booster_type, level_id |
| rewarded_ad_result | Ad flow ends | placement_id, reward_type, result |
| purchase_result | StoreKit outcome | product_id, result, verified |

Never log raw board snapshots or user-entered content by default.

## Success measures
Track D1/D7/D30 retention, tutorial completion, level completion/retry distributions, move surplus, objective progress, invalid-swap rate, cascade distribution, input-to-feedback latency, crash-free sessions, rewarded-ad opt-in/completion and purchase/refund outcomes. Treat external retention benchmarks as context, not guarantees or reasons to compromise player trust.

## Release gates
- Deterministic GameCore tests and simulation coverage.
- UI automation for onboarding, completion/failure, boosters and resume.
- Physical-device performance, thermal and memory profiling.
- VoiceOver, contrast and colour-independent gem identification.
- StoreKit sandbox, restore, interrupted purchase and transaction recovery.
- Ad consent, privacy manifest and App Privacy disclosures.
- Original app icon, world/character art, sound, localization and App Store metadata.
