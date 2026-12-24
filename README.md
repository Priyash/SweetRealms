# Sweet Realms

An original fantasy match-3 adventure for iOS, built with SwiftUI, SpriteKit and StoreKit 2.

## Current implementation
- 8×8 jewel board with six jewel types, procedurally rendered 1,024×1,024 jewel textures and a 1,536×1,536 board backdrop (2× raster scale), plus mipmapping and entrance animation.
- Match detection, adjacent swaps, safe gravity/refill and cascading chains. Gems have immutable namespaced identities preserved through swaps, gravity, special transformations, deterministic save/restore and refill animation.
- Four-in-a-row creates a line-blast gem; five-in-a-row creates a prism gem; T/L intersections create bombs. Special swaps support row+column crosses, bomb blasts, prism+colour clears and prism+prism board clears.
- Score targets, move limits, level progression, win/lose states and local active-level save/resume (board, blockers, objectives, moves, score, status and deterministic RNG state).
- Hammer, Prism and Shuffle boosters with a coin wallet; free move hints, crystal-lock blockers with hit points, collection objectives, score goals, daily rewards and 30-minute life regeneration.
- Fantasy-themed HUD, identity-driven SpriteKit gravity/refill animation, interruption recovery, persisted first-launch guide, level feedback and treasure shop.
- StoreKit 2 purchase verification, deduplicated consumable coin/life grants, subscription entitlement refresh and restore purchases.
- Rewarded-ad adapter interface; real ad delivery requires an ad SDK and account configuration.

## Product and engineering plans

- [Product specification](Docs/PRODUCT_SPEC.md) — core loop, onboarding, first-30-level curriculum, fair monetisation, analytics and release gates.
- [Engineering roadmap](Docs/ENGINEERING_ROADMAP.md) — confirmed architecture risks and phased correctness, event-driven animation and rendering work.
- [Level system](Docs/LEVEL_SYSTEM.md) — difficulty curve, level format, simulator, balancer and board shapes.
- [Level authoring guide](Docs/LEVEL_AUTHORING_GUIDE.md) — level design constraints and validation checklist.
- [Player satisfaction framework](Docs/PLAYER_SATISFACTION_FRAMEWORK.md) — immediate, mastery, progression and optional social satisfaction, with design checks and ethical measurement.
- [Event-driven gameplay and animation feel](Docs/EVENT_DRIVEN_GAMEPLAY_FEEL.md) — ordered turn events, identity-based animation, interruption recovery and feel acceptance gates.
- [Production release readiness](Docs/RELEASE_READINESS.md) — evidence-based P0/P1/P2 release gates and external dependencies.
- [Player journey acceptance](Docs/PLAYER_JOURNEY_ACCEPTANCE.md) — automated/manual journey matrix and test protocol.
- [Campaign playtest protocol](Docs/CAMPAIGN_PLAYTEST_PROTOCOL.md) — human cohort design, balancing hypotheses and ethical guardrails.
- [Physical-device profiling](Docs/PHYSICAL_DEVICE_PROFILING.md) — Instruments workloads and device performance acceptance.
- [Server-authoritative wallet](Docs/SERVER_AUTHORITATIVE_WALLET.md) — StoreKit transaction verification, ledger and backend API contract.
- [Privacy, consent and TestFlight](Docs/PRIVACY_CONSENT_AND_TESTFLIGHT.md) — UMP, disclosures, signing, diagnostics and release gates.
- [Visual direction](Docs/VISUAL_DIRECTION.md) — approved fantasy palette, board-first composition, gem identity, motion and accessibility rules.

## Build
Requirements: Xcode 26.2+, iOS 18+ (made for iPhone 16 and later) and XcodeGen. Google Mobile Ads 13.13.0 is installed through Swift Package Manager. The pure Swift puzzle engine and its tests live in `Packages/GameCore`.

\`\`\`sh
brew install xcodegen
xcodegen generate
open SweetRealms.xcodeproj
\`\`\`

Run the core engine regression suite, then generate and build the iOS app:

```sh
swift test --package-path Packages/GameCore
xcodegen generate
xcodebuild -resolvePackageDependencies -project SweetRealms.xcodeproj -scheme SweetRealms
xcodebuild build -project SweetRealms.xcodeproj -scheme SweetRealms -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2'
```

Select an iOS simulator or device and build the SweetRealms scheme. Run the GameEngineTests test target.

## App Store Connect products
Create these identifiers exactly:
- \`com.priyash.sweetrealms.coins.small\` — consumable, 500 coins
- \`com.priyash.sweetrealms.coins.medium\` — consumable, 1,400 coins
- \`com.priyash.sweetrealms.coins.large\` — consumable, 3,500 coins
- \`com.priyash.sweetrealms.lives.pack\` — consumable, five lives
- \`com.priyash.sweetrealms.premium.monthly\` — auto-renewable subscription
- \`com.priyash.sweetrealms.premium.yearly\` — auto-renewable subscription

Configure subscription groups, localizations, prices, tax/banking and review metadata in App Store Connect. Test with StoreKit Configuration and sandbox accounts.

## Monetisation status
StoreKit 2 purchase plumbing is implemented, but App Store products must be created and tested before purchases are live. Consumable grants are applied only after verified transactions and deduplicated on-device. A production wallet should add server-side transaction recovery. Google Mobile Ads 13.13.0 and Google UMP 3.1.0 are integrated through Swift Package Manager. UMP consent refresh/form presentation/privacy-options handling is wired into app startup and ad requests are gated by the SDK's canRequestAds state. Debug uses Google's official test app/ad-unit IDs and EEA test geography. Release fails closed because the publisher application ID is intentionally empty until configured and rewarded-ad delivery remains disabled until production publisher IDs, published privacy messages and regional validation are supplied. Test ads are not revenue-generating production inventory.

## Production release status

Sweet Realms is an active development build, not an App Store release candidate. See the [Production Release Readiness](Docs/RELEASE_READINESS.md) document for the evidence-based release gates. Simulator CI passing does not certify physical-device performance, accessibility, privacy compliance, purchase recovery, or App Review readiness.
