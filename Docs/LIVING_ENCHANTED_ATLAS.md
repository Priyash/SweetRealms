# Living Enchanted Atlas — Visual and Engagement Specification

**Status:** Approved direction for implementation  
**Campaign scope:** Launch campaign, levels 1–30  
**Visual north star:** A vibrant, premium, living fantasy kingdom that players restore through match-three progress.

## 1. Experience goal

The atlas is a destination and a progression reward, not a static level picker. Players should understand where they are, see what they have accomplished, anticipate the next landmark, and feel that their completed levels have made the kingdom more beautiful.

The experience must remain readable and responsive on portrait iPhones. Visual spectacle must never obscure the next playable level, level status, or navigation.

## 2. Art direction

Use a richly illustrated, polished fantasy-world look with dimensional environments, layered depth, saturated jewel colours, warm magical highlights, and soft atmospheric lighting.

The visual balance is:
- **Vibrant, not noisy:** saturated landmarks and realm accents against controlled atmospheric backgrounds.
- **Magical, not gloomy:** deep indigo is a framing colour, not the dominant colour of every environment.
- **Premium, not generic:** original architecture, silhouettes, flora, crystals, creatures, and realm motifs.
- **Readable first:** level nodes and status remain clear at phone scale; avoid placing bright detail directly behind labels.
- **Consistent but varied:** one shared material, lighting, and UI language across three distinct environments.

### Core colour roles

| Role | Colour | Hex |
|---|---|---|
| Night-sky frame | Midnight indigo | #14204F |
| Magical shadow | Royal violet | #673CCB |
| Water and magic | Enchanted teal | #00BFA6 |
| Forest life | Emerald | #69C94C |
| Blossoms and delight | Blossom pink | #FF77B7 |
| Rewards and milestones | Magical gold | #FFC857 |
| Crystal light | Crystal blue | #49B9FF |
| Soft magical haze | Lavender | #A98BFF |
| Warm accent | Coral | #FF875C |

Use gold primarily for stars, rewards, milestones, and completed progress. Keep locked nodes subdued, the current node unmistakable, and completed nodes celebratory. Never encode state by colour alone: use iconography, labels, outlines, and shape.

## 3. Thirty-level campaign atlas

The launch campaign contains three ten-level realms. The chapter boundaries align with the existing campaign milestones at levels 10, 20, and 30.

### Realm I — Emerald Enchantment (levels 1–10)
- Palette: emerald, mint, turquoise water, blossom pink, warm gold.
- Environment: lush enchanted forest, giant flowers, crystal streams, a friendly village, and an ancient heart-tree castle.
- Landmark restoration beats: level 3 — flowers and fireflies awaken; level 5 — crystal bridge is restored; level 7 — village windows and lanterns light up; level 10 — the heart-tree castle awakens.
- Emotional tone: welcoming, playful, safe, full of discovery.

### Realm II — Crystal Aurora (levels 11–20)
- Palette: sapphire, cyan, amethyst, icy lavender, rose highlights.
- Environment: floating crystal islands, luminous waterfalls, crystal bridges, aurora skies, and an observatory palace.
- Landmark restoration beats: level 13 — first crystal garden lights up; level 15 — floating bridge stabilizes; level 17 — observatory begins to glow; level 20 — Crystal Palace awakens.
- Emotional tone: wonder, mystery, discovery, increasing grandeur.

### Realm III — Celestial Kingdom (levels 21–30)
- Palette: radiant gold, coral, sky blue, violet, rainbow refractions.
- Environment: celestial gardens, sun temples, cloud islands, rainbow bridges, and a grand sky castle.
- Landmark restoration beats: level 23 — celestial garden blooms; level 25 — sun bridge returns; level 27 — temple lights awaken; level 30 — the Celestial Crown is restored.
- Emotional tone: triumphant, uplifting, celebratory.

## 4. Atlas composition and navigation

- Use a vertically explorable, gently winding progression route with 30 clearly numbered level nodes.
- Group the route into three visually distinct chapters; chapter transitions should feel like crossing into a new place.
- Keep the current playable node in a high-contrast focus treatment with a restrained pulse and a clear "Play" action.
- Completed nodes show earned stars and a stable completion treatment.
- Locked nodes remain visible to communicate the journey ahead, but are lower contrast and do not imitate actionable controls.
- Use landmark silhouettes as navigation anchors. The next chapter landmark should be visible in the distance before it becomes reachable.
- Camera movement should be short, eased, interruptible, and preserve context. On launch or return, center the current level without disorienting zooms.
- Add a compact chapter title, chapter progress, and a clear close/back action. Avoid burying the current level below decorative content.
- Respect safe areas, Dynamic Type, VoiceOver, Reduce Motion, and one-handed reach.

