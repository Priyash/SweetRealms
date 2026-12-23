# SweetRealms — Approved Game Menu & Settings Design Lock

**Status:** Protected / approved.  
**Scope:** The main in-game menu and Settings overlay only.  
**Implementation:** \`SweetRealms/GameMenuOverlay.swift\`, \`GameUIAssetAtlas\`, and its presentation/routing in \`SweetRealms/ContentView.swift\`.

This lock captures the approved menu/settings treatment represented by the current asset-built implementation and the visible requirements already recorded in the SweetRealms art-direction documents. It is not permission to redesign the screens.

## 1. Product-wide visual language

- Premium, colourful fantasy-game UI built from the original SweetRealms asset library.
- Deep plum/violet enamel and dimensional panel surfaces, warm ivory typography, jewel-bright icons, selective gold bevel/filigree, crisp highlights and readable shadow depth.
- UI surfaces must be illustrated game assets, not generic app cards or plain SwiftUI controls.
- Controls must remain visually integrated with the SweetRealms art language and the approved 4K UI atlas.
- Keep the established composition, spacing, type hierarchy, asset crops, button labels, hit-target bounds, screen transitions and interaction behaviour. No "modernisation" or simplification as part of atlas work.

## 2. Game Menu — approved hierarchy

1. A full-screen backdrop using the active realm environment, darkened with the existing deep-plum overlay.
2. A centred, responsive, tall illustrated panel cropped from the dedicated Game Menu region of \`GameUIAssetAtlas\`.
3. An ornate illustrated banner with the **GAME MENU** title.
4. The supporting line **YOUR ADVENTURE AWAITS**.
5. Five authored menu actions in their existing order:
   - **Resume** — primary button surface, Star Crystal icon.
   - **Settings** — secondary button surface, illustrated gear.
   - **Realm Atlas** — secondary button surface, Emerald realm icon.
   - **Collection** — secondary button surface, Rainbow Prism icon.
   - **Treasure Shop** — secondary button surface, Reward Chest icon.
6. The authored close medallion in the top-right of the panel.

Keep the responsive panel sizing and padding rules from the current implementation. The primary/secondary button treatment, icon placement, trailing Star Crystal accent, typography, spacing and button proportions are fixed approval details.

## 3. Settings — approved hierarchy

1. A full-screen active-realm backdrop with the existing deeper plum overlay.
2. The dedicated illustrated Settings panel from \`GameUIAssetAtlas\`.
3. The ornate **SETTINGS** banner and authored close medallion.
4. Three illustrated tabs, in order: **SOUND**, **GAME**, **ACCESS**. The selected tab uses the active tab asset; inactive tabs use the inactive tab asset.
5. A vertical content region inside the panel. It scrolls without replacing the outer panel or tabs.

### Sound tab

- Four independently operable asset-built toggles: **Music**, **Sound Effects**, **Realm Ambience**, and **Haptic Feedback**.
- Each row uses the shared illustrated row surface, the matching music/effects/ambience/haptics icon, and the dedicated on/off toggle artwork.
- Three jewel-style volume controls: **Music**, **Effects**, and **Ambience**.
- Each volume control keeps its authored slider track, jewel knob, percentage readout and adjustable accessibility action.
- Music, effects and ambience remain independently enabled and independently adjustable. Their state persists using the existing audio manager/preferences.

### Game tab

- Asset-backed stat cards for **Current Level**, **Best Score**, and **Levels Unlocked**.
- The illustrated **Restore Purchases** action remains available and invokes the existing StoreKit restore flow.
- **Privacy Options** appears only when the consent manager requires it.
- Existing progress/preferences copy remains in the panel.

### Access tab

- **VoiceOver** status and spoken-label explanation.
- **Reduce Motion** status and explanation that SweetRealms follows the iOS preference.
- **Gem Recognition** explanation: **SHAPE + COLOUR**.
- The screen remains informational; system accessibility preferences continue to be managed in iOS Settings.

## 4. UI asset atlas contract

The following source regions are fixed and must not be moved or recoloured as part of other work:

| Surface | Source rectangle (x, y, width, height) |
|---|---|
| Settings panel | 0, 0, 768, 1536 |
| Game Menu panel | 800, 0, 768, 1536 |
| Shared banner | 0, 1560, 768, 192 |
| Shared row | 800, 1560, 680, 128 |
| Primary button | 0, 1780, 768, 192 |
| Secondary button | 800, 1780, 768, 192 |
| Toggle on / off | 0, 2020, 256, 128 / 300, 2020, 256, 128 |
| Slider track / knob | 600, 2052, 768, 64 / 1400, 2018, 128, 128 |
| Active / inactive tab | 0, 2220, 320, 116 / 350, 2220, 320, 116 |
| Gear / Game Menu / close medallion | 0, 2430, 256, 256 / 300, 2430, 256, 256 / 600, 2430, 256, 256 |
| Music / effects / ambience / haptics icons | 900, 2430, 192, 192 / 1110, 2430, 192, 192 / 1320, 2430, 192, 192 / 1530, 2430, 192, 192 |

The sprite renderer, asset crop geometry and \`GameUIAssetAtlas\` source must remain stable. Atlas-specific controls may reuse these approved assets through an atlas-local renderer, but must not change the menu's file-private implementation or source rectangles.

## 5. Navigation and behaviour contract

- Opening the game menu exposes Resume, Settings, Realm Atlas, Collection and Treasure Shop.
- Settings opens from the game menu and dismissing Settings returns to the game menu (not directly to gameplay).
- Resume closes the game menu and returns to gameplay.
- Realm Atlas, Collection and Treasure Shop continue to use their existing routes.
- Audio toggles must be independent: changing one preference must not change the other preferences.
- Audio volume controls remain independently adjustable and persistent.
- Restore Purchases uses the existing StoreKit flow.
- Reduce Motion and VoiceOver are read from the system accessibility preferences; the screens do not invent a separate competing setting.

## 6. Protected-file and change policy

Treat \`GameMenuOverlay.swift\`, its \`GameUIAtlas\` crop coordinates and the Game Menu / Settings composition in \`ContentView.swift\` as protected.

- Do not alter menu/settings artwork, asset rectangles, palette, typography, panel sizing, layout, button hierarchy, labels, button geometry or navigation as part of atlas work.
- Do not replace illustrated surfaces with generic SwiftUI backgrounds, system symbols, plain text buttons, default toggles or standard sliders.
- Do not flatten the screen into a screenshot. The screen remains composed from reusable native SwiftUI views and separate illustrated game assets.
- Accessibility-tree corrections are allowed only when they preserve the approved visual layout and interaction; they require the Game Menu and Settings UI tests to pass.
- Atlas work must not modify the protected menu/settings source merely to share an asset renderer. Use an atlas-local helper.
- Any actual visual or behavioural change to the protected screens requires a separate explicit approval and before/after simulator review.

## 7. Required non-regression evidence

- \`testSettingsCanOpenAndDismiss\` passes and continues to attach \`01-game-menu\` and \`02-settings\` screenshots.
- \`testAudioSettingsExposeIndependentMusicEffectsAndRealmAmbience\` passes, proving independent Music, Effects and Ambience state.
- Menu actions remain reachable with bounded button frames.
- All four audio/haptic toggles, all three volume controls, all three Settings tabs, Restore Purchases, and the Access tab explanations remain present.
- Review the visual attachments at the supported simulator size. The code-level checks do not replace human visual sign-off.
