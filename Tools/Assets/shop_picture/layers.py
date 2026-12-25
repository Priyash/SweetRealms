"""Separates the restored shop picture into the layers that ShopView draws, and takes the painted words out.
python layers.py FULL.png OUT_DIR       FULL.png is the owner's picture, restored to 1848 x 3112 by restore.py
Every position below is in that picture's own pixels; ShopView uses the same grid."""
import cv2, sys, os, numpy as np
full = cv2.imread(sys.argv[1])[..., :3].astype(np.float32); out = sys.argv[2]; os.makedirs(out, exist_ok=True); HH, WW = full.shape[:2]

def membrane(im, mask, band=16):
    """Smoothest surface over the mask, led only by the thin band of pixels that surrounds it."""
    m = (mask > .5).astype(np.uint8); ring = (cv2.dilate(m, np.ones((2 * band + 1,) * 2, np.uint8)) - m).astype(np.float32); ys, xs = np.where(ring + m > 0); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    c, w = im[y0:y1, x0:x1] * ring[y0:y1, x0:x1, None], ring[y0:y1, x0:x1]; levels = [(c, w)]
    while min(levels[-1][1].shape) > 6: c, w = levels[-1]; size = ((w.shape[1] + 1) // 2, (w.shape[0] + 1) // 2); levels.append((cv2.resize(c, size, interpolation=cv2.INTER_AREA), cv2.resize(w, size, interpolation=cv2.INTER_AREA)))
    c, w = levels[-1]; est = np.repeat(np.repeat((c.sum((0, 1)) / w.sum())[None, None], w.shape[0], 0), w.shape[1], 1).astype(np.float32)
    for c, w in levels[::-1]:
        est = cv2.resize(est, (w.shape[1], w.shape[0]), interpolation=cv2.INTER_LINEAR); known = w > .25; col = c / np.maximum(w[..., None], 1e-3); n = 400 if w.size < 4e3 else 160 if w.size < 6e4 else 50
        for _ in range(n): est[known] = col[known]; est = cv2.blur(est, (3, 3), borderType=cv2.BORDER_REPLICATE)
    o = im.copy(); soft = cv2.GaussianBlur(cv2.dilate(m, np.ones((5, 5), np.uint8)).astype(np.float32), (0, 0), 2)[y0:y1, x0:x1, None]; o[y0:y1, x0:x1] = est * soft + o[y0:y1, x0:x1] * (1 - soft); return o
def outline(points, shape, shrink=0):
    """A smooth, antialiased shape through hand-set points."""
    P = np.float32(points); n = len(P); q = []
    for i in range(n):
        a, b, c, d = P[i - 1], P[i], P[(i + 1) % n], P[(i + 2) % n]
        for t in np.linspace(0, 1, 12, endpoint=False): q.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    m = np.zeros((shape[0] * 4, shape[1] * 4), np.uint8); cv2.fillPoly(m, [np.int32(np.array(q) * 4)], 255); m = cv2.erode(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (8 * shrink + 1,) * 2)) if shrink else m
    return cv2.resize(m, (shape[1], shape[0]), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
def box(shape, *rs, grow=0):
    m = np.zeros(shape[:2], np.float32)
    for x0, y0, x1, y1 in rs: m[max(0, y0 - grow):y1 + grow, max(0, x0 - grow):x1 + grow] = 1
    return m
def crop(im, r): x0, y0, x1, y1 = r; return im[y0:y1, x0:x1].copy()
def rounded(h, w, r, inset=0, ss=4):
    m = np.zeros((h * ss, w * ss), np.uint8); a, b, c, d, q = int(inset * ss), int(inset * ss), int((w - inset) * ss) - 1, int((h - inset) * ss) - 1, int(r * ss)
    cv2.rectangle(m, (a + q, b), (c - q, d), 255, -1); cv2.rectangle(m, (a, b + q), (c, d - q), 255, -1); [cv2.circle(m, (x, y), q, 255, -1) for x in (a + q, c - q) for y in (b + q, d - q)]
    return cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
def save(name, bgr, a=None):
    o = bgr.clip(0, 255); o = np.dstack([o, a * 255]) if a is not None else o; cv2.imwrite(f'{out}/{name}.png', (o + .5).clip(0, 255).astype(np.uint8))
def matte(im, bg, lo=10, hi=46, keep=1, close=9, skip=None):
    """Cut-out against a known smooth background: opacity from the difference, colour freed from what shone through."""
    d = np.abs(im - bg).max(2); d = d if skip is None else d * (1 - skip); a = np.clip((cv2.GaussianBlur(d, (0, 0), .8) - lo) / (hi - lo), 0, 1); core = cv2.morphologyEx((a > .5).astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (close, close)))
    n, lab, st, _ = cv2.connectedComponentsWithStats(core); big = np.argsort(-st[1:, 4])[:keep] + 1; core = np.isin(lab, big).astype(np.uint8); cs, _ = cv2.findContours(core, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); solid = np.zeros_like(core); cv2.drawContours(solid, cs, -1, 1, -1)
    near = cv2.GaussianBlur(cv2.dilate(solid, np.ones((15, 15), np.uint8)).astype(np.float32), (0, 0), 3); inner = cv2.GaussianBlur(cv2.erode(solid, np.ones((3, 3), np.uint8)).astype(np.float32), (0, 0), 1.0); a = np.maximum(a * near, inner); A = np.maximum(a, .04)[..., None]; f = np.where(a[..., None] > .97, im, (im - bg * (1 - a[..., None])) / A); return f.clip(0, 255), a
