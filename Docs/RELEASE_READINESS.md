# Sweet Realms — Production Release Readiness

**Assessment date:** 2026-12-24
**Status:** The code is feature complete. It builds in Xcode 27 in Debug and Release form and its tests pass on a simulator. It has not been played on an iPhone yet.

The steps to the App Store are in [AppStore/RELEASE_GUIDE.md](AppStore/RELEASE_GUIDE.md). `python3 Tools/release_check.py` lists what is still missing from the project itself.

| Area | State | Evidence |
|---|---|---|
| Rules and levels | Done | 141 engine tests; every level solved by bots; no human playtest |
| Board, effects, physics | Done and locked by the owner | 315 turns on 20 levels and 72 pairs of special jewels: screen and rules agree in every cell; 400 random turns without a stuck turn |
| Screens | Done | UI tests open every screen on an iPhone 18 Pro Max simulator |
| Sound | Done | Pack checked for format, silence, clipping, late starts and clicks; never heard on an iPhone |
| Purchases | Code done | Verified transactions, one-time delivery, interrupted purchases, refunds, restore. Needs products in App Store Connect and a sandbox test |
| Ads | Code done, switched off | Needs an AdMob app ID, a rewarded unit and published consent messages |
| Privacy | Draft ready | Policy and App Privacy answers drafted; need the owner's review |
| Icon, launch screen | Done | Made from the game's own art |
| Signing, TestFlight, listing | Not started | Need the owner's Apple Developer account |
| Performance | Unknown | Never run on a device. Protocol in [PHYSICAL_DEVICE_PROFILING.md](PHYSICAL_DEVICE_PROFILING.md) |
| Languages | English only | |

## Known limits, chosen on purpose

- Progress and coins live on the phone. Deleting the app deletes them, and there is no sync between devices. [SERVER_AUTHORITATIVE_WALLET.md](SERVER_AUTHORITATIVE_WALLET.md) describes the server that would change this.
- Coins that were already delivered stay with the player after a refund.
