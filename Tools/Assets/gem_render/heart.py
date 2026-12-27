"""The winged crystal heart of the Heartlight Jewel and of Heartlight Overdrive, after the owner's effects sheets.
HeartCrystal: a cut stone with real facets in a round gold frame. HeartWing: the right wing, feather by feather; the
game mirrors it, unfolds it and lets it beat. python heart.py"""
import numpy as np, cv2, os, json
X = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../SweetRealms/Assets.xcassets/PowerUps')); rng = np.random.default_rng(3)
def save(n, rgba, size):
    p = rgba.copy(); p[..., :3] *= p[..., 3:]; k = size / max(p.shape[:2]); p = cv2.resize(p.astype(np.float32), None, fx=k, fy=k, interpolation=cv2.INTER_AREA); p[..., :3] = np.where(p[..., 3:] > .002, p[..., :3] / np.maximum(p[..., 3:], .002), 0)
    d = f'{X}/{n}.imageset'; os.makedirs(d, exist_ok=True); cv2.imwrite(f'{d}/{n}.png', (p[..., [2, 1, 0, 3]].clip(0, 1) * 255).round().astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9]); json.dump({'images': [{'idiom': 'universal', 'filename': n + '.png'}], 'info': {'author': 'xcode', 'version': 1}}, open(d + '/Contents.json', 'w'), indent=2); print(n, p.shape)
nrm = lambda v: v / np.sqrt((v * v).sum(-1, keepdims=True) + 1e-9)
def heart(t): return np.stack([np.sin(t) ** 3 * 1.02, (13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)) / 16 + .10], -1)
S = 2048; K = .80; px = lambda p: np.int32(((np.asarray(p) * [1, -1] * K + 1) * S / 2) * 16); yy, xx = np.mgrid[0:S, 0:S].astype(np.float32); u, v = (xx + .5) / S * 2 - 1, 1 - (yy + .5) / S * 2
L = nrm(np.array([-.50, .66, .56])); G = np.zeros((S, S, 3), np.float32)
# --- the stone
N = 30; t = np.linspace(0, 2 * np.pi, N, endpoint=False); half = np.pi / N; mid = np.array([0, .02])
ring = lambda s, z, o=0: np.concatenate([(heart(t + o) - mid) * s + mid, np.full((N, 1), z)], 1)
R0, R1, R2, R3 = ring(1.0, 0), ring(.84, .15, half), ring(.66, .26), ring(.46, .30, half)
deep, main, pale = np.array([.42, 0, .20]), np.array([1, .06, .46]), np.array([1, .74, .90])
def face(tri, base, tilt=0.):
    tri = np.array(tri); n = nrm(np.cross(tri[1] - tri[0], tri[2] - tri[0])); n = n if n[2] > 0 else -n; c = tri.mean(0); out = c[:2] - mid; r = np.hypot(*out)
    d = float(n @ L); inner = max(0, float(-(out @ np.array([-.55, .75])))) * .55          # light that entered above gathers below
    l = np.clip(base + (d - .56) * 1.15 + inner * .55 + rng.uniform(-.15, .15) + tilt, 0, 1); col = deep + (main - deep) * min(1, l / .5) if l < .5 else main + (pale - main) * ((l - .5) / .5)
    cv2.fillPoly(G, [px(tri[:, :2])], tuple(col), cv2.LINE_AA, 4)
cv2.fillPoly(G, [px(heart(np.linspace(0, 2 * np.pi, 400)))], tuple(main * .7), cv2.LINE_AA, 4)
for i in range(N):
    j = (i + 1) % N; face([R0[i], R0[j], R1[i]], .40); face([R0[j], R1[i], R1[j]], .54); face([R1[i], R1[j], R2[j]], .60, .04); face([R1[i], R2[i], R2[j]], .46); face([R2[i], R2[j], R3[i]], .66); face([R2[j], R3[i], R3[j]], .50)
c0 = np.array([mid[0], mid[1] + .05, .34])
for i in range(N): face([c0, R3[i], R3[(i + 1) % N]], .60, .20 * np.sin(i * 2.4))
edges = np.zeros((S, S), np.float32)
for A, B in ((R0, R1), (R1, R2), (R2, R3)):
    for i in range(N): j = (i + 1) % N; [cv2.line(edges, tuple(int(q) for q in px(p[:2])), tuple(int(q) for q in px(q_[:2])), w, 4, cv2.LINE_AA, 4) for p, q_, w in ((B[i], B[j], .55), (A[i], B[i], .40), (A[j], B[i], .40))]
