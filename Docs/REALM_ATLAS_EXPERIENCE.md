# Realm Atlas — Enchantment, Readability & Satisfaction Specification

## Creative north star

The Realm Atlas is the emotional home of SweetRealms. It should feel like a hand-crafted enchanted journey through three living places, not a menu containing thirty buttons. Each completed level visibly changes the world, and each new chapter feels like arriving somewhere genuinely different.

Use the clarity and progression rhythm found in leading casual puzzle games such as Candy Crush Saga as genre reference: a winding route, legible numbered nodes, visible earned stars, a strong current-level focus, locked future stages, and a clear next action. Do not reproduce its map layout, characters, art, iconography, colours, UI trade dress or proprietary assets. SweetRealms owns the Heartlight motif, realm silhouettes, characters and visual language.

## The five satisfaction layers on the atlas

1. **Immediate delight — every glance:** rich realm colour, a readable route, jewel-like nodes, a few purposeful sparkles, depth from parallax and warm Heartlight glints. Keep decoration behind the route and never obscure names or tap targets.
2. **Mastery — every result:** earned stars remain visible on the node; the player can understand their best performance; chapter and total progress are legible. Replaying may improve a star record but never downgrade it.
3. **Progression — every few levels:** the traversed path brightens; the next landmark is previewed; landmark restoration changes the environment persistently. Levels 10, 20 and 30 are chapter finales with a distinct crown-node treatment and restoration reveal.
4. **Discovery — each realm:** environmental details, optional artefacts and companion reactions reward curiosity. They are optional and never gate campaign completion or core power.
5. **Emotional attachment — across sessions:** the companion reacts to meaningful progress; the world becomes more alive as landmarks return; returning players see what changed since their last visit. No manipulative streak pressure, forced social sharing or pay-to-win shortcuts.

## Atlas hierarchy and navigation

### First viewport
- Header: title, close control, concise campaign progress.
- Primary next-adventure card: current level number and authored title, one unmistakable Play action, accessible label and generous touch target.
- Immediately below: active realm identity and its next restoration milestone.
- The current level is automatically scrolled into view without an abrupt jump; respect Reduce Motion.

### The route
- One continuous, gently winding path through each 10-level realm.
- Nodes have distinct locked, available/current, completed and chapter-finale states.
- Completed nodes show one-to-three earned stars. Stars are persistent saved records, not decorative animation.
- The current node receives the strongest contrast and a restrained beacon. Avoid continuous movement when Reduce Motion is enabled.
- Locked nodes remain visible to communicate the journey ahead, but cannot be selected. Their disabled state must be clear in both colour and accessibility semantics.
- Labels remain legible at narrow iPhone widths. Never make node meaning depend on colour alone.

### Realm transitions
Each act has a unique silhouette language and environmental palette:
- **Emerald Enchantment (1–10):** layered heart-tree canopy, luminous flowers, turquoise waterfalls, warm windows, living roots and fireflies.
- **Crystal Aurora (11–20):** floating crystal islands, translucent bridges, icy waterfalls, lavender mist and flowing aurora ribbons.
- **Celestial Kingdom (21–30):** floating gardens, sun temples, coral clouds, warm sunrise gold and violet cosmic accents.

The shared Heartlight motif ties the worlds together. Each realm must remain recognisable in silhouette and grayscale, not only by hue.

## A memorable restoration loop

At landmark levels 3/5/7/10, 13/15/17/20 and 23/25/27/30:
1. The victory summary first settles and confirms the earned result.
2. A short, skippable camera/lighting beat leads attention to the landmark.
3. The landmark transforms from dormant/damaged to restored with a clear before/after silhouette.
4. A realm-specific sound sting and restrained particle flourish support the reveal.
5. The updated state is saved before the atlas is shown again.
6. On return, the restored landmark remains changed; no repeated forced cinematic.

Chapter finales at 10/20/30 receive the strongest unique treatment, a clear chapter-complete summary and the next realm teaser. The reward is communicated honestly and never obscures the level result.

## Visual production language

