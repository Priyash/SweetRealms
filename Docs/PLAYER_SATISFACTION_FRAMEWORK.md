# Sweet Realms — Player Satisfaction Framework

**Purpose:** Make every play session rewarding at more than one timescale. Sweet Realms should feel satisfying in the moment, build a sense of skill over repeated play, and make longer-term progress emotionally meaningful. Social recognition is an optional fourth layer, never a dependency.

## The four layers

### 1. Moment-to-moment satisfaction — “That felt good”
The core match-3 interaction must be tactile, readable and responsive.

- A legal swap responds immediately; an invalid swap is explained with a restrained, consistent return animation.
- Match clear, blocker damage, gravity, refill and cascades read as distinct causal beats.
- Special gems have unmistakable silhouettes and understandable effects.
- Score, collection and objective progress acknowledge the action that caused them.
- Sound, haptics, particles and motion reinforce the action without obscuring the board or delaying the next move.

**Player promise:** I understand what happened, and the interaction feels great.

**Design checks:** input-to-feedback latency; invalid-swap rate; animation completion time; cascade readability in usability tests; accessibility with sound and colour removed.

### 2. Mastery satisfaction — “I figured that out”
The game should reward observation, planning and learning rather than dependence on lucky refills.

- Give players enough board information to compare meaningful moves.
- Teach each mechanic in a low-pressure context before combining it with others.
- Let special-gem combinations produce legible, learnable outcomes.
- Use blocker layouts and segmented gravity to create planning problems with reachable solutions.
- Make failure understandable: show the remaining objective gap and preserve a credible strategy for the next attempt.
- Allow more than one viable strategy where practical; do not make a single hidden move the only answer.

**Player promise:** My decisions matter, and I can get better.

**Design checks:** multiple-seed simulation; move-surplus distribution; objective progress on failed attempts; tutorial comprehension; playtest evidence that players can explain why a move was useful.

### 3. Progression satisfaction — “I’m building something”
The longer arc should give puzzle wins context and a visible sense of accomplishment.

- Levels contribute to restoring distinct fantasy realms, not just advancing an endless number counter.
- Use clear chapter milestones, realm transformations, guardian encounters and optional story fragments.
- Collections should celebrate play and discovery without requiring daily attendance or purchases.
- Unlocks should be previewable and their requirements transparent.
- A short session should still produce a clear, saved unit of progress.

**Player promise:** My effort adds up to something I care about.

**Design checks:** level-to-milestone cadence; milestone comprehension; save/resume reliability; collection completion paths; player interviews on emotional connection to realms and characters.

### 4. Social satisfaction — “I can share this”
Social features can amplify pride and friendly connection, but must remain optional.

- Start with shareable achievements, personal bests and opt-in challenges.
- If leaderboards or asynchronous competition are added, make scoring rules and time windows transparent.
- Do not gate core levels, rewards or story behind invites, contacts or social posting.
- Avoid pressure mechanics that punish players for missing a day or falling behind friends.

**Player promise:** I can celebrate with others without being forced to compete or connect.

**Design checks:** opt-in rate; hide/mute controls; fairness and abuse review; confirmation that core progression remains complete without social participation.

## Satisfaction across a session

| Moment | Primary satisfaction | Supporting response |
|---|---|---|
| First move | Immediate | Fast, clear swap and match feedback |
| First cascade / special | Immediate + mastery | Explain the chain and special effect |
| Difficult board | Mastery | Readable goals, blockers and move choices |
| Level completion | Immediate + progression | Clear win, objective summary and saved reward |
| Chapter milestone | Progression | Visible realm restoration and meaningful unlock |
| Personal best / shared result | Social (optional) | Shareable card or opt-in challenge |

## Difficulty and emotional pacing

Use a teach → practice → combine → challenge → recover rhythm. Vary cognitive demand rather than making every level harder. Give players occasional low-pressure boards after demanding sequences, and make recovery options understandable before a player spends a scarce resource.

A near-miss may occur naturally, but do not tune board generation to manufacture repeated almost-wins, disguise losses as wins, or imply that a purchase changes the random outcome. Rewarded ads and purchases remain explicit and optional.

## Instrumentation principles

Measure whether the experience is satisfying; do not optimize a single metric at the expense of trust.

- **Immediate:** input-to-feedback latency, invalid swaps, animation skips, cascade counts and usability observations.
- **Mastery:** objective progress, moves remaining, strategy diversity, retries and multi-seed level completion.
- **Progression:** milestone reach, save/resume success, unlock comprehension and qualitative realm attachment.
- **Social:** voluntary sharing and challenge participation, with clear opt-outs.

Use aggregated, purpose-limited events. Do not log raw board snapshots or free-form personal data by default. Analytics are a proposed measurement contract, not permission to enable a provider or collect data without the required privacy work.

## Release acceptance

A feature is not “satisfying” merely because it increases session length or repeat attempts. Validate that players can:

1. Explain why a move worked and what changed on the board.
2. Identify at least one meaningful decision on a challenging level.
3. Describe what their progress unlocked or restored.
4. Complete the core progression without social participation, forced ads or purchases.
5. Pause and resume without losing earned progress.

Use simulator tests for correctness, automated simulations for level robustness, and human playtests for emotional outcomes. Do not claim human-validated satisfaction from telemetry alone.


## Gameplay Feel & Satisfaction 2.0 implementation contract

The four layers connect into one coherent loop:

- **Moment-to-moment:** ordered swap, cascade, special, blocker, clear, fall, spawn and refill beats; bounded clear particles; concise match/cascade callouts; synchronized sound routing; independently configurable haptics; and an interruptible input lock that settles only at the authoritative terminal checkpoint.
- **Mastery:** objective counters remain visible; special and blocker changes are explicit; the win summary awards one to three stars from remaining moves (25% and 50% thresholds); hints and readable failure states support learning rather than hidden luck.
- **Progression:** best star records persist per level; the 30-stage atlas displays earned stars; twelve authored landmark milestones restore from saved campaign progress; chapter finales at levels 10, 20 and 30 include a transparent bonus reward.
- **Optional social:** a victory can be shared through the system share sheet. Sharing never unlocks content or changes rewards.

Star thresholds are deterministic: one star for a completed level, two when at least one quarter of the authored move budget remains, and three when at least half remains. Replays can improve but never downgrade a saved record. The chapter-finale bonus is 200 coins on top of the standard 80-coin clear reward.

### Evidence and remaining production gates

Automated tests cover star thresholds, best-record persistence, chapter reward presentation, landmark progression, the share action and haptic settings. Simulator tests do not certify human emotional response or physical-device frame pacing.

The repository contains procedural high-resolution gem and board textures and vector-rendered atlas environments, but it does **not** yet contain commissioned 2K/4K layered realm environment masters, companion/collectible artwork, or final original audio files listed in the asset manifest. Those require documented ownership/licensing and final device listening/visual review before production-art completion. Physical iPhone profiling and moderated player playtesting remain explicit acceptance gates; they must not be reported as completed from CI alone.
