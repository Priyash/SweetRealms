#!/usr/bin/env python3
"""Marks the large painted pictures of the app for compression, which keeps the download small.

Only backgrounds, panels and cards are marked. Jewels, powers, obstacles, effects, characters and
the sprite atlases stay exactly as they were painted. AssetQualityTests measures the result on
the simulator. Run it after adding large art:
    python3 Tools/Assets/compress_catalog.py
"""
import glob
import json
import os
import struct

CATALOG = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "SweetRealms", "Assets.xcassets")
PAINTED = {"Board", "World", "Menu", "Game", "Shop", "Play", "Pages", "Storybook"}
# Fine gold edges and lettering plates: measured below 42 dB when compressed, so they stay as painted.
CRISP = {"GalleryPage", "GalleryPlate", "StoryButtonPurple", "ButtonLeaf", "StoryDock", "RibbonBand", "ShopBanner", "ShopBigChest", "StoryLogo", "NavCollection", "NavQuests", "NavRewards", "WorldEmeraldLand", "ShopRoyal", "ShopGems",
         "RibbonTail", "WinGarden", "WinCrystals", "WinStar", "ScorePlaque", "ShopHeroCard", "LevelCard",
         "BoosterTray", "MagicHeader", "ShopStall", "WorldCelestialLand", "BoosterShelf", "WinNext", "WorldCrystalLand"}
SMALLEST = 250_000  # pixels; anything smaller saves too little to matter


def pixels(path: str) -> int:
    with open(path, "rb") as file:
        head = file.read(26)
    return struct.unpack(">II", head[16:24])[0] * struct.unpack(">II", head[16:24])[1] if head[:4] == b"\x89PNG" else 0


def is_transparent(path: str) -> bool:
    """Xcode 26 mishandles the colours of compressed pictures with transparency (they glow where they fade), so those are never marked."""
    with open(path, "rb") as file:
        head = file.read(26)
    return head[25] in (4, 6)


def main() -> None:
    marked = 0
    for folder in sorted(glob.glob(os.path.join(CATALOG, "**", "*.imageset"), recursive=True)):
        family = os.path.relpath(folder, CATALOG).split(os.sep)[0]
        largest = max((pixels(p) for p in glob.glob(os.path.join(folder, "*.png"))), default=0)
        path = os.path.join(folder, "Contents.json")
        with open(path) as file:
            contents = json.load(file)
        before = json.dumps(contents, sort_keys=True)
        properties = contents.get("properties", {})
        name = os.path.basename(folder)[: -len(".imageset")]
        if family in PAINTED and name not in CRISP and largest >= SMALLEST and not any(is_transparent(p) for p in glob.glob(os.path.join(folder, "*.png"))):
            properties["compression-type"] = "lossy"
            marked += 1
        else:
            properties.pop("compression-type", None)
        if properties:
            contents["properties"] = properties
        else:
            contents.pop("properties", None)
        if json.dumps(contents, sort_keys=True) != before:
            with open(path, "w") as file:
                json.dump(contents, file, indent=2)
                file.write("\n")
    print(f"{marked} pictures marked for compression")


if __name__ == "__main__":
    main()
