"""The booster shelf under the board and the chest tray that slides out of it: old plum wood with light in its grain,
set in the same amber gold as the top bar. Leaves and blossoms come from blender_kit/shelf_sprigs.py.
SPRIGS.png is that render, graded with finish.grade, darkened to 0.8 and cropped.
python booster_shelf.py OUT_DIR SPRIGS.png"""
import sys, os, numpy as np, cv2; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from painted_ui import *
SPRIG = cv2.imread(sys.argv[2], -1).astype(np.float32) / 255 if len(sys.argv) > 2 else None
PT = 1660 / 430                                     # units of the top bar in one point, so gold is equally thick on both
WOOD = [(0, '12060f'), (.22, '2c0f1f'), (.45, '54202a'), (.66, '86402c'), (.84, 'bd7238'), (1, 'eab066')]
PLUM = [(0, '0f0622'), (.25, '221040'), (.5, '3c1c63'), (.72, '5f3088'), (.9, '8d52b4'), (1, 'c795e0')]      # the same timber, stained violet, inside the tray
def grid(c): yy, xx = np.mgrid[0:c.h, 0:c.w].astype(np.float32) / c.u; return yy, xx
def streaks(c, cx, cy, seed):
    r = np.random.default_rng(seed); return cv2.resize(r.random((int(c.h / c.u / cy) + 4, int(c.w / c.u / cx) + 4)).astype(np.float32), (c.w, c.h), interpolation=cv2.INTER_CUBIC)
def timber(c, m, seed=4, dark=-.05, bevel=26., knots=(), stain=WOOD):
    """Long grain that flows around knots, carved as relief and lit from the upper left. Returns the grain, for the light in it."""
    yy, xx = grid(c); dy = (streaks(c, 420, 150, seed) - .5) * 90
    for kx, ky, kr in knots: q = ((xx - kx) / (kr * 3.2)) ** 2 + ((yy - ky) / kr) ** 2; dy += np.tanh((yy - ky) / (kr * .55)) * -kr * 1.1 * np.exp(-q)
    mx, my = xx * c.u, (yy + dy) * c.u; g = sum(cv2.remap(streaks(c, sx, sy, seed + i), mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT) * a for i, (sx, sy, a) in enumerate(((760, 46, .46), (430, 19, .32), (240, 7.5, .22))))
    d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5) / c.u; t = np.clip(d / bevel, 0, 1); H = blur(g, .8 * c.u) * 22 + np.sqrt(1 - (1 - t) ** 2) * bevel * .8
    gx = cv2.Sobel(H, cv2.CV_32F, 1, 0, ksize=3) / 8 * c.u; gy = cv2.Sobel(H, cv2.CV_32F, 0, 1, ksize=3) / 8 * c.u; nz = 1 / np.sqrt(1 + gx * gx + gy * gy); lit = (gx * .42 + gy * .74) * nz + nz * .52
    tone = .16 + .62 * (g - .28) + .52 * (lit - .52) - dark; col = ramp(np.clip(tone, 0, 1), stain); col += (np.clip(lit - .92, 0, 1) * 1.6)[..., None] * np.array([1, .78, .62], np.float32); col *= 1 + .10 * (c.cloud(seed + 9, 300) - .5)[..., None]
    c.lay(np.clip(col, 0, 1), m); return g, d