- Premium stylized 3D / hand-painted hybrid; consistent upper-left key light, cool ambient fill and restrained warm rim light.
- Layered environment masters: distant sky, far architecture, midground landmarks, foreground foliage/rocks, atmosphere and separate route plane.
- Parallax movement is subtle, bounded and disabled/reduced under Reduce Motion.
- Use warm gold only for stars, important milestones and Heartlight accents. Avoid framing every control in gold.
- Reserve high bloom for special moments; keep text and node edges crisp.
- Keep the route, labels, star state and Play action readable over every background plane.
- Export runtime planes and nodes at measured device sizes; do not decode 4K masters as oversized live UI textures.

## Sound and haptics

- A soft realm ambience establishes place without competing with gameplay.
- Node selection has a short crystal tick; current-level selection has a warmer confirmation.
- A milestone reveal has a unique realm sting; chapter finales have a distinct cadence.
- Music and effects remain independently configurable; mute, interruption and Reduce Motion do not block progression.
- Haptics are brief and optional, never the only confirmation.

## Accessibility and usability gates

- VoiceOver announces level number, title, lock/current/completed state, earned stars and restoration state.
- The primary Play action is reachable and clearly labelled.
- Dynamic Type and narrow-device layouts must not clip the route or hide the next action.
- All meaningful states have shape/text/icon cues in addition to colour.
- Reduce Motion removes ambient pulsing, parallax and nonessential celebratory motion while preserving clear state changes.
- Tap targets meet comfortable iOS sizing; disabled nodes do not trigger actions.
- Scrolling to the current level is stable after relaunch and saved-progress restoration.

## Current implementation increment

The current branch adds a dedicated **Your Next Adventure** card at the top of the atlas. It names the current level and gives a single Play action, rather than requiring the player to locate and tap the current node. A UI regression test verifies that the action is visible, accessible and returns to gameplay. The existing winding route, star records, three realm identities, next-landmark preview and restoration counters remain in place.

## Acceptance evidence required

- UI tests for all 30 nodes, locked/current/completed states, stars, next-adventure action and landmark progress.
- Screenshots on small and large iPhone simulators for all three realms and key campaign states.
- VoiceOver, Dynamic Type and Reduce Motion checks.
- Physical-device review for frame pacing, memory, readability and perceived motion comfort.
- Actual integrated original environment art and audio with rights/provenance records.
- Human playtesting to assess memorability, emotional response and comprehension; CI alone cannot certify delight.

The atlas now uses separate far, mid, foreground and atmosphere vector planes for all three realms, alongside the route, current-level focus, landmark restoration states, drifting Heartlight butterflies and a travelling route glint. These SVG planes have a 3840×2560 export canvas with a 1536×1024 design viewBox and are integrated into the atlas parallax composition. They are scalable vector source assets, not layered 4K raster paintings; final visual comparison, device memory/frame pacing and human playtesting remain sign-off gates.


## Emerald Enchantment — visual quality bar

Emerald is the opening realm and must create an immediate sense of wonder. Its environment is not a generic green woodland: the signature view is a luminous fairytale citadel framed by an ancient heart-tree, tiered waterfalls, a turquoise pool, oversized pink/fuchsia blossom canopies and warm golden light. Add butterflies, drifting petals and fireflies as sparse discoveries.

Use emerald/jade foliage against cyan water, pink/orchid blossoms, amber-gold windows and portal light, and cool violet-blue shadow depth. The castle entrance and Heartlight landmark are the focal anchors. A winding garden path should guide the eye toward them, while the level route remains on its own readable plane.

The production background must be built in separable sky, distant forest, castle, waterfall/mist, heart-tree/blossom, foreground garden/path and route layers. Ambient butterflies, petals and fireflies remain independent, low-cost effects and must respect Reduce Motion. The restored state should visibly awaken the portal and Heartlight veins and selectively brighten the garden.

At iPhone scale, preserve clear contrast for level nodes, labels, stars and the Play action over both bright water and dark foliage. The style frame is not approved until all signature elements are visible together and the world remains readable in grayscale and accessibility checks. Refer to the Emerald hero-world art direction lock in `ASSET_LIBRARY_PRODUCTION_PLAN.md` for detailed palette, lighting, layer and export requirements.


