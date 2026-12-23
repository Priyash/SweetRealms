# SweetRealms Art Style Bible — User Reference Lock

This is the authoritative art-direction contract for the Asset Library, Worlds, UI and Audio milestone. The five user-supplied images in the current design discussion are the primary visual references. They define the expected finish and composition; they are not automatically production-ready game files.

## 1. Reference hierarchy

| Reference | What it governs | What must be carried into SweetRealms |
|---|---|---|
| Gem / special / blocker sheet (1269×1240) | Core sprite quality | Saturated faceted gems, distinctive silhouettes, gold filigree, crisp highlights, glossy materials, ornate specials and tactile blockers. The checkerboard is baked into the RGB image; it is not alpha transparency. |
| Crystal Aurora floating citadel (1792×1024) | Crystal realm | Tall luminous ice palace, floating dark-rock islands, glowing cyan bridges and waterfalls, sweeping teal/violet aurora, deep blue atmospheric contrast. |
| Celestial floating palace (2048×1152) | Celestial realm | Grand gold architecture, ornate arches and domes, warm window light, floating gardens/islands, teal cosmic sky, huge planetary backdrop, jewel-coloured flowering terraces. |
| Pink cloud kingdom (1536×896) | Celestial palette / mood | Rose-gold castle silhouette, peach-pink cloud ocean, oversized planets, soft lavender and blush light, magical scale and dreamy grandeur. |
| SweetRealms development board (1536×1024) | Whole-product UI and asset coverage | Deep plum/gold panel system, bright asset families, Spark companion, three distinct world previews, UI screen previews, VFX samples and audio identity presented as one coherent game. |

The Emerald castle/waterfall image previously supplied remains the Emerald environment composition reference and must be used alongside this board.

## 2. Exact visual target for the asset library

The gem sheet is the direct target for the core asset treatment:
- Ruby Heart: hot ruby/fuchsia centre, deep red facets, ornate warm-gold heart frame and a small jewel crown.
- Sapphire Star: electric sapphire/cyan faceted body, sharp starburst centre, clean geometric silhouette and selective gold trim.
- Emerald Leaf: vivid emerald body, bright lime leaf motif, rich green facet depth and restrained gold accents.
- Citrine Sun: radiant amber/yellow triangular crystal, strong central star highlight and warm gold edge.
- Amethyst Bloom: multi-lobed violet flower crystal with magenta-to-lilac facet transitions and gold centre.
- Pearl Crescent: luminous turquoise crescent with internal aqua swirl, gold crescent edge and a small star highlight.
- Rainbow Prism: circular multi-hue faceted prism with a bright white core and ornate gold setting.
- Star Crystal: large multi-point violet/cyan crystal with a bright radiant centre.
- Rocket pieces: horizontal and vertical variants, saturated purple/blue crystal body, gold bands, obvious directionality and a clear thrust flare.
- Magic Bomb: deep violet glass orb, gold filigree, star core and bright fuse/spark.
- Blockers: crystalline ice; heavy chain and lock over cracked stone; mossy stone with leaves and pink flower; glossy honey; thorned vine with sharp readable spikes. Distinguish every material by silhouette, texture and damage state.

Do not flatten this into simple flat-colour tokens. Keep the dimensional premium 3D crystal look, but simplify micro-detail only where required to preserve recognition at real board-cell size.

## 3. Candy Crush as a gameplay craft reference — not an art-copy target

Use leading match-3 genre conventions as quality benchmarks for:
- immediate board readability and unmistakable piece silhouettes;
- fast, elastic swaps and satisfying settle motion;
- escalating match feedback for 3/4/5 matches and cascades;
- readable special-piece creation and powerful, understandable combo effects;
- clear objective/move feedback and satisfying progress/reward beats;
- friendly, colourful character reactions and celebratory victory moments;
- short, layered sound cues synchronized to match, cascade, booster and reward events;
- accessible contrast and legible touch targets.

SweetRealms must keep its own identity: the Heartlight mythology, Spark, original gem designs, original realm architecture, original UI composition, original typography, original sound motifs and original animation language. Do not copy Candy Crush characters, logos, exact board framing, proprietary asset shapes, UI layouts, animations or audio. Borrow the genre's clarity, pacing and satisfaction—not its protected expression.

## 4. UI treatment from the development board

- Main surfaces: deep plum / midnight violet with restrained glass depth.
- Frames: thin warm-gold bevels, subtle inner highlights and rounded premium corners.
- Text: warm ivory, high contrast, short labels; reserve gold for headings and important rewards.
- Primary actions: saturated emerald/green Play or Continue controls with bright top highlight, gold rim and clear pressed state.
- Secondary actions: violet / magenta enamel with clear hierarchy.
- Currency and lives: compact jewel capsules; never let HUD overwhelm the board.
- Rewards: large readable stars, coins, chests and collectible previews with controlled sparkle.
- Screen composition: use the reference board's visual richness as a system, not as one giant collage squeezed into a phone screen. Each screen gets a clear focal hierarchy and responsive layout.

## 5. Realm-specific visual identities

### Emerald Enchantment
Ancient heart-tree, fairytale citadel, dramatic tiered waterfalls, turquoise pool, emerald/jade foliage, oversized pink/fuchsia/orchid blossoms, warm golden portal light, butterflies and drifting petals. Lush, welcoming and full of discovery.

### Crystal Aurora
Floating fractured islands, monumental luminous crystal palace, glowing cyan bridges and waterfalls, teal/cyan/violet aurora ribbons, dark blue cloud depth and crystalline particles. Majestic, cool and otherworldly.

