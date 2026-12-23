# SweetRealms — Living Atlas & Game Menu Work Handoff

**Working branch:** `work/high-res-living-world-art-and-menu`  
**Base:** `main` at `d1856c2cf3cff096e0685190d9f5f4d4534ad981`  
**Pull request:** Do not create one until the user explicitly asks.

## User-approved visual direction

Use the artwork attached in the conversation as the visual authority. The target is the supplied SweetRealms candy-fantasy look: saturated jewel colours, rich dimensional gold-trimmed purple panels, glowing crystal details, the original fox/cat companion, lush floating-island realms, waterfalls, bridges, blossoms, ornate level medallions and large legible controls.

The atlas must be a vertically scrolling journey. Players scroll upward along the winding route to discover and unlock later levels. The environment should feel alive through strong multi-plane parallax and independent ambient animation. The home/game menu, atlas, game menu overlay and settings should use large, full-screen, portrait-first compositions; UI must not look tiny or like generic app controls.

## Scope

- Build original, high-resolution, production-ready game art for home/menu, atlas, game menu and settings.
- Build the atlas environment packs for all three realms: Emerald Enchantment, Crystal Aurora and Celestial Kingdom.
- Produce properly separated and aligned far/mid/foreground/atmosphere planes, plus standalone landmarks, level nodes, rewards, buttons, panels, icons and FX. Do not use flattened mockups with baked-in labels or controls as runtime assets.
- Add substantial but tasteful animation: cloud drift, waterfalls/water glints, foliage sway, drifting petals, butterflies, fireflies, crystal shimmer, route energy, current-node beacon, level unlock/reward effects, menu/panel entrances, button press feedback and milestone restoration.
- Scale all key content to fill portrait iPhone screens comfortably, with responsive sizing for compact and large devices.
- Preserve gameplay progression, data-driven level state, accessibility, Reduce Motion and performance budgets.
- Validate actual simulator renders and run the full existing CI/test suite before calling the work complete.

## Work already committed to this branch

1. Added `SweetRealms/AtlasAmbientParticleField.swift`: bounded 24-particle ambience with drifting petals, firefly-like twinkles and waterfall glints; respects Reduce Motion and disables hit testing.
2. Updated `SweetRealms/CampaignMapView.swift`: stronger four-plane parallax travel/overscan and the new ambient particle field.
3. Updated `SweetRealms/GameMenuOverlay.swift`: larger menu/settings panel sizing, animated entrance, soft repeating magical panel glow, ambient particles and press feedback for menu actions.

## Important constraints and known gaps

- The current realm plane art is still an early vector/procedural pass, not the finished detailed artwork in the references.
- Do not treat the recently generated full-screen concept/mockup composites as runtime assets; they contain UI/text and are visual references only.
- Do not replace shared legacy realm asset names used by gameplay and protected UI without checking their consumers. Keep Atlas, Gameplay and Menu asset namespaces isolated.
- The current iOS CI workflow runs on pushes to `main`, pull requests to `main`, or manual dispatch. Do not open a PR just to trigger CI because the user explicitly prohibited PR creation. Find a non-PR validation route or wait for explicit approval.
- Do not merge, create a PR, or push to `main` without the user's explicit instruction.

## Next implementation sequence

1. Inspect the current asset catalog and all menu/atlas/gameplay consumers. Produce the art pack for all three realms and menu elements in a separate namespace, with provenance and an asset manifest.
2. Create properly aligned environment planes and standalone transparent sprites; verify compositing and portrait crop on compact and large iPhones.
3. Integrate all three atlas realm packs together, preserving the 30-level data model and vertical upward progression.
4. Expand animation into reusable, pooled effects with visibility-aware lifecycle, Reduce Motion support and low-power behavior.
5. Complete the home menu and settings artwork treatment using the supplied reference composition; keep every control asset-built and comfortably sized.
6. Add deterministic tests for node state, milestone restoration, animation lifecycle, visibility and accessibility.
7. Build and run the app, capture simulator screenshots and inspect visual quality at real device sizes. Do not claim completion without these checks.
8. Keep this handoff updated after each substantial work block. No PR until the user says so.

## Continuation instruction

In a new ChatGPT conversation, share this file link and say:  
“Continue SweetRealms from this handoff. Use branch `work/high-res-living-world-art-and-menu`. Keep working end-to-end, do not create a PR or merge until I explicitly say so.”