G += (np.array([1, .80, .93]) - G) * edges[..., None] * .75
q = u * .75 + v * .35                                                                                  # two slashes of window light
for a, w, k in ((-.30, .035, .50), (-.215, .012, .40)): G += (1 - G) * (np.clip((w - np.abs(q - a)) / .006, 0, 1) * k * np.clip((v + .15) / .3, 0, 1))[..., None]
# --- the frame: a round bar of gold along the outline
dense = heart(np.linspace(0, 2 * np.pi, 1600)); m = np.zeros((S, S), np.uint8); cv2.fillPoly(m, [px(dense)], 255, cv2.LINE_AA, 4); ins = m > 127
d = np.where(ins, -cv2.distanceTransform(ins.astype(np.uint8), cv2.DIST_L2, 5), cv2.distanceTransform((~ins).astype(np.uint8), cv2.DIST_L2, 5)) / (S / 2); d = cv2.GaussianBlur(d.astype(np.float32), (0, 0), 5)
gy, gx = np.gradient(d); gl = np.sqrt(gx * gx + gy * gy) + 1e-9; gx, gy = gx / gl, -gy / gl; W = .070; c = (d - .030) / W; bar = np.clip((1 - np.abs(c)) * W * S / 2, 0, 1); cc = np.clip(c, -1, 1); nz = np.sqrt(np.clip(1 - cc ** 2, 0, 1)); n = np.stack([gx * cc, gy * cc, nz], -1)
rf = np.stack([2 * n[..., 2] * n[..., 0], 2 * n[..., 2] * n[..., 1], 2 * n[..., 2] ** 2 - 1], -1); dif = np.clip(n @ L, 0, 1); spec = np.clip(rf @ nrm(np.array([-.45, .62, .64])), 0, 1); low = np.clip(rf @ nrm(np.array([.55, -.70, .30])), 0, 1); band = .5 + .5 * np.sin(rf[..., 1] * 7 + rf[..., 0] * 3)
A = np.array([.52, .20, .01]) + dif[..., None] * np.array([.62, .50, .16]) + (band ** 3)[..., None] * np.array([.22, .19, .08]) * dif[..., None]; A += (spec ** 26)[..., None] * np.array([1, .96, .80]) * 1.1 + (low ** 5)[..., None] * np.array([.55, .22, .20]) * .8
G *= (1 - .55 * np.exp(-np.maximum(-(d + W - .030), 0) / .035) * (d < 0))[..., None]                       # the frame shades the stone
G = G * (1 - bar[..., None]) + A * bar[..., None]
# three small stones hold the frame: top notch and shoulders
for ang, sz in ((0, .075), (1.15, .050), (2 * np.pi - 1.15, .050)):
    p = heart(np.array([ang]))[0] * K; ds = np.abs(u - p[0]) * 1.25 + np.abs(v - p[1]); g1 = np.clip((sz * 1.45 - ds) * S / 3, 0, 1)[..., None]; g2 = np.clip((sz - ds) * S / 3, 0, 1)[..., None]
    sh = np.clip(.55 + (-(u - p[0]) * .5 + (v - p[1])) / sz * .5, 0, 1)[..., None]; G = G * (1 - g1) + (np.array([.60, .26, .02]) + np.array([.42, .60, .40]) * sh) * g1; G = G * (1 - g2) + (np.array([.35, .02, .55]) + np.array([.62, .70, .45]) * sh) * g2
for x0, y0, s in ((-.40, .42, .050), (.31, .50, .030), (-.07, -.36, .022)):
    f = np.exp(-((u - x0) ** 2 + (v - y0) ** 2) / (2 * (s * .55) ** 2)) + .9 * np.exp(-np.abs(u - x0) / (s * .16) - np.abs(v - y0) / (s * 1.7)) + .9 * np.exp(-np.abs(v - y0) / (s * .16) - np.abs(u - x0) / (s * 1.7)); G += (1 - G) * np.clip(f, 0, 1)[..., None]
