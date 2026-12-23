# SweetRealms — Reference UI & Game Asset Implementation

## Direction

The supplied development-board image is the product-wide art and UI north star. It is a visual design board, not a literal single gameplay screen. Translate its information architecture into real, responsive game screens rather than squeezing the entire collage into the phone viewport.

The target feeling is colourful, collectible, premium and unmistakably enchanted: deep violet stage surfaces; warm ivory typography; jewel-bright assets; fine gold framing reserved for high-value moments; saturated realm scenery; generous readable spacing.

## Screen system

### 1. Realm Atlas
- Full-bleed realm artwork as the environment, with separate foreground and route layers.
- Brand/header strip with lives, currency and settings.
- Active chapter card with realm name, current level, restoration progress and one prominent Play action.
- Winding 30-node route, stars on completed nodes, clear locked states and distinct finale nodes.
- Small landmark/reward previews at chapter transitions.
- Realm transitions must feel like a new destination, not a recolour of the same map.

### 2. Gameplay
- Keep the 8×8 board as the largest uninterrupted focal area.
- Compact top HUD: lives, currency, settings.
- A clear level/objective panel with moves and score progress.
- Board frame uses deep plum / violet enamel with a subtle edge highlight; board cells and pieces remain high contrast.
- Booster dock uses original illustrated booster icons, clear availability/cost, and strong selected state.
- Use restrained realm scenery as framing behind the board; never sacrifice cell size or touch accuracy for scenery.
- Match, cascade and booster VFX must originate at the board interaction and settle quickly enough to preserve turn readability.

### 3. Level start
- Show realm/level identity, concise objective, move budget and a large Play action.
- Preview only the required objective pieces and blockers.
- Use the active realm's colour/light signature and a small landmark glimpse.

### 4. Victory / defeat
- Victory: clear outcome, earned stars, reward summary, restored landmark preview and one dominant Continue action.
- Defeat: warm supportive tone, explain the next recovery action, no punitive visual language.
- Keep the result card on a deep violet glass/enamel surface with a restrained gold rim and focused crown/Heartlight illustration.
- The result animation is skippable and must not delay the next input.

### 5. Collection
- A real collection gallery with consistent asset cards, rarity/progress states and clear locked/unlocked semantics.
- Spark companion card and expression reactions should be a first-class collectible/companion surface.
- Gem, special, blocker and artefact art must reuse the same master assets used in gameplay and rewards.

## Asset families required from the reference board

1. Six core gems: Ruby Heart, Sapphire Star, Emerald Leaf, Citrine Sun, Amethyst Bloom, Pearl Crescent.
2. Special pieces: horizontal/vertical rockets, Magic Bomb, Rainbow Prism, Star Crystal.
3. Blockers/objectives: ice, chain lock, mossy stone, honey, thorn vine, blossom objective.
4. Spark: original character master, transparent separated parts, idle/celebration/encouragement/curious expressions.
5. Three world environments: Emerald Enchantment, Crystal Aurora, Celestial Kingdom.
6. VFX: match pop, match tiers, cascade, blocker crack/break, booster activation, prism sweep, victory, reward and restoration.
7. UI: buttons, currency capsules, level nodes, star states, objective icons, collection cards, reward chest, settings and audio controls.
8. Audio: three distinct realm themes, realm ambience, atlas ambience, gameplay SFX, restoration stings and reward cues.

## Emerald Enchantment style lock

The supplied Emerald reference is the quality bar: original fairytale citadel, ancient heart-tree, dramatic tiered waterfalls, turquoise pool, oversized pink/fuchsia/orchid blossom canopies, butterflies/fireflies, warm golden portal light and deep layered forest atmosphere. The world must be recognisable from its silhouette without the title.

Palette: emerald/jade foliage, cyan/turquoise water, rose/fuchsia blossoms, amber/gold focal light, violet-blue shadow depth. Do not make the scene monochrome green or cover the screen in bloom/particles.

## Integration and quality rules

- Asset masters are not runtime assets. Build editable/layered 3840×2160 environment masters and export correctly sized, compressed mobile planes.
- Sprite masters should have clean alpha and be exported at actual board/UI pixel dimensions. The icon sheet is a concept/layout guide only until each icon is isolated, alpha-cleaned, reviewed and integrated individually.
- Keep semantic asset names stable across board, collection, rewards, tutorial and atlas.
- Record creator, source, rights, dimensions, colour profile, alpha, runtime path and review status for every asset.
- Verify every piece at actual 8×8 cell size, in grayscale and under colour-vision simulations.
- Verify layout at small and large iPhone sizes, Dynamic Type, VoiceOver and Reduce Motion.
- Profile texture memory, load time and frame time on a physical device.
- Do not claim a concept sheet or generated preview is a shipped asset pack.

