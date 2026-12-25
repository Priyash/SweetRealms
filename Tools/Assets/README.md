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
| `blender_kit/counters.py`, then `install_counters.py` | Ruby heart and golden star |
| `blender_kit/home_dock.py`, then `install_dock.py` | Mahogany bar, map crest and name plates of the menu on Home. The icons on it are the owner's painted set |
| `shop_picture/restore.py`, `layers.py`, `install.py` | The shop. The owner's picture is restored to four times its size, separated into layers and freed of its painted words. The coin and diamond used in the whole game come from it |
| `blender_kit/shop_set.py` | The crown of the Royal Pass |

`restore.py` runs Real-ESRGAN (BSD 3-Clause, github.com/xinntao/Real-ESRGAN, model `RealESRGAN_x4plus_anime_6B.pth` from its v0.2.2.4 release; the model is not kept here). The shop art is therefore an enlargement of a 496 x 810 picture, not an original at that size. `Art/Masters/Shop/ShopPictureRestored.png` is the whole restored picture.