alpha = np.clip((W + .030 - d) * S / 2, 0, 1); save('HeartCrystal', np.dstack([G.clip(0, 1), alpha]), 1024)
# --- the wing. Every feather is a bent blade: gold at the quill, white in the vane, a gold edge.
S = 1800; im = np.zeros((S, S, 4), np.float32); yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
def feather(ox, oy, ang, length, width, bend, glow):
    global im
    z = np.linspace(0, 1, 240) ** .5 * .5 + np.linspace(0, 1, 240) * .5; dz = np.gradient(z); a = ang + bend * z; cx, cy = ox + np.cumsum(np.cos(a) * dz) * length, oy + np.cumsum(np.sin(a) * dz) * length; w = width * np.clip(z / .28, 0, 1) ** .55 * np.clip((1 - z) / .20, 0, 1) ** .5; nx, ny = -np.sin(a), np.cos(a)
    pt = lambda k: np.stack([cx + nx * w * k, S - (cy + ny * w * k)], -1); poly = np.concatenate([pt(1), pt(-1)[::-1]]); mk = np.zeros((S, S), np.uint8); cv2.fillPoly(mk, [np.int32(poly * 16)], 255, cv2.LINE_AA, 4); x0, y0 = np.maximum(poly.min(0).astype(int) - 12, 0); x1, y1 = np.minimum(poly.max(0).astype(int) + 12, S); sl = (slice(y0, y1), slice(x0, x1))
    a_ = mk[sl].astype(np.float32) / 255; X_, Y_ = xx[sl], S - yy[sl]; along = np.clip(((X_ - ox) * np.cos(ang + bend * .5) + (Y_ - oy) * np.sin(ang + bend * .5)) / length, 0, 1); across = np.clip(cv2.distanceTransform((mk[sl] > 127).astype(np.uint8), cv2.DIST_L2, 5) / width, 0, 1)
    g0, g1, g2 = np.array([1, .60, .10]), np.array([1, .93, .66]), np.array([1, 1, .98]); z_ = along[..., None]; col = np.where(z_ < .32, g0 + (g1 - g0) * z_ / .32, g1 + (g2 - g1) * np.clip((z_ - .32) / .25, 0, 1))
    col = col * (.86 + .14 * np.clip(across * 2, 0, 1))[..., None]; e = np.exp(-(across / .12) ** 2)[..., None]; col = col * (1 - e * .9) + np.array([1, .66, .16]) * e * .9
    quill = np.zeros_like(a_); cv2.polylines(quill, [np.int32((np.stack([cx, S - cy], -1) - [x0, y0]) * 16)], False, 1., 4, cv2.LINE_AA, 4); col = col * (1 - quill[..., None] * .35) + np.array([1, .78, .34]) * quill[..., None] * .35
    col = col * glow
    sh = cv2.GaussianBlur(a_, (0, 0), 11); o = im[sl]; o[..., :3] *= (1 - .30 * sh)[..., None]; o[:] = np.dstack([col * a_[..., None], a_]) + o * (1 - a_[..., None]); im[sl] = o
for k in range(9): f = k / 8; feather(150 + 70 * f, 560 + 80 * (1 - f), np.radians(84 - 92 * f), 1280 - 640 * f, 122 - 22 * f, np.radians(-44 + 14 * f), .97)
for k in range(8): f = k / 7; feather(140 + 60 * f, 560 + 70 * (1 - f), np.radians(88 - 94 * f), 850 - 380 * f, 104 - 18 * f, np.radians(-38 + 10 * f), 1.0)
for k in range(7): f = k / 6; feather(130 + 50 * f, 560 + 60 * (1 - f), np.radians(92 - 96 * f), 520 - 210 * f, 88 - 14 * f, np.radians(-30), 1.0)
for k in range(6): f = k / 5; feather(120 + 40 * f, 560 + 50 * (1 - f), np.radians(96 - 98 * f), 290 - 90 * f, 72 - 8 * f, np.radians(-20), 1.0)
ys, xs = np.where(im[..., 3] > .02); im = im[max(0, ys.min() - 8):ys.max() + 9, max(0, xs.min() - 8):xs.max() + 9]; im[..., :3] = np.where(im[..., 3:] > .002, im[..., :3] / np.maximum(im[..., 3:], .002), 0); save('HeartWing', im, 900); print('quill at', (600 - (1800 - ys.max())) / (ys.max() - ys.min()))
