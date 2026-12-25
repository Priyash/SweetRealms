# Garden pages: Collection, Power Gems, Power-Ups and Home

The look comes from the owner's sheet of six pages, `Art/References/six-pages-1200.png` (1199 x 1312, each page about 400 wide). The sheet is a reference, never shown in the app.

How each layer is made:

1. `2_clean_*.py` removes words, numbers and objects from the panels with LaMa (`inpaint.py`, Apache 2.0), so no label is baked into a picture.
2. `3_restore.py` restores the cleaned panels at four times their size with Real-ESRGAN (BSD 3-Clause).
3. `4_plates.py`, `6_plants.py`, `7_frames_icons.py` cut each piece out as its own transparent picture (`matte.py` uses IS-Net, Apache 2.0) and lay a smooth field where words stood. `8_corners.py` puts the blossom corners together.
4. `5_landmarks.py` takes the twelve landmarks from the game's own map paintings.
5. `9_drawn.py` draws the sky, pedestal, badge, arrow and menu at full size with cairo. Nothing in it is enlarged.
6. `install.py` writes the catalog and `Art/Masters/Garden`.

Honest sizes: restored pieces are enlargements of a 400-pixel panel. They have more pixels than any iPhone shows for them, but they are not native 4K paintings. Tabs, labels, progress bars, the Collection board and all lettering are drawn by the app and are sharp at any size.

The scripts keep their work in `/tmp/k`; the models are downloaded there and are not part of this repository. They read `restore.py` from `../shop_picture`.
