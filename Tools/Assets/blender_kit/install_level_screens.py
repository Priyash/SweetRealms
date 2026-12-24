"""Grade, crop and install the renders made by level_screens.py.
python install_level_screens.py RAW_DIR ../../../SweetRealms/Assets.xcassets [name …]
Boxes are fixed (not trimmed), because the Swift layouts are measured on them."""
import cv2, json, os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from finish import grade
# name: (group, box in the render as x0 y0 x1 y1, width to install, ink outline)
SPEC = dict(LevelHUD=('Game', (30, 64, 2276, 670), 2246, 0), BoosterRing=('Game', (0, 0, 640, 640), 384, 0), CountBadge=('Game', (0, 0, 320, 320), 160, 0), PauseButton=('Game', (6, 6, 506, 506), 320, 0),
            WinStar=('Game', None, 768, 0), WinStarEmpty=('Game', None, 640, 0), LevelCard=('Game', (60, 4, 1640, 1884), 1420, 0), ButtonLeaf=('Game', None, 1200, 0), ReplayButton=('Game', (0, 0, 640, 640), 384, 0),
            BoosterShuffle=('PowerUps', None, 512, 1), DockPlate=('Game', None, 512, 0), EventBlossom=('Game', None, 1440, 0), EventCrystals=('Game', None, 1440, 0), EventTreasure=('Game', None, 1440, 0), EventCalendar=('Game', None, 512, 1))

def install(cat, group, name, im):
    d = f'{cat}/{group}/{name}.imageset'; os.makedirs(d, exist_ok=True); im = im.copy(); im[im[..., 3] < 3] = 0
    cv2.imwrite(f'{d}/{name}.png', im, [cv2.IMWRITE_PNG_COMPRESSION, 9]); json.dump({"images": [{"filename": name + ".png", "idiom": "universal"}], "info": {"author": "xcode", "version": 1}}, open(d + '/Contents.json', 'w'), indent=2)
    if not os.path.exists(f'{cat}/{group}/Contents.json'): json.dump({"info": {"author": "xcode", "version": 1}}, open(f'{cat}/{group}/Contents.json', 'w'), indent=2)

def resize(im, w):
    h = round(im.shape[0] * w / im.shape[1]); p = im.astype(np.float32); p[..., :3] *= p[..., 3:] / 255; p = cv2.resize(p, (w, h), interpolation=cv2.INTER_AREA if w < im.shape[1] else cv2.INTER_CUBIC)
    p[..., :3] /= np.maximum(p[..., 3:], 1) / 255; return p.clip(0, 255).round().astype(np.uint8)

if __name__ == '__main__':
    raw, cat = sys.argv[1:3]
    for n in sys.argv[3:] or SPEC:
        if not os.path.exists(f'{raw}/{n}.png'): print('missing', n); continue
        g, box, w, ink = SPEC[n]; im = cv2.imread(f'{raw}/{n}.png', -1)
        im = im if n.startswith('Event') and n != 'EventCalendar' else grade(im, outline=bool(ink), sat=1.10, contrast=.35)
        if box is None: ys, xs = np.where(im[..., 3] > 8); box = (max(0, xs.min() - 4), max(0, ys.min() - 4), xs.max() + 5, ys.max() + 5)
        x0, y0, x1, y1 = box; im = im[y0:y1, x0:x1]
        if n.startswith('WinStar'): s = max(im.shape[:2]); q = np.zeros((s, s, 4), np.uint8); y, x = (s - im.shape[0]) // 2, (s - im.shape[1]) // 2; q[y:y + im.shape[0], x:x + im.shape[1]] = im; im = q
        im = resize(im, min(w, im.shape[1])); install(cat, g, n, im); print(n, im.shape[1], im.shape[0])
