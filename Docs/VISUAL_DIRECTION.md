# Sweet Realms — Visual Direction and UI System

**Status:** Approved visual direction for implementation; the generated phone mockup is a concept reference, not a captured build screenshot.

## North star

A premium, welcoming fantasy match-3 experience: a luminous enchanted kingdom, jewel-like pieces, a calm dark-violet stage, and a compact interface that makes the board the hero. The mood is magical rather than gloomy, rich rather than noisy, and readable at one-handed phone scale.

## Visual pillars

1. **Enchanted-world framing:** deep violet and midnight-blue atmosphere, restrained star particles, soft teal/purple ambient glows, and delicate gold accents for rewards and progression.
2. **Gem clarity:** six distinct silhouettes and high-contrast faceted materials. Colour is never the only identifier; preserve shape, highlight and optional symbol distinctions.
3. **Board-first hierarchy:** the 8×8 board receives the strongest contrast and largest uninterrupted area. HUD and boosters remain secondary.
4. **Tactile feedback:** short, legible swaps; crisp match pops; restrained sparkle; clear cascade timing; subtle haptic/audio layers with reduced-motion and mute support.
5. **Friendly premium polish:** rounded panels, luminous but thin borders, readable typography, and consistent spacing. Avoid excessive bloom, tiny labels, and competing particle effects.

## Colour roles

Use semantic roles rather than scattering literal colours through views.

| Role | Direction |
|---|---|
| Realm background | Midnight indigo / deep violet gradient |
| Board surface | Dark plum with a subtle starfield and low-contrast tile grid |
| Ruby | Saturated rose-red with pale pink highlight |
| Sapphire | Bright royal blue with icy highlight |
| Emerald | Vivid green with mint highlight |
| Citrine | Warm amber-gold with pale yellow highlight |
| Amethyst | Rich violet with lavender highlight |
| Pearl | Clear cyan/teal with near-white highlight |
| Primary text | Warm white |
| Secondary text | Muted lavender-grey |
| Reward accent | Soft gold; reserve for currency, stars and milestones |
| Positive feedback | Mint/teal; never rely on colour alone |

## Screen composition

### Gameplay

- Portrait orientation and one-handed reach.
- Top utility row: lives, coin balance and settings; keep hit targets comfortably tappable.
- Level identity and objective immediately below: realm name, level label, target, moves remaining and progress.
- Score/progress is visible but visually subordinate to the objective.
- Center the 8×8 board in a framed dark-plum panel. Preserve enough cell size for confident touch selection and distinct blocker states.
- Place boosters in a stable bottom dock with icon, name and cost/availability. Do not allow the dock to obscure the board.
- Keep shop, hint and daily reward entry points visually distinct and lower priority than the core move.

### First-session onboarding

Teach through the board: highlight one valid swap, show the resulting match, then let the player make the next move. Use short contextual prompts, not a modal tutorial wall. The first level should use a restrained palette of distractions and a guaranteed understandable opening.

### Feedback states

- **Selected gem:** clear outline/lift, not just a colour shift.
- **Invalid move:** gentle return with concise feedback; no punitive shake loop.
- **Match:** brief squash/pop, bright readable particles and score feedback.
- **Cascade:** sequential, bounded beats so players can follow cause and effect.
- **Blocker damage:** explicit crack/health-state change.
- **Win/loss:** clear outcome, reward summary and one obvious next action.
- **No moves:** explain recovery and offer a fair shuffle; do not disguise a forced reshuffle as player error.

## Motion and accessibility

- Motion should communicate state changes, not delay input for spectacle.
- Respect Reduce Motion; provide a reduced-effects path.
- Support VoiceOver labels/hints for gems, blockers, objectives, moves, boosters and buttons.
- Maintain adequate contrast and scalable text; verify layouts at larger Dynamic Type sizes.
- Distinguish gems by silhouette/pattern as well as hue.
- Use minimum comfortable touch targets and avoid edge-adjacent critical controls.
- Provide independent music, sound-effect and haptic controls.

## Asset direction

The concept mockup's glossy faceted gems, softly glowing board frame and starry purple environment are the reference. Replace procedural placeholders incrementally with original, owned artwork: app icon, realm/level-map art, character/mascot, blocker states, booster icons, win/loss illustrations, and a coherent audio pack. Record source, license and usage rights for every shipped asset. Do not copy third-party game characters, logos or distinctive trade dress.

## Implementation sequence

1. Establish semantic colour, spacing, radius, typography and motion tokens.
2. Apply tokens to the existing SwiftUI HUD/shop and SpriteKit board without changing game rules.
3. Refine gem/blocker/special-piece legibility and selection/feedback states.
4. Add original realm framing and progression art.
5. Add audio/haptics and reduced-motion settings.
6. Validate on small and large iPhones, accessibility settings and physical devices.

## Acceptance checklist

