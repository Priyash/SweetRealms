# From here to the App Store

The app builds in Xcode 27 on GitHub, in Debug and in App Store form, and its tests pass on an iPhone simulator. The steps below need your accounts, so only you can do them. Do them in order. Run `python3 Tools/release_check.py` at any time to see what the project itself is still missing.

## 1. Play it on your iPhone

Follow [PLAY_ON_YOUR_IPHONE.md](../PLAY_ON_YOUR_IPHONE.md). A free Apple account is enough. Judge look, feel, sound and difficulty before spending money on the rest.

## 2. Register with Apple

**Before you start:** if your employer has rules about apps you publish in your own name, check them first. Use your personal Mac and your personal Apple account.

1. On your iPhone, install the **Apple Developer** app. In India enrolment works only there, not on the website.
2. Sign in with your personal Apple account. It needs two-factor authentication and your legal name, spelled as on your identity document.
3. Open Account, Enroll Now, and choose **Individual**. Your legal name will be shown as the seller.
4. Take the photo of your identity document when asked, accept the agreement, and pay the yearly fee (99 US dollars, shown in rupees).
5. Wait for the confirmation e-mail. It can take from a day to several weeks; if the app says "Unable to Continue", write to Apple Developer Support.
6. Put your team ID (developer.apple.com, Account, Membership details) in `project.yml` next to `DEVELOPMENT_TEAM`, run `xcodegen generate`.
7. In App Store Connect, open Business and complete the Paid Apps agreement with bank and tax details. Shop products do not load without it.

## 3. App Store Connect

1. My Apps, the plus sign, New App: platform iOS, bundle ID `com.priyash.sweetrealms` (Xcode registers it the first time you archive with your team; or add it by hand under Identifiers with Game Center, iCloud and In-App Purchase). Any text works as SKU, for example `sweetrealms-1`. The name, subtitle, keywords, description and review notes are in [listing.json](listing.json). Check that the name is free.
2. Create the seven products with exactly these IDs. You choose the prices; the last column is what the shop picture shows and what the balance was worked out for.

| Product ID | Type | Name | Gives | Price in India |
|---|---|---|---|---|
| `com.priyash.sweetrealms.coins.small` | Consumable | Pile of Coins | 10,000 coins | ₹99 |
| `com.priyash.sweetrealms.diamonds.chest` | Consumable | Gem Chest | 500 diamonds | ₹299 |
| `com.priyash.sweetrealms.diamonds.royal` | Consumable | Royal Bundle | 1,500 diamonds | ₹799 |
| `com.priyash.sweetrealms.bundle.value` | Consumable | Value Bundle | 3 hours of endless lives, 750 diamonds, 3 Hammers | ₹499 |
| `com.priyash.sweetrealms.lives.pack` | Consumable | Life Elixir | 5 lives | ₹49 |
| `com.priyash.sweetrealms.premium.monthly` | Subscription, 1 month | Royal Pass Monthly | 8 lives, double daily coins | your choice |
| `com.priyash.sweetrealms.premium.yearly` | Subscription, 1 year | Royal Pass Yearly | The same | your choice |

The card says "Best Deal!", so keep the Value Bundle cheaper than its parts: at these prices its 750 diamonds, 3 Hammers and 3 hours of endless lives cost about ₹640 apart.

If you want to begin the monthly pass with a free week, add it in App Store Connect as an introductory offer: the shop then says "First week free" to everybody Apple still allows it, without a new version of the app.

Put both subscriptions in one group called Royal Pass. Submit the products together with the first version of the app.

3. Answer the age rating questions truthfully. For this version: no violence, no gambling, no contests, **simulated gambling: none** (the Lucky Spin is free and nothing is staked), **loot boxes: no** (nothing random is sold), no chat, no user content, no social media, no web browsing, no health topics. In-app purchases: yes.
4. Each of the seven products needs its own picture for App Review. Start the game from Xcode, open the Shop shelf where the product is sold and take a screenshot: there the test prices are shown. Products without one stay at "Missing Metadata" and the first version cannot be sent with them.
5. Europe: under Business, answer whether you are a trader under the EU's Digital Services Act. Somebody who sells in an app usually is, and then Apple shows your address, phone number and e-mail to customers there. Without an answer the app is not offered in the EU. You can also leave those countries out.
6. Export compliance is already answered in the app: it uses only Apple's standard encryption.

