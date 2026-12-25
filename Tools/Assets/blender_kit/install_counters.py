"""Install the Home counters: python install_counters.py RENDER_DIR ../../../SweetRealms/Assets.xcassets [MASTERS_DIR]
Each picture is trimmed and set on a square, so all three sit on one line at one size."""
import cv2, os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from finish import grade
from install_level_screens import install
src, cat = sys.argv[1:3]; masters = sys.argv[3] if len(sys.argv) > 3 else None
SIDE, FILL = 320, dict(HomeHeart=.97, HomeCoin=.99, HomeStar=1.0)
NAME = dict(HomeHeart='CurrencyHeart', HomeCoin='CurrencyCoin', HomeStar='HomeStar')   # heart and coin are the same everywhere in the game
for n, fill in FILL.items():
    im = grade(cv2.imread(f'{src}/{n}.png', -1), outline=False, sat=1.10, contrast=.40); a = im[..., 3] > 8; y, x = np.where(a.any(1))[0], np.where(a.any(0))[0]; im = im[y[0]:y[-1] + 1, x[0]:x[-1] + 1]
    if masters: cv2.imwrite(f'{masters}/{n}.png', im)
    f = im.astype(np.float32); f[..., :3] *= f[..., 3:] / 255; k = (SIDE - 4) * fill / max(f.shape[:2]); f = cv2.resize(f, None, fx=k, fy=k, interpolation=cv2.INTER_AREA)
    h, w = f.shape[:2]; c = np.zeros((SIDE, SIDE, 4), np.float32); t, l = (SIDE - h) // 2, (SIDE - w) // 2; c[t:t + h, l:l + w] = f; c[..., :3] /= np.maximum(c[..., 3:], 1) / 255
    install(cat, 'Storybook', NAME[n], np.clip(c, 0, 255).round().astype(np.uint8))
