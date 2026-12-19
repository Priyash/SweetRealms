# Sweet Realms — Engineering Architecture and Roadmap

## Current architecture
- **GameCore:** board state, matching, swaps, specials, blockers, gravity/refill, scoring and playable-board checks.
- **GameSession:** level state, objectives, lives, coins, boosters and local persistence.
- **GameScene:** SpriteKit input, rendering, animation and haptics.
- **SwiftUI:** app shell and HUD.
- **StoreKit 2 / ads adapter:** commerce and optional rewarded-ad integration.

Dependency direction is UI → session → GameCore. GameCore must remain deterministic, platform-independent and free of UIKit, SpriteKit and StoreKit dependencies.

## Confirmed engineering risks

### 1. Synchronous resolution hides animation phases
GameEngine resolves all cascades/refills before the renderer receives a final TurnResult. SpriteKit cannot faithfully animate match-clear → drop → refill → next cascade as separate states.

**Target:** introduce an immutable ordered turn-event stream: swap, match found, special activated, gems cleared, blockers damaged, gems fell, gems spawned, cascade started and turn completed. Each event contains stable coordinates and minimal render data. Keep an aggregate result API during migration.

### 2. SpriteKit node churn
The board backdrop, frame and 64 tile nodes persist across checkpoints. Gem sprites are indexed by immutable namespaced identity, with a coordinate index for touch and clear feedback; survivors are moved between coordinates instead of being recreated. Blocker nodes persist by grid point. Gem aura/badge children are rebuilt only when the gem's visual kind or power changes.

**Remaining target:** profile the identity-driven diff on physical devices, reduce unnecessary particle/node work only when measurements justify it, and validate resize/re-entry edge cases.

### 3. Cascade safety cutoff
resolve stops after a configurable internal test budget (30 waves in production) and reports `resolutionLimitReached`. It then runs bounded playable-board recovery. The follow-on branch adds a deterministic test-only wave limit and a scripted refill sequence/cursor, with regression coverage for a forced cutoff and a reproducible second cascade.

**Remaining target:** broaden cutoff/refill fixtures across blocker-separated gravity segments and verify recovery diagnostics on more pathological boards.

### 4. Playable-board fallback
`GameEngine.isPlayable` exposes the stable-board invariant, and `shuffle()` returns whether recovery succeeded. Impossible blocker layouts are reported as unplayable instead of silently succeeding. The follow-on branch tests forced cutoff recovery to a stable playable board and preserves gem identities through shuffle.

**Remaining target:** extend the recovery matrix across more blocker topologies and keep the explicit no-move outcome when topology makes play impossible.

### 5. Blocker/objective semantics
Blockers occupy cells and segment gravity. Damage must be consistent across matches, line blasts, bombs, prisms and boosters. Scoring/collection must count gems, not blocker cells.

**Target:** one tested contract: each affected blocker takes at most one hit per resolution wave; define direct intersection and orthogonal adjacency consistently across powers. Keep gem scoring/collection separate from blocker damage.

### 6. Randomness and reproducibility
GameEngine uses a Codable seeded generator for deterministic board creation, refill and replay. The follow-on branch also persists a namespaced gem identity allocator and a scripted-refill cursor for exact regression reproduction.

**Remaining target:** include a compact seed/engine version in local diagnostics and consented analytics only; never collect board/player data without an approved purpose and retention policy.

### 7. Rendering/performance
A large clear can create up to 96 physics nodes, and each gem uses multiple SpriteKit nodes. Profile on supported physical devices before tuning effects.

**Target:** measure frame time, node count, memory and animation completion; cap/aggregate particles on large clears; consider lightweight emitters or pooled sprites only if measured beneficial.

## Current implementation status (2026-12-18)

