# Screens built from the owner's own pictures

The shop and the Collections, Power Gems and Power-Ups pages are made the same way, and new screens should be too:

1. `restore.py` enlarges the owner's picture four times (Real-ESRGAN anime model, BSD-3, run on the CPU). A small picture is restored twice.
2. `layers.py` (shop) and `gallery_layers.py` (Collections) take the painted words out and separate the picture into scene, cards, ribbon, pills and items.
3. `install.py` puts the layers into the asset catalog.
4. SwiftUI draws the layers on the picture's own grid, with live text, prices, counts and buttons on top. No label or number is ever part of an image.

Collections, Power Gems and Power-Ups share the Collections painting (`GalleryPage` in `RealmStagecraft.swift`). On tall phones only its plain paper stretches.
The picture is too small to hold its flowers, books, ribbon, rails and gems: `garland.py` paints those anew at full resolution, on the picture's own outlines.
Its card and buttons are modelled in 3D by `../blender_kit/gallery_set.py`: bevels, gold rims and enamel.
`rules.py` composes the pictures that show how each power gem and booster works, from the board's own jewels and effects. The shapes follow `GameEngine`; change both together.

The restored pictures are enlargements, not new 4K masters. `Art/Masters/Shop/ShopPictureRestored.png` comes from a 462 x 778 picture.
`Art/Masters/Shop/CollectionsPictureRestored.png` comes from `Art/References/collections-page.jpg` (405 x 608, itself enlarged from about 202 wide);
its lowest strip, cut off there, comes from the same painting in `Art/References/shop-collections-events-board.webp`.

**25 December 2026:** Collection, Power Gems and Power-Ups moved to `../garden_kit`. Everything above about the gallery page is history; its pictures and scripts are in `Art/Retired`.
