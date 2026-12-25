#!/usr/bin/env python3
"""Builds the App Store icon and the launch picture from the game's own art.

The character, jewel and lettering are used as they are; only the backdrop and shadows are drawn here.
    python3 Tools/Assets/app_icon.py
"""
import glob, json, os
import cv2
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CATALOG = os.path.join(ROOT, "SweetRealms", "Assets.xcassets")
N = 1024


def art(name):
    path = glob.glob(os.path.join(CATALOG, "**", name + ".png"), recursive=True)[0]
    image = cv2.imread(path, cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    image[..., :3] *= image[..., 3:]
    return image


def place(canvas, image, scale, cx, cy, angle=0.0, shadow=0.0, offset=(0, 0), tighten=0.0):
    """Lays premultiplied art on the canvas with its centre at cx, cy."""
    h, w = image.shape[:2]
    turn = cv2.getRotationMatrix2D((w / 2, h / 2), angle, scale)
    turn[:, 2] += (cx - w / 2, cy - h / 2)
    layer = cv2.warpAffine(image, turn, (N, N), flags=cv2.INTER_AREA if scale < 1 else cv2.INTER_CUBIC)
    layer = np.clip(layer, 0, 1)
    if tighten:  # draws the outline in slightly, where old light edges would show on a dark ground
        alpha = layer[..., 3:]
        keep = np.clip((alpha - tighten) / (1 - tighten), 0, 1)
        keep = np.minimum(keep, cv2.erode(alpha[..., 0], np.ones((3, 3), np.uint8))[..., None])
        layer = layer * keep / np.maximum(alpha, 1e-4)
    if shadow:
        dark = cv2.GaussianBlur(layer[..., 3], (0, 0), 20)
        dark = cv2.warpAffine(dark, np.float32([[1, 0, offset[0]], [0, 1, offset[1]]]), (N, N), borderMode=cv2.BORDER_REPLICATE)
        canvas *= 1 - shadow * dark[..., None]
    canvas *= 1 - layer[..., 3:]
    canvas += layer[..., :3]


def spark():
    """Spark without the grey scraps of the old background caught between her ears, crown and arm."""
    image = art("Spark")
    top, left = image.shape[0] / 2 - 600, image.shape[1] / 2 - 486
    for x0, y0, x1, y1 in [(415, 95, 455, 215), (145, 300, 200, 375), (850, 545, 915, 625)]:
        part = image[round(y0 + top):round(y1 + top), round(x0 + left):round(x1 + left)]
        high, low = part[..., :3].max(-1), part[..., :3].min(-1)
        scrap = ((high - low < 0.22) & (high < 0.62)).astype(np.uint8)
        part *= 1 - cv2.GaussianBlur(cv2.dilate(scrap, np.ones((5, 5), np.uint8)).astype(np.float32), (0, 0), 1)[..., None]
    return image


def icon():
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    d = np.hypot(x - 540, y - 400) / 800
    stops = [(0.0, (255, 214, 120)), (0.22, (255, 120, 170)), (0.55, (176, 40, 186)), (1.0, (58, 12, 104))]
    canvas = np.stack([np.interp(d, [s[0] for s in stops], [s[1][c] / 255 for s in stops]) for c in (2, 1, 0)], -1).astype(np.float32)
    angle = np.arctan2(y - 400, x - 540)
    ray = np.clip(np.cos(angle * 9 + 0.4) * 2.2, 0, 1) * np.clip(1.15 - d, 0, 1) * np.clip(d * 3.2, 0, 1)
    canvas += cv2.GaussianBlur(ray, (0, 0), 5)[..., None] * np.float32([0.62, 0.86, 1.0]) * 0.20
    place(canvas, spark(), 1.0, 486, 600, shadow=0.55, offset=(10, 26), tighten=0.35)
    place(canvas, art("Ruby"), 0.88, 772, 772, angle=-10, shadow=0.75, offset=(0, 24))
    shine = np.clip(1 - np.hypot(x - 512, (y + 120) * 1.5) / 760, 0, 1)
    canvas += (shine ** 2)[..., None] * 0.12
    return (np.clip(canvas, 0, 1) * 255 + 0.5).astype(np.uint8)


def write_set(folder, name, image):
    path = os.path.join(CATALOG, folder, name + ".imageset")
    os.makedirs(path, exist_ok=True)
    cv2.imwrite(os.path.join(path, name + ".png"), image)
    body = {"images": [{"filename": name + ".png", "idiom": "universal", "scale": "3x"}], "info": {"author": "xcode", "version": 1}}
    with open(os.path.join(path, "Contents.json"), "w") as out:
        json.dump(body, out, indent=2)


if __name__ == "__main__":
    cv2.imwrite(os.path.join(CATALOG, "AppIcon.appiconset", "SweetRealmsAppIcon.png"), icon())
    logo = cv2.imread(glob.glob(os.path.join(CATALOG, "**", "StoryLogo.png"), recursive=True)[0], cv2.IMREAD_UNCHANGED)
    # At 3x this is 300 points wide, which fits every supported iPhone.
    size = (900, round(logo.shape[0] * 900 / logo.shape[1]))
    write_set("UI", "LaunchLogo", cv2.resize(logo, size, interpolation=cv2.INTER_AREA))
    night = os.path.join(CATALOG, "UI", "LaunchNight.colorset")
    os.makedirs(night, exist_ok=True)
    tone = {"color-space": "srgb", "components": {"red": "0.180", "green": "0.055", "blue": "0.330", "alpha": "1.000"}}
    with open(os.path.join(night, "Contents.json"), "w") as out:
        json.dump({"colors": [{"color": tone, "idiom": "universal"}], "info": {"author": "xcode", "version": 1}}, out, indent=2)
