# Sweet Realms

An original fantasy match-3 adventure for iOS, built with SwiftUI, SpriteKit and StoreKit 2.

## What is in the game

- **Levels:** 150 tuned levels on 19 board shapes, three journeys through five kingdoms, each kingdom with its own Realm Master, and endless ones after that. See [Level system](Docs/LEVEL_SYSTEM.md).
- **Play:** six jewels, seven power jewels, twelve boosters, seven obstacles, four kinds of held jewel, Prismatic Surge and Heartlight Overdrive. One continuous physics board.
- **Around it:** Home, the living Realm Atlas, Shop, Collections, Events, Inbox, daily treasure, daily quests, profile and settings.
- **Sound:** four themes, four ambience beds and 37 effects, all original. See [Sound](Docs/SOUND.md).
- **Money:** seven App Store products through StoreKit 2, and rewarded ads behind Google's consent flow.
- **Care:** VoiceOver, Reduce Motion, power saving, separate sound levels, and saved progress in the middle of a level.

## Product and engineering plans

- [Product specification](Docs/PRODUCT_SPEC.md) — core loop, onboarding, first-30-level curriculum, fair monetisation, analytics and release gates.
- [Engineering roadmap](Docs/ENGINEERING_ROADMAP.md) — confirmed architecture risks and phased correctness, event-driven animation and rendering work.
- **[Play it on your iPhone](Docs/PLAY_ON_YOUR_IPHONE.md)**
- [Scoring and progression](Docs/SCORING_AND_PROGRESSION.md) — points, stars, rewards, streaks and signing in.
- [The cast](Docs/CAST.md) — the fox, the Realm Masters and the friends of each kingdom.
- [Level system](Docs/LEVEL_SYSTEM.md) — difficulty curve, level format, simulator, balancer and board shapes.
- [Level authoring guide](Docs/LEVEL_AUTHORING_GUIDE.md) — level design constraints and validation checklist.
- [Player satisfaction framework](Docs/PLAYER_SATISFACTION_FRAMEWORK.md) — immediate, mastery, progression and optional social satisfaction, with design checks and ethical measurement.
- [Event-driven gameplay and animation feel](Docs/EVENT_DRIVEN_GAMEPLAY_FEEL.md) — ordered turn events, identity-based animation, interruption recovery and feel acceptance gates.
- **[Release guide](Docs/AppStore/RELEASE_GUIDE.md) — the steps from here to the App Store.**
- [Production release readiness](Docs/RELEASE_READINESS.md) — evidence-based P0/P1/P2 release gates and external dependencies.
- [Player journey acceptance](Docs/PLAYER_JOURNEY_ACCEPTANCE.md) — automated/manual journey matrix and test protocol.
- [Campaign playtest protocol](Docs/CAMPAIGN_PLAYTEST_PROTOCOL.md) — human cohort design, balancing hypotheses and ethical guardrails.
- [Physical-device profiling](Docs/PHYSICAL_DEVICE_PROFILING.md) — Instruments workloads and device performance acceptance.
- [Server-authoritative wallet](Docs/SERVER_AUTHORITATIVE_WALLET.md) — StoreKit transaction verification, ledger and backend API contract.
- [Privacy, consent and TestFlight](Docs/PRIVACY_CONSENT_AND_TESTFLIGHT.md) — UMP, disclosures, signing, diagnostics and release gates.
- [Visual direction](Docs/VISUAL_DIRECTION.md) — approved fantasy palette, board-first composition, gem identity, motion and accessibility rules.

## Build
Requirements: Xcode 26.2+, iOS 18+ (made for iPhone 16 and later) and XcodeGen. Google Mobile Ads 13.13.0 is installed through Swift Package Manager. The pure Swift puzzle engine and its tests live in `Packages/GameCore`.

```sh
brew install xcodegen
xcodegen generate
open SweetRealms.xcodeproj
```

Run the core engine regression suite, then generate and build the iOS app:

```sh
swift test --package-path Packages/GameCore
xcodegen generate
xcodebuild -resolvePackageDependencies -project SweetRealms.xcodeproj -scheme SweetRealms
xcodebuild build -project SweetRealms.xcodeproj -scheme SweetRealms -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.2'
```

Select an iOS simulator or device and build the SweetRealms scheme. `SweetRealms.storekit` lets the shop be tried in the simulator before the products exist.

## App Store Connect products
Create these identifiers exactly:
- `com.priyash.sweetrealms.coins.small` — consumable, 10,000 coins
- `com.priyash.sweetrealms.diamonds.chest` — consumable, 500 diamonds
- `com.priyash.sweetrealms.diamonds.royal` — consumable, 1,500 diamonds
- `com.priyash.sweetrealms.bundle.value` — consumable, 3 hours of endless lives, 750 diamonds and 3 Hammers
- `com.priyash.sweetrealms.lives.pack` — consumable, five lives
- `com.priyash.sweetrealms.premium.monthly` — auto-renewable subscription
- `com.priyash.sweetrealms.premium.yearly` — auto-renewable subscription

Configure subscription groups, localizations, prices, tax/banking and review metadata in App Store Connect. Test with StoreKit Configuration and sandbox accounts.

## Monetisation status
StoreKit 2 purchase plumbing is implemented, but App Store products must be created and tested before purchases are live. Consumable grants are applied only after verified transactions and deduplicated on-device. A production wallet should add server-side transaction recovery. Google Mobile Ads 13.13.0 and Google UMP 3.1.0 are integrated through Swift Package Manager. UMP consent refresh/form presentation/privacy-options handling is wired into app startup and ad requests are gated by the SDK's canRequestAds state. Debug uses Google's official test app/ad-unit IDs and EEA test geography. Release builds carry Google's sample application ID and no ad unit, which the app treats as "no ads": no ad is requested and the free-life offer is hidden until real IDs are set in `project.yml`.

## Production release status

Sweet Realms is an active development build, not an App Store release candidate. See the [Production Release Readiness](Docs/RELEASE_READINESS.md) document for the evidence-based release gates. Simulator CI passing does not certify physical-device performance, accessibility, privacy compliance, purchase recovery, or App Review readiness.
