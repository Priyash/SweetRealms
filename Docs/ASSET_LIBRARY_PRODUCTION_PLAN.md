# Asset Library & Audio Production — Upcoming Milestone

This branch is intentionally stacked on PR #46. It will be retargeted to `main` and opened as the next consolidated PR only after PR #46 is merged and the base is verified.

## Goal

Turn SweetRealms' art direction into a shippable, coherent, original asset library. The quality bar is a memorable living enchanted jewel kingdom: vivid, warm, luminous, readable at phone scale, and recognisably SweetRealms rather than generic fantasy UI.

## Production workstreams

### A. Signature gem and gameplay asset pack
- Rebuild the six core gems around the Heartlight motif and distinct silhouettes.
- Create separate normal, selected, matched, damaged and special states where relevant.
- Produce readable rocket, bomb, star crystal and rainbow prism variants.
- Produce blocker families and staged damage/break states.
- Create atlas thumbnails and compact inventory/reward representations from the same master art.

### B. Three realm environments
- Emerald Enchantment: heart-tree citadel, layered canopy, waterfalls, glowing blossoms, streams, fireflies and warm cottage details.
- Crystal Aurora: floating crystal islands, translucent bridges, icy falls, aurora ribbons and lavender atmosphere.
- Celestial Kingdom: radiant sky temples, floating gardens, coral clouds, sunrise gold and violet cosmic accents.
- Each realm requires a layered 4K source master, parallax planes, landmark restoration states, foreground/midground/background separation and mobile runtime exports.

### C. Companion and collection
- Original companion silhouette, expression sheet, idle/celebration/encouragement poses and animation-ready separated parts.
- Realm artefacts, collectible sets, reward illustrations and profile/collection icons.

### D. UI and VFX
- Enamel/crystal-glass interface surfaces, restrained gold accents, clear hierarchy and consistent typography.
- Match, cascade, blocker-break, booster, victory, reward and restoration effect recipes.
- Motion must have readable anticipation, peak and settle phases and avoid persistent particle noise.

### E. Original audio pack
- Individual SFX for swap, invalid move, match tiers, cascades, blocker hit/break, boosters, victory, defeat, reward and atlas interactions.
- Three distinct realm themes and three ambience beds plus atlas ambience.
- Loop points, normalization, mix/master, separate music/effects settings, interruption safety and physical iPhone listening checks.
- All audio must have a complete provenance and rights record.

## Asset naming and folder contract

Use stable semantic names; do not encode arbitrary pixel sizes in logical names.

```
SweetRealms/
  Assets.xcassets/
    Gems/
      Ruby.imageset/
      Sapphire.imageset/
      Emerald.imageset/
      Citrine.imageset/
      Amethyst.imageset/
      Pearl.imageset/
    Specials/
      RainbowPrism.imageset/
      StarCrystal.imageset/
      RocketHorizontal.imageset/
      RocketVertical.imageset/
      MagicBomb.imageset/
    Blockers/
    Companions/
    Collectibles/
    Realms/
      EmeraldEnchantment/
      CrystalAurora/
      CelestialKingdom/
    UI/
    VFX/
  Audio/
    SFX/
    Music/
    Ambience/
Docs/
  Art/
  Audio/
  ASSET_PROVENANCE.csv
```

Large layered environment masters and editable source files live in the production source-art archive; optimized, correctly colour-managed runtime exports live in the app bundle. Never ship a 4K master as a full-screen texture if a properly downsampled runtime export is sufficient.

## Technical export contract

- Environment source masters: 3840×2160 minimum, layered and lossless.
- Large character / hero illustration masters: 2048 px or higher on the longest edge.
- Gameplay sprites: vector or high-resolution source, exported at measured device pixel sizes with @2x/@3x variants where needed.
- UI icons: vector PDF or clean raster images with clear small-size silhouettes.
- Transparent assets: straight alpha, clean edges, no black matte, fringe, stray pixels or accidental canvas shadow.
- Colour: sRGB for standard UI/gameplay assets unless a documented wide-gamut pipeline is introduced.
- Runtime exports: compressed formats selected by asset type; preserve alpha for sprites.
- Every asset records logical name, source path, pixel dimensions, colour space, alpha, file size, runtime destination, license, creator and review status.

## Validation gates

1. Approve a single style frame per realm, the six-gem lineup, special-piece lineup and companion before scaling production.
2. Review at actual iPhone gameplay size, including 8×8 board cell scale; confirm silhouette and value contrast in greyscale.
3. Verify alpha edges against both light and dark backgrounds.
4. Verify all catalog names and references; missing optional assets must fail safely.
5. Profile memory, texture upload, frame time and atlas draw calls on a physical device.
6. Verify each realm's art and audio switch together with the active campaign realm.
7. Confirm rights and provenance for every shipped item.
8. Run gameplay, UI, accessibility, audio-interruption and device regression suites.

