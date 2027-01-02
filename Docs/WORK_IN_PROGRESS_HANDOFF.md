# SweetRealms — Living Atlas & Game Menu Work Handoff

**Working branch:** `work/living-atlas-rare-match` (built on `work/high-res-living-world-art-and-menu`, with `milestone/powerups-magical-vfx-2` merged)
**Pull request:** Do not create one until the user explicitly asks.

## State on 2026-12-24

| Area | Done |
|---|---|
| Atlas | One Catmull-Rom road through five realms. Depth layers at 0.1 (sky gradient), 0.3 (distant clouds), 0.6 (castles) and 1.0 (path), plus closer clouds and flowers. 400-unit transition zones cross-fade the sky, fill with fog and overlap flowers and crystals. Haze and softening on the far layer happen in the shader; the art files are unchanged. An "Entering World" banner, a jump-to-current-level button, native bounce, and off-screen levels, lights and particles paused |
| Board | Wooden frame, one continuous jewel simulation, solid particle field, 120 Hz requested where the display supports it |
| Power-ups | Staged rocket, bomb, Heartlight, prism, Surge and Overdrive sequences. See `RARE_MATCH_AND_POWER_UPS.md` |
| Rules | Five blocker behaviours, rare-match rewards, extra help after repeated defeats, daily challenges, first-time tips during play |
| Locks and boosters | Four kinds of held jewel, three new power jewels, nine boosters, two present obstacles, a booster bag, five more moves for coins |
| Characters | Spark, Pip and the pair blink, breathe, flap, cheer, worry and sleep |
| Screens | Game Menu and Settings are cut from the owner's six-screen board (frame, ribbon, jewels, crystals, switches, icons and buttons) with live text in Bree Serif and Alegreya Sans. Level goals, profile, quests and help share the same frame. Power-Ups, Collection and the home buttons are cut from the owner's boards by `Tools/Assets/realm_plates/library_board.py`. Lose uses the Power-Ups frame |
| Play screens | Gameplay (`PlayScreen.swift`, `GameTheme.swift`, `EnchantedBackdrop.swift`) follows the layout of the owner's Level 31 picture inside the safe area, with no scrolling: a slim amber-gold top bar (friend in the ring, level plate, goals, stars, moves shield), the Surge meter, the board in the exact middle, and an enchanted wooden shelf (`BoosterShelf.swift`) with the menu, three boosters and a chest. The hammer always lies on the shelf; the other two are picked for the level from its locks, obstacles, goals and what the player owns, and a booster taken from the chest stays at hand. The chest slides out a tray with all nine in two groups (aimed at a jewel, works at once) that never covers the board. Behind it: the realm at dusk and out of focus, a garden that bends on a mesh, and depth layers that shift as the phone tilts. Only the panel behind the jewels changed on the board (`BoardPanel`, same size as the wooden one, which stays in the catalogue as `BoardSurface`). Jewels, blockers, power-ups, effects, physics and rules are unchanged. `PlayLayout` holds every measurement and `PlayLayoutTests` checks them for iPhone 16e to 18 Pro Max. Art scripts: `Tools/Assets/painted_ui.py`, `board_panel.py`, `play_scene.py`, `blender_kit/play_magic.py`, `blender_kit/board_rim.py`. Level Complete (`VictoryStage.swift`) is a physics scene: stars, ribbon, friend, crystals, a burst of filmed 3D gems (`TreasureField.swift`), and coins that fly into the counter. Home has Resume and Start Fresh, Events, Inbox, daily treasure and profile. `RealmDock` is the shared bottom menu |
| Play screen performance | Backdrop at 30 frames a second with its still light painted in, garden drawn as two strips, all board art decoded before the first move (`RealmArt.warmUp`), shadows flattened (`flattened()`), board at 120 while busy, 60 at rest, 10 when a page hides it. Measured in the stand-in renderer only: the backdrop fills 2.4 screens a frame instead of 6.5 |
| Levels | Data-driven: 90 measured levels in three journeys, sawtooth curve, 19 board shapes, simulator and balancer. See `LEVEL_SYSTEM.md` |
| Bottom bars | `MenuLife.swift` draws both bars as living scenes: `PlayBar` under the board (menu, Line Blaster, the bag with all twelve boosters, the orb with the Star Bomb or what was taken last, the Treasure Shop) and `HomeBar` on Home, the map and the pages (Shop, Power-ups, Map, Quests, Collection). Springs, bubbles, stones and circling light are simulated; `MenuLifeTests.swift` checks them. |
| Friends | `RealmGuests.swift`: characters of the current kingdom look over every painted panel, stand on the menu of the garden pages, live beside Spark on Home, and cheer or worry under the result pages. |
| Progression | Star rating by moves or score, best scores, star chests, streaks, seven-day treasure, Game Center, iCloud backup. See `SCORING_AND_PROGRESSION.md` |
| Sound | Composed in code, played through a 16-voice engine, mixed by tested rules. See `SOUND.md` |
| App Store | Icon, launch screen, privacy manifest, legal links, StoreKit test products, listing and policy drafts, `Tools/release_check.py`. See `AppStore/RELEASE_GUIDE.md` |
| Web board | An unfinished experiment, kept on the branch `archive/web-board-experiment`. The product is the iPhone app |
| Settings and Game Menu | Locked by the owner. The Help page gained Support, Privacy Policy and Terms, which App Review asks for |
| Locked by the owner | On 24 December the owner approved top bar, board, background, gems and effects as they are. Do not change them without being asked |
| Effects reference | The owner's reference is the film of locks and boosters: `PowerVFX`, `BoardVFX` and `DebrisField` are exactly those of commit `e03d387`. Do not restyle them. A touched jewel pops up with light behind it (`pick`/`letGo` in `GameScene`) |
| Shop, Collections, Events | Rebuilt as Blender models after the owner's pictures. `RealmStagecraft.swift` holds the parchment page and the shared living layer: petals, glints and treasure that answers taps, purchases and prizes. Collections groups 42 real finds into six families. The Shop shows the coin balance again, as in the newest shop picture; gems and timed lives in that picture are not in the game, so they are left out |

