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