## First style-frame review

The first Emerald Enchantment environment image is an art-direction exploration, not a 4K production master. It establishes the warm heart-tree citadel, turquoise water, oversized blossoms and luminous canopy. It must be rebuilt as layered 4K source art and split into parallax planes before production use.

## Completion definition

This milestone is complete only when the required original/licensed files are actually in the repository or documented source-art delivery, are bundled and referenced by the app, all three realms and core gameplay states are represented, audio is integrated, provenance is complete, and visual/audio/performance acceptance passes. A manifest, placeholder, concept sheet or procedural drawing alone does not satisfy completion.


## Reference image alignment — 2026-12-19

The supplied SweetRealms development board is the north-star composition reference, not a claim about shipped content. Preserve its strongest design cues while translating them into production-ready assets and responsive in-game screens:

- Six core gems read as distinct silhouettes first, with saturated jewel colours, inner light and restrained Heartlight glints.
- Special pieces use different silhouettes and energetic but bounded effects; blockers communicate material and damage state clearly.
- Spark is a friendly, expressive original companion with a compact reusable expression/pose set.
- The three realm frames must be immediately distinguishable: lush green heart-tree waterfalls; blue-violet crystalline islands and aurora; warm gold/violet celestial floating gardens and temples.
- Keep the UI on a deep violet stage with bright warm-white type, crisp readable labels, restrained gold framing and clear small-screen hierarchy. Use the board as the gameplay focal point; do not literally reproduce the dense reference sheet as a phone screen.
- Treat the reference soundtrack panel as a content checklist: three separate realm themes, realm ambience and an event-mapped gameplay SFX library. The image is not an audio asset.

### Production order and review gates

1. Lock approved style frames for each realm, all six gem silhouettes, special pieces and Spark before bulk export.
2. Integrate assets into the existing asset catalog using semantic names; add a provenance row and technical metadata for every delivered source/runtime pair.
3. Replace procedural map/environment presentation with realm artwork in measured parallax layers; include dormant/restored landmark states and confirm the 30-stage route remains legible above the art.
4. Replace gameplay piece placeholders consistently across board, rewards, collection and previews. Verify at actual 8×8 cell size and in greyscale.
5. Add original event SFX and separate Emerald, Crystal and Celestial theme/ambience files to the app Audio resources; use runtime track identifiers that match the active realm and menu/gameplay context.
6. Validate each event-to-cue mapping, looping, volume settings, interruption recovery, silent/missing-file behavior and physical-device playback. No generated scratch track or empty manifest row counts as completion.

### Reference-to-release acceptance matrix

| Reference area | Required implementation evidence |
|---|---|
| Gem Collection | Six original, integrated, visually distinct sprites with tested small-size contrast |
| Special Pieces & Combos | Original special/booster sprites and event-synchronized VFX/SFX |
| Blockers & Objectives | Material-specific art, staged damage/break states and objective icons |
| Companion — Spark | Original character master, expression set, separated animation parts and integrated reactions |
| Three realm panels | Three layered environment masters and optimized runtime parallax exports |
| UI & Game Screens | Actual in-app atlas, level start, gameplay, result and collection screens, not a static composite |
| VFX & Animation | Reusable bounded effects with anticipation/impact/settle and Reduce Motion alternatives |
| Audio | Three distinct realm themes, ambience and mapped gameplay/atlas SFX with rights ledger |

A reference panel, static mockup, vector placeholder, empty Audio directory or runtime audio router alone does not satisfy the relevant gate.


## Emerald Enchantment — hero-world art direction lock

The newly supplied Emerald reference is the visual quality target for this realm. The previous shorthand of “green forest and waterfall” is not sufficient. Emerald must read as a memorable fairytale destination at first glance: a majestic illuminated castle nestled inside an ancient enchanted forest, with dramatic waterfalls, turquoise water, oversized blossom canopies and living magical details.

### Palette and lighting
- Build a rich multi-hue palette, not a monochrome green scene: emerald and jade foliage; luminous teal/turquoise water; rose, fuchsia and orchid blossom crowns; warm amber-gold windows and sunlight; violet shadows and distant blue-green atmosphere.
- Use a warm sunrise / golden-hour key light from the castle side, cool cyan bounce from water, and soft magenta rim light through blossom canopies.
- Reserve the brightest whites and strongest bloom for the castle portal, waterfall highlights, Heartlight landmarks and a few magical focal points. Preserve dark-value separation behind the route and UI.
- Avoid flat green fog, uniformly saturated surfaces, excessive neon outlines and indiscriminate bloom. Richness comes from layered colour contrast, material detail and lighting hierarchy.

