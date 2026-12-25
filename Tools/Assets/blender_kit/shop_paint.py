"""Paints light around the shop renders and installs them.
python shop_paint.py RENDER_DIR ../../../SweetRealms/Assets.xcassets MASTERS_DIR"""
import cv2, os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from finish import grade
from install_level_screens import install, resize
src, cat, masters = sys.argv[1:4]; os.makedirs(masters, exist_ok=True); rng = np.random.default_rng(5)
read = lambda n: cv2.imread(f'{src}/{n}.png', -1)
def rgb(*c): return np.float32(c[::-1])
def over(top, base):
    a = top[..., 3:].astype(np.float32) / 255; return top[..., :3].astype(np.float32) * a + base * (1 - a)
def field(h, w, stops):
    """Smooth colour from soft light sources: (x, y, reach, colour, weight)."""
    s = 4; y, x = np.mgrid[0:h // s + 1, 0:w // s + 1].astype(np.float32); x /= w / s; y /= h / s; num = np.zeros((*x.shape, 3), np.float32); den = np.zeros(x.shape, np.float32)
    for px, py, r, c, k in stops: g = k * np.exp(-(((x - px) * w / h) ** 2 + (y - py) ** 2) / (2 * r * r)); num += g[..., None] * rgb(*c); den += g
    return cv2.resize(num / den[..., None], (w, h), interpolation=cv2.INTER_CUBIC)
def clouds(h, w, base, seed, stretch=2.2):
    r = np.random.default_rng(seed); o = np.zeros((h, w), np.float32)
    for k in range(6): n = base * 2 ** k; o += cv2.resize(r.random((max(2, int(n * h / w * stretch)), n), np.float32), (w, h), interpolation=cv2.INTER_CUBIC) * .55 ** k
    lo, hi = np.percentile(o, (2, 98)); return np.clip((o - lo) / (hi - lo), 0, 1)
def glow(im, x, y, r, c, k): h, w = im.shape[:2]; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); g = np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / (2 * r * r))[..., None] * k; return 255 - (255 - im) * (1 - g * rgb(*c) / 255)
def sparks(im, n, box, size, seed):
    r = np.random.default_rng(seed); h, w = im.shape[:2]; lay = np.zeros((h, w), np.float32)
    for _ in range(n): cv2.circle(lay, (int(w * r.uniform(box[0], box[2])), int(h * r.uniform(box[1], box[3]))), int(r.uniform(*size)), float(r.uniform(.25, .9)), -1, cv2.LINE_AA)
    lay = np.maximum(cv2.GaussianBlur(lay, (0, 0), 1.2), cv2.GaussianBlur(lay, (0, 0), 7) * 1.6)[..., None]; return 255 - (255 - im) * (1 - np.clip(lay, 0, 1) * rgb(255, 232, 255) / 255)

def offer():
    f = grade(read('OfferFrame'), outline=False, sat=1.10, contrast=.40); h, w = f.shape[:2]
    p = field(h, w, [(.04, .06, .30, (222, 92, 232), 1), (.30, .42, .26, (255, 206, 255), 1.5), (.62, .10, .30, (128, 70, 226), 1), (.98, .05, .34, (92, 58, 206), 1.1), (.98, .60, .32, (132, 116, 244), 1), (.62, .62, .30, (188, 142, 252), 1), (.05, .80, .30, (196, 92, 236), 1), (.35, 1.02, .24, (150, 74, 214), 1.1), (.80, 1.05, .28, (120, 84, 226), 1)])
    c = clouds(h, w, 3, 2, 1.2)[..., None]; p = p * (.90 + .16 * c); p = glow(p, w * .27, h * .44, h * .30, (255, 236, 214), .85); p = glow(p, w * .27, h * .40, h * .13, (255, 246, 220), .55)
    fl = np.clip((np.mgrid[0:h, 0:w][0].astype(np.float32) / h - .80) / .18, 0, 1)[..., None]; p = p * (1 - .22 * fl) + rgb(150, 88, 224) * .22 * fl   # a polished floor
    p = sparks(p, 70, (.05, .06, .60, .80), (1, 5), 3); solid = np.zeros((h, w), np.uint8); s = w / 9.8; W, H, R = 9.36 * s, 4.50 * s, .92 * s; x0, y0 = (w - W) / 2, (h - H) / 2
    cv2.rectangle(solid, (int(x0 + R), int(y0)), (int(x0 + W - R), int(y0 + H)), 255, -1); cv2.rectangle(solid, (int(x0), int(y0 + R)), (int(x0 + W), int(y0 + H - R)), 255, -1); [cv2.circle(solid, (int(x), int(y)), int(R), 255, -1, cv2.LINE_AA) for x in (x0 + R, x0 + W - R) for y in (y0 + R, y0 + H - R)]
    d = cv2.distanceTransform(solid, cv2.DIST_L2, 5) / s; edge = np.exp(-((d - .20) / .07) ** 2)[..., None]; p = 255 - (255 - p) * (1 - edge * .75); shade = np.clip((.62 - d) / .5, 0, 1)[..., None] * .22; p = p * (1 - shade) + rgb(88, 24, 150) * shade
    o = np.dstack([over(f, p), np.maximum(f[..., 3], solid)]).clip(0, 255).astype(np.uint8); a = o[..., 3] > 8; y, x = np.where(a.any(1))[0], np.where(a.any(0))[0]; return o[y[0]:y[-1] + 1, x[0]:x[-1] + 1]