def rrect(x0, y0, x1, y1, r): return lambda c: poly(c, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], r)
def fill(c, path): return c.mask(lambda k: (path(k), k.fill()))
def light(c, m, col, a): c.rgb += (1 - c.rgb) * (m * a)[..., None] * hexa(col) * np.minimum(1, c.a)[..., None]
def plate(c, x0, y0, x1, y1):
    """The violet name plate of the top bar."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; p = [(x0 + 40, y0, 24), (x1 - 40, y0, 24), (x1, cy, 18), (x1 - 40, y1, 24), (x0 + 40, y1, 24), (x0, cy, 18)]; path = lambda k: poly(k, p, 24); m = fill(c, path); yy, xx = grid(c); d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5) / c.u
    c.shadow(m, 0, 12, 12, .6, '12040c'); col = ramp(np.clip((yy - y0) / (y1 - y0), 0, 1), [(0, 'a63bb4'), (.35, '8c2a9f'), (1, '5c1478')]) * (1 - .42 * np.exp(-np.maximum(d - 9, 0) / 11))[..., None]; c.lay(np.clip(col, 0, 1), m); c.gold([(path, 19)])
def sprigs(c, x, y, size, flip):
    """A clump of leaves and blossoms, `size` units wide with its middle at x, y."""
    q = SPRIG[:, ::-1] if flip else SPRIG; w = size * c.u; k = w / q.shape[1]; h = q.shape[0] * k; M = np.float32([[k, 0, x * c.u - w / 2], [0, k, y * c.u - h / 2]]); p = np.dstack([q[..., 2::-1] * q[..., 3:], q[..., 3]]); s = cv2.resize(p, None, fx=k, fy=k, interpolation=cv2.INTER_AREA) if k < 1 else p
    M = np.float32([[1, 0, x * c.u - s.shape[1] / 2], [0, 1, y * c.u - s.shape[0] / 2]]) if k < 1 else M; s = cv2.warpAffine(s, M, (c.w, c.h)); a = s[..., 3]; c.shadow(a, 0, 10, 12, .55, '0c0412', inside=None); c.rgb = c.rgb * (1 - a[..., None]) + s[..., :3]; c.a = c.a * (1 - a) + a; return a
def veins(c, inside, seed, rows, x0, x1):
    """Light that runs in the grain, saved apart so it can breathe."""
    r = np.random.default_rng(seed); L = np.zeros((c.h, c.w), np.float32)
    for y in rows:
        n = 9; X = np.linspace(x0, x1, n); Y = y + np.cumsum(r.normal(0, 9, n)) * .6; pts = [(X[0], Y[0])]
        for i in range(n - 1): dx = (X[i + 1] - X[i]) / 3; pts += [(X[i] + dx, Y[i]), (X[i + 1] - dx, Y[i + 1]), (X[i + 1], Y[i + 1])]
        L = np.maximum(L, c.mask(lambda k: (k.set_line_width(r.uniform(2.6, 4.4)), open_curve(pts)(k), k.stroke())) * r.uniform(.6, 1))
    L *= np.clip(c.cloud(seed, 170) * 2.2 - .55, 0, 1) * inside; return L
def save_glow(c, L, name, hot='ffe6b0', far='ff5fb0'):
    a = np.clip(L * .95 + blur(L, 5 * c.u) * 1.5, 0, 1); b = np.clip(blur(L, 17 * c.u) * 2.6, 0, 1) * .8; al = a + b * (1 - a); col = (hexa(hot) * a[..., None] + hexa(far) * (b * (1 - a))[..., None]) / np.maximum(al, 1e-4)[..., None]
    w, h = c.w // SS // 2, c.h // SS // 2; im = cv2.resize(np.dstack([col[..., ::-1] * al[..., None], al]), (w, h), interpolation=cv2.INTER_AREA); im[..., :3] /= np.maximum(im[..., 3:], 1e-4); cv2.imwrite(f'{OUT}/{name}.png', (im.clip(0, 1) * 255 + .5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9]); print(name, w, h)

def shelf(width=440, height=124):
    W, H = width * PT, height * PT; c = Canvas(W, H, 1320 / W); cy = H * .52
    out = [(26, cy - 74, 60), (150, cy - 122, 90), (W / 2, cy - 138, 400), (W - 150, cy - 122, 90), (W - 26, cy - 74, 60), (W - 26, cy + 74, 60), (W - 150, cy + 122, 90), (W / 2, cy + 134, 400), (150, cy + 122, 90), (26, cy + 74, 60)]
    path = lambda k: poly(k, out, 60); m = fill(c, path); c.shadow(m, 0, 20, 20, .62, '0c0314'); g, d = timber(c, m, 4, knots=((W * .30, cy + 20, 26), (W * .715, cy - 30, 30)))
    groove = np.exp(-((d - 40) / 3.2) ** 2); c.rgb *= (1 - .55 * groove * m)[..., None]; light(c, np.exp(-((d - 46) / 2.6) ** 2) * m, 'ffb870', .30)
    c.gold([(path, 26)]); inside = np.clip((d - 50) / 20, 0, 1) * m; L = veins(c, inside, 11, (cy - 62, cy - 30, cy + 2, cy + 34, cy + 64), 60, W - 60)
    leaves = sprigs(c, 92, cy + 66, 300, False) + sprigs(c, W - 92, cy + 66, 300, True); save_glow(c, L * np.clip(1 - leaves, 0, 1), 'BoosterShelfGlow'); c.save('BoosterShelf')

def tray(width=440, height=250):
    W, H = width * PT, height * PT; c = Canvas(W, H, 1320 / W); P = lambda v: v * PT
    path = rrect(P(6), P(16), P(434), P(246), 84); m = fill(c, path); c.shadow(m, 0, 18, 22, .7, '0c0314'); g, d = timber(c, m, 23, -.05, 30, ((W * .13, P(135), 26), (W * .9, P(134), 24))); yy, xx = grid(c); glowall = np.zeros((c.h, c.w), np.float32)
    for y0, y1 in ((30, 128), (142, 240)):
        q = rrect(P(17), P(y0), P(423), P(y1), 62); r = fill(c, q); e = cv2.distanceTransform((r > .5).astype(np.uint8), cv2.DIST_L2, 5) / c.u; t = (yy - P(y0)) / P(y1 - y0)
        timber(c, r, 31 + int(y0), .13, 4, ((W * .24, P(y0 + 30), 30), (W * .74, P(y0 + 56), 34)), PLUM); mid = np.exp(-(((xx - W / 2) / (W * .40)) ** 2 + ((t - .55) / .42) ** 2)) * r; light(c, mid, 'c65cff', .22); edge = np.clip(1 - e / 34, 0, 1) ** 1.6 * r * np.clip(1.25 - t, .25, 1); c.rgb *= (1 - .75 * edge)[..., None]; c.gold([(q, 13)], 2.2); glowall = np.maximum(glowall, r)
    c.gold([(path, 27)]); inside = np.clip((d - 34) / 14, 0, 1) * m * (1 - blur(glowall, 2 * c.u)); L = veins(c, inside, 5, (P(132), P(135), P(138)), P(20), P(420)); save_glow(c, L * np.clip((np.abs(xx - W / 2) - P(80)) / P(10), 0, 1), 'BoosterTrayGlow')
    plate(c, P(150), P(3), P(290), P(29)); plate(c, P(150), P(122), P(290), P(148)); sprigs(c, P(19), P(233), 235, False); sprigs(c, P(421), P(233), 235, True); c.save('BoosterTray')

if __name__ == '__main__': shelf(); tray()
