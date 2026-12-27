"""The light of the owner's effects sheet, painted by formula: the beam, the rainbow whirl, the heart of light and the
golden burst. Also three pictures finished from cut ones: the Color Bomb from its model, the hammer's gold foot and
the butterfly swarm. python lights.py color_bomb_2048.rgba"""
import numpy as np, cv2, os, sys, json, glob
X = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../SweetRealms/Assets.xcassets')); rng = np.random.default_rng(11)
def save(n, i, folder='PowerUps'):
    d = (glob.glob(f'{X}/*/{n}.imageset') or [f'{X}/{folder}/{n}.imageset'])[0]; os.makedirs(d, exist_ok=True); [os.remove(f) for f in glob.glob(d + '/*')]
    cv2.imwrite(f'{d}/{n}.png', i, [cv2.IMWRITE_PNG_COMPRESSION, 9]); json.dump({'images': [{'idiom': 'universal', 'filename': n + '.png'}], 'info': {'author': 'xcode', 'version': 1}}, open(d + '/Contents.json', 'w'), indent=2); print(n, i.shape)
def light(n, rgb):
    """Light on black becomes a picture with alpha, for any ground."""
    a = rgb.max(2).clip(0, 1); c = rgb / np.maximum(a, 1e-4)[..., None]; save(n, np.dstack([c[..., ::-1], a]).clip(0, 1).__mul__(255).round().astype(np.uint8))
g = lambda v, m, s: np.exp(-((v - m) / s) ** 2)
hue = lambda h: np.stack([np.clip(np.abs(np.mod(h * 6 + k, 6) - 3) - 1, 0, 1) for k in (0, 4, 2)], -1)
C = lambda *c: np.array(c, np.float32)
white, gold, orange, pink, violet = C(1, 1, .96), C(1, .80, .26), C(1, .48, .10), C(1, .30, .78), C(.60, .24, 1)
def smooth(n, w, s): o = cv2.GaussianBlur(rng.normal(size=(n, w)).astype(np.float32), (0, 0), s); return o / np.abs(o).max()
# The beam: white heart, gold, then pink and violet, with threads of lightning running through the glow. Left to right.
H, W = 320, 1200; y = ((np.arange(H) + .5) / H * 2 - 1)[:, None]; x = np.arange(W)[None] / W; wob = smooth(1, W, 60) * .02
o = np.zeros((H, W, 3), np.float32); q = y - wob
for c, s, k in ((white, .055, 1.5), (gold, .17, 1.25), (orange, .24, .30), (pink, .36, .34), (violet, .54, .42)): o += g(q, 0, s)[..., None] * c * k
for j in range(9):
    path = np.cumsum(rng.normal(size=W)); path = cv2.GaussianBlur(path[None].astype(np.float32), (0, 0), 5)[0]; path -= np.linspace(path[0], path[-1], W); path = path / np.abs(path).max() * rng.uniform(.16, .46)
    o += g(y, path[None], .014)[..., None] * (white * .5 + (gold, pink, violet)[j % 3] * .5) * .75 + g(y, path[None], .05)[..., None] * (gold, gold, pink)[j % 3] * .22
for _ in range(170): a, b, s = rng.uniform(0, W), H / 2 + rng.normal() * H * .20, rng.uniform(1, 3.2); X0, Y0 = np.meshgrid(np.arange(W) - a, np.arange(H) - b); o += np.exp(-(X0 ** 2 + Y0 ** 2) / (2 * s * s))[..., None] * (white, gold, pink)[rng.integers(3)] * .9
o *= (np.clip((1 - np.abs(y)) / .30, 0, 1) ** 1.3 * np.clip(x / .02, 0, 1) * np.clip((1 - x) / .02, 0, 1))[..., None]; light('BloomBeam', o)
# The whirl: seven bands of colour, wound towards a white heart, with bright edges, streaks and dust.
S = 1024; yy, xx = np.mgrid[0:S, 0:S]; u, v = (xx + .5) / S * 2 - 1, 1 - (yy + .5) / S * 2; r = np.hypot(u, v); t = np.arctan2(v, u); w = t / (2 * np.pi) + .62 * np.log(r + .06) 
n1 = np.zeros_like(r)
for f, k in ((2, .6), (5, .5), (11, .45), (23, .4), (41, .30)): n1 += k * np.sin(2 * np.pi * (w * f) + rng.uniform(0, 6) + 3 * r)
arms = .5 + .5 * np.cos(2 * np.pi * w * 7); band = hue(np.mod(np.round(w * 7) / 7 + .30 * (w * 7 - np.round(w * 7)) / 7 + .012 * n1, 1)); band = band * .92 + .08; body = (.30 + .70 * arms ** 1.2) * (.72 + .22 * n1); o = band * body[..., None] * 1.25
edge = np.clip(np.cos(2 * np.pi * w * 7 + .8), 0, 1) ** 16 + .7 * np.clip(np.sin(2 * np.pi * w * 21 + 2), 0, 1) ** 26; o += edge[..., None] * (white * .75 + band * .3) * .62
o = o * np.clip((1 - r) / .34, 0, 1)[..., None] ** 1.15 + g(r, 0, .10)[..., None] * white * 1.5 + g(r, 0, .26)[..., None] * C(1, .82, 1) * .35
for _ in range(420):
    a, b = rng.uniform(0, 2 * np.pi), rng.uniform(.12, .95); cx, cy, s = (1 + b * np.cos(a)) * S / 2, (1 - b * np.sin(a)) * S / 2, rng.uniform(.8, 2.8); x0, y0 = int(cx), int(cy); m = 12
    sl = (slice(max(0, y0 - m), y0 + m), slice(max(0, x0 - m), x0 + m)); o[sl] += (np.exp(-((xx[sl] - cx) ** 2 + (yy[sl] - cy) ** 2) / (2 * s * s)) * (1.2 - b))[..., None] * white * 1.3
