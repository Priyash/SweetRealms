# Advertising consent, privacy and release operations

## Current state

The app privacy manifest declares no first-party tracking/data collection and includes the UserDefaults required-reason API declaration. Google Mobile Ads uses Google's official test ad unit in Debug; Release ad initialization is disabled until consent and publisher configuration exist. No analytics provider is enabled.

This manifest does not certify third-party SDK behaviour. Review privacy manifests and data collection declarations for the exact shipped SDK versions. Production publisher IDs, UMP flow, approved privacy policy, App Store privacy answers, signing assets, crash-monitoring credentials and TestFlight evidence are not present.

## UMP acceptance

1. Add official Google User Messaging Platform SDK at a version compatible with the selected Mobile Ads SDK.
2. Update consent information before deciding whether an ad request is allowed.
3. Present required consent form and respect consent status, privacy-options requirement and regional signals.
4. Provide persistent privacy-options entry point where required.
5. Never load/show ads before consent permits it.
6. Deliver rewarded callback at most once.
7. Handle no-fill, offline, consent unavailable, dismissal and SDK errors without blocking gameplay.
8. Test EEA, UK, Switzerland, US state privacy regimes and non-regulated regions with debug geography/test devices.
9. Keep Release ads disabled until regional tests pass and production IDs are configured.

## Privacy inventory

For first-party and every SDK, document data element/purpose, identity linkage, collection trigger, retention/deletion, processor/sharing, security, regional transfer and App Store privacy category. Review SDK upgrades for required-reason APIs, data collection, tracking, ATT and manifest changes. Do not add analytics/attribution without approved purpose, retention and disclosures. Publish privacy policy/support URL and reconcile with App Store Connect privacy answers.

## Signing, diagnostics and TestFlight

- Register final App ID, capabilities and entitlements.
- Configure distribution certificate/profile/team and secure CI secrets outside source control.
- Set bundle metadata, version/build, icons, launch assets, orientations and minimum OS.
- Configure privacy-conscious crash diagnostics, symbol upload and alert routing.
- Verify dSYM/archive upload; test controlled crash in non-production.
- Run archive validation and export compliance review.
- Upload internal TestFlight; validate install, upgrade, restore, offline behaviour and crash-free startup.
- Complete screenshots, description, age rating, review notes, privacy/support URLs and product metadata.
- Provide App Review test account and purchase instructions.

External gates: developer team, signing assets, App Store Connect access, production publisher IDs, privacy-policy approval, UMP regional evidence, crash-monitoring account and physical-device/TestFlight testers. Never commit certificates, private keys or service credentials.
