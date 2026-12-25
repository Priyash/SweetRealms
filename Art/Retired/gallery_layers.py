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
wide = cv2.resize(cv2.GaussianBlur(cv2.resize(page, None, fx=.125, fy=.125, interpolation=cv2.INTER_AREA), (0, 0), 7), (W, H), interpolation=cv2.INTER_CUBIC); t = cv2.GaussianBlur(box(im.shape, q(116, 446, 896, 520)), (0, 0), 14)[..., None]; page = page * (1 - t) + wide * t
# no trace of the old lower flowers on the paper
paper = page[int(1310 * k), int(500 * k)]; odd = (np.abs(cv2.GaussianBlur(page, (0, 0), 2) - paper).max(2) > 26).astype(np.uint8); spot = cv2.dilate(odd, np.ones((21, 21), np.uint8)) * box(im.shape, q(84, 1326, 372, 1446), q(640, 1326, 918, 1446)); page = membrane(page, spot, 9)
# gold body by hand-set outline, plants by colour
body = [(38, 470), (30, 440), (32, 372), (60, 320), (120, 286), (206, 270), (214, 258), (216, 236), (300, 216), (330, 208), (306, 120), (318, 98), (382, 96), (388, 66), (450, 58), (478, 34), (520, 22), (562, 40), (574, 62), (640, 66), (694, 118), (676, 176), (668, 212), (780, 226), (800, 246), (800, 281), (820, 283), (834, 262), (890, 236), (940, 280), (940, 330), (950, 366), (972, 400), (980, 440), (962, 474), (962, 560), (962, 1260), (972, 1270), (964, 1330), (930, 1400), (880, 1440), (700, 1470), (650, 1487), (590, 1494), (556, 1506), (512, 1528), (468, 1506), (434, 1494), (374, 1488), (330, 1470), (110, 1440), (66, 1392), (48, 1330), (40, 1250), (40, 560)]
B = outline([(x * k, y * k) for x, y in body], im.shape); hsv = cv2.cvtColor(im.clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV); h_, s2, v2 = [hsv[..., i].astype(int) for i in range(3)]
zone = box(im.shape, q(40, 92, 330, 300), q(660, 92, 976, 380), q(18, 1250, 420, 1531), q(630, 1236, 985, 1531)); dark = box(im.shape, q(0, 1250, 1000, 1531))
pink, green = (h_ > 138) & (h_ < 174) & (s2 > 60) & (v2 > 165), (h_ > 20) & (h_ < 72) & (s2 > 95) & (v2 > np.where(dark > 0, 72, 112)); gold = (h_ > 8) & (h_ < 32) & (s2 > 110) & (v2 > 140)
F = ((pink | green | gold) & (zone > 0)).astype(np.uint8); F = cv2.morphologyEx(F, cv2.MORPH_OPEN, np.ones((7, 7), np.uint8)); F = cv2.morphologyEx(F, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (17, 17)))
n, lab, st, _ = cv2.connectedComponentsWithStats(((F > 0) | (B > .5)).astype(np.uint8)); F = F * (lab == 1 + np.argmax(st[1:, 4])); cs, _ = cv2.findContours(((F > 0) | (B > .5)).astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); solid = np.zeros((H, W), np.uint8); cv2.drawContours(solid, cs, -1, 1, -1)
F = np.clip((cv2.GaussianBlur(solid.astype(np.float32), (0, 0), 3.2) - .52) / .34, 0, 1); a = np.maximum(F * (cv2.GaussianBlur(B, (0, 0), 6) < .98), B) * (F > 0); a = cv2.GaussianBlur(np.minimum(a, 1), (0, 0), .9)
core = (cv2.erode((a > .97).astype(np.uint8), np.ones((7, 7), np.uint8)))[..., None]; small = lambda i, m=cv2.INTER_AREA: cv2.resize(i, None, fx=.5, fy=.5, interpolation=m)
fill = cv2.inpaint(small(page.clip(0, 255).astype(np.uint8)), small(((a > .003) & (core[..., 0] == 0)).astype(np.uint8), cv2.INTER_NEAREST), 4, cv2.INPAINT_TELEA); fill = cv2.resize(fill, (W, H), interpolation=cv2.INTER_CUBIC).astype(np.float32); c_ = cv2.GaussianBlur(core.astype(np.float32), (0, 0), 1.6)[..., None]; page = page * c_ + fill * (1 - c_)
# The picture holds too little of its flowers to restore: they are painted anew, where and how large they were.
from garland import garland, ribbon, rails, books, clasp, Pen, lin, PINK, ROSE, LILAC
OLIVE = ('55720f', '8fae22', 'd6e25a', '2a3a06'); DEEP = ('1f5f12', '3f9a22', '8ed23c', '0f3308')
L = lambda x, y, t, l, w=None, **k: ('leaf', x, y, math.radians(t), dict(L=l, W=w or l * .50, **k)); Fl = lambda x, y, r, t=0, **k: ('flower', x, y, math.radians(t), dict(r=r, **k)); Bd = lambda x, y, t, l, **k: ('bud', x, y, math.radians(t), dict(L=l, **k)); Td = lambda x, y, t, l: ('tendril', x, y, math.radians(t), dict(L=l))
import math
top = [Td(118, 196, 200, 62), Td(290, 140, -70, 46), L(150, 250, 196, 108, G=DEEP), L(170, 262, 168, 128, G=DEEP), L(160, 238, 218, 100), L(190, 240, 178, 112), L(214, 190, -128, 92, G=DEEP), L(262, 196, -62, 96, G=DEEP), L(276, 214, -30, 98), L(300, 226, -58, 84, G=OLIVE), L(176, 206, 236, 88), L(232, 222, 100, 60),
       Bd(318, 222, -72, 74, P=ROSE), Fl(134, 226, 37, 20, P=LILAC, petals=5), Fl(276, 208, 34, 10, P=ROSE, petals=5), Fl(206, 172, 61, -12),
       Td(900, 118, -50, 52), Td(730, 150, -120, 44), L(716, 214, -108, 98, G=DEEP), L(744, 214, -76, 104, G=DEEP), L(760, 218, -48, 100), L(880, 176, -58, 104, G=DEEP), L(896, 190, -28, 100), L(888, 214, 2, 88), L(836, 150, -100, 82, G=DEEP), L(784, 214, -140, 84, G=OLIVE), L(790, 200, 172, 70),
       Bd(922, 176, -38, 66, P=ROSE), Fl(716, 196, 42, 15, P=LILAC, petals=5), Fl(776, 206, 32, 40, P=ROSE, petals=5), Fl(842, 184, 62, 6)]