**Target phones:** iPhone 16 and later, including Plus, Air, Pro and Pro Max. Minimum system is iOS 18.

## Verified

- GameCore: full test suite on Linux with Swift 6.1.
- App code: type-checked against hand-written stand-ins for SwiftUI and SpriteKit, and 400 random turns played through the real `GameScene` code with no stuck turn.
- App unit tests (`GameSessionTests`, `CompanionTests`, `AtlasWorldTests`, `PlayLayoutTests`, `JewelPhysicsTests`) against the same stand-ins.
- 315 turns on 20 shaped and square levels with every booster, and all 72 swaps of special jewels: the board on screen matched the rules in every cell.
- Asset and audio contract tests.

## Not verified yet

- Built by Xcode 27 on GitHub in Debug, Play and Release form; app tests and UI tests run on an iPhone 18 Pro Max simulator, plain launch on an iPhone 17e simulator. **Not played on a real iPhone yet.**
- Frame rate and memory on a real iPhone.
- The realm art sign-off in `Docs/Art/REALM_ART_APPROVAL.json` is still pending; it needs a person.

## User-approved visual direction

Use the artwork attached in the conversation as the visual authority. The target is the supplied SweetRealms candy-fantasy look: saturated jewel colours, rich dimensional gold-trimmed purple panels, glowing crystal details, the original fox/cat companion, lush floating-island realms, waterfalls, bridges, blossoms, ornate level medallions and large legible controls.

The atlas must be a vertically scrolling journey. Players scroll upward along the winding route to discover and unlock later levels. The environment should feel alive through strong multi-plane parallax and independent ambient animation. The home/game menu, atlas, game menu overlay and settings should use large, full-screen, portrait-first compositions; UI must not look tiny or like generic app controls.

## Scope

