# Advertising consent, privacy and release operations

## Current state

The app privacy manifest declares no first-party tracking/data collection and includes the UserDefaults required-reason API declaration. Google UMP 3.1.0 is integrated through Swift Package Manager. Consent information is refreshed on app launch, required forms are presented, a privacy-options entry point appears when required, and rewarded-ad startup/load/show paths are gated on UMP canRequestAds. Debug uses Google's official test application ID and rewarded-ad unit; EEA geography is forced only with the explicit --uitesting-ump-eea argument. Release carries Google's sample application ID, which the app treats as not set up, and an empty SWEETREALMS_REWARDED_AD_UNIT_ID, so Release shows no ads until the publisher supplies both. No analytics provider is enabled.

This manifest does not certify third-party SDK behaviour. Review privacy manifests and data collection declarations for the exact shipped SDK versions. Production publisher IDs, approved AdMob privacy messages, regional UMP validation, approved privacy policy, App Store privacy answers, signing assets, crash-monitoring credentials and TestFlight evidence are not present.

## UMP acceptance

1. UMP 3.1.0 is added via the official Swift Package Manager distribution.
2. Consent information is refreshed on each app launch.
3. Required consent forms are loaded/presented; consent errors fail closed unless UMP reports a prior valid consent.
4. Privacy-options UI is shown only when the SDK reports it is required.
5. Rewarded-ad SDK startup, load and present paths check UMP canRequestAds.
6. Debug uses the official test app ID/ad unit and EEA debug geography.
7. Remaining validation: publish AdMob privacy messages, verify EEA/UK/Switzerland/US-state/non-regulated flows on test devices, test consent revocation and ad no-fill/offline paths.
8. Keep Release ads disabled until a real publisher app ID and rewarded-ad unit are configured and the regional matrix passes.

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
