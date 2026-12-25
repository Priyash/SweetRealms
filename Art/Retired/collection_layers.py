"""Separates the owner's Collections painting into the layers that ParchmentPage and CollectionPage draw.
python collection_layers.py BOARD.png RealESRGAN_x4plus_anime_6B.pth OUT_DIR
The painting is 208 x 317 pixels in the board, so it is restored twice: to four, then to eight times its size."""
import cv2, sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from restore import restore
sys.argv, board, model, out = [sys.argv[0], '', ''], sys.argv[1], sys.argv[2], sys.argv[3]; os.makedirs(out, exist_ok=True)
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'layers.py')).read(); tools = {}; exec(src[src.index('def membrane('):src.index('where = {}')].replace('{out}', out), {'cv2': cv2, 'np': np, 'out': out}, tools); globals().update(tools)
for f in tools.values(): getattr(f, '__globals__', {}).update(tools)
if os.path.exists(f'{out}/_full.png'): im = cv2.imread(f'{out}/_full.png')
else: c = cv2.imread(board)[446:763, 205:413]; a = restore(c, model); im = restore(cv2.resize(a, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA), model); cv2.imwrite(f'{out}/_full.png', im)
im = im.astype(np.float32); H, W = im.shape[:2]; k = W / 984   # positions below were read on a 984-wide view
q = lambda *r: tuple(int(round(v * k)) for v in r)
# ribbon and parchment without their words, cards and buttons
page = membrane(im, box(im.shape, q(250, 226, 724, 326)), 7); page = membrane(page, np.maximum(box(im.shape, q(74, 438, 906, 1304)), box(im.shape, q(166, 1290, 880, 1328))), 14)
# the paper keeps its slow light but none of the patches that the cards left
soft = cv2.resize(cv2.GaussianBlur(cv2.resize(page, None, fx=.125, fy=.125, interpolation=cv2.INTER_AREA), (0, 0), 9), (W, H), interpolation=cv2.INTER_CUBIC); t = cv2.GaussianBlur(box(im.shape, q(100, 470, 880, 1296)), (0, 0), 22)[..., None]; page = page * (1 - t) + soft * t
# one empty card, then a square one for single pieces
r = q(85, 875, 351, 1297); c = crop(im, r); h, w = c.shape[:2]; c = membrane(c, rounded(h, w, 26 * k, 20 * k), 8); A = rounded(h, w, 40 * k, 3.5 * k); save('CollectionCard', c, A)
half = int(150 * k); n_ = w * 95 // 100; low = c[-n_:]; top = np.vstack([c[:half + 40], low[half + 40:]]); t = np.clip((np.arange(n_) - half + 40) / 80., 0, 1)[:, None, None]; sq = top * (1 - t) + low * t; a2 = np.vstack([A[:half], A[-(w * 95 // 100 - half):]]); m = rounded(*sq.shape[:2], 28 * k, 19 * k); save('CollectionTile', membrane(sq, m, 8), a2)
# his own icons
for n, r, p in (('CollectionCrystals', (384, 480, 604, 700), (370, 470, 616, 705)), ('CollectionStar', (96, 896, 340, 1118), (92, 890, 344, 1122)), ('CollectionBloom', (0, 0, 0, 0), (90, 470, 344, 706)), ('CollectionButterfly', (0, 0, 0, 0), (366, 900, 612, 1114)), ('CollectionElixir', (0, 0, 0, 0), (668, 462, 862, 700))):
    b = q(*p); s = crop(im, b); bg = membrane(s, box(s.shape, (6, 6, s.shape[1] - 6, s.shape[0] - 6)), 5); f, a = matte(s, bg, 40, 82, 1, 15)
    if n == 'CollectionStar': z = int(75 * k); tip = cv2.morphologyEx((a[:z] * 255).astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(26 * k),) * 2)); a[:z] = np.maximum(a[:z], tip / 255.); f[:z] = np.where(a[:z, :, None] > .02, np.maximum(f[:z], s[:z] * .98), f[:z])
    f, a, _ = trim(f, a); save(n, f, a)
# the panel leaves its dark background; the light behind it is drawn live
s = 4; small = cv2.resize(page.clip(0, 255).astype(np.uint8), (W // s, H // s), interpolation=cv2.INTER_AREA); hsv = cv2.cvtColor(small, cv2.COLOR_BGR2HSV); K = k / s
g = np.full(small.shape[:2], cv2.GC_PR_BGD, np.uint8); inner = np.int32([(x * K, y * K) for x, y in ((50, 440), (90, 330), (170, 300), (205, 215), (330, 190), (375, 70), (490, 30), (600, 70), (660, 120), (650, 195), (780, 230), (870, 220), (925, 280), (925, 440), (925, 1330), (860, 1425), (560, 1430), (490, 1465), (420, 1425), (110, 1425), (50, 1300))]); cv2.fillPoly(g, [inner], cv2.GC_FGD)
near = np.zeros(small.shape[:2], np.uint8); cv2.fillPoly(near, [inner], 1); near = cv2.dilate(near, np.ones((int(200 * K),) * 2, np.uint8)); lit = (hsv[..., 2] > 105) & (hsv[..., 1] > 60); g[(g == cv2.GC_PR_BGD) & lit & (near > 0)] = cv2.GC_PR_FGD; g[(hsv[..., 2] < 62) & (g != cv2.GC_FGD)] = cv2.GC_BGD; g[near == 0] = cv2.GC_BGD
bloom = (hsv[..., 1] > 85) & (hsv[..., 2] > 130) & (near > 0) & (((hsv[..., 0] > 140) & (hsv[..., 0] < 172)) | ((hsv[..., 0] > 32) & (hsv[..., 0] < 70))); g[cv2.morphologyEx(bloom.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)) > 0] = cv2.GC_FGD
cv2.grabCut(small, g, None, np.zeros((1, 65)), np.zeros((1, 65)), 6, cv2.GC_INIT_WITH_MASK); m = ((g == 1) | (g == 3)).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)); n, lab, st, _ = cv2.connectedComponentsWithStats(m); m = np.isin(lab, 1 + np.where(st[1:, 4] > 500)[0]).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
a = cv2.resize(cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.6), (W, H), interpolation=cv2.INTER_CUBIC); a = np.clip((a - .52) / .30, 0, 1); a = cv2.GaussianBlur(a, (0, 0), 1.2); a[:, int(952 * k):] = 0; core = cv2.erode((a > .95).astype(np.uint8), np.ones((9, 9), np.uint8)); fill = cv2.inpaint(cv2.resize(page.clip(0, 255).astype(np.uint8), None, fx=.5, fy=.5), cv2.resize(1 - core, None, fx=.5, fy=.5, interpolation=cv2.INTER_NEAREST) * cv2.resize((a > .01).astype(np.uint8), None, fx=.5, fy=.5, interpolation=cv2.INTER_NEAREST), 5, cv2.INPAINT_TELEA)
fill = cv2.resize(fill, (W, H), interpolation=cv2.INTER_CUBIC).astype(np.float32); c_ = cv2.GaussianBlur(core.astype(np.float32), (0, 0), 2)[..., None]; page = page * c_ + fill * (1 - c_)
o = np.dstack([page, a * 255]).clip(0, 255); o[..., :3] *= o[..., 3:] / 255; o = cv2.resize(o, (1480, round(H * 1480 / W)), interpolation=cv2.INTER_AREA); o[..., :3] /= np.maximum(o[..., 3:], 1) / 255; cv2.imwrite(f'{out}/CollectionPage.png', o.clip(0, 255).round().astype(np.uint8)); print(o.shape)
