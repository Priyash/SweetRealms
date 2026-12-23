# Power-ups & Magical VFX 2.0

## Milestone contract

Create a production-ready power-up art and effects layer that feels like SweetRealms: saturated faceted crystals, warm gold filigree, deep jewel-purple shadows, bright emerald and prismatic accents, crisp highlights, and friendly enchanted energy. Candy Crush is a genre craft reference for readability and satisfaction only; do not reproduce its protected visual designs, effects, UI or audio.

Preserve existing board layout, gem identities, GameCore turn semantics, booster costs, level progression, and existing asset language. Deliver this as one consolidated PR after the current asset/audio milestone is merged and its CI is green.

## Three approved power-up identities

### 1. Heartlight Wrapped Jewel

- A wrapped magenta/amethyst jewel with a bright Heartlight core, sculpted gold ribbon, and a clear gift-like silhouette.
- Provide board-size, HUD/inventory, disabled, charged, and activated visual states.
- Activation choreography: a short anticipation squeeze and core pulse; a local jewel-fragment burst; a readable expanding crystal shockwave; gold sparkles and a restrained screen glow; then a clean settle.
- Reuse the current area-bomb gameplay semantics unless a separately tested GameCore change is explicitly required. The new visual must not silently change radius, blocker damage, score, or move consumption.

### 2. Prismatic Surge

- A faceted rainbow crystal with a white-hot centre, gold setting, and controlled spectral trails.
- Provide idle/charged/activated states and a compact board overlay that remains recognisable at cell size.
- Activation choreography: a brief charge, a prismatic spiral around the source, travelling beams that visibly sweep the affected jewels, transformation highlights, then a bright but short burst and trail fade.
- Reuse current prism-booster targeting and board-clear rules. VFX must follow the authoritative turn events and never imply a cell was cleared when GameCore did not clear it.

### 3. Heartlight Overdrive

- A charged Heartlight crystal framed in gold, with violet/emerald energy rings and a bright central heart.
- Provide HUD charge/readiness states, board activation art, and an ultimate activation state.
- Trigger the escalating presentation on chained special activations and successive cascades. Build a layered vortex, expanding rings, screen illumination, and cascading particles whose intensity rises with the actual chain depth.
- Keep the effect bounded and readable: do not obscure objectives, board state, or the next actionable move. Any new charge meter or gameplay reward must be explicitly modelled and tested in GameCore rather than inferred from VFX.

## Production asset requirements

- Transparent high-resolution master art with clean straight alpha and no matte/fringe.
- Runtime @2x/@3x exports sized from measured board/HUD presentation, not blindly shipped at master resolution.
- Separate disabled, charged, and activated variants where applicable.
- SpriteKit animation frames or deterministic procedural motion for anticipation, activation, impact, and settle.
- Reusable SpriteKit particle emitters for crystal fragments, star motes, spectral ribbons, gold sparkles, and energy pulses.
- Separate audio cues and haptic patterns, synchronized to anticipation/impact/settle. Respect independent sound/haptics settings and Reduce Motion.
- Asset provenance entries for every new shipped visual and audio file.

## Engineering architecture

- Keep GameCore authoritative for every gameplay mutation. Scene effects consume emitted turn events and never mutate the board.
- Add a dedicated, bounded VFX coordinator in SpriteKit; use named action keys and generation/cancellation guards so interruption, scene rebuild, or turn cancellation cannot leave stale emitters.
- Pool or cap transient nodes and emitters; remove all transient effects on interruption and scene teardown.
- Scale intensity using real special-activation count and cascade index, with hard upper bounds.
- Provide a reduced-motion path that retains state clarity while removing camera/screen movement, large shockwaves, and long-lived particles.
- Keep all effects deterministic for the same turn event stream wherever possible.

## Validation and acceptance

1. Review the three icons at actual 8x8 board-cell size and at HUD/inventory size; silhouettes must remain distinct.
2. Verify alpha edges against both light and dark backgrounds.
3. Verify every asset name resolves; missing optional effects fail safely without crashing.
4. Unit-test any GameCore change for exact clear sets, blocker damage, score, move consumption, and cascade ordering.
5. Add SpriteKit integration tests for activation order, effect cleanup, node/particle caps, and interruption recovery.
6. Add UI tests for booster availability, disabled/charged states, accessible labels, activation feedback, and settings respect.
7. Capture gameplay screenshots/video for each power-up and a chained Overdrive sequence.
8. Profile frame pacing, texture memory, and effect-node counts on the iPhone 18 Pro Max simulator and a physical device.
9. Verify original audio/haptic cues are distinct, mixed appropriately, and rights/provenance are documented.

## Exit criteria

The milestone is complete only when the production assets are in the repository, referenced by the app, used by gameplay and HUD, all three effect sequences are integrated, tests and visual previews pass, performance is within the project's frame budget, and the consolidated PR is green. A concept sheet or placeholder does not count as delivery.
