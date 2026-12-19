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
