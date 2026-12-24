# From here to the App Store

The code is ready for its first Xcode build. The steps below need your accounts, so only you can do them. Do them in order. Run `python3 Tools/release_check.py` at any time to see what the project itself is still missing.

## 1. Build and play it

```bash
brew install xcodegen
xcodegen generate
open SweetRealms.xcodeproj
```

Choose the SweetRealms scheme and an iPhone 16 or later, then Run. The shop works in the simulator through `SweetRealms.storekit`; its prices are examples. Send back any error text: this code has never been through Xcode, so expect a few.

Then play on a real iPhone. Look for dropped frames, heat, sound balance, and how hard the levels feel. Win rates so far come from bots.

## 2. Apple Developer account

1. Join the Apple Developer Program.
2. Put your team ID in `project.yml` (`DEVELOPMENT_TEAM`), or choose the team in Xcode.
3. Register the bundle ID `com.priyash.sweetrealms` with In-App Purchase.
4. In App Store Connect, sign the Paid Apps agreement and fill in tax and bank details. Products do not load without it.

## 3. App Store Connect

1. Create the app. The name, subtitle, keywords, description and review notes are in [listing.json](listing.json). Check that the name is free.
2. Create the six products with exactly these IDs. You choose the prices.

| Product ID | Type | Name | Gives |
|---|---|---|---|
| `com.priyash.sweetrealms.coins.small` | Consumable | Pile of Coins | 500 coins |
| `com.priyash.sweetrealms.coins.medium` | Consumable | Gem Chest | 1,400 coins |
| `com.priyash.sweetrealms.coins.large` | Consumable | Royal Chest | 3,500 coins |
| `com.priyash.sweetrealms.lives.pack` | Consumable | Life Elixir | 5 lives |
| `com.priyash.sweetrealms.premium.monthly` | Subscription, 1 month | Royal Pass Monthly | 8 lives, double daily coins |
| `com.priyash.sweetrealms.premium.yearly` | Subscription, 1 year | Royal Pass Yearly | The same |

Put both subscriptions in one group called Royal Pass. Submit the products together with the first version of the app.

3. Answer the age rating questions. The game has no violence, gambling, chat or web browsing. It does have in-app purchases.
4. Export compliance is already answered in the app: it uses only Apple's standard encryption.

## 4. Privacy

1. Read [PRIVACY_POLICY.md](PRIVACY_POLICY.md) and change anything that is not true for you. It is a draft and not legal advice.
2. The app links to that file on the `main` branch, so the link works only after this branch is merged. To host it elsewhere, change `SWEETREALMS_PRIVACY_POLICY_URL` in `project.yml`, and the description.
3. App Privacy answers:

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

- Confirm that you may use the dragon picture (`Art/References/companion-dragon.webp`) in a product you sell. If you are not sure, tell me and it can be replaced.
- Confirm the same for the other pictures you supplied. `Docs/ASSET_PROVENANCE.csv` lists where everything came from.

## 7. TestFlight, then review

1. In Xcode: Product, Archive, Distribute, App Store Connect.
2. Test with a sandbox Apple Account: buy each product, cancel one, buy lives with full hearts, close the app in the middle of a purchase, restore on a second phone, let a subscription expire.
3. Let at least ten people play the first 20 levels. If they lose more than the bots do, `LevelForge tune` changes a level without touching code.
4. Take screenshots on the largest iPhone at the size App Store Connect asks for. Good ones: a board mid-explosion, a heart-shaped board, the Atlas, Level Complete, Collections.
5. Submit.
