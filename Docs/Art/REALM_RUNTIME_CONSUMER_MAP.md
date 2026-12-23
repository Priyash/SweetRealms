# Realm runtime consumer map

This map defines the boundary for replacing provisional realm art. The current `Emerald*`, `Crystal*`, and `Celestial*` assets are shared by multiple screens with different viewport shapes. Replacing those files in place is not a safe migration.

## Current consumers

| Consumer | Current source | Viewport / role | Migration rule |
|---|---|---|---|
| 30-level campaign atlas | `CampaignMapView.swift` → `RealmTrailSection` / `RealmAtlasBackdrop` | One continuous vertical scroll; three realm sections, native winding route and level nodes | Use dedicated portrait `Atlas{Realm}{Far,Mid,Foreground,Atmosphere}` planes, aligned to the atlas content viewport. |
| Gameplay screen | `ContentView.swift` → `FantasyBackdrop(realm: activeRealmBackgroundAsset, useGameplayAssets: true)` | Full gameplay background behind the board, HUD and boosters | Now consumes the dedicated `Gameplay{Realm}{Far,Mid,Foreground,Atmosphere}` namespace through the explicit `useGameplayAssets` opt-in. Do not point it at atlas planes; its crop and focal balance are different. |
| Treasure Shop | `ContentView.swift` → `FantasyBackdrop(realm: ...)` | Shop background behind the store UI | Keep the legacy background until an approved shop-specific migration; do not inherit atlas art implicitly. |
| Game Menu and Settings | `GameMenuOverlay.swift` → `FantasyBackdrop` | Approved, protected menu/settings screens and controls | Keep the current `FantasyBackdrop` and legacy asset names unchanged. No menu/settings redesign or backdrop replacement is part of this atlas migration. |
| Game Menu Atlas action / Settings stat icon | `GameMenuOverlay.swift` → `EmeraldFar` | Small decorative sprite in approved menu/settings UI | Preserve the legacy `EmeraldFar` asset name and content until a separate approved UI asset change. |
| Level-start preview card | `ContentView.swift` → `LevelStartExperience.realmImage` | Wide, shallow scene card with a fixed 190-point height | Now consumes `RealmPreview{Realm}` dedicated wide scenic assets. Do not reuse portrait atlas planes. |
| Collection world cards | `ContentView.swift` → `worldsGrid/worldCard` | Small landscape thumbnail (122×92 points) | Now consumes the same dedicated `RealmPreview{Realm}` scenic master at thumbnail scale. Do not stretch atlas planes into the card. |
| Campaign dock | `CampaignMapView.swift` → `AtlasBottomDock` | Fixed illustrated wood-and-gold five-action dock | Preserve `AtlasWoodDock`, the five original icon assets, selected Map medallion, layout and press feedback. |

## Required asset namespaces

The same approved realm master may inform more than one export, but each export must be composed for its actual viewport rather than reusing one crop everywhere.

- **Atlas pack:** `AtlasEmerald*`, `AtlasCrystal*`, `AtlasCelestial*`. Each realm has Far, Mid, Foreground and transparent Atmosphere planes in a common portrait viewBox. The 30-level route, level nodes, numbers, stars, realm names and dock remain native/data-driven.
- **Gameplay pack:** `GameplayEmerald*`, `GameplayCrystal*`, `GameplayCelestial*`. Four aligned planes framed for the play-screen background, with an unobstructed board/HUD reading zone and reduced-motion support.
- **Preview pack:** `RealmPreviewEmerald`, `RealmPreviewCrystal`, `RealmPreviewCelestial`. Separate scenic masters/crops for level-start and collection cards; never a UI screenshot or flattened image with route labels.
- **Protected legacy pack:** current `Emerald*`, `Crystal*`, `Celestial*` names remain available for the existing `FantasyBackdrop`, approved Game Menu/Settings and their decorative icons until those screens receive separate explicit art approval.

## Integration order and acceptance

1. Produce and visually review all three realm masters against the saved approved reference boards.
2. Export aligned Atlas, Gameplay and Preview variants; verify source provenance and transparent-plane seams.
3. Add the new namespaced assets and wire only the matching consumers. Do not overwrite legacy names to make the new atlas appear.
4. Review the continuous 30-level atlas on compact and large iPhones; check route readability, locked-realm preview, portal transitions, parallax, waterfall/light motion and Reduce Motion.
5. Review gameplay board/HUD contrast and the separate preview-card crops. Separately confirm that the Game Menu, Settings, their game-asset controls and the five-action atlas dock have not changed.
6. Record per-realm reference, compact/large simulator, physical-device and provenance sign-off in `REALM_ART_APPROVAL.json`. The strict CI gate must remain red until the new assets and all sign-offs are real.

The legacy landscape SVGs remain preserved for protected surfaces. The new Atlas portrait vectors and Gameplay landscape copies are structurally separated and geometry-checked, but are still awaiting visual comparison, provenance verification, simulator/device review and named approval. A portrait viewBox, a vector extension, a mockup screenshot or a higher export resolution alone is not visual approval.


## 2026-12-23 implementation state

- Atlas namespace: added 12 portrait SVG planes (three realms × four planes) and routed `CampaignMapView` to them.
- Gameplay namespace: added 12 landscape SVG copies (three realms × four planes) and routed the gameplay `ContentView` backdrop and realm preview through the explicit `useGameplayAssets` opt-in.
- Protected legacy namespace: retained the original names and content; `GameMenuOverlay` continues to use the default legacy backdrop path.
- Preview namespace: dedicated `RealmPreview*` exports remain outstanding. Level-start/collection preview framing must be handled separately rather than reusing Atlas art.

- Added `RealmPreviewEmerald`, `RealmPreviewCrystal` and `RealmPreviewCelestial` copies of the existing wide scenic masters. `ContentView` now uses these for level-start, collection and campaign-preview thumbnails.
