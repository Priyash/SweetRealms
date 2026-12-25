# The realm kit: one menu, one panel, one picture per piece

Made from the owner's pictures of 25 December 2026, kept in `Art/References/realm-*.png` (menu 2172 x 724, Home 1086 x 1448, panels 1024 to 1132 wide, all with real transparency except the Collections panel).

- `lm.py`, `ms2.py`, `rk.py` take out words, counts and objects (LaMa, Apache 2.0). `up2.py` restores the pictures at twice their size (Real-ESRGAN, BSD 3-Clause).
- `prep.py`, `m1*.py`, `m2*.py`, `m3.py` cut each piece out (IS-Net, Apache 2.0, and colour keys) and lay smooth ground where words and cards stood. `dockart.py` builds the empty menu bar with new wood. `scene.py` makes the tall Home scene.
- `install.py` writes the catalog and `Art/Masters/Realm`.

One picture per piece, shown on the board, the shelf, the pages, the shop, the rules and the Collection:

| Catalog name | Piece | From the owner's picture |
|---|---|---|
| LightningGem, LightningRow, LightningColumn | match 4 | Lightning Gem (the two on the board carry arrows) |
| BoosterBomb | L match | Blast Gem |
| StarCrystal | T or plus | Star Gem |
| HeartlightWrappedJewel | square | Wrapped Gem |
| PrismaticSurge | match 5, and its booster | Color Bomb |
| SwirlOrb | 5 with a crossing line | Rainbow Gem |
| BoosterStarWand, BoosterMallet, BoosterBlast, BoosterShuffle, BoosterCrate, BoosterRockets | boosters | Rainbow Wand, Hammer, Bomb, Shuffle, Extra Moves, Line Blaster |
| CurrencyCoin, ShopCoinHeap | coins | the 3D star coin that flies in the game |

The catalog names are old on purpose: the effects read them, and those files are locked.

Sizes: restored pieces are twice the size of the owner's pictures, more than any iPhone shows. They are enlargements, not native 4K. The scripts work in `/tmp/m` and `/tmp/k`; the models are downloaded there.