## Implementation sequence

1. Establish the shared visual tokens and component treatments.
2. Apply them to the gameplay HUD, level card, booster dock and result states without changing game rules.
3. Build the asset library and replace placeholder/procedural piece art consistently.
4. Integrate Emerald environment planes and restored landmark states; then Crystal and Celestial.
5. Build the collection/companion UI from the same asset masters.
6. Integrate the original soundtrack, ambience and SFX into the event lifecycle.
7. Capture actual simulator and physical-device screenshots and complete visual/audio/performance regression.

The milestone is not complete until the actual in-app screens and real bundled asset/audio files pass these gates.


## Art review correction — reject muted asset exploration

The earlier 4×4 gem/blocker exploration is rejected as a production style reference. It read too muted/generic and did not meet the supplied SweetRealms development-board quality bar. Do not promote it into the shipped asset library.

The replacement visual target is the brighter SweetRealms asset-library board generated during the art review: saturated ruby/fuchsia, electric sapphire, vivid emerald, radiant citrine, luminous amethyst and turquoise pearl; thick readable silhouettes; strong internal crystal facets; selective white-hot highlights; ornate warm-gold accents; deep plum contrast; and expressive premium 3D rendering.

The board is a style/coverage reference only. It is not a production sprite atlas: individual pieces must be redrawn or extracted as separate assets, cleanly alpha-masked, checked for anatomy/geometry, reviewed at actual board-cell scale, and exported with consistent padding and pivot points. Do not slice the collage mechanically and ship it.

### Revised asset approval test
- Each core gem must remain unmistakable at 48–64 pt board-cell scale.
- Colour must be vivid and differentiated, but silhouette and facet pattern must also distinguish pieces.
- Highlights should create a polished crystal/glass read without washing out the core hue.
- Gold ornament should frame special/high-value pieces; avoid unnecessary decoration that reduces match readability.
- Blockers must communicate material and damage state instantly (clear ice, heavy chain/lock, cracked moss stone, glossy honey, thorned vine, blossom objective).
- Specials must have instantly readable direction/function and a brighter rarity hierarchy than base gems.
- Spark must have a distinctive, emotionally readable face and silhouette; expressions must work at small UI sizes.
- Review the full library together on the same dark-plum board background and against all three realm environments.

No status in the asset manifest should be changed to integrated until the separate, production-ready files are committed and rendered in the app.


## Authoritative visual reference contract

For the precise reference mapping, gem-by-gem art treatment, three realm identities, UI visual tokens, Candy Crush genre-craft benchmarks (without copying protected expression), asset production pipeline and definition of done, follow `Docs/ART_STYLE_BIBLE.md`. That document supersedes any earlier generic or muted visual exploration. The user-provided reference images are the quality bar; concept boards are not shippable sprite atlases.


## Protected, approved game menu and Settings design — do not redesign

The asset-built **Game Menu** and **Settings** implementation is an approved design and is out of scope for atlas refinement. Treat SweetRealms/GameMenuOverlay.swift, its GameUIAssetAtlas source rectangles, and the corresponding menu/settings routing in ContentView.swift as protected.

Non-regression requirements:
- Preserve the existing game-menu layout, hierarchy, spacing, panel art, typography and navigation actions.
- Preserve the authored 4K asset-backed button surfaces, illustrated icons and gold/enamel framing. Do not replace them with plain SwiftUI/system buttons, generic rounded rectangles or newly invented visual treatments.
- Preserve the Settings visual design: asset-built panels, tabs, toggles, sliders, close medallion, audio controls and their existing interaction/persistence behaviour.
- Do not change menu/settings colours, asset crops, button labels, hit-target geometry, accessibility identifiers, transition behaviour or screen hierarchy as part of the atlas milestone.
- Atlas-specific navigation may reuse the same approved GameUIAssetAtlas artwork. Keep any atlas crop helper local to CampaignMapView.swift; do not modify the menu's source implementation merely to share rendering code.
- The atlas bottom dock is a separate atlas screen component. Its visual style may use the same existing wood/gold and selected/unselected button sprite surfaces, but must not alter the main game menu or Settings.

Required regression evidence:
- Keep testSettingsCanOpenAndDismiss and testAudioSettingsExposeIndependentMusicEffectsAndRealmAmbience passing.
- Preserve the game-menu and Settings visual preview attachments (01-game-menu, 02-settings) for simulator review.
- Any future PR that changes a protected menu/settings file must show an explicit, separately approved menu/settings request and include before/after visual review. Atlas work alone is not a reason to change those files.