def trim(f, a, pad=4): ys, xs = np.where(a > .03); y0, y1, x0, x1 = max(0, ys.min() - pad), ys.max() + 1 + pad, max(0, xs.min() - pad), xs.max() + 1 + pad; return f[y0:y1, x0:x1], a[y0:y1, x0:x1], (x0, y0)
where = {}

# ---------------------------------------------------------------- the offer card
H = (62, 958, 1806, 1960); hero = crop(full, H); rel = lambda r: (r[0] - H[0], r[1] - H[1], r[2] - H[0], r[3] - H[1])
words = [rel(r) for r in ((930, 1052, 1640, 1200), (915, 1196, 1668, 1384), (905, 1392, 1672, 1652), (698, 1680, 1462, 1888))]
clean = hero
for q in words: clean = membrane(clean, box(hero.shape, q), 10)
area = np.maximum(box(hero.shape, rel((916, 1062, 1690, 1884))), box(hero.shape, rel((706, 1690, 1480, 1884)))); soft = cv2.GaussianBlur(cv2.erode(area, np.ones((41, 41), np.uint8)), (0, 0), 14)[..., None]; clean = clean * (1 - soft) + cv2.GaussianBlur(clean, (0, 0), 42) * soft
h, w = hero.shape[:2]; edge = rounded(h, w, 150, 6)
# the card stands in front of the stall: follow its gold rim exactly
hsv = cv2.cvtColor(hero.clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV); save('ShopOffer', clean, edge); half = w // 2; blank = clean.copy(); blank[:, :half] = clean[:, w - half:][:, ::-1]; soft = np.exp(-((np.arange(w) - half) / 150.) ** 2)[None, :, None] * cv2.GaussianBlur(box(hero.shape, (150, 110, w - 150, h - 110)), (0, 0), 30)[..., None]; blank = blank * (1 - soft) + cv2.GaussianBlur(blank, (0, 0), 60) * soft
save('ShopOfferPlain', blank, edge)
R = rel((915, 1196, 1668, 1384)); rib, bg = crop(hero, R), crop(clean, R); f, a = matte(rib, bg, 40, 84, 1, 15); a = a * np.clip((rib[..., 2] - rib[..., 0] - 10) / 40, 0, 1); a = np.maximum(a, cv2.GaussianBlur(box(rib.shape, (165, 34, 590, 116)), (0, 0), 1)); t = box(rib.shape, (175, 22, 580, 128)); f = membrane(f, t); f, a, at = trim(f, a); save('ShopDealRibbon', f, a); where['ribbon'] = (R[0] + at[0] + f.shape[1] / 2, R[1] + at[1] + f.shape[0] / 2, f.shape[1])
k = 2.567; o = (905, 1392); pts = [(47, 180), (70, 122), (120, 84), (188, 75), (250, 92), (285, 128), (312, 94), (370, 77), (440, 92), (494, 132), (518, 190), (508, 260), (470, 330), (410, 395), (340, 450), (264, 500), (205, 425), (125, 352), (68, 270)]
q = crop(full, (o[0], o[1], o[0] + 230, o[1] + 215)); a = outline([(x / k, y / k) for x, y in pts], q.shape, 1); hid = box(q.shape, (88, 150, 230, 215)); tip = np.median(q[138:149, 60:140].reshape(-1, 3), 0); t = np.clip((np.arange(q.shape[0]) - 146) / 60, 0, 1)[:, None, None]; m_ = cv2.GaussianBlur(hid, (0, 0), 4)[..., None]; q = q * (1 - m_) + (tip[None, None] * (1 - .30 * t)) * m_; f, a, at = trim(q, a); save('ShopEndlessHeart', f, a); where['heart'] = (o[0] + at[0] + f.shape[1] / 2, o[1] + at[1] + f.shape[0] / 2, f.shape[1])
r = rel((1420, 1385, 1660, 1632)); q, bg = crop(hero, r), crop(clean, r); f, a = matte(q, bg, 40, 80, 1, 5, box(q.shape, (118, 166, 240, 247))); f, a, at = trim(f, a); save('ShopMallet', f, a); where['mallet'] = (1420 + at[0] + f.shape[1] / 2, 1385 + at[1] + f.shape[0] / 2, f.shape[1])
# the diamond and the coin, for the whole game
k = 3.167; pts = [(31, 248), (70, 172), (122, 98), (172, 54), (245, 47), (370, 47), (438, 62), (500, 112), (552, 178), (592, 252), (520, 340), (440, 420), (365, 498), (311, 550), (252, 490), (172, 402), (92, 322)]
q = crop(full, (1268, 92, 1476, 300)); a = outline([(x / k + 7, y / k + 8) for x, y in pts], q.shape, 1); f, a, at = trim(q, a); save('CurrencyDiamond', f, a)
pts = [(49, 230), (62, 178), (100, 120), (160, 76), (230, 47), (310, 40), (380, 52), (440, 86), (500, 142), (534, 210), (544, 290), (534, 370), (500, 440), (450, 498), (390, 538), (310, 548), (240, 533), (170, 488), (102, 420), (64, 350), (49, 290)]
q = crop(full, (683, 92, 883, 300)); a = outline([(x / k + 7, y / k + 8) for x, y in pts], q.shape, 1); face = np.zeros(q.shape[:2], np.float32); c = (7 + 290 / k, 8 + 262 / k); cv2.ellipse(face, (int(c[0]), int(c[1])), (42, 46), 0, 0, 360, 1, -1); q = membrane(q, face, 5)
S = 8; big = cv2.resize(q, None, fx=S, fy=S, interpolation=cv2.INTER_CUBIC); star = lambda R, dx=0, dy=0: np.int32([((c[0] + dx + R * (1 if i % 2 == 0 else .52) * np.sin(np.pi * i / 5)) * S, (c[1] + dy - R * (1 if i % 2 == 0 else .52) * np.cos(np.pi * i / 5)) * S) for i in range(10)])
def paint(p, top, foot, soft, grow=0):
    m = np.zeros(big.shape[:2], np.uint8); cv2.fillPoly(m, [p], 255); m = cv2.dilate(cv2.erode(m, np.ones((1, 1), np.uint8)), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * grow + 1,) * 2)) if grow else m; m = cv2.GaussianBlur(m, (0, 0), soft)[..., None] / 255.; t = np.clip((np.mgrid[0:big.shape[0], 0:1][0][..., None] / S - c[1] + 34) / 68, 0, 1); big[:] = big * (1 - m) + (np.float32(top[::-1]) * (1 - t) + np.float32(foot[::-1]) * t) * m