def grove():
    t = grade(read('GroveTrees'), outline=False, sat=1.12, contrast=.45); h, w = 2160, 1000; t = cv2.resize(t, (w, h), interpolation=cv2.INTER_AREA)
    p = field(h, w, [(.0, .0, .16, (86, 106, 190), 1), (.55, .04, .14, (150, 120, 214), 1.1), (1, .0, .16, (120, 96, 196), 1), (.35, .17, .13, (246, 178, 214), 1.4), (.75, .20, .12, (255, 196, 190), 1.2), (.1, .30, .16, (150, 124, 200), 1), (.95, .36, .16, (176, 126, 196), 1), (.5, .50, .20, (232, 150, 186), 1.2), (.5, .80, .20, (150, 92, 156), 1.2), (.5, 1.0, .18, (96, 60, 120), 1.2)])
    c = clouds(h, w, 3, 9, 2.4); lit = cv2.GaussianBlur(c, (0, 0), 3); p = p + (lit[..., None] - .5) * rgb(76, 58, 66) * np.clip(1.25 - np.mgrid[0:h, 0:w][0][..., None] / h * 1.5, .15, 1)
    for k, (col, lo, base, seed, blur) in enumerate((((168, 118, 186), .30, 5, 3, 26), ((132, 92, 166), .40, 6, 5, 20), ((92, 70, 134), .50, 7, 8, 15))):   # far, middle and near woods
        n = clouds(h, w, base, seed, 1.0); y, x = np.mgrid[0:h, 0:w].astype(np.float32); rise = (.34 + .07 * k) - .20 * np.abs(x / w * 2 - 1) ** 1.6; m = np.clip(((y / h - rise) * 5 + (n - .5) * 1.1) * 6, 0, 1); m = cv2.GaussianBlur(m, (0, 0), blur)[..., None] * (.85 - .1 * k); shine = np.clip(1.4 - np.abs(y / h - rise) * 5, 0, 1)[..., None] * n[..., None]; p = p * (1 - m) + (rgb(*col) * (.86 + .22 * n[..., None]) + shine * rgb(96, 58, 40)) * m
    p = glow(p, w * .52, h * .20, h * .13, (255, 206, 170), .62); p = np.clip(p, 0, 255)
    soft = t.astype(np.float32); soft[..., :3] *= soft[..., 3:] / 255; soft = cv2.GaussianBlur(soft, (0, 0), 2.2); a = soft[..., 3:] / 255; p = soft[..., :3] + p * (1 - a)
    y = np.mgrid[0:h, 0:w][0][..., None] / h; p = p * (1 - .16 * a) + rgb(170, 110, 190) * .16 * a; p = glow(p, w * .5, h * .15, h * .16, (255, 214, 190), .30); r = np.random.default_rng(4); lay = np.zeros((h, w), np.float32)
    for _ in range(60): cv2.circle(lay, (int(r.uniform(0, w)), int(r.uniform(.04, .98) * h)), int(r.uniform(3, 17)), float(r.uniform(.10, .34)), -1, cv2.LINE_AA)
    lay = cv2.GaussianBlur(lay, (0, 0), 2.4)[..., None]; p = 255 - (255 - p) * (1 - lay * rgb(255, 226, 170) / 255); return np.clip(p, 0, 255).astype(np.uint8)

if os.path.exists(f'{src}/OfferFrame.png'): o = offer(); cv2.imwrite(f'{masters}/ShopHeroCard.png', o); install(cat, 'Shop', 'ShopHeroCard', resize(o, min(1700, o.shape[1])))
if os.path.exists(f'{src}/GroveTrees.png'):
    g = grove(); cv2.imwrite(f'{masters}/ShopGrove.png', g); d = f'{cat}/Shop/ShopGrove.imageset'; os.makedirs(d, exist_ok=True); cv2.imwrite(f'{d}/ShopGrove.jpg', g, [cv2.IMWRITE_JPEG_QUALITY, 95]); open(f'{d}/Contents.json', 'w').write('{\n  "images": [\n    {\n      "filename": "ShopGrove.jpg",\n      "idiom": "universal"\n    }\n  ],\n  "info": {\n    "author": "xcode",\n    "version": 1\n  }\n}')
for n, px, line, trim in (('ShopStall', 1848, 0, 0), ('ShopBanner', 1240, 0, 1), ('ShopHeroChest', 1000, 1, 1), ('ShopCoinHeap', 640, 1, 1), ('ShopGemBox', 640, 1, 1), ('ShopCrownChest', 640, 1, 1), ('RoyalCrown', 800, 1, 1), ('ShopTabRockets', 360, 1, 1), ('ShopTabGift', 360, 1, 1)):
    im = read(n)
    if im is None: continue
    im = grade(im, outline=False, sat=1.12, contrast=.46)
    if trim: a = im[..., 3] > 8; y, x = np.where(a.any(1))[0], np.where(a.any(0))[0]; im = im[y[0]:y[-1] + 1, x[0]:x[-1] + 1]
    cv2.imwrite(f'{masters}/{n}.png', im); install(cat, 'Shop', n, resize(im, px) if im.shape[1] != px else im)