- **Completed:** seeded random generation, immutable turn checkpoints, cascade-budget reporting, post-resolution playability reporting, seeded regression stress tests, and sequential SpriteKit checkpoint consumption.
- **Completed in hardening branch:** persistent backdrop/frame/tile nodes across normal checkpoints; explicit `GameEngine.isPlayable`; `shuffle()` now reports recovery success; regression tests cover a fully blocked impossible topology and successful shuffle recovery.
- **Completed in release-hardening branch:** verified StoreKit purchase grants are recorded in a persisted transaction ledger and replayed after relaunch until consumed; SpriteKit can pause on app interruption and reconcile to the authoritative GameCore board on foregrounding; an evidence-based release-readiness matrix is published in `Docs/RELEASE_READINESS.md`.
- **Completed in the current follow-on branch, pending CI:** namespaced immutable gem identities, deterministic legacy-save migration, identity-driven survivor gravity/refill, and snap-to-authoritative interruption/resize recovery; tests cover identity preservation, cross-level namespaces, Codable allocator continuity and forced cascade-cutoff recovery.
- **Still open:** exhaustive blocker/power/booster matrix; deeper win/loss and interrupted-turn UI automation; moderated campaign playtests; StoreKit sandbox and server-authoritative wallet; UMP consent and production ad configuration; full accessibility audit; physical-device profiling; final art/audio and App Store operations.
- **Validation caveat:** PR #4 CI passed all six iOS 27.2 simulator jobs and PR #4 was merged. The release-hardening changes are pending their own pull-request CI. Simulator validation does not replace physical-device testing.

## Current engineering batch — 2026-12-18

- Merged PR #16 after all four iOS 27.2 simulator jobs passed on its exact head, including GameCore tests, four simulator builds/launches and the iPhone 18 Pro gameplay UI smoke suite.
- Added a stable row-major `GameEngine.legalMoves()` API. `hasPossibleMoves()` and `hint()` now share this single legality implementation, avoiding separate move-enumeration logic in deterministic agents.
- Added a deterministic campaign experiment comparing first-legal and one-ply objective-greedy policies across 30 levels and four fixed seeds. It records objective completion, normalized progress, remaining moves on simulated completion, cascade metrics, invalid moves and safety cutoffs. The report explicitly does not represent human win rates or retries.
- PR #17's campaign-policy work is awaiting its exact-head simulator CI. The follow-on branch implements namespaced gem identity, diff-driven SpriteKit survivor gravity/refill and deterministic interruption recovery; that branch requires its own exact-head CI. Broader blocker-layout refill/cutoff coverage, exhaustive interaction coverage, physical-device profiling, purchase verification, consent and full accessibility remain separate release gates. The follow-on tests now include a scripted refill that forces a reproducible second cascade and persists its cursor across save/restore.

## Implementation sequence

### Phase A — correctness and observability
- Add seeded/reproducible GameCore tests.
- Add explicit resolution safety status and stable-board recovery.
- Enforce the post-resolution board invariant.
- Expand special-combo, blocker, gravity and objective tests.
- Add a simulation harness for level seeds and move availability.

### Phase B — event-driven resolution
- Define immutable event types and stable ordering.
- Emit events while preserving final state/result APIs.
- Test event order and board snapshots at each phase.
- Consume events sequentially in GameScene; lock input until the queue drains.
- On resize/backgrounding, snap to authoritative final state.

### Phase C — persistent SpriteKit scene graph
- Separate static geometry from dynamic gem/blocker layers.
- Index nodes by GridPoint and update only changed positions.
- Preserve gem identity through gravity and special transformations.
- Make resize a geometry update, not a full scene teardown.
- Verify interrupted animations and scene re-entry.

### Phase D — level content and progression
- Author and validate first 30 levels using the product curriculum.
- Simulate multiple seeds and playtest before tuning targets.
- Build realm map, chapter rewards and character/story progression.
- Add optional daily/weekly content only after core stability is measured.

### Phase E — release hardening
- UI tests, accessibility, localization and physical-device profiling.
- StoreKit sandbox and transaction recovery.
- Ad consent and privacy compliance.
- Production art/audio and App Store metadata.

## Engineering acceptance criteria
- No unresolved matches after a completed turn.
- Playability is guaranteed where blocker topology permits; otherwise return a clear recoverable state.
- Every resolution has a traceable ordered event sequence.
- Model and rendered board converge after completion, resize, backgrounding and interruption.
- GameCore tests are deterministic and reproduce failing boards.
- Frame time/node count are measured on physical devices before performance claims.
- Purchases/ads are not called production-ready until sandbox, consent and recovery checks pass.


## Batch milestone — 2026-12-18

- Added the gameplay UI smoke-test target and simulator workflow coverage for campaign HUD, settings navigation, shop navigation and relaunch restoration.
- Added a deterministic campaign simulation matrix covering all 30 authored stages, eight fixed seeds and each level's full move budget.
- Added booster and blocker regressions for hammer validation, prism collection, blast damage, blocker-vs-gem scoring and authoritative terminal event snapshots.
- Added Docs/CAMPAIGN_SIMULATION.md to define what the mechanical metrics mean and prevent first-legal-move results from being mistaken for player difficulty or win-rate data.
- Pending validation: the complete batch must pass GameCore tests, app builds on all four simulator devices and UI smoke tests before merge.