paint(star(31, 1.5, 3), (166, 84, 8), (150, 70, 4), 5, 16); paint(star(31), (255, 236, 128), (250, 176, 34), 2, 16); paint(star(23, -.5, -1), (255, 250, 190), (255, 208, 66), 5, 10)
q = cv2.resize(big, (q.shape[1], q.shape[0]), interpolation=cv2.INTER_AREA); f, a, at = trim(q, a); save('CurrencyCoin', f, a)
q = crop(full, (1118, 122, 1258, 262)); m = np.zeros((140 * 4, 140 * 4), np.uint8); cv2.ellipse(m, (int(70.5 * 4), int(70 * 4)), (int(61.5 * 4), int(62.5 * 4)), 0, 0, 360, 255, -1); save('ShopPlus', q, cv2.resize(m, (140, 140), interpolation=cv2.INTER_AREA).astype(np.float32) / 255)
# ---------------------------------------------------------------- green buttons
for n, r, t in (('ShopPillWide', (704, 1684, 1456, 1892), (190, 34, 580, 158)), ('ShopPill', (694, 2628, 1180, 2802), (84, 30, 400, 132))):
    q = crop(full, r); q = membrane(q, box(q.shape, t)); h_, w_ = q.shape[:2]; a = rounded(h_, w_, (h_ - 18) / 2 - 1, 8); save(n, q, a)
