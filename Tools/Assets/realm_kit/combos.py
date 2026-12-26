"""The two power-gem pairs that have a card of their own: Cross Blast and Color Storm. Emblems and rule pictures, built from the game's own board art."""
import cv2, numpy as np, os, glob, json, math
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../SweetRealms/Assets.xcassets/')
def R(n):
    i = cv2.imread([f for f in glob.glob(A + f'**/{n}.imageset/*.png', recursive=True)][0], -1).astype(np.float32) / 255; i[..., :3] *= i[..., 3:]; return i
def fit(s, w, h=None): k = w / s.shape[1] if h is None else min(w / s.shape[1], h / s.shape[0]); return cv2.resize(s, None, fx=k, fy=k, interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_CUBIC).clip(0, 1)
def lay(d, s, cx, cy, light=0.0, k=1.0):
    h, w = s.shape[:2]; x, y = round(cx - w / 2), round(cy - h / 2); X, Y, X1, Y1 = max(0, x), max(0, y), min(d.shape[1], x + w), min(d.shape[0], y + h)
    s = s[Y - y:Y1 - y, X - x:X1 - x] * k; q = d[Y:Y1, X:X1]
    if light: q[..., :3] = q[..., :3] + s[..., :3] * light; q[..., 3:] = np.maximum(q[..., 3:], (s[..., 3:] * light).clip(0, 1) * (q[..., 3:] if light == 1 else 1)) if d.shape[2] == 4 else q[..., 3:]
    else: q[:] = q * (1 - s[..., 3:]) + s
    np.clip(d, 0, 1, out=d)
def shadow(d, s, cx, cy, r=9, k=.55):
    h, w = s.shape[:2]; m = np.zeros((h + 8 * r, w + 8 * r, 4), np.float32); m[4 * r:4 * r + h, 4 * r:4 * r + w, 3] = s[..., 3]; m = cv2.GaussianBlur(m, (0, 0), r); lay(d, m, cx, cy + r * .5, k=k)
def save(folder, n, i):
    a = i[..., 3:]; o = np.dstack([np.where(a > 1e-3, i[..., :3] / np.maximum(a, 1e-3), 0), a]).clip(0, 1); p = f'{A}{folder}/{n}.imageset'; os.makedirs(p, exist_ok=True)
    cv2.imwrite(f'{p}/{n}.png', (o * 255).round().astype(np.uint8)); json.dump({'images': [{'filename': f'{n}.png', 'idiom': 'universal'}], 'info': {'author': 'xcode', 'version': 1}}, open(f'{p}/Contents.json', 'w'), indent=2)
