# Advertising consent, privacy and release operations

## Current state

- The app includes a privacy manifest declaring no first-party tracking and no first-party collected-data types, plus the UserDefaults required-reason API declaration.
- Google Mobile Ads is integrated with Google's official test ad unit in Debug.
- Release ad initialization is intentionally disabled until consent and publisher configuration are supplied.
- There is no enabled analytics provider in the current product spec.
- This repository does not contain production publisher IDs, a completed UMP consent flow, an approved privacy policy, App Store Connect App Privacy answers, release signing assets, crash-monitoring credentials or TestFlight evidence.

The current privacy manifest is not a blanket certification of third-party SDK behaviour. Review the current SDK privacy manifests and data collection declarations for the exact dependency versions shipped.

## UMP implementation acceptance

1. Add the official Google User Messaging Platform SDK at a version compatible with the selected Google Mobile Ads SDK.
2. On launch, request consent information update before deciding whether an ad request is permitted.
3. Present a required consent form when the SDK indicates one is available.
4. Respect consent status, privacy options requirement, regional regulation and restricted data processing signals.
5. Provide a persistent privacy-options entry point when required by the SDK.
6. Do not load or show ads before consent gates permit it.
7. Ensure reward callback is delivered at most once for a completed rewarded-ad reward.
8. Handle no-fill, offline, consent unavailable, form dismissal and SDK errors without blocking core gameplay.
9. Test EEA, UK, Switzerland, US state privacy regimes and non-regulated regions with Google's debug geography/test devices.
10. Keep Release ad initialization disabled until the full matrix passes and production IDs are configured.

## Privacy inventory and disclosures

Before submission, create a data inventory for first-party and every third-party SDK:
- Data element and purpose.
- Whether linked to identity or device.
- Collection trigger and whether optional.
- Retention and deletion policy.
- Processor/controller and sharing.
- Encryption, access controls and regional transfer.
- App Store privacy label category and tracking declaration.

Review every SDK upgrade for new required-reason APIs, collected data, tracking, ATT use and privacy manifest changes. Do not add analytics or attribution until the purpose, retention, consent and disclosures are approved. Publish a privacy policy and support/contact URL, then reconcile its statements with App Store Connect App Privacy answers.

## Signing, diagnostics and TestFlight checklist

- Register the final App ID and configure capabilities and entitlements.
- Configure distribution certificate, provisioning profile, team and secure CI secrets outside source control.
- Set production bundle metadata, version/build numbers, icons, launch assets, supported orientations and minimum OS.
- Configure crash diagnostics with privacy-conscious collection, symbol upload and alert routing.
- Verify dSYM and archive upload; test a controlled crash in a non-production build.
- Run archive validation and export compliance review.
- Upload an internal TestFlight build; validate install, upgrade, restore, offline behaviour and crash-free startup.
- Complete App Store screenshots, description, age rating, review notes, privacy URL, support URL and product metadata.
- Run App Review test account and purchase instructions.

## Explicit external gates

This repository cannot prove completion of account-owned Apple Developer Program/App Store Connect actions. Required inputs include the developer team, signing assets, App Store Connect access, production publisher identifiers, privacy-policy approval, UMP regional test evidence, crash-monitoring account and physical-device/TestFlight testers. Do not commit certificates, private keys, App Store API keys or service credentials.
