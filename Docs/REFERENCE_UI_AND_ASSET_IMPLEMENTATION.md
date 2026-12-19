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