# ---------------------------------------------------------------- product cards
cards = dict(coins=((74, 1986, 642, 2862), (118, 2030, 604, 2362)), gems=((650, 1986, 1210, 2862), (712, 2028, 1160, 2362)), royal=((1220, 1986, 1782, 2862), (1286, 1986, 1734, 2362)))
g = crop(full, cards['gems'][0]); h, w = g.shape[:2]; body = membrane(g, box(g.shape, (44, 34, w - 28, h - 58)) * (rounded(h, w, 84, 26) > .98), 10); save('ShopCard', body, rounded(h, w, 92, 6))
for k, (r, p) in cards.items():
    q = crop(full, r); m = box(q.shape, (44, 34, q.shape[1] - 28, 820)); bg = membrane(q, m, 10)
    if k == 'royal':   # the crown reaches over the edge of its card
        ref = membrane(g, box(g.shape, (48, 46, w - 48, h - 58))); ref = cv2.resize(ref, (q.shape[1], q.shape[0])); bg[:60] = ref[:60]
    b = (p[0] - r[0], max(0, p[1] - r[1]), p[2] - r[0], p[3] - r[1]); f, a = matte(crop(q, b), crop(bg, b), 26, 62, 1, 21)
    if k == 'royal': a[:16][f[:16].max(2) < 120] = 0
    pale = cv2.cvtColor(f.clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV)[..., 1] < 92; a[:18][pale[:18]] = 0
    f, a, at = trim(f, a); save({'coins': 'ShopCoinHeap', 'gems': 'ShopGemBox', 'royal': 'ShopCrownChest'}[k], f, a); where[k] = (r[0] + b[0] + at[0] + f.shape[1] / 2, r[1] + b[1] + at[1] + f.shape[0] / 2, f.shape[1], f.shape[0])
# ---------------------------------------------------------------- tab icons
for n, c, r in (('ShopTabStar', (186, 660, 560, 905), (296, 666, 462, 826)), ('ShopTabHeart', (604, 660, 920, 905), (676, 676, 842, 826)), ('ShopTabRockets', (982, 660, 1296, 905), (1056, 668, 1226, 818)), ('ShopTabGift', (1362, 650, 1680, 905), (1440, 652, 1612, 824))):
    q = crop(full, c); bg = membrane(q, box(q.shape, (r[0] - c[0], r[1] - c[1], r[2] - c[0], 890 - c[1]))); b = (r[0] - c[0], r[1] - c[1], r[2] - c[0], r[3] - c[1]); f, a = matte(crop(q, b), crop(bg, b), *((52, 110) if n == 'ShopTabStar' else (26, 70))); f, a, at = trim(f, a); save(n, f, a); where[n] = (r[0] + at[0] + f.shape[1] / 2, r[1] + at[1] + f.shape[0] / 2, f.shape[1], f.shape[0])

# ---------------------------------------------------------------- tab cells, from the picture's own colours
def cell(name, box_, cols, on):
    x0, y0, x1, y1 = box_; h, w = y1 - y0, x1 - x0; prof = np.median(full[y0:y1, cols[0]:cols[1]], 1); prof = cv2.GaussianBlur(prof.astype(np.float32).reshape(-1, 1, 3), (1, 0) if False else (1, 41), 0).reshape(-1, 3); im = np.repeat(prof[:, None], w, 1)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); side = np.clip(np.abs(x / w * 2 - 1), 0, 1)[..., None] ** 3; im = im * (1 - .16 * side); A = rounded(h, w, 66, 3); inner = rounded(h, w, 58, 13 if on else 8); rim = np.clip(A - inner, 0, 1)[..., None]
    if on: t = (y / h)[..., None]; gold = np.float32((120, 214, 255)) * (1 - t) + np.float32((70, 160, 246)) * t; im = im * (1 - rim) + gold * rim; halo = np.clip(cv2.GaussianBlur(rim, (0, 0), 7), 0, 1)[..., None] * inner[..., None]; im = 255 - (255 - im) * (1 - halo * .55 * np.float32((190, 200, 255)) / 255)
    else: im = im * (1 - rim * .8) + np.float32((176, 74, 158)) * rim * .8
    lit = np.exp(-((y - 26) / 16) ** 2)[..., None] * inner[..., None] * .16; im = 255 - (255 - im) * (1 - lit); save(name, im, A)
