#!/usr/bin/env python3
"""Build clean individual SweetRealms imagesets from the approved 4x4 generated sprite sheet.

Requires Pillow, NumPy and SciPy. The input must be a 4x4 grid with the art centered
inside each cell and a neutral checkerboard transparency preview as its background.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ASSETS = [
    "Ruby", "Sapphire", "Emerald", "Citrine",
    "Amethyst", "Pearl", "RainbowPrism", "StarCrystal",
    "RocketHorizontal", "RocketVertical", "MagicBomb", "IceBlocker",
    "ChainLock", "MossStone", "HoneyBlock", "ThornVine",
]


def remove_checkerboard(image: Image.Image) -> Image.Image:
    rgb = np.asarray(image.convert("RGB"), dtype=np.int16)
    neutral = (rgb.max(axis=2) - rgb.min(axis=2) < 18) & (rgb.mean(axis=2) > 190)
    seeds = np.zeros(neutral.shape, dtype=bool)
    seeds[0, :] = neutral[0, :]
    seeds[-1, :] = neutral[-1, :]
    seeds[:, 0] = neutral[:, 0]
    seeds[:, -1] = neutral[:, -1]
    background = ndimage.binary_propagation(seeds, mask=neutral)
    alpha = np.where(background, 0, 255).astype(np.uint8)
    return Image.fromarray(np.dstack((rgb.astype(np.uint8), alpha)), "RGBA")


def export_cell(sheet: Image.Image, index: int, destination: Path) -> None:
    width, height = sheet.size
    row, column = divmod(index, 4)
    cell = sheet.crop((
        round(column * width / 4), round(row * height / 4),
        round((column + 1) * width / 4), round((row + 1) * height / 4),
    ))
    bounds = cell.getchannel("A").getbbox()
    if bounds is None:
        raise ValueError(f"Cell {index} ({ASSETS[index]}) contains no visible artwork")
    cell = cell.crop(bounds)
    pad = max(12, round(max(cell.size) * 0.04))
    canvas = Image.new("RGBA", (cell.width + 2 * pad, cell.height + 2 * pad), (0, 0, 0, 0))
    canvas.alpha_composite(cell, (pad, pad))
    canvas.thumbnail((512, 512), Image.Resampling.LANCZOS)
    final = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    final.alpha_composite(canvas, ((512 - canvas.width) // 2, (512 - canvas.height) // 2))

    imageset = destination / CATEGORIES[ASSETS[index]] / f"{ASSETS[index]}.imageset"
    imageset.mkdir(parents=True, exist_ok=True)
    filename = f"{ASSETS[index]}.png"
    final.save(imageset / filename, optimize=True)
    contents = {
        "images": [{"filename": filename, "idiom": "universal"}],
        "info": {"author": "xcode", "version": 1},
    }
    (imageset / "Contents.json").write_text(json.dumps(contents, indent=2) + "\n")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True, type=Path)
    parser.add_argument("--catalog", default=Path("SweetRealms/Assets.xcassets"), type=Path)
    args = parser.parse_args()
    if not args.input.is_file():
        parser.error(f"Sprite sheet not found: {args.input}")
    args.catalog.mkdir(parents=True, exist_ok=True)
    sheet = remove_checkerboard(Image.open(args.input))
    if sheet.width < 1024 or sheet.height < 1024:
        parser.error("Use a source sheet at least 1024x1024; do not upscale a low-resolution preview.")
    for index in range(len(ASSETS)):
        export_cell(sheet, index, args.catalog)
    print(f"Exported {len(ASSETS)} imagesets to {args.catalog}")


if __name__ == "__main__":
    main()