## 5. Living-world and restoration loop

The world changes persistently as the player advances. Restoration is tied to existing campaign progress and must not introduce a second grind or paid gate.

| Trigger | Visible change |
|---|---|
| Complete level 3 | Flowers bloom and fireflies appear |
| Complete level 5 | A crystal bridge is restored |
| Complete level 7 | Village lanterns and windows illuminate |
| Complete level 10 | Heart-tree castle awakening celebration |
| Complete level 13 | Crystal garden illuminates |
| Complete level 15 | Floating bridge stabilizes |
| Complete level 17 | Observatory lights awaken |
| Complete level 20 | Crystal Palace awakening celebration |
| Complete level 23 | Celestial garden blooms |
| Complete level 25 | Sun bridge returns |
| Complete level 27 | Temple lights awaken |
| Complete level 30 | Celestial Crown restoration finale |

Restoration state must derive from durable campaign progress, be deterministic, and be safe to replay after app relaunch. Celebrations must be skippable and must not block the next input for an extended period.

## 6. Engagement systems

Prioritize intrinsic rewards and collection:
- Realm-specific collectible artefacts earned through play and displayed in a collection album.
- A friendly original companion that reacts to milestones and unlocks cosmetic appearances through normal play.
- Optional hidden discoveries placed in the environment; rewards must be transparent and non-essential to campaign completion.
- Chapter milestone celebrations at levels 10, 20, and 30.
- Optional daily treasure discovery with a clear claim state and no punitive streak pressure.
- Occasional themed challenges can be added later, but the launch atlas must work fully offline and without live-service dependencies.

Do not use artificial near-wins, forced waits, deceptive timers, energy pressure, or monetization gates to manufacture engagement. Do not make restoration require purchases, ads, or a specific random drop.

## 7. Motion, audio, and feedback

- Ambient loops: slow cloud drift, subtle water movement, gentle foliage sway, occasional fireflies, crystal shimmer.
- Interaction: short node press response, clear selected state, soft route glow, bounded camera easing.
- Completion: earned stars travel toward the map, the route advances, and the relevant restoration state changes.
- Chapter finale: short skippable reveal with music and haptics; return control promptly.
- Use particle budgets and animation pooling. Avoid continuous high-cost effects on offscreen content.
- Respect Reduce Motion and low-power conditions; disable or simplify ambient loops when appropriate.
- Provide independent music, effects, and haptic controls.

## 8. Original asset production requirements

All shipped art must be original or properly licensed, with documented source, creator, license, and permitted use. Do not reproduce recognizable characters, maps, logos, UI, or distinctive trade dress from other games.

Create source masters and optimized runtime exports:
- Realm environment backgrounds: 2K/4K master artwork with layered foreground, midground, and background exports for parallax.
- Landmark illustrations: heart-tree castle, crystal palace, celestial castle, bridges, observatory, temples, village, flora, and crystal formations.
- Level-node states: locked, available, current, completed with 1/2/3 stars, and milestone.
- Companion: idle, happy, celebrating, and gentle attention states.
- Collectibles and reward illustrations: consistent material, lighting, and silhouette language.
- Effects: reusable sparkle, glow, bloom, firefly, water glint, and chapter transition elements.
- App icon and store art should be produced from the same visual identity, but must not delay atlas implementation.

Runtime exports must be sized for actual on-screen use, compressed appropriately, atlas-packed where practical, and measured for memory and GPU cost. Avoid shipping oversized master files in the app bundle.

## 9. Implementation sequence

1. **Atlas foundation:** define semantic colour/material/motion tokens and a data-driven 30-node route model; keep campaign progress as the source of truth.
2. **Emerald prototype:** build the first fully playable atlas view and first realm environment, including current/completed/locked nodes and responsive layout.
3. **Restoration loop:** implement deterministic milestone environment states for levels 3, 5, 7, and 10; add persistence and replay tests.
4. **Realm expansion:** add Crystal Aurora and Celestial Kingdom using the same scene and node architecture with distinct environment assets and palettes.
5. **Engagement layer:** add collectible album and companion reactions without introducing progression friction.
6. **Production polish:** optimize parallax, particles, texture atlases, animation lifecycle, accessibility, memory, and device-specific performance.