## Gem identity and animation recovery batch — 2026-12-18

- Gem identity is now a Codable, immutable namespace/sequence pair. The namespace is derived from the deterministic engine seed; a monotonic per-engine sequence prevents reuse after a gem is cleared and distinguishes newly seeded level engines.
- Legacy saves and fixture boards without identity metadata are normalized deterministically during engine decoding/initialization. The engine persists its namespace and next identity sequence so future refills continue without aliasing.
- Special-gem creation and prism transformation retain the identity of the gem being transformed.
- Turn-event board snapshots carry the identities. SpriteKit now indexes gem nodes by identity and keeps a coordinate index for input/clear feedback. Gravity and refill diffs move the existing survivor node from its prior position; newly spawned gems enter from above their gravity segment.
- Background/foreground and resize recovery cancel stale actions and snap directly to the authoritative GameCore board.
- Regression coverage now checks unique IDs, namespace isolation between seeded engines, identity preservation through gravity, allocator continuity after Codable restore, legacy save migration and deterministic forced safety-cutoff recovery.
- UI smoke coverage adds accessible board/booster/hint identifiers and foreground recovery checks.

**Validation status:** changes are on the follow-on engineering branch and require exact-head four-device simulator CI. No physical-device animation/performance claim is made.

## Remaining after this batch

- Run and review exact-head simulator and UI test results; repair any failures before merge.
- Extend special-power × blocker × booster and win/loss/save-resume UI coverage.
- Complete moderated campaign playtests and tune levels from player outcomes, not policy-agent results.
- Production commerce still requires App Store Connect product configuration, sandbox evidence and a server-authoritative transaction/wallet backend.
- Ads still require publisher IDs, consent SDK integration/configuration and regional validation.
- Privacy, VoiceOver/Dynamic Type/contrast audit, physical-device profiling, release signing, crash diagnostics and TestFlight operations remain explicit release gates.


## Session recovery testability batch — 2026-12-18

- GameSession now accepts an injected UserDefaults store and clock, and can disable its background life-regeneration task for deterministic tests. Production defaults and the periodic timer remain unchanged.
- Added a dedicated iOS unit-test target with coverage for active-level save/restore (including gem identities), corrupt-save fallback, retry reset, level progression persistence, clock-driven life regeneration, currency persistence/clamping, one-time daily rewards, booster charge semantics and terminal win/loss recovery.
- Terminal-state regression found and fixed a persistence edge case: a final move is now clamped to zero so a loss save remains valid on relaunch; victory currency uses the same capped persistence path as ordinary coin grants.
- The tests must pass alongside the existing GameCore and gameplay UI suites on the iPhone 18 Pro simulator before this batch is considered complete.
## Gameplay invariant matrix — follow-on batch

- Added corner/edge resolution coverage for row, column, bomb and prism powers at all four board corners.
- Added a blocker-separated gravity regression proving survivor identities cannot cross between vertical gravity segments.
- Added explicit clear/refill event-pair ordering checks and authoritative terminal snapshot assertions.
- Added a six-seed × 30-level initial-board identity/playability matrix to catch duplicate or legacy identities in authored campaign starts.
- These are deterministic engine invariants, not human difficulty or win-rate evidence.

**Next remaining work:** finish the expanded GameCore interaction matrix for special-power × blocker × booster semantics; add deterministic session-level tests for win/loss, retry and save corruption recovery; complete first-launch/tutorial and full gameplay UI journeys; then conduct human campaign playtests and tune levels from observed outcomes. Production commerce, consent, privacy, accessibility and physical-device profiling remain release gates.



## First-launch and booster correctness milestone — 2026-12-18

- Added a lightweight, three-step first-launch guide covering adjacent matches, special jewels, objectives and optional boosters. Completion is persisted locally; players can skip it, and it does not return after relaunch.
- Added an XCUITest journey for first-launch display, each guide step, completion, and persisted dismissal after app relaunch. Existing simulator smoke tests explicitly start with the guide completed so their outcomes remain isolated.
- Hardened Prism activation: a requested colour with no matching gems returns an invalid no-op. It no longer enters empty-seed resolution, where board recovery could otherwise change the board and make the activation appear successful.
- Added a deterministic GameCore regression proving an absent-colour Prism leaves the board, blockers and seeded random stream unchanged.
- This milestone adds the onboarding entry path, not a live action-reactive tutorial. A future tutorial iteration should teach swaps and special-gem creation in-context without blocking the first playable board.