light('BloomSwirl', o)
# The heart of light: a golden line round a rosy glow, with rays.
p = np.linspace(0, 2 * np.pi, 720); hx, hy = np.sin(p) ** 3, (13 * np.cos(p) - 5 * np.cos(2 * p) - 2 * np.cos(3 * p) - np.cos(4 * p)) / 16; pts = np.int32(np.stack([(1 + hx * .56) * S / 2, (1 - (hy * .56 + .06)) * S / 2], 1) * 16)
m = np.zeros((S, S), np.uint8); cv2.fillPoly(m, [pts], 255, cv2.LINE_AA, 4); inn = cv2.distanceTransform((m > 127).astype(np.uint8), cv2.DIST_L2, 5) / S * 2; out = cv2.distanceTransform((m <= 127).astype(np.uint8), cv2.DIST_L2, 5) / S * 2; d = np.where(m > 127, -inn, out)
rays = np.zeros_like(r)
for _ in range(64): a = rng.uniform(-np.pi, np.pi); rays += np.exp(-(np.angle(np.exp(1j * (t - a))) / rng.uniform(.008, .045)) ** 2) * rng.uniform(.25, 1)
rays = rays / rays.max() * np.clip(1 - r, 0, 1) ** 1.1 * np.clip(d / .05, 0, 1)
o = g(d, 0, .012)[..., None] * white * 1.7 + g(d, 0, .040)[..., None] * gold * 1.2 + g(d, 0, .11)[..., None] * orange * .55 + (np.exp(-np.maximum(d, 0) / .16) * (d > 0))[..., None] * pink * .42 + (d < 0)[..., None] * (pink * .30 + white * .10) + rays[..., None] * (gold * .7 + white * .3) * 1.3
pts = np.int32(np.stack([(1 + hx * .33) * S / 2, (1 - (hy * .33 + .055)) * S / 2], 1) * 16); m2 = np.zeros((S, S), np.uint8); cv2.fillPoly(m2, [pts], 255, cv2.LINE_AA, 4); e = np.where(m2 > 127, cv2.distanceTransform((m2 > 127).astype(np.uint8), cv2.DIST_L2, 5), cv2.distanceTransform((m2 <= 127).astype(np.uint8), cv2.DIST_L2, 5)) / S * 2
o += g(e, 0, .010)[..., None] * (pink * .5 + white * .5) * 1.1 + g(e, 0, .06)[..., None] * pink * .55 + (m2 > 127)[..., None] * pink * .28   # its picture is no longer used: LightFlow.swift draws it with running light
# The burst: a white star in gold, orange at the rim, sparks on the rays.
rays = np.zeros_like(r)
for _ in range(90): a = rng.uniform(-np.pi, np.pi); l = rng.uniform(.45, 1); rays += np.exp(-(np.angle(np.exp(1j * (t - a))) / rng.uniform(.008, .05)) ** 2) * np.clip((l - r) / l, 0, 1)
rays /= rays.max(); cross = (g(u, 0, .012 + .02 * (1 - np.abs(v))) * np.clip(1 - np.abs(v), 0, 1) ** 1.2 + g(v, 0, .012 + .02 * (1 - np.abs(u))) * np.clip(1 - np.abs(u), 0, 1) ** 1.2)
o = g(r, 0, .12)[..., None] * white * 1.6 + g(r, 0, .36)[..., None] * gold * 1.15 + g(r, 0, .60)[..., None] * orange * .62 + g(r, .55, .30)[..., None] * pink * .16 + (rays ** .8)[..., None] * (gold * .75 + white * .35) * 1.5 + cross[..., None] * (white * .8 + gold * .3) * 1.1
light('BloomBurst', o * np.clip((1 - r) / .15, 0, 1)[..., None])
# The Color Bomb from its model.
b = np.fromfile(sys.argv[1], np.uint8).reshape(2048, 2048, 4); b = cv2.cvtColor(b, cv2.COLOR_RGBA2BGRA)
def half(i, k): p = i.astype(np.float32); p[..., :3] *= p[..., 3:] / 255; p = cv2.resize(p, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); p[..., :3] = np.where(p[..., 3:] > .5, p[..., :3] / np.maximum(p[..., 3:], .5) * 255, 0); return p.clip(0, 255).round().astype(np.uint8)
save('PrismaticSurge', half(b, .5)[40:984, 40:984])
def pre(n): p = cv2.imread(glob.glob(f'{X}/*/{n}.imageset/*.png')[0], -1).astype(np.float32); p[..., :3] *= p[..., 3:] / 255; return p
def post(p): p = p.copy(); p[..., :3] = np.where(p[..., 3:] > .5, p[..., :3] / np.maximum(p[..., 3:], .5) * 255, 0); return p.clip(0, 255).round().astype(np.uint8)
# The swarm: one jewelled butterfly in front, two behind.
f = pre('ButterflyJewel'); T = 640; o = np.zeros((T, T, 4), np.float32)
def lay(i, cx, cy, s, turn):
    k = s / max(i.shape[:2]); M = cv2.getRotationMatrix2D((i.shape[1] / 2, i.shape[0] / 2), turn, k); M[0, 2] += cx - i.shape[1] / 2; M[1, 2] += cy - i.shape[0] / 2; q = cv2.warpAffine(i, M, (T, T), flags=cv2.INTER_AREA if k < .7 else cv2.INTER_CUBIC); o[:] = q + o * (1 - q[..., 3:] / 255)