## 10. Acceptance criteria

- The atlas is visibly more colourful and enchanting than the current dark-violet gameplay backdrop, while retaining a coherent SweetRealms identity.
- All 30 levels are represented with accurate locked, current, completed, and star states.
- Chapter boundaries and level milestones match the existing campaign data.
- The current level is immediately discoverable and reachable with one clear action.
- Realm environments are visually distinct and remain readable behind route nodes.
- Restoration changes are deterministic, persistent, testable, and tied to existing progress.
- Camera and ambient animations are smooth, interruptible, and Reduce Motion aware.
- The map remains responsive on supported small and large iPhones, with bounded memory and particle use.
- VoiceOver can identify chapter, level number, status, stars, and available action.
- Visual regression screenshots are captured from actual simulator builds for all three realms and key progression states.
- Asset provenance and licensing are documented before release.

## 11. Validation

Test at minimum:
- fresh save at level 1;
- progress around levels 3, 5, 7, 10, 13, 15, 17, 20, 23, 25, 27, and 30;
- returning save with all three chapters unlocked;
- small and large iPhone simulator sizes;
- VoiceOver and larger Dynamic Type;
- Reduce Motion and low-power behavior;
- app background/foreground during camera and restoration animations;
- relaunch after a restoration milestone to verify persistent world state.

Use the simulator screenshot workflow to review real atlas renders. Concept art and design mockups are references only, not evidence of shipped implementation.


## Visual polish pass — living atlas and board materials

The current implementation pass deepens the approved art direction without introducing unlicensed third-party art:

- Realm routes have a distinct atmospheric ribbon, a warm completed-route highlight, and layered realm-specific landmark silhouettes.
- The current level has a restrained animated beacon (disabled under Reduce Motion) and a clear next-adventure label; the next restoration is surfaced as an explicit nearby goal.
- The atlas backdrop receives finer stardust and rare glints; restored landmarks strengthen the realm glow without obscuring node labels.
- The gameplay board receives a warmer gold outer frame, a subtle crystal-blue inner rim, and a low-contrast alternating tile material to improve depth and gem separation.

These are vector/procedural production improvements, not a claim that commissioned 2K/4K environment art or final original audio has shipped. The simulator screenshot attachment remains the visual acceptance evidence for this pass.


## Production asset milestone — explicit deliverables

The current vector/procedural environment is a layout and interaction foundation, not final production art. This milestone now includes creation and integration of a complete original, rights-cleared asset library.

### 4K realm environment masters
- Emerald Enchantment: lush enchanted forest, heart-tree castle, crystal streams, village and flower gardens.
- Crystal Aurora: floating crystal islands, luminous waterfalls, aurora sky, crystal bridges and observatory palace.
- Celestial Kingdom: celestial gardens, sun temples, cloud islands, rainbow bridges and grand sky castle.
- Create 4K source masters where the composition benefits from the resolution; retain layered foreground, midground and background source elements for parallax and restoration states.
- Export device-appropriate runtime textures and scale variants; do not bundle oversized source masters in the app.

### Gameplay and character art
- Six distinctive faceted gem families with consistent silhouette, lighting and material treatment.
- Special gems, boosters, blockers, damage/break states, matched/selected variants and reward icons.
- Original companion with idle, happy, celebrating and attention poses/animations.
- Collectible artefacts, cosmetics, restoration illustrations and chapter reward artwork.
- Level-node states, milestone badges, buttons, app icon and store-art family.

### Effects and integration
- Reusable transparent effects for sparkle, glow, firefly, water glint, crystal shimmer, cascades and chapter reveals.
- Organize assets into the iOS asset catalog/texture atlases with documented naming, dimensions, compression and memory/GPU budgets.
- Capture actual simulator screenshots of gameplay, all three realms and key restoration states after integration.
- Record creator, source, license, territory, term and permitted use for every shipped asset.

### Acceptance gate
The visual asset milestone is not complete when concept sheets or placeholder vectors exist. It is complete when original high-resolution masters and optimized runtime exports are integrated, visible in the running game, validated at supported iPhone sizes, and accompanied by provenance/licensing records.