# SweetRealms — Atlas Environment Art Delivery Gate

**Status:** In progress; no new realm environment master is approved for runtime integration yet.  
**Scope:** Existing Living Enchanted Atlas milestone / PR #47.  
**Art direction authority:** `Docs/ART_STYLE_BIBLE.md`, `Docs/REFERENCE_UI_AND_ASSET_IMPLEMENTATION.md`, and `Docs/REALM_ATLAS_EXPERIENCE.md`.

## 1. Non-negotiable direction lock

This is a production-art pass within the approved direction, not a redesign.

- Preserve the 30-level winding campaign and the three named acts: Emerald Enchantment (1–10), Crystal Aurora (11–20), and Celestial Kingdom (21–30).
- Preserve the distinctive established realm palettes, silhouettes, lighting, landmarks and Heartlight visual language.
- Target saturated, premium, dimensional, whimsical 3D-cartoon fantasy illustration. Do not flatten the style into generic gradients, geometric placeholders or muted scenery.
- Keep nodes, level numbers, route, chapter labels, HUD, buttons, Spark, rewards and all interactive elements as native game UI. Never bake them into environment artwork.
- Genre references may inform readability and progression rhythm only. Do not copy another game's art, map composition, assets, UI, characters or trade dress.

## 2. Layout-fit diagnosis

The current runtime realm panel is a tall portrait surface. Its level artwork height is defined as `levels.count * 82 + 56` points (876 points for ten levels), while the available width is the device width minus horizontal layout insets. The current realm SVG source groups use a `1536 × 1024` (3:2 landscape) design viewBox and are rendered with `scaledToFill()`.

That aspect-ratio mismatch crops most of the source artwork horizontally and magnifies a narrow centre strip. Increasing the resolution of the same landscape composition will not fix this. New art must be composed for the real portrait panel, with important landmarks positioned for the visible crop and the winding route kept legible.

### Measured crop from the current implementation

The checked-in plane viewBox is `1536 × 1024` (aspect ratio 1.500). The panel target is approximately `0.422`, and the current SwiftUI planes add `.scaleEffect(1.10)` after `.scaledToFill()`. Under that geometry, the estimated visible horizontal source fraction is:

`0.422 / (1.500 × 1.10) = 0.256`

That means approximately **25.6% of the source width remains visible and 74.4% is cropped**. Emerald is biased toward the source's leading edge; Crystal and Celestial are biased toward the trailing edge. The exact crop shifts slightly with device width, but the landscape-to-portrait mismatch is structural, not a matter of image resolution or overlay opacity.

The CI report now calculates this estimate for each realm pack. It is a geometry diagnostic only; final acceptance still requires actual simulator screenshots at compact and large iPhone sizes.

## 3. Required delivery per realm

Create one coherent, vertically composed environment master for each realm, then author the following independently addressable planes from that same master:

1. **Far plane:** sky, distant mountains/islands, far silhouettes and atmospheric depth.
2. **Mid plane:** principal castle/palace, bridges, waterfalls, major cliffs and realm-defining landmarks.
3. **Foreground plane:** near foliage, blossom clusters, rocks, terraces and framing elements; keep the centre route corridor readable.
4. **Atmosphere plane:** separate transparent particle-ready elements or a documented runtime effect recipe for petals, butterflies/fireflies, aurora glints, mist and celestial dust.

The master and each plane must preserve a common camera, horizon, scale and lighting direction. Edges must align when composited; no accidental seams, duplicated landmarks or baked level route.

## 4. Canvas and composition targets

- **Runtime panel target:** portrait, approximately 0.42 width-to-height ratio; validate against the actual panel geometry on both compact and large supported iPhones.
- **Vector design viewBox target:** approximately `864 × 2048` (0.422 ratio), or an equivalent portrait canvas that preserves the same framing.
- **High-resolution master target:** approximately `1728 × 4096` or larger, with transparent separated planes where required.
- Keep a safe central corridor for the 10-node winding route and readable level names; move high-detail landmarks and foreground framing away from node labels and hit targets.
- The top and bottom of each realm section must support natural scrolling and chapter transitions; do not crop off the hero landmark or visually dead-end the route.
- Deliver source masters plus optimized runtime exports. Do not bundle oversized working files into the iOS app.

These are composition targets, not permission to distort the current artwork by stretching it. Re-compose the art for portrait. Never non-uniformly stretch a landscape illustration.

## 5. Realm-specific composition locks

### Emerald Enchantment — levels 1–10
Ancient heart-tree wrapped around a fairytale citadel; dramatic tiered waterfalls; turquoise pools and streams; lush emerald/jade foliage; large pink, fuchsia and orchid blossoms; warm golden portal light; crystal bridges; butterflies, fireflies and drifting petals. Welcoming, playful, luminous and full of discovery.

### Crystal Aurora — levels 11–20
Floating fractured dark-rock islands; monumental luminous crystal palace; cyan bridges and waterfalls; teal/cyan/violet aurora ribbons; sapphire and amethyst crystal formations; cool mist and deep-blue cloud layers. Majestic, mysterious and otherworldly.

