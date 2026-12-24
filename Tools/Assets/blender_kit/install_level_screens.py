"""Grade, crop and install the renders made by level_screens.py.
python install_level_screens.py RAW_DIR ../../../SweetRealms/Assets.xcassets [name …]
Boxes are fixed (not trimmed), because the Swift layouts are measured on them."""
import cv2, json, os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from finish import grade
# name: (group, box in the render as x0 y0 x1 y1, width to install, ink outline)
SPEC = dict(LevelHUD=('Game', (0, 70, 2304, 760), 2304, 0), BoosterRing=('Game', (0, 0, 640, 640), 384, 0), CountBadge=('Game', (0, 0, 320, 320), 160, 0),
            WinStar=('Game', None, 768, 0), WinStarEmpty=('Game', None, 640, 0), LevelCard=('Game', (60, 4, 1640, 1884), 1420, 0), ButtonLeaf=('Game', None, 1200, 0),
            BoosterShuffle=('PowerUps', None, 512, 1), DockPlate=('Game', None, 512, 0), EventBlossom=('Game', None, 1440, 0), EventCrystals=('Game', None, 1440, 0), EventTreasure=('Game', None, 1440, 0), EventCalendar=('Game', None, 512, 1),
            RibbonBand=('Game', None, 1500, 0), RibbonTail=('Game', None, 640, 0), ScorePlaque=('Game', None, 1300, 0), WinCrystals=('Game', None, 700, 0), WinMoon=('Game', None, 560, 0), WinBar=('Game', None, 1600, 0), WinReplay=('Game', None, 480, 0), WinNext=('Game', None, 1300, 0), WinGarden=('Game', None, 1000, 0),
            ShopStall=('Shop', (0, 0, 1848, 3100), 1848, 0), ShopBanner=('Shop', None, 1200, 0), ShopTabCellOn=('Shop', None, 500, 0), ShopTabCell=('Shop', None, 500, 0), ShopHeroCard=('Shop', None, 1700, 0), ShopDealRibbon=('Shop', None, 860, 0),
            ShopBigChest=('Shop', None, 960, 1), ShopCoins=('Shop', None, 600, 1), ShopGems=('Shop', None, 600, 1), ShopRoyal=('Shop', None, 600, 1), PageParchment=('Pages', (0, 0, 1240, 1900), 1240, 0), PageRibbon=('Pages', None, 1200, 0), PageItemCard=('Pages', None, 560, 0), PageBook=('Pages', None, 520, 1), PageGift=('Pages', None, 480, 1))
# soft panels keep their own light; everything else gets the house grade
PLAIN = ('EventBlossom', 'EventCrystals', 'EventTreasure', 'ShopStall', 'ShopHeroCard', 'PageParchment', 'PageItemCard', 'LevelHUD')

def install(cat, group, name, im):
    d = f'{cat}/{group}/{name}.imageset'; os.makedirs(d, exist_ok=True); im = im.copy(); im[im[..., 3] < 3] = 0
    cv2.imwrite(f'{d}/{name}.png', im, [cv2.IMWRITE_PNG_COMPRESSION, 9]); json.dump({"images": [{"filename": name + ".png", "idiom": "universal"}], "info": {"author": "xcode", "version": 1}}, open(d + '/Contents.json', 'w'), indent=2)
    if not os.path.exists(f'{cat}/{group}/Contents.json'): json.dump({"info": {"author": "xcode", "version": 1}}, open(f'{cat}/{group}/Contents.json', 'w'), indent=2)

def resize(im, w):
    h = round(im.shape[0] * w / im.shape[1]); p = im.astype(np.float32); p[..., :3] *= p[..., 3:] / 255; p = cv2.resize(p, (w, h), interpolation=cv2.INTER_AREA if w < im.shape[1] else cv2.INTER_CUBIC)
    p[..., :3] /= np.maximum(p[..., 3:], 1) / 255; return p.clip(0, 255).round().astype(np.uint8)

def lift(im, g=.80):
    """Opens the shadows, so a stone never turns black on its way round."""
    o = im.astype(np.float32); o[..., :3] = 255 * (o[..., :3] / 255) ** g; return o.astype(np.uint8)

def films(raw, cat, px=176):
    """The turning gems and coin, one small picture a frame, packed by Xcode into one atlas."""
    a = f'{cat}/Treasure.spriteatlas'; os.makedirs(a, exist_ok=True); json.dump({"info": {"author": "xcode", "version": 1}, "properties": {"provides-namespace": False}}, open(a + '/Contents.json', 'w'), indent=2)
    for f in sorted(os.listdir(raw)):
        if f.startswith('Turn') and f.endswith('.png'): install(cat, 'Treasure.spriteatlas', f[:-4], resize(grade(lift(cv2.imread(f'{raw}/{f}', -1)), outline=True, sat=1.42, contrast=.50), px))

if __name__ == '__main__':
    raw, cat = sys.argv[1:3]
    if sys.argv[3:] == ['films']: films(raw, cat); sys.exit()
    for n in sys.argv[3:] or SPEC:
        if not os.path.exists(f'{raw}/{n}.png'): print('missing', n); continue
        g, box, w, ink = SPEC[n]; im = cv2.imread(f'{raw}/{n}.png', -1)
        im = grade(im, outline=False, sat=1.06, contrast=.18) if n in PLAIN and not n.startswith('Event') else im if n in PLAIN else grade(im, outline=bool(ink), sat=1.14, contrast=.46)
        if box is None: ys, xs = np.where(im[..., 3] > 8); box = (max(0, xs.min() - 4), max(0, ys.min() - 4), xs.max() + 5, ys.max() + 5)
        if n == 'WinGarden': im = (im.astype(np.float32) * np.float32((.74, .42, .60, 1))).astype(np.uint8)   # night falls on the flowers
        if n == 'ShopStall':   # warm earth between the paving stones
            h, w = im.shape[:2]; m = np.zeros((h, w), np.float32); m[2850:3076, 30:w - 30] = 1; m = cv2.GaussianBlur(m, (0, 0), 9)[..., None] * .96; f = im.astype(np.float32); a = f[..., 3:] / 255; t = a + m * (1 - a); f[..., :3] = (f[..., :3] * a + np.float32((44, 62, 104)) * m * (1 - a)) / np.maximum(t, 1e-3); f[..., 3:] = t * 255; im = f.clip(0, 255).astype(np.uint8)
        x0, y0, x1, y1 = box; im = im[y0:y1, x0:x1]
        if n.startswith('WinStar'): s = max(im.shape[:2]); q = np.zeros((s, s, 4), np.uint8); y, x = (s - im.shape[0]) // 2, (s - im.shape[1]) // 2; q[y:y + im.shape[0], x:x + im.shape[1]] = im; im = q
        im = resize(im, min(w, im.shape[1])); install(cat, g, n, im); print(n, im.shape[1], im.shape[0])