### Game Center

Under Services, Game Center, create three leaderboards (integer, high to low) and eight achievements with these IDs. Everything works without them; only the boards stay empty.

| Leaderboard ID | Name |
|---|---|
| `com.priyash.sweetrealms.stars` | Stars |
| `com.priyash.sweetrealms.score` | Total best score |
| `com.priyash.sweetrealms.level` | Levels won |

| Achievement ID | Reached by |
|---|---|
| `com.priyash.sweetrealms.first.win` | Winning level 1 |
| `com.priyash.sweetrealms.emerald`, `.crystal`, `.celestial`, `.sapphire`, `.ember` | Winning 10, 20, 30, 40 and 50 levels |
| `com.priyash.sweetrealms.stars.30`, `.stars.90` | 30 and 90 stars |

## 4. Privacy

1. Read [PRIVACY_POLICY.md](PRIVACY_POLICY.md) and change anything that is not true for you. It is a draft and not legal advice.
2. The app and the listing link to that file and to [SUPPORT.md](SUPPORT.md) on the `main` branch. **Both links stop working if the repository becomes private, and a dead link is a reason to reject the app.** To host the pages elsewhere, change `SWEETREALMS_PRIVACY_POLICY_URL` and `SWEETREALMS_SUPPORT_URL` in `project.yml`, and both in [listing.json](listing.json).
3. Put an e-mail address into the first section of [SUPPORT.md](SUPPORT.md). Apple asks for an easy way to reach you, and a GitHub page needs an account. Take an address you do not mind being public.
4. App Privacy answers:

| Release | Answer |
|---|---|
| Without ads | Data Not Collected |
| With AdMob | Coarse location, device ID, product interaction, advertising data, crash data and performance data, used for third-party advertising and analytics. Check them against [Google's current list](https://developers.google.com/admob/ios/privacy/data-disclosure) for the version you ship |

## 5. Ads, if you want them in the first version

1. Create the app and one rewarded ad unit in AdMob.
2. Put the app ID in `GAD_APPLICATION_IDENTIFIER` (release) and the unit ID in `SWEETREALMS_REWARDED_AD_UNIT_ID` in `project.yml`.
3. Publish the consent messages for Europe and the US states under Privacy & messaging.

Until then the free-life offer is hidden and no ad is ever requested. Launching without ads is simpler, and they can come in an update.

## 6. Rights

- Done: on 28 December 2026 the owner confirmed that all supplied pictures, the dragon included, are their own. `Docs/ASSET_PROVENANCE.csv` lists where everything came from.
- Look at the five kingdoms on a small and a large simulator and on an iPhone, then set the three review lines in `Docs/Art/REALM_ART_APPROVAL.json` to true.

## 7. TestFlight, then review

1. On GitHub: Actions, the iOS workflow, Run workflow, "all four". An ordinary push tests only the iPhone 18 Pro Max; this run tests all four phones and makes the App Store build, once the art reviews are recorded. If a phone is cancelled because GitHub has no free Mac, choose "Re-run failed jobs".
2. Use Xcode 26 or newer; from April 2027 Apple takes only builds made with Xcode 27. In Xcode: Product, Archive, Distribute, App Store Connect.
3. Test with a sandbox Apple Account: buy each product, cancel one, buy lives with full hearts, close the app in the middle of a purchase, restore on a second phone, let a subscription expire.
4. Let at least ten people play the first 20 levels. If they lose more than the bots do, `LevelForge tune` changes a level without touching code.
5. Screenshots: the run from step 1 makes them on an iPhone 18 Pro Max (1320 x 2868, the size Apple asks for). Open the run, and under Artifacts download `app-store-screenshots`. Choose three to ten; App Store Connect makes the smaller sizes from them.
6. Submit.