### Celestial Kingdom — levels 21–30
Grand gold-and-rose palace architecture; ornate arches and domes; floating gardens and cloud islands; enormous planetary backdrop; peach/pink cloud ocean; lavender atmosphere; warm luminous windows and jewel-coloured terraces. Grand, dreamy and triumphant.

## 6. Acceptance checks before runtime integration

- [ ] Three portrait-composed realm masters exist at the agreed canvas.
- [ ] All three contain no text, numbers, UI, route, level nodes, stars, mascots or control imagery.
- [ ] Each realm has aligned far, mid, foreground and atmosphere planes with clean transparency.
- [ ] Side-by-side compositing check confirms that planes recreate the master without seams or duplicated objects.
- [ ] The real SwiftUI panel crop shows the intended full composition; no key landmark is lost at supported phone widths.
- [ ] The 10 level nodes, route, level titles, current-node treatment and chapter transitions remain legible above the art.
- [ ] The route does not cross high-contrast detail behind labels or hit targets.
- [ ] Reduced Motion removes/reduces parallax and ambient loops without changing progression.
- [ ] Asset manifest records source, provenance, license, dimensions, alpha, runtime path, compression and review status.
- [ ] Simulator screenshots are reviewed at compact and large iPhone sizes; physical-device memory/frame pacing review remains a separate sign-off.

## 7. Current asset disposition

- The current `EmeraldFar/Mid/Foreground/Atmosphere`, `Crystal*` and `Celestial*` SVG groups are integrated layout/procedural art, not final approved production environment masters.
- A newly generated clean Emerald landscape concept is a visual exploration only. It is landscape, composite and not separated into aligned planes, so it is **not** a runtime asset.
- Generated full-screen UI mockups and triptych atlas composites containing invented labels, level numbers, buttons or characters are rejected for production use. The real route and UI remain data-driven and native.
- No artwork should be promoted to runtime merely because it is high-resolution. Aspect fit, layer separation, source provenance, actual simulator compositing and the approved art comparison are all required.

## 8. Integration rule

Once all three realm packs pass this gate, replace the current realm plane image sets in one controlled asset integration, preserve the existing `CampaignMapView` route/node model and its layer movement factors, then capture actual simulator screenshots for all three realms and key restoration states. Do not partially ship one realm's new art while the other two retain the old visual system.


### Explicit production sign-off

Portrait geometry cannot promote provisional art to production. CI also reads `Docs/Art/REALM_ART_APPROVAL.json`. Each realm must explicitly record approved reference comparison, compact and large simulator reviews, physical-device review, source-art provenance, and a named reviewer. Keep these fields false/blank until the reviews are actually completed.


### Runtime consumer isolation and protected screens

The current `EmeraldFar/Mid/Foreground/Atmosphere`, `Crystal*` and `Celestial*` plane names are shared by more than one surface:

- `CampaignMapView.swift` uses them as the four parallax planes behind the vertically scrolling 30-level atlas.
- `ContentView.swift` uses the same family in `FantasyBackdrop` for the gameplay screen.
- `GameMenuOverlay.swift` uses `FantasyBackdrop` behind the approved Game Menu and Settings overlays. Those screens and their current illustrated controls/layout are protected from this atlas correction.

Therefore, do not overwrite the shared legacy names as part of the production atlas pack. The controlled replacement must use distinct asset namespaces for the campaign atlas and gameplay screen (for example, `AtlasEmeraldFar` / `GameplayEmeraldFar`, with equivalent names for all 3 realms and all 4 planes). Update only the relevant campaign/gameplay consumers to those new names. Leave `FantasyBackdrop` and its existing asset names available to GameMenuOverlay and Settings until a separate, explicitly approved menu/settings art change is requested.

The atlas and gameplay environments may share the same underlying approved realm master as their art source, but must be exported/framed independently for their real viewports. A portrait scrolling atlas master is not automatically a suitable gameplay backdrop, and neither is a suitable menu/settings panel background without its own visual review.


### Portrait-first atlas plane integration (engineering pass)

- Added independent `AtlasEmerald*`, `AtlasCrystal*` and `AtlasCelestial*` vector asset sets with a shared 864 × 2048 portrait viewBox across each realm's Far, Mid, Foreground and Atmosphere planes.
- `CampaignMapView` now consumes only the `Atlas*` namespace. Legacy realm asset names remain unchanged for gameplay and the protected Game Menu / Settings `FantasyBackdrop` consumer.
- This is a first portrait composition pass and automated geometry readiness only. It does not record visual approval, source provenance verification, compact/large simulator review or physical-device sign-off. Those fields remain pending until those reviews actually happen.


### Gameplay and protected menu namespace split

- Added `GameplayEmerald*`, `GameplayCrystal*` and `GameplayCelestial*` landscape packs as dedicated copies for the gameplay viewport.
- `ContentView` now requests the `Gameplay*` namespace for its gameplay backdrop and realm preview. `CampaignMapView` requests the `Atlas*` portrait namespace. `GameMenuOverlay` continues to use the legacy names through the default `FantasyBackdrop` initializer, so the approved Game Menu and Settings backdrop remains unchanged.