## Campaign world-map milestone — 2026-12-18

- Add a scrollable Realm Atlas with three visually distinct chapter trails, all 30 authored stage nodes, named level labels, milestone crowns at levels 10/20/30 and a glowing current-stage marker.
- Unlock progression follows actual level victories and is persisted independently from the current active save. Selecting a locked stage is rejected; selecting the in-progress stage resumes its saved board rather than resetting it.
- Add UI coverage for map entry, all thirty stage nodes, locked-stage affordances and returning to the board.
- The map is a code-rendered first pass using native SwiftUI gradients, trail paths, light and shapes. Original illustrated realm landscapes, character moments and device visual QA remain future art/release work.


## Tactile selection and motion accessibility milestone — 2026-12-18

- Add a distinct jewel selection ring and short pulse so touch state is obvious before the second jewel is chosen.
- Clear transient selection state on touch cancellation and app interruption; do not let stale highlights survive authoritative recovery.
- Respect the system Reduce Motion setting across gem entrance/fall, hint pulse, swap rotation, clear particles, board impact and cascade timing.
- Keep a short, direct state transition in reduced-motion mode so moves remain understandable without decorative movement.


## Animation queue settlement hardening — 2026-12-18

- SpriteKit now tracks the maximum gem fall/entrance duration scheduled by each refill checkpoint.
- The ordered turn-event queue waits for that checkpoint's scheduled visuals to settle before advancing and only unlocks player input after the terminal event.
- Reduce Motion uses the shorter no-travel path; interruption/resize recovery still cancels queued actions and reconciles directly to the authoritative engine state.
- Exact-head UI tests and physical-device frame/latency profiling remain required.


## Consolidated accessibility and campaign milestone — 2026-12-18

- Integrate the Realm Atlas, selection feedback, Reduce Motion, and VoiceOver board navigation on one milestone branch rather than stacked feature PRs.
- VoiceOver board cells expose row/column, gem kind, special power and crystal-lock hit points; adjacent selection drives the existing GameSession and SpriteKit resolution path.
- Keep a stable board accessibility container identifier in both VoiceOver and standard accessibility modes so UI automation and assistive-technology grouping do not remove the board landmark.
- Simulator UI regressions must cover board discoverability and foreground recovery with the accessibility container present. Physical-device VoiceOver focus order, rotor behaviour, touch exploration, contrast and Dynamic Type remain manual release gates.
- The exact-head four-device iOS simulator matrix is required after the combined branch is complete; no individual feature branch is considered a release candidate.


## Accelerated milestone delivery — 2026-12-18

- PR #24: campaign/accessibility, pending exact-head simulator validation.
- PR #25: player journey regression, invalid swap/booster tests, VoiceOver assertions, win/loss UI journeys and crash-safe idempotent local StoreKit grant delivery. Depends on #24.
- PR #38: human campaign playtest and balancing protocol. Depends on #25.
- PR #39: physical-device animation/performance profiling protocol. Depends on #38.
- PR #40: server-authoritative StoreKit wallet contract, UMP/privacy and TestFlight release gates. Depends on #39.
- External gates remain: human participants, four physical iPhones, App Store Connect products and sandbox accounts, production wallet backend/database/credentials, publisher IDs and UMP regional validation, Apple signing assets, crash-monitoring account and TestFlight access.
- Documentation and simulator automation do not establish human playtest, physical-device, production commerce, consent or App Store readiness. Each PR must pass its exact-head CI after its predecessor is merged.


## Event-driven gameplay feel 2.0 — 2026-12-19

- Expand the immutable GameCore event stream from coarse clear/refill checkpoints into swap, cascade, special activation, blocker damage, clear, survivor fall, spawn and terminal phases.
- Include stable gem identity movement diffs, spawned-gem metadata, special-power activations and blocker HP deltas alongside authoritative snapshots.
- SpriteKit consumes the new phases in order, animates special and blocker feedback, separates survivor fall from new-gem entrance, and keeps the input gate closed through terminal settlement.
- Reduce Motion preserves semantic ordering while shortening travel and pulses. Interruption recovery invalidates stale callbacks and reconciles to the authoritative final board.
- GameCore regression tests cover phase ordering, blocker deltas, survivor identity, spawn identity, prism activation and deterministic event streams.
- Exact-head iOS simulator CI, rapid-input/interrupt UI coverage and physical-device profiling remain required before release claims.