foot = [L(140, 1424, 12, 92, G=DEEP), L(150, 1452, 6, 84, G=DEEP), L(868, 1424, 170, 92, G=DEEP), L(862, 1452, 174, 84, G=DEEP), L(800, 1440, -176, 84, G=DEEP), L(92, 1392, -148, 74, G=DEEP), L(916, 1396, -30, 72, G=DEEP), L(66, 1352, -112, 100, G=OLIVE), L(58, 1330, -84, 88, G=DEEP), L(84, 1366, -60, 82), L(84, 1440, 118, 66, G=DEEP), L(118, 1452, 62, 74), L(158, 1410, -42, 104, G=DEEP), L(176, 1424, -12, 116), L(170, 1446, 24, 112), L(238, 1446, -40, 92), L(300, 1476, 4, 92, G=OLIVE), L(310, 1466, -24, 84, G=DEEP), L(262, 1484, 34, 50, G=DEEP), Td(226, 1412, -60, 48), Fl(196, 1444, 31, 30, P=LILAC, petals=5), Fl(287, 1462, 45, 14, P=ROSE), Fl(102, 1402, 63, -10),
        L(950, 1352, -70, 100, G=OLIVE), L(956, 1330, -98, 86, G=DEEP), L(924, 1366, -120, 84), L(936, 1452, 58, 70, G=DEEP), L(880, 1462, 128, 66), L(850, 1412, -138, 104, G=DEEP), L(836, 1432, -168, 112), L(840, 1452, 158, 104), L(690, 1472, 176, 92, G=OLIVE), L(690, 1462, -154, 84, G=DEEP), L(742, 1484, 140, 50, G=DEEP), L(752, 1444, -118, 84), Td(792, 1410, -118, 46), Fl(812, 1448, 31, 0, P=LILAC, petals=5), Fl(716, 1452, 46, 20, P=ROSE), Fl(902, 1412, 63, 14)]
gold_box = np.maximum(B, F * box(im.shape, q(0, 300, 1000, 1240))); a = cv2.GaussianBlur(np.where(np.mgrid[:H, :W][0] < 300 * k, B, np.minimum(np.maximum(B, a * (np.mgrid[:H, :W][0] < 1240 * k)), 1)).astype(np.float32), (0, 0), .8)
Y_ = np.mgrid[:H, :W][0] / k; a = np.where(Y_ < 214, 0, np.where((Y_ > 1440) & (np.abs(np.mgrid[:H, :W][1] / k - 511) < 175), np.minimum(a, outline([(x * k, y * k) for x, y in ((330, 1430), (700, 1430), (700, 1470), (560, 1480), (511, 1500), (460, 1480), (330, 1470))], im.shape)), a)).astype(np.float32)
over = lambda t, b: t + b * (1 - t[..., 3:]); crisp = page + (page - cv2.GaussianBlur(page, (0, 0), 2.2)) * .55; P_ = np.dstack([(crisp / 255).clip(0, 1) * a[..., None], a])
def cast(t, b, r=6, dy=6, al=.45): s_ = np.roll(cv2.GaussianBlur(t[..., 3], (0, 0), r * k), int(dy * k), 0) * al; b = b.copy(); b[..., :3] *= 1 - s_[..., None]; return over(t, b)
x_ = cv2.imread(os.environ.get('CLOSE', os.path.join(here, '../../../Art/Masters/Shop/GalleryClose.png')), -1).astype(np.float32) / 255; x_[..., :3] *= x_[..., 3:]; n_ = round(164 * k); x_ = cv2.resize(x_, (n_, n_), interpolation=cv2.INTER_AREA); X_ = np.zeros((H, W, 4), np.float32); cx, cy = round(892 * k - n_ / 2), round(292 * k - n_ / 2); X_[cy:cy + n_, cx:cx + n_] = x_
whole = over(P_, garland((H, W), k, top)); whole = cast(books((H, W), k), whole, 4, 3, .4); whole = over(rails((H, W), k), whole); whole = cast(clasp((H, W), k), whole, 4, 4, .4); whole = cast(ribbon((H, W), k), whole); whole = cast(X_, whole, 5, 5, .5); whole = over(garland((H, W), k, foot), whole)
save('GalleryPage', whole[..., :3] / np.maximum(whole[..., 3:], 1e-3) * 255, whole[..., 3]); print(whole.shape)
from garland import icon
for n, kind in (('GalleryBloom', 'bloom'), ('GalleryStar', 'star')): i = icon(kind); f, a_, _ = trim(i[..., :3] / np.maximum(i[..., 3:], 1e-3) * 255, i[..., 3]); save(n, f, a_)
