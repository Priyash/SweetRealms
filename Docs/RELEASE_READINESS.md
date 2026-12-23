# Sweet Realms — Production Release Readiness

**Assessment date:** 2026-12-23  
**Release status:** Not approved for App Store submission. Phase 1 device priority is iPhone 17 / 17e and iPhone 18 Pro / Pro Max. Simulator CI is not physical-device certification.

## Evidence-based status

| Area | Current evidence | Release status |
|---|---|---|
| GameCore rules | Seeded tests; stable legal-move enumeration; two-policy campaign experiment; namespaced immutable gem IDs; legacy-save migration; forced cutoff-recovery and identity-preservation tests added in follow-on branch | Pending exact-head CI; exhaustive interaction matrix remains |
| iOS build | CI workflow builds the PR on the canonical iPhone 18 Pro Max simulator and retains the four-device matrix for main/manual dispatch | Current exact-head run is queued/pending; physical devices not verified |
| SpriteKit rendering | Gem nodes indexed by immutable identity; board checkpoints diff survivor positions and animate refill entry; interruption/resize snaps to authoritative engine state | Pending exact-head simulator UI validation and physical-device profiling |
| Progress persistence | Active board, blockers, score, moves, level, objectives, status, seeded RNG and namespaced gem identity allocator are encoded; engine decoding migrates pre-identity saves | Local relaunch recovery merged in PR #8; identity migration awaits follow-on CI. Cloud/cross-device recovery remains outstanding |
| StoreKit | StoreKit 2 verification, entitlement refresh and restore plumbing | Not release-verified; sandbox matrix and server transaction recovery required |
| Purchase grants | Verified grants now have a persisted transaction ledger and pending-grant replay | Improved local crash recovery; not a server-authoritative wallet or exactly-once cross-store credit guarantee |
| Advertising | Google Mobile Ads 13.13.0 + UMP 3.1.0 integrated; consent refresh/forms/privacy options wired; ad startup/load/show gated by UMP canRequestAds; Debug uses test IDs; Release GAD_APPLICATION_IDENTIFIER and SWEETREALMS_REWARDED_AD_UNIT_ID are empty | Not monetisation-ready; real publisher app/ad IDs, published messages, regional/device validation and sandbox evidence required |
| Privacy | First-party privacy manifest present; UMP consent flow and conditional privacy-options UI integrated; no analytics provider enabled | Not complete; third-party SDK data review, approved policy, App Privacy answers and regional UMP validation required |
| Content | 30 named campaign stages; fixed-seed mechanics stress and first-legal/objective-greedy policy experiments | Simulation evidence is mechanical only; human playtesting and tuning remain required |
| Accessibility | Board, booster and hint controls have accessible labels/identifiers in follow-on branch | Partial implementation only; full VoiceOver, contrast and Dynamic Type audit remains |
| Art/audio | 26 generated AAC music/ambience/SFX resources; deterministic source generator; audio validation; dedicated portrait Atlas SVG planes, separate landscape Gameplay packs and wide RealmPreview assets; protected legacy menu backdrop retained | Automated geometry and audio validation pending exact-head CI; vector compositions still require reference comparison, provenance verification, simulator/device review and named human approval; physical listening/mix review remains |
| Release operations | CI exists; no release signing, TestFlight, crash monitoring or support operations evidence | Not complete |

## P0 — Required before external TestFlight

- [ ] Run the complete GameCore suite and iOS UI automation on every pull request.
- [ ] Expand deterministic seeded-refill and forced cutoff-recovery coverage across more blocker layouts; current tests include a scripted second-cascade fixture and assert the final-board invariant.
- [ ] Validate stable legal-move enumeration against exhaustive board fixtures and keep policy-simulation outputs as non-human mechanical evidence.
- [ ] Complete special-power × blocker × booster interaction coverage. Failed shuffle recovery is now transactional and has an impossible-topology rollback regression; exact-head CI remains pending.
- [ ] Complete exact-head CI validation for identity-preserving SpriteKit gravity/refill, selection feedback, animation-settlement input gating and interruption recovery; profile the animations on physical devices.
- [ ] Verify full active-level state persistence (board, blockers, objectives, moves, score, seed/version and status) with versioned migration and corruption fallback. Automated app-level round-trip/corruption tests are added; exact-head CI must pass. Cloud/cross-device recovery remains out of scope.
- [ ] Pass first-launch guide UI automation for all instructional steps, completion and dismissal persistence after relaunch (test added; exact-head CI pending).
- [ ] Add the remaining gameplay UI journeys for valid/invalid swaps, win/loss, booster targeting, shop, interrupted purchase and full relaunch/resume. The first-launch guide is a concise primer, not yet an action-reactive tutorial. App-level session tests now cover save/restore, corrupt-save fallback, retry, level progression and life regeneration; exact-head CI is pending.
- [ ] Complete VoiceOver labels/hints, Dynamic Type review, contrast checks and non-colour-only gem identification. Selection outline and system Reduce Motion handling are implemented in the follow-on UX branch; verify focus order and actual reduced-motion behaviour on device.
- [ ] Profile frame time, memory, node count, thermal behaviour and animation completion on supported physical iPhones.
- [ ] Configure release signing, bundle metadata, versioning, TestFlight distribution and crash diagnostics.

## P0 — Required before monetisation is enabled