## Living progression route — scroll parallax contract

The 30-step route is not a static list. As the player scrolls, the realm is revealed at staggered depth: far environment planes move slowest, midground landmarks move faster, foreground foliage/islands move faster again, and the atmosphere plane (petals, fireflies, aurora glints or celestial star dust) has the strongest relative drift. Level nodes and the gold path remain fixed to the route's scroll coordinate so every tap target stays accurate and readable.

A small Heartlight glint travels along the unlocked route, completed nodes retain their earned stars, and the current node has the strongest halo and pulse. Realm transitions use distinct far/mid/foreground/atmosphere source planes rather than recolouring one background. Motion is low-amplitude, clipped to the realm panel and disabled under Reduce Motion, including when the accessibility preference changes while the map is open.

Current vector source groups are EmeraldFar/Mid/Foreground/Atmosphere, CrystalFar/Mid/Foreground/Atmosphere and CelestialFar/Mid/Foreground/Atmosphere. Each source preserves a 1536×1024 design viewBox and a scalable 3840×2560 output canvas; the final atlas uses the separate planes rather than the composite promotional board.


## Implementation snapshot — 2026-12-19

- Atlas: all three realms use four independent art planes (far, mid, foreground and atmosphere) with different scroll parallax rates. Route/node hit targets remain in their own foreground coordinate system.
- Life and progression: travelling Heartlight glint on the unlocked trail, animated current/unlocked level markers, restored landmark lighting, ambient sparkle/firefly particles and drifting butterfly/moth accents.
- Accessibility: all continuous atlas motion is gated by the system Reduce Motion preference; buttons keep stable semantic labels and IDs.
- Campaign acceptance: the UI regression suite verifies 30 nodes, locked frontier, all three realm sections and the next-adventure action.
- Remaining non-CI review: compare actual atlas screenshots with the approved art board; check scroll comfort, text/node contrast, thermal/memory/frame pacing on target iPhones; run human playtests for memorability and discovery.

The route borrows match-3 genre conventions for clear winding progression, completed-star feedback and a prominent current level, while keeping SweetRealms' own art and motion language.


## User-approved atlas presentation reference — 2026-12-22

The supplied portrait Emerald Enchantment screenshot and the accompanying all-realm / navigation references are now the approval target for the in-game atlas presentation.

### Visual and UI lock
- Emerald Enchantment must read as a luminous fairytale destination: a pink blossom canopy and ancient heart-tree framing an illuminated emerald citadel, turquoise tiered waterfalls and pools, mossy islands, crystal accents, a warm stone route and carefully placed lantern light.
- Keep the established three realm identities and the 30-level winding route. Crystal Aurora and Celestial Kingdom must remain distinct destinations; do not turn the atlas into one generic recoloured backdrop.
- The route, level nodes, numbers, stars, labels, Spark, HUD and controls remain native/data-driven game elements. Never ship a reference screenshot or a flattened generated UI mockup as a runtime screen.
- Atlas navigation uses a fixed, illustrated wood-and-gold dock with the five actions **Shop**, **Power-ups**, **Map**, **Quests** and **Collection**. The selected Map control receives the larger jewel-medallion treatment.
- Buttons use authored enamel/gold asset surfaces and original illustrated icons, not plain system-button styling or generic filled rounded rectangles.
- Press feedback: a small spring scale-up (about 1.06×), a brief highlight lift, then a fast settle. Reduce the scale to a minimal response when Reduce Motion is enabled.
- Environmental motion is restrained and purposeful: waterfall glints, portal/lantern light pulses, drifting petals/butterflies and a travelling Heartlight route glint. Avoid noisy full-screen particle layers. All continuous motion is disabled or reduced under Reduce Motion.

