# How the artwork was made

Two sources, chosen by one rule: use the supplied painting where it is large enough to stay sharp, and an original 3D render where it is not.

| Folder | What it does |
|---|---|
| `blender_kit/` | Original models built from code and rendered with Blender Cycles (`pip install bpy`). `board.py`: wooden board. `interface.py`: panels, docks, buttons, icons, hammer, orb, crystals, lantern. `pieces.py`: jewels and blockers. `finish.py`: grading, ink line, sizing. |
| `realm_plates/` | Turns the supplied paintings in `Art/References` into depth layers and sprites. `matte.py` upscales a sheet and solves soft transparency. `run2.py` rebuilds the scenery behind removed level coins. `genfx.py` draws light textures. |

Render at any size, for example 4K: `SIZE=4096 python blender_kit/board.py OUT` or `SCALE=4 python blender_kit/interface.py OUT MagicMallet`.

The `realm_plates` scripts are a record of the process. They use absolute working paths and need editing to run elsewhere.

Upscaled paintings are not 4K masters. The upscaler sharpens edges but cannot add detail that was never painted.

## Home counters, bottom menu and shop

| Script | Makes |
|---|---|
| `blender_kit/counters.py`, then `install_counters.py` | Ruby heart, minted coin and golden star. The heart and coin are the same picture everywhere in the game (`CurrencyHeart`, `CurrencyCoin`) |
| `blender_kit/home_dock.py`, then `install_dock.py` | Mahogany bar, map crest and name plates of the menu on Home. The icons on it are the owner's painted set (`NavShop`, `NavPowerUps`, `NavMap`, `NavQuests`, `NavCollection`) |
| `blender_kit/shop_set.py`, `shop_front.py`, then `shop_paint.py` | Treasures, stall, sign, offer card and grove of the shop, modelled on the owner's shop picture |

All of these are original models; no picture is sampled. Full renders are kept in `Art/Masters`.
