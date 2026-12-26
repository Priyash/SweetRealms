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

| NavPowerUps | the potion: menu and Elixirs | the owner's menu potion |

## The result panel (26 December 2026)

`Art/References/result-sheet-1.png` to `-6.png` are the owner's six Level Complete, Level Failed and Out of Moves sheets. The fourth is the design that was built, once, for winning and losing (`SweetRealms/ResultPages.swift`).

- `rs.py`, `up3.py`, `res.py` take out the words, enlarge the sheet and cut out the frame, ribbon, hearts, round buttons and the four foxes. `frame2.py` rebuilds what stood behind stars and buttons on the sheet: the tray and its rail are drawn again, the light on the wall is one smooth surface, and every leaf, flower and crystal is a whole one.
- `res2.py`, `res3.py`, `tip.py`, `sad.py` cut the thumbs-up fox, the two standing foxes, the +5 seal and clean the sad fox. `frame3.py` builds the two losing frames and the plants that stand before a fox.
- `rounds.py` gives the replay and home buttons one drawn ring, round and the same size.
- No coins on these panels, by the owner's wish. Goals stand on one kind of tile, ticked off or counted, and +5 moves are paid in diamonds.
- The jewels, coins, stars and boosters on the sheets are not used. The panel shows the board's own.
- `five.py`, `trophy.py` finish the pieces that `verify.py` found wanting.

## The living Home

`water.py` lifts the small floating island off the painting, closes the sky behind it and paints `HomeWater`, the mask of the water (red: falls, green: lake). `HomeLife.swift` moves them.

`verify.py` checks every piece: real transparency, clear corners, a soft edge, nothing cut off, no specks, and at least three pixels for every point on an iPhone Pro Max. Run it after changing art.

The catalog names are old on purpose: the effects read them, and those files are locked.

Sizes: restored pieces are twice the size of the owner's pictures, more than any iPhone shows. They are enlargements, not native 4K. The scripts work in `/tmp/m` and `/tmp/k`; the models are downloaded there.

## Result panels, cut from the owner's own paintings (26 December)

`foxes.py`, `foxes2.py` (needs onnxruntime), `win.py`, `lose.py`, `stars.py`, `export.py`, in that order, all on top of `plates.py`.
They keep the owner's painting as it is and take out only what the game sets itself: words, numbers, prizes, the fox and the
grey stars' golden partners. Places are in the sheet's own pixels. `export.py` prints the places the Swift code uses.
What is hidden behind the fox is filled in softly and is never seen. The arch behind the jewels, which the sheet hides, is the
painting's own gold tube laid along its curve. They replace `frame2.py`, `frame3.py`, `res*.py`, `sad.py`, `tip.py` and `rounds.py`,
which are kept for reference. `export.py stars` puts the one level star, golden and grey, everywhere the game shows a star.
The fox moves as a mesh (`FoxMesh` in `SweetRealms/ResultLife.swift`), not as a sprite sheet.