- [ ] Board is the first visual focal point and remains legible at supported iPhone sizes.
- [ ] All six gem types are distinguishable without colour alone.
- [ ] Objective, moves and progress can be read at a glance.
- [ ] Booster costs and availability are unambiguous.
- [ ] Gameplay feedback is short, consistent and interruptible.
- [ ] Reduce Motion, VoiceOver, contrast and Dynamic Type are tested.
- [ ] Final art/audio has documented ownership and licensing.
- [ ] App Store screenshots are captured from the actual release candidate, not the concept mockup.


## World map and campaign presentation

- Keep the authored thirty-stage campaign connected through three ten-level realm acts.
- The Realm Atlas should use vivid but semantically consistent realm colours, a winding route, readable jewel nodes, locked future stages and an unmistakable active-level marker.
- Keep all level names visible, make milestone stages 10/20/30 visually distinct, and scroll the current stage into view on entry.
- Use vector terrain, lighting and map landmarks as an extensible first pass; replace or supplement them with original commissioned realm art only when usage rights are documented.


## Selection and reduced-motion implementation — 2026-12-18

- Selected jewels now receive a high-contrast cyan outline with a restrained pulse; the cue is removed on release, cancellation, interruption and authoritative scene recovery.
- Reduce Motion disables repeated selection/hint pulsing, gem entrance/fall choreography, board bounce and clear particles. Swaps and resolution beats use shorter, simpler transitions while keeping state changes visible.
- Simulator and physical-device visual checks remain required; code implementation alone does not certify accessibility or perceived motion comfort.

- Keep player input locked until every clear/refill checkpoint animation has actually settled; do not advance the event queue on a shorter fixed delay than the scheduled gem motion.
- Selected gems use a high-contrast outline; Reduce Motion removes repeated pulses and particle-heavy movement while preserving state clarity.


## Enchantment pass — 2026-12-19

The atlas now layers realm-specific terrain silhouettes with an atmospheric river/aurora ribbon, a gold-lit traversed route, sparse stardust glints, restored-landmark glow, and a soft current-level beacon. The next landmark is stated in a compact discovery card so the player can see what campaign progress changes in the world. Motion is restrained and disabled when Reduce Motion is active.

The board frame now uses a warm gold outer material and a subtle cool inner rim, with a low-contrast alternating tile surface that gives the high-resolution faceted gems more dimensional separation. The board remains the focal point; HUD clarity, input response and accessible state labels take priority over decorative motion.


## SweetRealms signature art bible — memorable production identity

**Creative north star:** a living enchanted jewel kingdom. Every screen should feel like a beautifully illustrated place made from luminous gemstones, enchanted flora, warm magical light and friendly discovery. The result must be playful and emotionally warm, not generic high-fantasy darkness and not a direct imitation of another match-three game.

### Signature motifs
- **The Heartlight:** a small, recurring four-point star / heart-shaped glint motif appears in gem cores, companion accessories, reward seals, restoration magic and selected UI details. It is a recognisable SweetRealms signature, used sparingly.
- **Living crystal:** gems feel grown and faceted, with inner light, subtle inclusions and soft refraction—not metal badges with a jewel pasted in the middle.
- **Enchanted gold:** warm gold is a fine accent for important edges, reward moments and magical craftsmanship. It must not frame every object or overwhelm the gem colour.
- **Blooming magic:** restoration and reward effects use petals, motes, flowing ribbons and tiny star glints; particles have a deliberate visual rhythm and remain bounded.
- **Friendly wonder:** rounded silhouettes, expressive character shapes and inviting environmental details balance the grandeur of the castles and realms.

### Material and rendering language
- Use a consistent premium stylized 3D / hand-painted hybrid: sculpted readable forms, painterly micro-detail, clean facet planes, controlled specular highlights and soft ambient occlusion.
- Keep a consistent light direction (upper-left key light, cool ambient fill, restrained warm rim light) across gems, characters, props and landmarks.
- Build depth through form, material and lighting—not excessive outlines, bloom or decorative filigree.
- Use saturated jewel colours with clear value separation. Each piece must remain readable at actual 8×8 board cell size.
- Avoid photorealistic materials, noisy texture overlays, excessive tiny ornament, harsh black shadows, muddy gradients and overexposed white glints.

### Gameplay gem family
The six standard gem types must have distinct silhouettes as well as colour:
- Ruby: rounded heart-cut / shield-like silhouette, warm rose inner glow.
- Sapphire: crisp hexagonal crystal with a snowflake-like internal facet.
- Emerald: softened square/leaf-cut crystal with a botanical inner facet.
- Citrine: triangular sun-cut crystal with a warm radial core.
- Amethyst: rounded six-petal crystal flower with a clear central facet.
- Pearl: crescent / teardrop crystal with flowing aqua internal refraction.

These are a coherent family, not six unrelated icons. Keep a shared bevel scale, facet density, light direction, edge treatment and approximate visual weight. Distinguish them in greyscale and at small sizes; colour must never be the only recognition cue.

