# Adaptive iPhone Layout and Device Validation

**Status:** Phase 1 release target is the conventional iPhone 17 and iPhone 18 families. Supplements VISUAL_DIRECTION.md.

## Current device scope (Phase 1)

Prioritize iPhone 17, iPhone 17e, iPhone 17 Pro / Pro Max, iPhone 18 Pro and iPhone 18 Pro Max. Validate portrait first, then landscape and accessibility/resizing behavior. Treat the iPhone Duo, Air and other form factors as follow-on compatibility work; do not let them delay the 17/18-focused gameplay and release milestones. The CI matrix may continue building additional simulators as regression coverage, but product acceptance and hands-on QA should prioritize the named 17/18 models.

## Objective
Preserve Sweet Realms' enchanted purple, jewel-rich visual identity while adapting to the available app window, not a hard-coded iPhone model, aspect ratio, orientation, or physical screen size.

The game must work on compact and large conventional iPhones, and on iPhone Duo's outer and inner displays, including fold/pose changes and supported multitasking configurations.

## Layout principles
- Use SwiftUI layout proposals, GeometryReader where appropriate, horizontal/vertical size classes, and the SpriteKit scene's current bounds.
- Do not use UIScreen.main.bounds, cached screen dimensions, fixed device-name checks, or orientation as the primary layout decision.
- Keep the gameplay board square. Compute its rendered side from the smaller of available width and the height remaining after safe areas, header, objective card, booster dock, footer, and spacing.
- Set a sensible maximum board size on large windows so gems do not become comically large; center it and use remaining space for breathing room or optional contextual information.
- On compact/tall windows, reduce decorative spacing and typography before shrinking the board below a comfortable touch size. If the full composition cannot fit, allow deliberate scrolling or compact secondary controls rather than clipping.
- Keep primary controls and touch targets inside the actual safe area. Do not assume leading and trailing insets are equal.
- Let decorative backgrounds extend edge-to-edge; keep interactive content safe-area aware.
- Recompute layout and SpriteKit geometry when the host view changes size, including fold/unfold and Split View resizing. Do not recreate or reset the game session merely because geometry changed.
- Preserve the 8×8 logical board and game state across all display configurations. Only presentation geometry changes.

## Composition by available space

### Compact width / regular height (typical outer iPhone portrait)
- Single-column gameplay layout.
- Header may compress currency pills, but settings and balances remain reachable.
- Objective, moves and progress remain legible.
- Board gets priority; booster controls and footer remain below it without overlap.

### Regular width / regular height (iPhone Duo inner display)
- Keep gameplay board centered and capped at a comfortable size.
- Use additional horizontal space for subtle realm framing or optional supporting information; do not stretch the board into a rectangle.
- Keep controls near the board and reachable; avoid moving core actions to distant corners.
- Account for central reserved regions / fold-related constraints and asymmetric safe areas using supported system APIs and standard containers.
- Avoid drastic rearrangements between partially folded and fully open poses.

### Compact height / landscape or constrained multitasking window
- Use a compact composition: reduce header/vertical gaps, simplify nonessential labels, and keep board and essential controls visible.
- If a side-by-side layout is appropriate at the available width, ensure the board remains square and controls stay adjacent.
- Never rely on device orientation alone; inspect actual available width and height and size classes.

### Large conventional iPhones
- Keep the same single-column hierarchy unless actual available space supports a better composition.
- Cap board size and preserve generous margins.
- Avoid stretching panels or distributing controls across the entire width.

## iPhone Duo-specific requirements
- Validate outer and inner displays separately.
- Handle fully open, partially folded, and closed states without losing session state or leaving stale SpriteKit geometry.
- Support system size-class transitions; do not assume inner-display orientation behaves like a conventional iPhone.
- Respect asymmetric safe areas and reserved regions. Prefer standard SwiftUI navigation/presentation components where possible.
- Test Split View / resized app windows where supported.
- Use Concentricity APIs for custom corner treatment where the deployment SDK supports them; retain a compatible fallback for the iOS deployment target.

## SpriteKit requirements
- SpriteKit resizeFill is not sufficient by itself. Recompute boardRect, cell size, tile positions, touch hit-testing and overlays from the current scene size.
- Keep game coordinates and board state independent of points/pixels.
- Ensure touch-to-grid conversion uses the current boardRect after every resize.
- Avoid relying on a one-time scene size such as 360×360 for final geometry.
- Ensure in-flight animations are safely reconciled when the scene changes size; do not drop or duplicate turn events.
- Validate gem size, blocker readability, special-piece badges and tap accuracy at the smallest supported board cell size.

## Required test matrix
| Configuration | Main risks | Required verification |
|---|---|---|
| Smallest supported iPhone portrait | tiny cells, vertical overflow | full board visible, controls tappable, no clipping |
| Standard iPhone portrait | baseline composition | visual hierarchy and touch accuracy |
| Large iPhone portrait | over-expansion, empty gaps | capped centered board, balanced composition |
| iPhone Duo outer display | compact width, safe areas | outer-screen composition and navigation |
| iPhone Duo inner display | wide canvas, reserved regions | centered square board, no fold/region collisions |
| iPhone Duo partially folded | geometry changes | no state loss, overlap or stale touch mapping |
| iPhone Duo landscape/tent pose | compact height / unusual shape | compact composition, no clipped essential actions |
| Split View / resized window | asymmetric available area | controls avoid reserved regions and board remains square |
| Dynamic Type / VoiceOver | scaling and semantics | labels, focus order, scalable text and accessible actions |

## Acceptance criteria
- [ ] No layout depends on UIScreen.main.bounds, hard-coded aspect ratios, or a device model check.
- [ ] Root layout responds to actual available width and height.
- [ ] Board stays square, centered and within a tested minimum/maximum size.
- [ ] Header, objective, moves, score, boosters and footer never overlap or clip.
- [ ] Safe-area insets are handled independently on each edge.
- [ ] Background can bleed while interactive controls remain safe.
- [ ] SpriteKit geometry and touch mapping update on every resize.
- [ ] Folding, unfolding and resizing do not reset board, score, moves, or level state.
- [ ] All configurations in the test matrix are exercised in simulator/device validation.
- [ ] Physical iPhone Duo and representative conventional iPhones are tested before release.

## Implementation order
1. Audit SwiftUI and SpriteKit for fixed dimensions, UIScreen access, orientation checks, and assumptions about symmetric insets.
2. Refactor the gameplay root to allocate space adaptively and constrain the square board from available width and height.
3. Make SpriteKit layout recomputation idempotent and verify touch mapping after resize.
4. Add UI/snapshot tests for compact, regular, large, landscape and resized-window configurations.
5. Run Device Hub / Xcode simulator tests for iPhone Duo outer, inner and folded poses.
6. Profile and verify on physical devices before release.

## Release status
This document defines requirements; it does not claim that implementation or device testing is complete. Mark each acceptance item complete only with code review and test evidence. The current CI simulator matrix alone is not evidence of physical iPhone Duo validation.