### Composition and signature landmarks
- Hero silhouette: an original, elegant fairytale citadel with slender towers, warm illuminated windows and a welcoming glowing entrance. Do not copy a recognisable existing castle.
- Ancient heart-tree: oversized sculptural trunk and branching canopy framing the scene, with visible roots and subtle Heartlight veins.
- Water system: tall multi-tier waterfalls, fine mist, streams and a clear turquoise pool with readable reflections.
- Blossom canopy: clusters of pink, magenta and violet flowering trees that contrast against the emerald canopy; petals can drift slowly as optional ambient motion.
- Discovery details: butterflies, fireflies, tiny glowing flowers, mossy stone paths, hidden garden bridges and small cottage lights. Use them as controlled points of discovery rather than particle clutter.
- The path should lead the eye from the foreground through the water/garden toward the castle entrance. Keep a clean, quieter lane for level nodes and touch targets.

### Required production layers
1. Sky and distant forest / atmospheric depth.
2. Far castle silhouette and distant canopy.
3. Main castle architecture with separately controllable window and portal glow.
4. Waterfall planes, mist and water reflections.
5. Midground heart-tree, blossom trees and garden structures.
6. Foreground roots, rocks, flowers and path edges.
7. Separate route / level-node plane, never baked into the environment master.
8. Optional ambient elements (petals, butterflies, fireflies) as lightweight, bounded runtime effects.

### Colour and readability review
- Review a full-screen hero composition and cropped gameplay/atlas crops at actual iPhone sizes.
- Check route nodes, star counts, level labels and current-level focus over both light waterfall and dark foliage areas; add a restrained local scrim where required rather than dimming the whole world.
- Check the scene in grayscale and colour-vision simulations. The castle, route and landmarks must remain legible without hue alone.
- Prepare a before/after restoration state: dormant castle portal and muted Heartlight veins become warm and luminous; foliage and water gain selective light, not a wholesale hue shift.
- Create one signature screenshot composition with the castle, waterfall, pink canopy and turquoise pool all visible. This should be recognisable as Emerald Enchantment even without the SweetRealms logo.

### Acceptance gate
Do not approve Emerald from a generic green forest placeholder. The approved style frame must demonstrate the castle, heart-tree, layered waterfalls, pink blossom canopy, turquoise water, warm golden portal, depth and controlled magical life together. Only after this frame is approved should it be split into the layered 3840×2160 production master and mobile runtime exports.


## Implementation progress — 2026-12-19

- The asset branch has been transplanted onto the merged Gameplay Feel 2.0 commit so the eventual PR diff is based directly on `main`.
- SpriteKit now prefers named asset-catalog exports for the six gem families and special-piece overlays, with its existing procedural renderer retained as a safe fallback until the catalog PNGs are added.
- Blocker rendering now prefers a dedicated `IceBlocker` catalog sprite and retains the shape fallback.
- `Tools/Assets/build_sprite_catalog.py` exports the approved 4×4 source sheet into sixteen individually named, alpha-clean imagesets and rejects low-resolution inputs. The source sheet itself and final integrated imagesets remain outstanding in the repository.
- Original music, ambience and event-cue synthesis is reproducible from `Tools/Audio/generate_original_audio.py`; the iOS workflow now generates the WAV resources before XcodeGen. Device listening and final mix validation remain outstanding.
- The actual three 4K layered realm masters, Spark animation pack, complete UI/VFX artwork and final visual acceptance captures remain release gates. Do not treat the reference collage or its cropped panels as shipped assets.


## Engineering progress — atlas, gameplay assets, Codex and audio integration

- The Realm Atlas now has scroll-relative multi-depth parallax: realm artwork, a realm-specific atmosphere plane, and the 30-level route move at different rates. The Heartlight spark travels the unlocked path; level nodes float subtly and the current node receives a stronger pulse. Reduce Motion disables the ambient and route motion.
- Added individual Xcode imagesets for six core gems, special pieces, rockets, bombs, blockers/objectives, Spark and expressions, realm illustrations/atmospheres, VFX, and UI components. The latest catalog audit found 46 Contents.json manifests and no missing referenced image files.
- Ruby, Sapphire and Emerald now use approved-style transparent raster sprites in the runtime catalog; Citrine, Amethyst and Pearl currently use the coordinated vector exports. The high-detail raster set still needs completion across all six.
- SpriteKit prefers the named gem/power-up assets, varies blocker material art by position/level while preserving the existing shared hit-point rules, and uses match burst, cascade beam, special trails/vortex and crystal-bloom break effects through bounded transient nodes.
- The Heartlight Codex now presents Gems, Specials/Blockers, Spark expressions, three Worlds and UI components. Spark appears in the gameplay objective panel, Codex and result states with gentle Reduce Motion-aware movement, and reacts with curious/joyful/encouraging expressions for play/win/loss.
- The atlas opens a dedicated level-start briefing with the current realm scene, level identity, objective summary, booster preview and a large illustrated Play action. The UI smoke test now covers the atlas → level briefing → game-board flow and the component gallery.
- The HUD now uses illustrated heart/coin currency, the atlas uses the illustrated Play component, the result uses the illustrated Continue button and reward stars, and the booster dock uses matching booster artwork.
- Audio routing now has separate music/SFX/ambience preferences and volumes, realm music and ambience switching, level-select/launch cues, match tiers, blocker, restoration and chapter-transition cues. Build generation produces three evolving full-length realm themes, four ambience beds and 19 SFX/progression cues, then packages AAC/M4A before XcodeGen.