- Build original, high-resolution, production-ready game art for home/menu, atlas, game menu and settings.
- Build the atlas environment packs for all three realms: Emerald Enchantment, Crystal Aurora and Celestial Kingdom.
- Produce properly separated and aligned far/mid/foreground/atmosphere planes, plus standalone landmarks, level nodes, rewards, buttons, panels, icons and FX. Do not use flattened mockups with baked-in labels or controls as runtime assets.
- Add substantial but tasteful animation: cloud drift, waterfalls/water glints, foliage sway, drifting petals, butterflies, fireflies, crystal shimmer, route energy, current-node beacon, level unlock/reward effects, menu/panel entrances, button press feedback and milestone restoration.
- Scale all key content to fill portrait iPhone screens comfortably, with responsive sizing for compact and large devices.
- Preserve gameplay progression, data-driven level state, accessibility, Reduce Motion and performance budgets.
- Validate actual simulator renders and run the full existing CI/test suite before calling the work complete.

## Important constraints and known gaps

- Do not treat the recently generated full-screen concept/mockup composites as runtime assets; they contain UI/text and are visual references only.
- Do not replace shared legacy realm asset names used by gameplay and protected UI without checking their consumers. Keep Atlas, Gameplay and Menu asset namespaces isolated.
- The current iOS CI workflow runs on pushes to `main`, pull requests to `main`, or manual dispatch. Do not open a PR just to trigger CI because the user explicitly prohibited PR creation. Find a non-PR validation route or wait for explicit approval.
- Do not merge, create a PR, or push to `main` without the user's explicit instruction.

## Web prototype (24 December)

`ui-kit/` is a React + Tailwind version of every screen, matched to the approved Home and gameplay pictures, with `DESIGN_SPEC.md`. The iOS app is not changed by it. The look the owner wants in Swift is the one shown there: gel candies on a dark stepped tray, painted fox characters on a bending mesh, painted panels with live text.

## Home, HUD, daily pages and kingdom friends (27 December, evening)

- Home follows `Art/References/home-animated.png`: `HomeLife.swift` (falls, lake, waving flags in a shader; balloon, island, lamps, petals with wind and drag, a star round the name), one goggles fox (`FoxRig.home`, `FoxHop`), `CampaignFlag`, `JewelPill`, three daily places on the left. The bottom menu is unchanged.
- `HudLife.swift` holds the bar of lives, coins and diamonds. Home, the map and the framed pages use it (`RealmCounts(page:)`); the shop keeps its own header.
- `DailyPages.swift`: Daily Reward (the seven days of `DailyTreasure`) and Lucky Spin (one free turn a day, eight equally likely prizes, paid at the push, never for sale).
- Animals of a kingdom are won by its stars (`CastMember.starsToMeet`, `GameSession.friendQuests`). `sr.friendsMet` tells the pages who may appear.
- Win, loss, out of moves and the collection show only the fox. On the board, friends and masters stand between board and bar: `PlayLayout.standing`, `CastMember.reach`, checked in `HomeAtlasTests`.

- `HomeFox.swift` (28 December): `FoxPlay` is the script of moods from the owner's sheet, `FoxActor` carries it with springs, `FoxAir` holds the particles, `HomeFoxScene` draws body, irises, lids and mouths on one bending net. A finger on him answers in four ways.
- Friends are introduced on the map: they sleep in `FriendBubble` with their star count until `friendQuests` is done; `CampaignMapView.meet` glides there and `AtlasScene.free` breaks the bubble.
- Decorative SpriteKit stages call `stayDecoration()`, so that their sprites never lie over buttons for VoiceOver.

- The living map (28 December): `AtlasLife.swift` holds landmarks, sky creatures and `SceneryDetail` (still / light / full, from Reduce Motion, Power Saving, Low Power Mode and heat). Every movement takes its length from `AtlasLandmark.pace`, so nothing moves in step. `wakeTheNeighbours` lets animals, windows, lanterns and the air answer when a level opens. Signs carry live text; `KingdomSeals` glide to a kingdom.
- `Reminders.swift`: at most two local notes, off until the player switches them on, never between 21:00 and 9:00.