lay(f, 160, 170, 235, 16); lay(f, 500, 150, 200, -20); lay(f, 335, 385, 450, 4); save('BoosterSwarm', post(o))

# The hammer: its handle ended in a torn edge. It is cut straight and gets a gold foot, made from its own collar.
h = cv2.imread(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'mallet_source.png'), -1).astype(np.float32); h[..., :3] *= h[..., 3:] / 255; k = 467 / 520
p = np.zeros((520, 520, 4), np.float32); p[:h.shape[0], :h.shape[1]] = h; Y, Z = np.mgrid[0:520, 0:520]
a, e = np.array([338, 305]) * k, np.array([408, 415]) * k; d = (e - a) / np.hypot(*(e - a)); n = np.array([-d[1], d[0]])
al, sd = (Z - a[0]) * d[0] + (Y - a[1]) * d[1], (Z - a[0]) * n[0] + (Y - a[1]) * n[1]
# the collar is a short drum: two ellipses across the handle, 23 apart
R, r2 = 66, 27; drum = np.maximum.reduce([np.clip((1 - np.hypot(sd / R, (al - z) / r2)) * r2 + .5, 0, 1) for z in np.linspace(-13, 17, 16)])
hsv = cv2.cvtColor(np.where(h[..., 3:] > 1, h[..., :3], 0).astype(np.uint8), cv2.COLOR_BGR2HSV); gold = ((hsv[..., 0] < 36) & (hsv[..., 1] > 50) | (hsv[..., 1] < 60) & (hsv[..., 2] > 200)).astype(np.uint8); gp = np.zeros((520, 520), np.uint8); gp[:h.shape[0], :h.shape[1]] = gold
gp = cv2.morphologyEx(gp * (drum > 0).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)); gp = cv2.convexHull(cv2.findContours(cv2.morphologyEx(gp, cv2.MORPH_OPEN, np.ones((9, 9), np.uint8)), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0][0]); m = np.zeros((520, 520), np.uint8); cv2.fillPoly(m, [gp], 255); m = cv2.GaussianBlur(cv2.erode(m, np.ones((5, 5), np.uint8)), (0, 0), 1.0) / 255.
f = p * m[..., None]; shift = e - a; f = cv2.warpAffine(f, np.float32([[1, 0, shift[0]], [0, 1, shift[1]]]), (520, 520))
p *= np.clip(.5 - ((Z - e[0]) * d[0] + (Y - e[1]) * d[1]), 0, 1)[..., None]; p = f + p * (1 - f[..., 3:] / 255)
ys, xs = np.where(p[..., 3] > 8); save('BoosterMallet', post(p[max(0, ys.min() - 2):ys.max() + 3, max(0, xs.min() - 2):xs.max() + 3]))