### Remaining honest production gates
- Each realm now has separate far, midground, foreground and atmosphere SVG planes in a shared 1536×1024 viewBox with scalable 3840px-wide source exports. The atlas uses these at different scroll speeds. They are editable vector layers rather than flattened backgrounds, but final raster/source-art packages, dedicated restored/dormant landmark states and an agreed 3840×2160 export crop still need production sign-off.
- Complete the high-detail raster export for Citrine, Amethyst and Pearl so all six match the exact premium finish at 8×8 board scale.
- Spark currently has hero/expression artwork and gentle presentation motion; fully separated animation-ready parts, authored frame sequences and gameplay emotion/state reactions remain outstanding.
- GameCore still models blockers as shared hit-point obstacles. Different blocker materials are visual variety only until explicit blocker/objective types and their state/damage rules are engineered.
- Original audio is generated reproducibly at build time, but it has not yet passed human listening, loop-boundary/mix mastering or physical-iPhone validation. Procedural generated cues are not a substitute for final audio review.
- Full 30-level campaign balance, device profiling, accessibility capture review, complete regression and final CI are still required before the milestone is complete.


## Realm layer export and animation contract

The atlas uses the Far, Mid, Foreground and Atmosphere image planes for each realm. Current SVG masters are vector and can rasterize cleanly at arbitrary resolution; the authored viewBox is 1536×1024 (3:2) and the catalog advertises a 3840×2560 master output size to preserve that composition without distorting it. On device, the route stays independent of the art.

Scroll coefficients are intentionally staggered: far plane ~0.10, midground ~0.22, foreground ~0.34 and atmospheric accents ~0.44 of the scroll displacement, with low-amplitude ambient drift. All layers are clipped to the realm card, route and touch targets remain in front, and Reduce Motion suppresses the parallax/ambient movement. Physical-device GPU and memory profiling remains required.


## Consolidated milestone implementation snapshot — 2026-12-19

### Integrated in the branch
- Six core gem families are available in the asset catalog; SpriteKit prefers the catalog textures and retains a procedural fallback for resilience.
- Special-piece assets are mapped to rocket row/column, rainbow prism and magic bomb power states.
- Five blocker materials are integrated in SpriteKit as distinct themed appearances. GameCore still represents blockers as shared hit-point obstacles rather than semantic material types; their current appearance mapping is visual, not separate blocker mechanics.
- Three realm environments have far/mid/foreground/atmosphere SVG planes. The atlas composes those planes at different parallax rates and layers the route, node animation, landmark states, travelling Heartlight glint and butterfly ambience above them.
- Spark hero and expression assets are used by the HUD, Codex and win/defeat presentation. Idle motion is available; a fully bone-rigged character animation system is not included.
- UI controls, currency, reward icons and gameplay VFX are cataloged and integrated in their intended screens/effects.
- Original realm themes, realm/atlas ambience and gameplay/progression event cues are generated deterministically by `Tools/Audio/generate_original_audio.py`; iOS CI converts the source WAV files to bundled AAC resources before XcodeGen.
- Audio settings expose independent music, effects and ambience controls, with lifecycle/interruption pause and resume.
- The consolidated PR CI workflow is configured to run the complete GameplaySmokeTests UI suite plus GameCore unit tests and simulator build.

### Final human/device sign-off still required
- Review generated audio on physical iPhones for musicality, tonal fatigue, mix balance, seamless loop perceptibility and real-device interruptions. The synthesized score is original source content, not a substitute for a human composer/mix engineer's final approval.
- Review atlas and in-game art screenshots at target device sizes; validate asset quality against the user-approved production board, colour contrast, Reduce Motion, memory, loading and frame pacing.
- The four realm planes are original vector layers sized for scalable 3840×2560 output but retain a 1536×1024 authored viewBox. They should not be represented as finished photorealistic 4K raster paintings.
- Spark has an integrated hero illustration and expression variants, not a separated bone-rig / skeletal animation pack.
- Blocker art uses different materials, but the GameCore blocker schema still shares a generic hit-point model; fully distinct ice/chain/honey/thorn interactions would require a separate gameplay-system milestone.

Do not mark these human/device gates passed based on source files or CI alone. The PR description must distinguish simulator automation from manual art, accessibility, audio and physical-device sign-off.