### Implementation evidence / remaining sign-off
- The atlas now uses a wood-and-gold dock asset with individual navigation icon assets and a reusable pressed-button style.
- Shop and Collection route to their existing game screens; Power-ups and Quests open contextual information panels; Map recentres the current level.
- A subtle animated water-highlight layer is integrated and follows the Reduce Motion preference.
- The clean Emerald environment exploration remains a style frame until it has production-ready portrait framing, aligned parallax planes and an approved runtime export. Uploaded screenshots with embedded controls/nodes are reference-only.
- Final sign-off still requires actual simulator screenshots at supported iPhone sizes, artwork quality review, scroll/parallax validation and physical-device performance checks.


## Continuous three-realm scroll and sealed progression — 2026-12-22

The atlas is one vertical ScrollView for the complete 30-level journey. Do not add swipe-right realm paging or require a horizontal gesture to discover the next act. Players can scroll ahead to preview the later environments, including the full Celestial end of the route, while locked nodes remain visible but non-interactive.

Realm gates are progression-driven:
- **Emerald Enchantment (levels 1–10):** available from the start.
- **Crystal Aurora (levels 11–20):** visible in the same scroll, but sealed until level 10 is completed and the unlocked frontier reaches level 11.
- **Celestial Kingdom (levels 21–30):** visible in the same scroll, but sealed until level 20 is completed and the unlocked frontier reaches level 21.

The realm artwork should read as a continuous vertical world rather than three separate selection cards. Preserve each realm's distinct approved environment, remove card-like framing at scene boundaries and use a clear portal/gate treatment between scenes. Locked realm art stays previewable at reduced brightness; its level nodes remain locked and disabled. When the prerequisite finale is won, the portal changes to an open state and the next realm becomes selectable. Keep the existing current-level auto-positioning and Map dock recenter action.

Living motion remains part of the continuous world: realm-specific waterfall highlights, realm-coloured lantern/portal pulses, drifting butterfly/moth sprites, route Heartlight glint and separate parallax planes. Effects remain subtle, clipped to their own realm plane and respect Reduce Motion, including runtime changes to the accessibility setting.


## Protected UI boundary — approved Game Menu and Settings

The approved asset-built Game Menu and Settings screens are not part of the atlas redesign scope. Their GameMenuOverlay.swift source, asset-atlas coordinates, illustrated button surfaces, Settings toggles/sliders/tabs, layout and navigation behaviour must remain unchanged. Atlas-specific controls may reuse the shared artwork but must not modify the menu/settings implementation. The existing game-menu/Settings UI regression tests and the 01-game-menu / 02-settings simulator preview attachments remain required non-regression checks.


## Bottom-up campaign navigation — 2026-12-23

The player begins at **level 1 at the bottom** of Emerald Enchantment and advances upward through levels 2–10. After the level-10 finale, the sealed Crystal Aurora portal is encountered; levels 11–20 continue upward. After level 20, the sealed Celestial Kingdom portal opens; levels 21–30 continue to the crown at the top.

This is one vertical ScrollView, not horizontal realm paging. The scroll content is ordered Celestial (top), Crystal (middle), Emerald (bottom), with each realm's own level nodes ordered bottom-to-top. The viewport initially anchors to the player's current level; level 1 uses a bottom anchor so the journey begins at the bottom, while later progress recentres on the current node. The map title, current-level action, restoration summary and legend remain fixed while the world scrolls beneath them. The wood-and-gold Atlas dock remains accessible throughout scrolling.


## Atlas button artwork refinement — 2026-12-23

The atlas dock follows the supplied reference: richly carved walnut wood, multi-layer gold bevels, deep plum enamel button wells, luminous illustrated game icons, and a larger purple/gold selected Atlas book medallion. The dedicated 3×3 AtlasNavigationIcons transparent sprite sheet maps Shop (0,0), Power-ups (1,0), Atlas (2,0), Quests (0,1), Collection (1,1); Home, Companion, Inbox and Rewards remain available as supporting sprites. Real labels, actions, selected state, touch response and accessibility remain separate SwiftUI controls. A flattened screenshot of the reference screen is not a runtime asset.

The selected Atlas surface uses the same deep plum/gold family as the unselected controls with a larger footprint and restrained pink-violet glow. It does not use the green selected footer swatch. Controls keep the spring scale-up press response and respect Reduce Motion.
