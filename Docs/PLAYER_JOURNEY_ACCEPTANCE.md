# Player journey acceptance matrix

This document defines the automated and manual journey gates for the player-facing milestone. Simulator automation is evidence of app behaviour on the listed simulator only; it is not a substitute for device or human validation.

## Automated coverage

| Journey | Current automated evidence | Remaining acceptance |
|---|---|---|
| First launch | Three-step guide, completion, skip/dismiss persistence UI test | Confirm focus order, readable layout at larger text sizes, and actual first-time user comprehension |
| Campaign map | 30 stages, locked progression, selection and return to board UI test; GameSession progression persistence tests | Human comprehension of unlock frontier and stage identity |
| Valid swap | GameCore and GameSession deterministic engine tests | UI animation completion and input gating under rapid repeated touch |
| Invalid swap | GameSession test verifies no move, score or board mutation | UI feedback is clear, non-colour dependent and announced accessibly |
| Win | GameSession test verifies terminal persistence, reward cap and no duplicate reward after relaunch; UI test opens win result and advances to next level | Exact-head CI and physical-device acceptance |
| Loss | GameSession test verifies zero-move terminal save, life debit and relaunch recovery; UI test routes out-of-lives result to shop | Exact-head CI and physical-device acceptance |
| Hammer | GameSession test verifies blocked target is free and valid target charges once | VoiceOver target workflow and animation settlement on device |
| Prism / Shuffle | GameSession tests verify charge semantics, no normal move debit and playable board after shuffle | UI confirmation and visual effect timing |
| Shop | UI smoke test opens and dismisses shop; StoreManager uses verified StoreKit transactions | StoreKit configuration/sandbox matrix and interrupted purchase recovery |
| Settings | UI smoke test opens and dismisses settings | Dynamic Type and VoiceOver review |
| Interruption | UI smoke test backgrounds and reactivates app; GameScene reconciles to authoritative session state | Phone call, audio route, memory pressure and real device interruption checks |
| Relaunch | Campaign home and GameSession persistence tests | Full mid-animation terminate/relaunch scenario |

## Purchase recovery

Verified StoreKit consumable grants are delivered with a transaction-ID receipt in the same persisted wallet snapshot as coin/life balances. If the app terminates before StoreManager acknowledges delivery, replay is idempotent and does not credit the wallet twice. This is local crash recovery only; server-authoritative cross-device wallet reconciliation remains a separate release gate.

## Test execution contract

1. Run GameCore unit tests on every PR.
2. Run app unit tests and the gameplay UI suite on the designated iPhone 18 Pro iOS 27.2 simulator.
3. Build all four supported simulator destinations: iPhone 17, 17e, 18 Pro and 18 Pro Max.
4. Install and launch on the three non-UI-test simulators.
5. Capture failing test names, exact commit SHA and relevant CI job log before fixing.
6. Re-run the complete suite on the new exact head; never reuse a previous green result after a commit changes.

## Manual usability session

Recruit at least five people who have not seen the game. Include a mix of casual and frequent puzzle-game players. Do not coach during the first run. Ask each participant to:
- Start a new game and explain the objective in their own words.
- Complete or attempt a valid swap and recover from an invalid swap.
- Identify all six gem types without relying on colour alone.
- Find and use each booster, including Hammer targeting.
- Reach a win or loss outcome using a seeded test build, then navigate the result screen.
- Open the shop, dismiss it, background the app and resume.
- Complete the journey with VoiceOver enabled in a separate accessibility session.

Record completion, time-to-first-understood-move, invalid-action recovery, navigation errors, verbal confusion, and a 1–5 confidence rating. Obtain consent before recording. Do not collect names, contact details or unrelated personal information. Report aggregate observations only.

## Exit criteria

- All automated checks pass on the exact PR head.
- No P0 crash, soft lock, state divergence, duplicate reward or lost purchase.
- All six gem types are distinguishable by shape/symbol/texture as well as colour.
- VoiceOver focus order and action descriptions are verified on an actual device.
- Human sessions are completed and findings are converted into prioritized balancing/UX issues.
