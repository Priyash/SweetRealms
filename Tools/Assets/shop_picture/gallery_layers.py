"""Separates the owner's Collections picture (405 x 608) into the page and the pieces that RealmPages draws.
python gallery_layers.py PICTURE BOARD.png RealESRGAN_x4plus_anime_6B.pth OUT_DIR
The picture is itself an enlargement, so it is brought back to its true 202 pixels first and then restored twice.
Its lower edge is cut off; the last strip comes from the same painting in the reference board."""
import cv2, sys, os, numpy as np
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
from restore import restore
picture, board, model, out = sys.argv[1:5]; os.makedirs(out, exist_ok=True)
src = open(os.path.join(here, 'layers.py')).read(); T = {'cv2': cv2, 'np': np, 'out': out}; exec(src[src.index('def membrane('):src.index('where = {}')].replace('{out}', out), T); globals().update({k: v for k, v in T.items() if callable(v)})
def twice(c): a = restore(c, model); return restore(cv2.resize(a, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA), model)
def cached(name, make):
    p = f'{out}/_{name}.png'
    if not os.path.exists(p): cv2.imwrite(p, make())
    return cv2.imread(p).astype(np.float32)
im = cached('new', lambda: cv2.resize(twice(cv2.resize(cv2.imread(picture), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)), (1620, 2432), interpolation=cv2.INTER_AREA))
old = cached('old', lambda: twice(cv2.imread(board)[446:763, 205:413]))
# lay the board's copy exactly over the picture and let it continue the lower edge
s = .5; g = lambda i: cv2.GaussianBlur(cv2.cvtColor(cv2.resize(i, None, fx=s, fy=s, interpolation=cv2.INTER_AREA).astype(np.uint8), cv2.COLOR_BGR2GRAY), (0, 0), 2)
o_ = cv2.ORB_create(6000); ka, da = o_.detectAndCompute(g(im), None); kb, db = o_.detectAndCompute(g(old), None); mt = sorted(cv2.BFMatcher(cv2.NORM_HAMMING, True).match(db, da), key=lambda x: x.distance)[:900]
M, ok = cv2.estimateAffine2D(np.float32([kb[x.queryIdx].pt for x in mt]), np.float32([ka[x.trainIdx].pt for x in mt]), ransacReprojThreshold=4); M[:, 2] /= s; print('fit', M.round(3).tolist(), int(ok.sum()))
W, H = 1620, 2520; low = cv2.warpAffine(old, M, (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE); t = np.clip((np.arange(H, dtype=np.float32) - 2290) / 90, 0, 1)[:, None, None]; full = np.zeros((H, W, 3), np.float32); full[:im.shape[0]] = im; full = full * (1 - t) + low * t
cv2.imwrite(f'{out}/_whole.png', full.clip(0, 255).astype(np.uint8))
im = full[:2482]; H, W = im.shape[:2]; k = W / 1000   # positions below are on a view 1000 wide
q = lambda *r: tuple(int(round(v * k)) for v in r)
# the six pieces, freed from their cards
for n, p, lo, hi in (('GalleryBloom', (98, 492, 356, 730), 34, 70), ('GalleryCrystals', (402, 492, 616, 728), 34, 70), ('GalleryElixir', (694, 484, 880, 726), 26, 60), ('GalleryStar', (108, 928, 342, 1148), 40, 80), ('GalleryButterfly', (384, 930, 624, 1146), 34, 70), ('GalleryCrown', (678, 940, 906, 1134), 34, 70)):
    b = q(*p); s_ = crop(im, b); bg = membrane(s_, box(s_.shape, (7, 7, s_.shape[1] - 7, s_.shape[0] - 7)), 5); rt = cv2.GaussianBlur(s_, (0, 0), 1.2) / np.maximum(bg, 1); shade = ((rt.max(2) - rt.min(2) < .24) & (rt.mean(2) < 1.04) & (rt.mean(2) > .50)).astype(np.uint8); shade = cv2.morphologyEx(shade, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); f, a = matte(s_, bg, lo, hi, 1, 17, cv2.dilate(shade, np.ones((3, 3), np.uint8)).astype(np.float32)); f, a, _ = trim(f, a); save(n, f, a); print(n, f.shape)
# the page without words, star, cards and buttons
page = membrane(im, box(im.shape, q(262, 236, 744, 340)), 7); page = membrane(page, box(im.shape, q(408, 76, 546, 194)), 5)
page = membrane(page, np.maximum(box(im.shape, q(80, 462, 930, 1340)), box(im.shape, q(170, 1330, 880, 1354))), 12)
soft = cv2.resize(cv2.GaussianBlur(cv2.resize(page, None, fx=.125, fy=.125, interpolation=cv2.INTER_AREA), (0, 0), 9), (W, H), interpolation=cv2.INTER_CUBIC); t = cv2.GaussianBlur(box(im.shape, q(112, 478, 898, 1310)), (0, 0), 46)[..., None]; page = page * (1 - t) + soft * t
# gold body by hand-set outline, plants by colour
body = [(38, 470), (30, 440), (32, 372), (60, 320), (120, 286), (206, 268), (206, 232), (300, 214), (330, 206), (306, 120), (318, 98), (382, 96), (388, 66), (450, 58), (478, 34), (520, 22), (562, 40), (574, 62), (640, 66), (694, 118), (676, 176), (668, 212), (790, 228), (822, 280), (830, 250), (866, 224), (912, 222), (956, 250), (966, 292), (952, 336), (940, 360), (972, 400), (980, 440), (962, 474), (962, 560), (962, 1260), (972, 1270), (964, 1330), (930, 1400), (880, 1440), (700, 1470), (650, 1487), (590, 1494), (556, 1506), (512, 1528), (468, 1506), (434, 1494), (374, 1488), (330, 1470), (90, 1420), (42, 1340), (40, 1250), (40, 560)]
B = outline([(x * k, y * k) for x, y in body], im.shape); hsv = cv2.cvtColor(im.clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV); h_, s2, v2 = [hsv[..., i].astype(int) for i in range(3)]
zone = box(im.shape, q(40, 92, 330, 300), q(660, 92, 976, 380), q(18, 1250, 420, 1531), q(630, 1236, 985, 1531)); dark = box(im.shape, q(0, 1250, 1000, 1531))
pink, green = (h_ > 138) & (h_ < 174) & (s2 > 60) & (v2 > 165), (h_ > 20) & (h_ < 72) & (s2 > 95) & (v2 > np.where(dark > 0, 72, 112)); gold = (h_ > 8) & (h_ < 32) & (s2 > 110) & (v2 > 140)
F = ((pink | green | gold) & (zone > 0)).astype(np.uint8); F = cv2.morphologyEx(F, cv2.MORPH_OPEN, np.ones((7, 7), np.uint8)); F = cv2.morphologyEx(F, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (17, 17)))
n, lab, st, _ = cv2.connectedComponentsWithStats(((F > 0) | (B > .5)).astype(np.uint8)); F = F * (lab == 1 + np.argmax(st[1:, 4])); cs, _ = cv2.findContours(((F > 0) | (B > .5)).astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); solid = np.zeros((H, W), np.uint8); cv2.drawContours(solid, cs, -1, 1, -1)
F = np.clip((cv2.GaussianBlur(solid.astype(np.float32), (0, 0), 3.2) - .52) / .34, 0, 1); a = np.maximum(F * (cv2.GaussianBlur(B, (0, 0), 6) < .98), B) * (F > 0); a = cv2.GaussianBlur(np.minimum(a, 1), (0, 0), .9)
core = (cv2.erode((a > .97).astype(np.uint8), np.ones((7, 7), np.uint8)))[..., None]; small = lambda i, m=cv2.INTER_AREA: cv2.resize(i, None, fx=.5, fy=.5, interpolation=m)
fill = cv2.inpaint(small(page.clip(0, 255).astype(np.uint8)), small(((a > .003) & (core[..., 0] == 0)).astype(np.uint8), cv2.INTER_NEAREST), 4, cv2.INPAINT_TELEA); fill = cv2.resize(fill, (W, H), interpolation=cv2.INTER_CUBIC).astype(np.float32); c_ = cv2.GaussianBlur(core.astype(np.float32), (0, 0), 1.6)[..., None]; page = page * c_ + fill * (1 - c_)
save('GalleryPage', page, a); print(page.shape)
