# Approved SweetRealms Artwork — Immutable Source Contract

Status: **approved reference set received; runtime asset ingestion and visual QA remain in progress**.

The eight user-supplied WebP files listed below are the authoritative visual references for the current SweetRealms art integration. They were generated in another ChatGPT session and are to be used as supplied. Do not redraw, recolour, restyle, reinterpret, regenerate, stretch, or replace them with generic/system controls.

## Exact supplied files

| Original file | Pixel dimensions | Reference contents |
|---|---:|---|
| `image(20261223-163604).webp` | 1199 × 1312 | Home, Realm Atlas, gameplay, Settings, Audio and Paused menu reference board |
| `image(20261223-163609).webp` | 1199 × 1312 | Home, Realm Atlas, gameplay, Game Menu, Settings and Shop reference board |
| `image(20261223-163619).webp` | 1199 × 1312 | Home, gameplay, Settings, Atlas, Profile and Shop reference board |
| `image(20261223-163624).webp` | 1199 × 1312 | Home, Settings, gameplay and multi-realm Atlas reference board |
| `image(20261223-163629).webp` | 1199 × 1312 | Gameplay, Game Menu, Settings, Home, Atlas and Shop reference board |
| `image(20261223-163640).webp` | 1536 × 1024 | Home, gameplay and Settings screen reference triptych |
| `image(20261223-163645).webp` | 724 × 543 | Transparent UI component sheet: ornate panels, ribbons, button surfaces, controls and icon medallions |
| `image(20261223-163652).webp` | 1536 × 1024 | Transparent six-gem artwork sheet: Ruby, Sapphire, Emerald, Citrine, Amethyst and Pearl |

The originals are reference inputs, not verified 4K production masters. Their original dimensions are recorded honestly; do not upscale and label them 4K. The composite screen boards are layout/style references and must not be shipped as flattened screen backgrounds.

## Immutable visual requirements

- Preserve the exact supplied artwork's palette, silhouettes, materials, highlights, ornamentation, typography treatment, proportions and transparency.
- Preserve the supplied home, atlas, gameplay, Game Menu, Settings and Shop compositions and hierarchy. Do not redesign approved menus.
- Use the UI component sheet as the source for individually addressable UI pieces wherever separable; preserve source pixels and transparent edges.
- Use the six-gem sheet as the source for six individually addressable gem assets. Extract/crop only to isolate the supplied sprites; do not redraw, recolour, warp, or alter their silhouettes or internal artwork.
- Keep native game logic, labels, hit targets, accessibility and state binding separate from the artwork. The art must not be flattened into non-interactive screen images.
- Buttons, toggles, sliders, tabs, panels, close controls, boosters, blockers and currencies must use the matching supplied visual family. No default SwiftUI controls may appear in the approved game-menu/settings surfaces.
- Keep the Atlas environment and its route/level nodes as layered runtime content. Do not use a flattened Atlas screenshot as the interactive map.

## Integration and validation requirements

1. Preserve immutable originals in the repository as source references with provenance and checksums.
2. Extract individual transparent sprites losslessly from the component/gem sheets; record source rectangles and output dimensions.
3. Generate measured runtime variants only from those approved source pixels; retain source masters.
4. Verify alpha edges against light and dark backgrounds and inspect actual iPhone point sizes.
5. Integrate all screens with native interaction/state and accessibility.
6. Validate atlas parallax, vertical continuous scrolling, realm locks, environmental animation, Reduce Motion and performance.
7. Capture runtime screenshots and compare them against the supplied references before marking any art family accepted.

## No-PR instruction

The user explicitly instructed that no new pull request be opened and no PR be raised until they authorize it. Continue on the existing working milestone branch only. Do not merge anything.

## Current delivery status

This commit records the immutable artwork contract and source inventory. It does **not** claim that the eight binary WebP originals have already been committed, that the runtime sprites have been extracted, or that the production screens have passed visual acceptance. Those steps remain open until their artifacts and validation evidence are present.