- Five kingdoms (28 December): `AtlasRealm` has `sapphire` and `ember`; one walk is `Journey.length` = 50 levels. Their masters `reef` and `ember` have one painting each (`Self.thrones` in `AtlasScene`), so every act is done by bones.
- `AtlasMesh.swift`: `MeshPose` (how each kind of painting bends, pure numbers), `MeshSpring`, `LivingMesh`, `AtlasWind` (one wind for plants and particles; touches, openings and quick scrolling push it) and `AtlasAir` (up to 64 things in the air with weight, drag, lift, bounce and rests on level stations; thrown up from `vents`). Nothing on the map changes pictures while it moves.
- `AtlasCrossing.swift`: the ways between kingdoms and what hides a kingdom nobody has reached. `CrossingPlan` holds where a road runs and what stands beside it (numbers only). `KingdomRoad` lays the road once and never moves it, so levels stay easy to read and tap; light, flags, lamps, islands, waterfalls and the portal move on their own clocks. `KingdomSeal` is the ocean of cloud over a hidden kingdom: three depths, a castle that only shows as a shape, a creature now and then, four chains that hang by their own weight, and a padlock. Tap it and it rattles; win the last level below and the road lights up, the lock breaks, the clouds part and the fox crosses.
- Hidden kingdoms: `AtlasScene.isOpen(_:)` decides. A kingdom that is about to open (`arriving`) is painted ahead of time, unseen, in seven sheets (`mists`); `partTheClouds(over:)` only fades them in from the portal upwards, so nothing is drawn anew and nothing jumps. A hidden kingdom has no land, levels, friends or master on the map; the road ends at the first closed portal, and whatever lies beyond is one ocean of cloud without a portal.
- Speed (28 December): the board and a moving map ask for 120 frames a second, at rest 60. Measured on Linux in an optimised build, CPU time of the game's own code per frame: map at most 0.6 ms, board at most 2.3 ms during the largest combinations (120 Hz allows 8.3 ms). That leaves out SpriteKit, SwiftUI and the GPU, which only a real iPhone can show: see `PHYSICAL_DEVICE_PROFILING.md`. 2,000 random moves over all 150 levels: no hang, and the board always matched the engine. The longest turns are Heartlight Overdrives, up to 23 seconds.
- `CastScene`: characters with wings change paintings in one frame, half folded, so two pairs of wings are never seen at once.
- Inbox, events and paying out (29 December): `RealmMail.swift` holds letters (`RealmLetter`, `RealmMailbox`) and `PaidOnce`. The game writes its own letters; there is no server and no email. `GameSession.keepTime()` runs every half minute and moves hearts, days and events on. Anything new that pays must go through `payOnce(_:)`, and anything won or paid for through `receive(_:)`, which also fits into a full bag. `RealmMailTests` holds 4,000 random actions against it.
- Buying (29 December): `StoreManager.counter` says whether the App Store answers; without it the shop goes on selling for coins and diamonds. A booster that works at once and would cost coins asks first (`BoosterTray.use`).
- Level card (29 December): `LevelScreens.swift`, on the owner's frame, in the painting's units (1086 across). Buttons carry one short word in their middle; a price stands under it. `Tools/check_button_words.py` measures them with the game's fonts.

## Next steps

1. The owner plays on an iPhone and records the map reviews in `Docs/Art/REALM_ART_APPROVAL.json`.
2. Tune levels with real players; the numbers so far come from simulations.
3. Animal friends for Sapphire Reef and Emberpeak: they wait for new pictures from the owner. Nothing in the art so far fits, and characters stay in their own kingdom.
4. The steps in `Docs/AppStore/RELEASE_GUIDE.md`, which need the owner's accounts.

## Continuation instruction

In a new ChatGPT conversation, share this file link and say:  
“Continue SweetRealms from this handoff. Use branch `work/living-atlas-rare-match`. Keep working end-to-end, do not create a PR or merge until I explicitly say so.”
