# Level card

The card before a level, made from the owner's picture `Art/References/level-card.png`.

1. `python3 cut.py Art/References/level-card.png PARTS` takes out the words, numbers, pieces and characters and saves seven clean parts. The left half of the painting has no close button on it, so it is reflected.
2. `python3 install.py PARTS SweetRealms/Assets.xcassets/Game` enlarges them (Real-ESRGAN) and puts them into the catalogue.

`LevelScreens.swift` places everything in the painting's own units, 1086 across. The old card, button and ring are in `Art/Retired`. `python3 Tools/check_button_words.py` measures the words on every main button.
