# Screens built from the owner's own pictures

The shop and the Collections, Power Gems and Power-Ups pages are made the same way, and new screens should be too:

1. `restore.py` enlarges the owner's picture four times (Real-ESRGAN anime model, BSD-3, run on the CPU). A small picture is restored twice.
2. `layers.py` (shop) and `collection_layers.py` (Collections) take the painted words out and separate the picture into scene, cards, ribbon, pills and items.
3. `install.py` puts the layers into the asset catalog.
4. SwiftUI draws the layers on the picture's own grid, with live text, prices, counts and buttons on top. No label or number is ever part of an image.

Collections, Power Gems and Power-Ups stand in the shop's own stall (`StallPage` in `RealmStagecraft.swift`). On tall phones the plain tent stretches, nothing else.
`rules.py` composes the pictures that show how each power gem and booster works, from the board's own jewels and effects. The shapes follow `GameEngine`; change both together.

The restored pictures are enlargements, not new 4K masters: `Art/Masters/Shop/ShopPictureRestored.png` comes from a 462 x 778 picture and
`Art/Masters/Shop/CollectionsPictureRestored.png` from a 208 x 317 part of `Art/References/shop-collections-events-board.webp`.
The second picture is small, so only single pieces of it (flower, crystals, star, butterfly, elixir) are used in the game.