S = 512
# Cross Blast: arrows all four ways, the Blast Gem, and the Lightning Gem in front of it.
c = np.zeros((S, S, 4), np.float32); row, col = fit(R('LightningRow'), S), fit(R('LightningColumn'), S)
d0 = np.abs(np.mgrid[:S, :S] - S / 2); lo, hi = d0.min(0), d0.max(0); mid = 1 - (((hi >= 158) & (lo < 84)) | ((hi >= 120) & (lo < 34))).astype(np.float32)  # heads and shafts only
for s in (row, col): lay(c, s * (1 - mid[..., None]) * (s[..., 2:3] >= s[..., :1]), S / 2, S / 2)
b, l = fit(R('BoosterBomb'), 330, 330), fit(R('LightningGem'), 188, 188)
shadow(c, b, S / 2, S / 2); lay(c, b, S / 2, S / 2); shadow(c, l, 344, 348, 7); lay(c, l, 344, 348); save('PowerUps', 'ComboCrossBlast', c); cross = c
# Color Storm: the Rainbow Gem and the Color Bomb, turning into each other.
c = np.zeros((S, S, 4), np.float32); s, p = fit(R('SwirlOrb'), 330, 330), fit(R('PrismaticSurge'), 300, 300)
star = R('ChunkStar1')
shadow(c, s, 188, 190); lay(c, s, 188, 190); shadow(c, p, 334, 336, 10, .7); lay(c, p, 334, 336)
for x, y, w in ((404, 112, 86), (460, 176, 50), (106, 398, 86), (58, 330, 50)): t = fit(star, w, w); shadow(c, t, x, y, 5); lay(c, t, x, y)
save('PowerUps', 'ComboColorStorm', c); storm = c
# Rule pictures. An unlit board is put together from the unlit cells of the Star Gem's picture.
base = R('RuleStar'); u = 1008 / 900; P = 73.6 * u; X0, Y0 = 30 * u, 30 * u; G = 475.5 * u
def cell(i, r, q, x0): x, y = round(x0 + q * P), round(Y0 + r * P); n = round(P); return i[y:y + n, x:x + n]
src = [(3, 1), (0, 2), (0, 3), (1, 4), (3, 0), (4, 1), (3, 4), (1, 0)]
board = base.copy(); k = 0
for r, q in ((1, 1), (1, 2), (1, 3), (2, 2), (3, 2), (2, 1), (2, 3), (0, 1)): a, b2 = src[k % len(src)]; k += 1; cell(board, r, q, X0)[:] = cell(base, a, b2, X0)
tile = board[:, :round(425 * u)].copy(); start = round(475 * u); pic0 = base.copy(); pic0[:, :tile.shape[1]] = tile; w = min(tile.shape[1] - 14, 1008 - start - 2)
inner = slice(round(16 * u), round(408 * u)); pic0[:, start + round(16 * u) + 0:start + round(396 * u)] = tile[:, round(16 * u):round(396 * u)]
at = lambda r, q, side=0: ((start if side else 0) + X0 + (q + .5) * P, Y0 + (r + .5) * P)
glow = np.zeros((220, 220, 4), np.float32); yy, xx = np.mgrid[-1:1:220j, -1:1:220j]; g = np.clip(1 - np.hypot(xx, yy), 0, 1) ** 1.8; glow[..., :3] = g[..., None] * np.float32((.62, .85, 1)); glow[..., 3] = g
def lit(d, s, r, q, side=0, k=1.12): x, y = at(r, q, side); lay(d, glow, x, y, 1, .75); lay(d, fit(s, P * k, P * k), x, y)
def beam(d, r=None, q=None):
    n = round(5 * P); t = np.abs(np.linspace(-1, 1, round(P * .9))); core = np.clip(1.15 - t * 2.6, 0, 1); halo = np.clip(1 - t, 0, 1) ** 1.6; m = np.zeros((len(t), n, 4), np.float32); m[..., :3] = (core[:, None, None] * np.float32((.9, 1, 1)) + halo[:, None, None] * np.float32((.25, .62, 1)) * .8); m[..., 3] = halo[:, None]
    f = np.clip(np.minimum(np.arange(n), n - 1 - np.arange(n)) / 14, 0, 1)[None, :, None].astype(np.float32); m *= f
    if r is None: m = m.transpose(1, 0, 2); x, y = at(2, q, 1)
    else: x, y = at(r, 2, 1)
    lay(d, m.astype(np.float32), x, y, 1, .72)
o = pic0.copy(); lit(o, R('LightningRow'), 2, 1.5 - .5, 0, 1.5); lit(o, R('BoosterBomb'), 2, 2.05); [beam(o, r=i) for i in (1, 2, 3)]; [beam(o, q=i) for i in (1, 2, 3)]
x, y = at(2, 2, 1); lay(o, fit(cross, P * 2.3), x, y); save('Rules', 'RuleCrossBlast', o)
o = pic0.copy(); lit(o, R('SwirlOrb'), 2, 1); lit(o, R('PrismaticSurge'), 2, 2.05); spark = R('FXSpark'); hues = [(.5, .3, 1), (.2, .75, 1), (.5, 1, .4), (1, .75, .25), (1, .4, .8)]
x, y = at(2, 2, 1); m = np.zeros(o.shape[:2], np.float32); cv2.rectangle(m, (round(start + 20 * u), round(18 * u)), (round(start + 382 * u), round(405 * u)), 1, -1)
v = np.zeros_like(o); lay(v, fit(R('SurgeVortex'), P * 6.2), x, y); o[..., :3] = np.clip(o[..., :3] + v[..., :3] * m[..., None] * .8, 0, 1)
for r in range(5):
    for q in range(5): X, Y = at(r, q, 1); t = fit(spark, P * 1.35) * np.float32([*hues[(r + q) % 5], 1]); lay(o, t, X, Y, 1, 1.0)
lay(o, fit(storm, P * 2.5), x, y); save('Rules', 'RuleColorStorm', o)
if __name__ == '__main__':
    bg = lambda i: (i[..., :3] + (1 - i[..., 3:]) * np.float32((.35, .16, .24)))
    cv2.imwrite('/tmp/x.jpg', (np.vstack([np.hstack([bg(cross), bg(storm)])[:, :1008], bg(R('RuleCrossBlast')), bg(R('RuleColorStorm'))]) * 255).astype(np.uint8))
