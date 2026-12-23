# SweetRealms — 4K Artwork Integration Gate

Status: **in progress — production raster masters are not yet integrated**.

This document carries forward the artwork contract from the user's December 23 reference set and the prior SweetRealms visual-direction session. The user explicitly instructed that no new pull request be opened and no milestone be merged until they say so. Work must remain on the existing milestone branch.

## Visual acceptance contract

- Rich, saturated, cartoon-fantasy environments with strong depth, bright jewel colours, luminous waterfalls, floating castles/islands, blossoms and readable silhouettes.
- Individually authored, dimensional game controls: sculpted gold frames, deep purple/magenta ribbons, parchment/cream inset panels, jewel medallions, glossy green primary actions, and illustrated toggles/sliders.
- Gem identities are distinct at board-cell size: ruby heart, sapphire star, emerald leaf, citrine triangle, amethyst flower and pearl crescent. Gold filigree and faceted crystal highlights must remain legible at runtime scale.
- The supplied game-menu and settings composition is a protected design. Preserve its hierarchy, button order, copy, hit targets, accessibility and interaction behavior. Do not replace it with generic SwiftUI controls or redesign it into a flat app-style sheet.
- Realm environments are portrait-first, with independently registered far, mid, foreground and atmosphere planes. Route, level nodes, labels and UI remain native runtime elements.

## Repository baseline

The current asset/audio milestone already introduced:

- SweetRealms/Assets.xcassets/UI/GameUIAssetAtlas.imageset/GameUIAssetAtlas.svg — asset-built menu/settings sprite atlas.
- Six named gem imagesets under SweetRealms/Assets.xcassets/Gems/.
- Dedicated realm and preview namespaces, including Atlas, Gameplay and Preview consumers.
- Power-up/VFX identities on the active Power-ups & Magical VFX milestone branch.
- Docs/ASSET_LIBRARY_MANIFEST.csv, Docs/ASSET_PROVENANCE.csv, Docs/GAME_MENU_SETTINGS_APPROVED_DESIGN_LOCK.md and Docs/ATLAS_ENVIRONMENT_ART_DELIVERY.md as the existing asset and protected-UI contracts.

The previously assembled SweetRealms_Portrait_Parallax_Art_Pack.zip is a portrait 864 × 2048 depth-mask pack. It is not a 4K production master. Its master images are not semantically painted 3D layers; Mid and Foreground are registered depth masks. Do not label this pack as 4K or production-approved.

## Required production delivery

### Realm artwork

For each of Emerald Enchantment, Crystal Aurora and Celestial Kingdom:

1. Deliver a portrait 4K master (minimum 2160 × 3840; prefer 3072 × 4096 or higher where source detail supports it).
2. Deliver aligned far, mid, foreground and atmosphere exports on a shared canvas and with verified registration.
3. Use genuine depth-aware layer separation; do not simply stretch or upscale the existing 864 × 2048 masks and call them new 4K art.
4. Include clean alpha for atmosphere and overlays, with no checkerboard/matte fringe.
5. Keep landmark placement and the continuous 30-level route clear of UI occlusion.
6. Export runtime @2x/@3x assets at measured presentation sizes; keep full-resolution source masters in the repository's documented source-art location.

### Gameplay, UI and character artwork

- Replace the current six gem runtime sources with the supplied approved artwork family, preserving the six semantic asset names consumed by GameScene.
- Add source masters and runtime exports for the complete booster/special family, blocker family, currency/reward items, Spark and expression variants.
- Use individually addressable panel, ribbon, primary/secondary button, tab, toggle ON/OFF, slider track/knob, medallion, close, settings and navigation assets.
- Include the reference's home, atlas, gameplay, shop, game menu and settings components as actual runtime assets, not flattened screenshot backgrounds.
- Supply button/control state variants (normal, pressed, selected, disabled) and test all hit areas and accessibility labels.

## Runtime integration map

| Artwork family | Runtime consumer | Integration requirement |
|---|---|---|
| Six gems and special pieces | GameScene.swift | Semantic names; inspect at 48–64 pt and actual cell size |
| Game UI atlas | GameMenuOverlay.swift, Settings overlay | Protected design; no generic controls or unapproved layout changes |
| Realm Atlas planes | CampaignMapView.swift | Portrait registration, parallax separation, Reduce Motion |
| Gameplay realm planes | ContentView.swift / FantasyBackdrop | Dedicated gameplay namespace; no accidental reuse of portrait atlas crop |
| Realm previews | Level-start and Collection | Dedicated preview namespace |
| Power-up/VFX | SpriteKit scene coordinator | Bounded nodes, cancellation cleanup, deterministic event-driven choreography |
| Audio/haptics | GameAudioManager and gameplay event handling | Independent settings, interruption recovery and physical-device listening |

## Acceptance gates

- [ ] All approved source masters are present in Git, with provenance and dimensions recorded.
- [ ] Every runtime export has valid alpha, correct scale and a named imageset.
- [ ] All image references resolve in the Xcode asset catalog.
- [ ] No production screen uses a flattened concept screenshot as its UI.
- [ ] Game Menu and Settings match the supplied design references and protected design-lock contract.
- [ ] Realm environments are visually reviewed in portrait at compact and large device sizes.
- [ ] Atlas route, nodes, parallax and landmark restoration remain readable and stable.
- [ ] Gameplay gems, blockers, boosters and VFX are reviewed at board and HUD sizes.
- [ ] Reduced Motion, VoiceOver, touch targets and state feedback pass.
- [ ] GameCore, app build, UI automation and asset validators pass on the exact commit.
- [ ] Physical-device frame pacing, memory, thermal and audio listening reviews are signed off.
- [ ] Release gates for commerce, privacy, cloud-save claims and TestFlight operations are independently closed.

## Current blocking distinction

A visual reference, a generated concept, a 2.5D mask pack, an SVG source atlas and a 4K production raster master are five different deliverables. Only the last, accompanied by verified runtime exports and integration, satisfies the user's 4K artwork request. Keep the milestone open until the actual files and evidence exist.