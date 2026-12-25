# How the artwork was made

Two sources, chosen by one rule: use the supplied painting where it is large enough to stay sharp, and an original 3D render where it is not.

| Folder | What it does |
|---|---|
| `blender_kit/` | Original models built from code and rendered with Blender Cycles (`pip install bpy`). `board.py`: wooden board. `interface.py`: panels, docks, buttons, icons, hammer, orb, crystals, lantern. `pieces.py`: jewels and blockers. `finish.py`: grading, ink line, sizing. |
| `realm_plates/` | Turns the supplied paintings in `Art/References` into depth layers and sprites. `matte.py` upscales a sheet and solves soft transparency. `run2.py` rebuilds the scenery behind removed level coins. `genfx.py` draws light textures. |

Render at any size, for example 4K: `SIZE=4096 python blender_kit/board.py OUT` or `SCALE=4 python blender_kit/interface.py OUT MagicMallet`.

The `realm_plates` scripts are a record of the process. They use absolute working paths and need editing to run elsewhere.

Upscaled paintings are not 4K masters. The upscaler sharpens edges but cannot add detail that was never painted.

## Home counters

`blender_kit/counters.py` models the ruby heart, minted coin and golden star shown on Home (`SPP=40 python counters.py OUT 1024`); `blender_kit/install_counters.py` puts them on one square size in the catalog and keeps the full renders in `Art/Masters/HomeCounters`. They are original models; no picture is sampled. Every other screen keeps its own icons.
