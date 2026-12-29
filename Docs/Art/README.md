# Runtime asset catalog

This directory contains the app-bundled assets used by the current build. Keep production source masters and layered authoring files documented in the asset delivery archive described by `Docs/ASSET_LIBRARY_PRODUCTION_PLAN.md`.

## Realm environment status

The Emerald, Crystal and Celestial SVG plane sets currently in this catalog are **provisional layout artwork**, not approved production environment masters. Each examined plane uses a landscape `1536×1024` design viewBox, while its runtime section is tall portrait. SwiftUI currently uses `scaledToFill()` and clips the result, which discards most of the horizontal composition. The fact that these files are integrated, vector-scalable or used by the parallax code does not make them production-approved.

The production replacement must provide three original portrait-composed realm masters, each separated into aligned Far, Mid, Foreground and Atmosphere planes. Keep the native route, level nodes, labels, HUD and dock outside the artwork. The approved Emerald heart-tree/citadel/waterfalls/blossom composition, Crystal floating-island/crystal-palace/aurora identity, and Celestial gold-and-rose palace/planet/cloud-garden identity remain the art-direction locks.

Run the framing/structure check before proposing an environment pack for integration:

```sh
python3 Tools/Assets/validate_realm_environment_art.py --strict
```

On every push to `main` CI runs the check with `--reviews-may-wait`: faults in the artwork fail, reviews nobody has recorded yet are a warning. A run by hand also runs it with `--strict`, and the App Store build waits for that, so no release is built before every review is recorded. Passing the automated framing check is not visual approval: side-by-side reference review, simulator review at compact and large iPhone sizes, layer seam/transparency checks, provenance review and physical-device performance sign-off are still required.

## Style-frame note

The generated Emerald Enchantment style frame is a preview only (`1279×720`); it is not a 4K master and must not be used as the final in-game background.


## Human approval record

`REALM_ART_APPROVAL.json` is the production sign-off record. Do not mark a realm approved based only on geometry or a generated preview. All three realms require reference comparison, compact and large simulator review, physical-device review, provenance verification, and a named reviewer.


## Protected runtime consumers

The legacy `Emerald*`, `Crystal*`, and `Celestial*` plane names are consumed by both the campaign atlas and `FantasyBackdrop`, which also sits behind the protected Game Menu and Settings. Do not replace those shared names in place. Production atlas and gameplay packs must be namespaced separately (for example `Atlas*` and `Gameplay*`) and wired only to those screens. Keep the existing menu/settings background assets and `GameMenuOverlay.swift` unchanged.


## Runtime consumer boundaries

See [REALM_RUNTIME_CONSUMER_MAP.md](REALM_RUNTIME_CONSUMER_MAP.md) before replacing realm assets. The legacy realm names are shared by the atlas, gameplay, shop, menu/settings, and card previews; atlas, gameplay and preview exports must be namespaced separately, while the approved Game Menu/Settings art and atlas dock stay protected.