cell('ShopTabCellOn', (175, 650, 573, 921), (205, 280), True); cell('ShopTabCell', (588, 650, 935, 921), (616, 664), False)

# ---------------------------------------------------------------- the scene, empty
z = full.copy(); z[:, :10] = z[:, 10:11]; z[:26] = z[26:52][::-1]; z = membrane(z, box(z.shape, (690, 100, 1838, 290)), 22)
corner = np.zeros(z.shape[:2], np.uint8); cv2.fillPoly(corner, [np.int32([(1848, 3020), (1848, 3112), (1752, 3112), (1800, 3090), (1830, 3060)])], 255); z = cv2.inpaint(z.clip(0, 255).astype(np.uint8), corner, 9, cv2.INPAINT_TELEA).astype(np.float32); z[3106:] = z[3105:3106]
z = membrane(z, box(z.shape, (750, 380, 1140, 549)), 6)   # the sign without its word
stops = [(y, np.median(full[y - 5:y + 5, a:b].reshape(-1, 3), 0)) for y, a, b in ((700, 938, 962), (800, 938, 962), (900, 938, 962), (1974, 300, 1500), (2100, 640, 650), (2300, 640, 650), (2500, 640, 650), (2700, 640, 650), (2850, 640, 650), (2874, 300, 1500))]
Y = np.arange(HH); col = np.stack([np.interp(Y, [q[0] for q in stops], [q[1][c] for q in stops]) for c in range(3)], 1).astype(np.float32); col = cv2.GaussianBlur(col.reshape(-1, 1, 3), (1, 161), 0).reshape(-1, 1, 3); x = np.linspace(-1, 1, WW, dtype=np.float32)[None, :, None]; room = col * (1.10 - .26 * x ** 2)
m = np.zeros((HH, WW), np.float32); m[646:2878, 112:1762] = 1; m = cv2.GaussianBlur(m, (0, 0), 2.5)[..., None]; m[:646] = 0; z = z * (1 - m) + room * m
for a, b in ((56, 120), (1754, 1816)):   # the gold posts run on behind the cards, down to the path
    strip = np.median(full[905:945, a:b], 0); yy = np.arange(945, 2884); shade = (1 + .05 * np.sin(yy / 140.) + .03 * np.sin(yy / 47.))[:, None, None]; fade = np.clip((yy - 945) / 14, 0, 1)[:, None, None]; z[945:2884, a:b] = z[945:2884, a:b] * (1 - fade) + strip[None] * shade * fade
z = z.clip(0, 255); up, down = 420, 780
def beyond(edge, n, first):
    """The painting goes on past its edge: mirrored, softer and darker with distance."""
    idx = np.abs((np.arange(n) + 1) % (2 * len(edge) - 2)); idx = np.where(idx >= len(edge), 2 * len(edge) - 2 - idx, idx); o = (edge if first else edge[::-1])[idx].astype(np.float32); t = np.arange(n) / n
    big = [cv2.GaussianBlur(cv2.copyMakeBorder(o, 200, 200, 200, 200, cv2.BORDER_REFLECT_101), (0, 0), q)[200:-200, 200:-200] if q else o for q in (0, 6, 16, 40)]; w = np.clip(t * (9 if first else 11), 0, 2.999); r_ = o.copy()
    for i in range(3): k_ = (w >= i) & (w < i + 1); u = (w - i)[k_][:, None, None]; r_[k_] = big[i][k_] * (1 - u) + big[i + 1][k_] * u
    d = np.clip(t * 1.5, 0, 1)[:, None, None] * (.10 if first else .62); r_ = r_ * (1 - d) + np.float32((74, 26, 48)) * d; return r_[::-1] if first else r_
scene = np.vstack([beyond(z[:330], up, True), z, beyond(z[2896:], down, False)]); cv2.imwrite(f'{out}/ShopScene.jpg', scene.clip(0, 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 94]); print('scene', scene.shape)
print({k: tuple(round(float(q)) for q in v) for k, v in where.items()})