### Celestial Kingdom
Ornate gold-and-rose palace architecture, floating garden islands, huge planetary bodies, peach/pink cloud sea, lavender atmosphere, warm luminous windows and jewel-coloured terraces. Grand, dreamy and radiant.

All three must have separate lighting, silhouettes, palette, ambience and music identity. They must not be recolours of one background.

## 6. Production pipeline and acceptance gates

1. Treat user reference images as art-direction references. Preserve source attribution and provenance in the asset register.
2. Create original, separable production masters for each asset. Do not ship a full reference collage as sprites.
3. For the gem sheet, individually redraw/extract each piece, remove the baked checkerboard completely, create clean alpha, repair edge halos, standardize canvas/padding/pivots and validate at 48–64 pt.
4. Export individual PNG/WebP sprite assets at required @2x/@3x sizes, plus source masters. Use consistent lighting direction, outline weight, shadow softness and gold material.
5. Build sprite atlases by family: core gems, special pieces, blockers/objectives, boosters, Spark expressions, UI ornaments and VFX. Include atlas metadata and stable semantic names.
6. Environments: create layered 3840×2160 masters and optimized mobile parallax planes. Keep route nodes, text and interactive UI separate from baked scenery.
7. Validate each sprite on both the dark-plum board and its realm background; test grayscale, colour-vision variants and actual cell-scale readability.
8. Integrate all assets into gameplay, level start, atlas, victory/defeat, collection and tutorial. No screen should retain mismatched placeholder art when the milestone is declared complete.
9. Profile memory, loading, frame time and transitions on supported iPhones. Support Reduce Motion and maintain VoiceOver labels.
10. Audio is part of the same world identity: three original realm themes, atlas ambience, match tiers, cascades, blocker hits/breaks, boosters, victory, defeat, rewards and restoration stings. Mix to leave gameplay feedback clear above music.

## 7. Definition of done

The milestone is not complete when a mood board exists. It is complete only when:
- all listed asset families exist as individual production files with clean alpha where appropriate;
- all three realm environments are integrated as layered, performant backgrounds;
- the actual game UI follows the reference-board visual system across every screen;
- match-3 feedback has the clarity and satisfaction expected of a top-tier genre title while remaining recognizably SweetRealms;
- original music and SFX are bundled and event-synchronized;
- screenshots, gameplay regression, accessibility and physical-device performance checks pass.


## 8. Final approved production-library board — exact composition lock

The latest user-provided 1536×1024 RGBA SweetRealms Production Asset Library board is the definitive overall asset-library reference. This supersedes earlier mood-board interpretations and the rejected muted exploration. Match its overall art finish and visual hierarchy closely while creating original, individually exportable assets.

### Board composition to reproduce as a coherent asset family
- Top banner: Emerald blossom/heart-tree environment at left, SweetRealms jewel logo in the centre, Crystal Aurora floating palace at right.
- Core Gems (6): Ruby Heart, Sapphire Star, Emerald Leaf, Citrine Sun, Amethyst Bloom, Pearl Crescent.
- Special Pieces & Combos: wrapped/spiral special, Magic Bomb, Rainbow Prism, Star Crystal, prismatic swirl.
- Blockers & Objectives: crystalline ice, chain-and-lock stone, mossy flower stone, glossy honey, thorn vine, blossom objective, ornate objective chest.
- Power-Ups & Boosters: original booster wand/hammer, directional rockets, ornate gift/chest, Magic Bomb variant, butterfly/wings booster, star reward chest.
- Companion — Spark: full hero pose plus a compact expression/pose set (sleepy, delighted, heart-eyes, curious, surprised, joyful).
- VFX & Match Effects: triple-gem match burst, radial starburst, vertical cascade beam, curved rainbow trail, prismatic vortex, crystal flower burst, golden butterfly sparkle.
- Realm Environments (Atlas): Emerald Enchantment, Crystal Aurora, Celestial Kingdom, each in its own framed preview with distinct palette and silhouette.
- UI Elements & Components: green Play button, violet Continue button, three-star reward row, heart/lives icon, coin/currency token, purple crystal currency, ornate reward chest and progress bar.

### Exact art-finish targets
- Bright, premium, saturated, dimensional 3D game illustration; never flat, dusty, muted or generic.
- Strong, clean silhouettes with rich internal facets and controlled specular highlights.
- Warm gold bevels/filigree on important gems, specials and UI controls, consistent gold material response.
- Deep plum/violet negative-space panels to make the jewel colours pop.
- Pink/fuchsia blossoms, emerald foliage, electric sapphire/cyan crystal, luminous amethyst, radiant amber and turquoise accents.
- Spark must read as the same original character across hero pose and every expression.
- Every asset family must look as if it belongs to the same art pack: matching light direction, outline/shadow treatment, saturation, bevel language and finish.

### Responsive implementation rule
The board is a catalogue of the full game's visual language, not a single screen layout. Rebuild each section as actual reusable SwiftUI/game components and individual runtime assets. Do not display the whole 1536×1024 board as a flattened background. On phone, preserve the hierarchy and richness while adapting the information architecture to the viewport.

### Final approval test
Place the real integrated sprites and environment previews side-by-side with this reference at comparable visual scale. Reject assets that look flatter, duller, less detailed, inconsistent in lighting, or less distinctive. Also verify that the pieces remain legible and tappable at actual board-cell size. A beautiful reference-board match does not waive accessibility, performance, or gameplay readability.