### Special-piece hierarchy
- Rainbow prism: the rarest and most luminous object; a contained rainbow core, not a noisy rainbow gradient across every special.
- Star crystal: a clean eight-point crystal burst with a strong centre.
- Rockets: readable directional silhouettes with a bright propulsion core and clear horizontal/vertical variants.
- Bomb: a compact amethyst star-core orb with a distinct fuse / energy halo.
- Blockers: visibly different material from gems (frosted glass, cracked crystal, enchanted vine, stone seal); damage stages must be unmistakable.

Specials should share the gem family's material language but have stronger silhouettes and a distinct activation flash. Never rely on colour alone to communicate power or direction.

### Three realm art families
- **Emerald Enchantment:** lush, luminous, organic and welcoming. Layered emerald canopy, turquoise streams, oversized heartflowers, fireflies, living roots, warm village windows and the heart-tree castle. Use pink blossoms and golden sunlight as controlled contrast.
- **Crystal Aurora:** crystalline, airy and wondrous. Floating sapphire/cyan crystal islands, translucent bridges, icy waterfalls, lavender mist and flowing aurora ribbons. Keep the environment bright enough to feel inviting, not cold or bleak.
- **Celestial Kingdom:** radiant and triumphant. Warm sunrise gold, coral clouds, sky-blue distance, violet cosmic accents, floating gardens, sun temples and a luminous crown castle. Avoid turning the entire scene metallic gold.

Each realm needs its own shape vocabulary, flora/architecture, atmospheric motion and ambient palette while retaining the shared Heartlight motif and material rules.

### Companion and collectible identity
- Design one original mascot/companion with a memorable silhouette readable at small size, a distinctive face, one signature accessory carrying the Heartlight motif and a tightly controlled palette.
- Expressions and poses should communicate emotion clearly: idle curiosity, joy, encouragement, celebration and gentle concern. No uncanny realism.
- Collectibles should feel like artefacts from the three realms, not generic coins: each has a distinct silhouette, short lore identity and consistent display frame.
- Character and collectible artwork must be original and must not resemble recognisable third-party game characters.

### UI, rewards and effects
- UI surfaces use soft enamel, crystal glass and restrained gold edging. Keep typography and controls calm and legible so the board remains the hero.
- Reserve the brightest highlights for the current move, earned reward, milestone reveal and active level.
- Use layered particle recipes: small motes for ambient life, crisp shards for crystal breaks, petal/firefly trails for forest restoration, aurora ribbons for Crystal, and star/petal bursts for Celestial.
- Each effect needs a clear start, peak and settle; do not blanket the screen in persistent sparkle.
- Realm-specific sound identity should reinforce the same materials and emotional tone: organic warmth for Emerald, glassy harmonic wonder for Crystal, and broad uplifting orchestral colour for Celestial.

### Asset-production quality gates
- Generate and approve a style frame for each realm, one representative gameplay board, the six-gem lineup, the special-piece lineup and the companion before producing the full library.
- Every asset is exported individually with a clean alpha channel where required; no black matte, fringe, stray pixels, baked-in shadow outside the intended bounds or accidental background.
- Keep 4K source masters for environments and large illustrations; create appropriately sized, compressed runtime exports for each iPhone scale. Do not upscale a small concept image and call it a 4K master.
- Deliver source art, layered components, runtime exports, preview contact sheets and an asset manifest with dimensions, colour space, file size, intended use and licensing/provenance.
- Check silhouette, contrast and legibility at actual in-game display size; test both light and dark backgrounds and a greyscale view.
- Ensure visual consistency across gameplay, atlas, rewards, companion, shop, settings, app icon and store artwork.

### Current concept-sheet review
The first generated gem sheet is an exploration only. It demonstrates saturated colour and glossy faceted surfaces, but its repeated heavy gold framing, mixed silhouettes, stray edge artefacts and black-looking background do not meet the production gate. Rebuild the family around the signature Heartlight / living-crystal language, export each gem and special separately with verified transparency, and integrate only after small-cell readability review.


## Emerald Enchantment — signature colour and atmosphere

Emerald's opening-world art must be more enchanting and memorable than a conventional green forest. The hero composition is an original fairytale citadel framed by an ancient sculptural heart-tree, tiered waterfalls, a turquoise pool, lush emerald/jade foliage, oversized pink/fuchsia/orchid blossom canopies, butterflies, warm golden windows and a luminous castle portal. The palette intentionally combines green, cyan, pink, violet and amber so the scene feels rich and colourful without becoming visually noisy.

The castle and Heartlight portal are the focal anchors. Waterfalls and the garden path create a natural eye-line toward the citadel. Keep the brightest highlights selective; use cool violet-blue shadow depth and warm golden rim light to separate forms. Avoid monochrome green fog, constant full-screen bloom, and high-frequency particles behind text.

Use separate environment planes for sky, distant forest, castle, waterfall/mist, heart-tree/blossoms, foreground garden and route. Route nodes and all interactive labels remain a separate UI layer. When the world art is behind active controls, protect readability with local contrast treatment rather than flattening the whole scene. This realm should remain recognisable from its castle / heart-tree / waterfall / blossom silhouette even without its title.