- [ ] Create and configure the six App Store Connect products documented in the README, including subscription groups, pricing, localization and review metadata.
- [ ] Run StoreKit sandbox tests for success, cancellation, pending/Ask to Buy, interrupted purchase, duplicate transaction delivery, refund/revocation, expiration, renewal, restore and family/account changes.
- [ ] Implement a server-authoritative transaction verification and wallet ledger with idempotency, replay/recovery and reconciliation. Local UserDefaults is not an authoritative store of paid currency.
- [ ] Supply the publisher's production application ID through Release `GAD_APPLICATION_IDENTIFIER` and the production rewarded-ad unit through `SWEETREALMS_REWARDED_AD_UNIT_ID`; Debug uses Google's sample IDs and Release currently fails closed.
- [ ] Integrate Google User Messaging Platform (UMP) or the appropriate consent solution, gate ad requests on consent/privacy state, and validate reset/withdrawal and applicable regional flows.
- [ ] Verify reward callback semantics: grant only on the SDK's earned-reward callback; never grant on dismissal or failed presentation.
- [ ] Complete ATT decision (only if tracking is actually performed), privacy manifest and third-party SDK data-use review.

## P1 — Required before App Store submission

- [ ] Commission/approve original app icon, launch presentation, world/character/level-map art, sound effects and music with documented usage rights.
- [ ] Run deterministic multi-seed campaign simulations for all 30 levels; conduct moderated human playtests and record difficulty/recovery findings.
- [ ] Validate the 30-level Realm Atlas on supported iPhones for scroll-to-current-level, stage unlock persistence, touch targets, colour contrast, motion and VoiceOver.
- [ ] Complete localization and right-to-left layout review for selected launch languages.
- [ ] Publish privacy policy and support URL; complete App Privacy, age rating, export compliance, content rights and review notes.
- [ ] Capture current-device App Store screenshots, preview video if used, description, keywords and localized metadata.
- [ ] Run accessibility audit, security/privacy review, dependency/license review and release regression suite.
- [ ] Define operational ownership for crash triage, customer support, refunds, account deletion, incident response and rollback.

## P2 — Post-launch quality and scale

- [ ] Add privacy-reviewed, consent-aware analytics only after event purpose, retention and deletion rules are approved.
- [ ] Establish dashboards/alerts for crash-free sessions, ANR/hangs, purchase failures/refunds, level fail spikes and ad reward delivery.
- [ ] Use cohort and playtest evidence to tune D1/D7/D30, tutorial completion, move surplus and retry distribution; do not optimize for session length at the expense of player trust.
- [ ] Add optional live events/social features only after the core campaign, save system and support operations are stable.

## Release decision rule

A release gate is complete only when there is reproducible evidence (automated test, device test report, configuration validation, approved asset/license record or operational runbook). A checked source-code task is not proof of App Store compliance. Never ship with sample ad IDs, unverified purchase products, placeholder legal URLs, missing privacy disclosures or untested purchase recovery.


## Accessibility and interaction validation — 2026-12-18

- [ ] Validate the consolidated 30-level campaign, tutorial, selection/reduced-motion behaviour and VoiceOver board actions together on the exact milestone head.
- [ ] Complete physical-iPhone VoiceOver testing: 64-cell focus order, spoken labels, two-cell swap, Hammer targeting, focus restoration after cascades, and blocker state updates.
- [ ] Confirm the board accessibility landmark remains discoverable in both standard and VoiceOver modes; retain UI regression coverage for relaunch and foreground recovery.
- [ ] Complete Dynamic Type, contrast, colour-independent gem identification and Reduce Motion audits before release.


## Accelerated milestone evidence added

- Player journey acceptance and automated/manual test matrix: Docs/PLAYER_JOURNEY_ACCEPTANCE.md.
- Human campaign balancing protocol and ethical thresholds: Docs/CAMPAIGN_PLAYTEST_PROTOCOL.md. Human sessions are not yet performed.
- Physical-device animation/performance measurement protocol: Docs/PHYSICAL_DEVICE_PROFILING.md. No physical-device traces are yet available.
- Server-authoritative wallet contract and StoreKit sandbox matrix: Docs/SERVER_AUTHORITATIVE_WALLET.md. Backend and App Store Connect credentials are not present.
- UMP consent, privacy inventory and TestFlight operations checklist: Docs/PRIVACY_CONSENT_AND_TESTFLIGHT.md. Consent and production release gates remain incomplete.
- Local consumable grant delivery is transaction-ID idempotent in the player-journey milestone; it does not replace a server-authoritative wallet.


## 2026-12-23 milestone update

- The campaign atlas now has a dedicated portrait namespace: 12 SVG planes across Emerald, Crystal and Celestial, with a shared 864 × 2048 design viewBox per realm. Three dedicated wide RealmPreview assets are wired to the level-start hero, collection cards and campaign launcher thumbnail.
- Gameplay now has a separate 12-asset landscape namespace. The legacy realm assets remain available to the approved Game Menu and Settings backdrop, which was not redirected during the atlas correction.
- The CI art validator now checks the portrait Atlas namespace. A separate namespace contract test verifies Atlas/Gameplay geometry, aligned planes, legacy asset preservation and consumer routing.
- The audio validator now accepts realistic AAC variable-bitrate readings for short effects while retaining a lower bound; regression tests cover the observed 81,373 bps clip and a below-floor rejection.
- These changes are source-level progress, not release approval. The exact-head PR CI run and all manual/device/StoreKit/privacy/TestFlight gates remain outstanding.
