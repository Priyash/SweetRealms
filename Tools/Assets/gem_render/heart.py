"""The crystal heart of Heartlight and Heartlight Overdrive and the rainbow crystal of the Prismatic Surge, after the
owner's effects sheets: cut stones with real facets, whole in Art/Masters4K and in pieces in the app, where LightFlow.swift
lets the pieces fly together and shatter. python heart.py"""
import numpy as np, cv2, os, json
X = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../SweetRealms/Assets.xcassets/PowerUps')); M4 = X + '/../../../Art/Masters4K'; rng = np.random.default_rng(3)
def save(n, rgba, size):
    p = rgba.copy(); p[..., :3] *= p[..., 3:]; k = size / max(p.shape[:2]); p = cv2.resize(p.astype(np.float32), None, fx=k, fy=k, interpolation=cv2.INTER_AREA); p[..., :3] = np.where(p[..., 3:] > .002, p[..., :3] / np.maximum(p[..., 3:], .002), 0)
    cv2.imwrite(f'{M4}/{n}.png', (p[..., [2, 1, 0, 3]].clip(0, 1) * 255).round().astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9]); print(n, p.shape)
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

# --- the crystal of the Prismatic Surge: a tall cut stone with the whole rainbow in it, violet above, gold at the foot
S = 2048; G = np.zeros((S, S, 3), np.float32); px = lambda p: np.int32(((np.asarray(p) * [1, -1] + 1) * S / 2) * 16)
out = np.array([(0, .96), (.30, .66), (.46, .40), (.40, .05), (.26, -.45), (.10, -.94), (-.10, -.94), (-.26, -.45), (-.40, .05), (-.46, .40), (-.30, .66)]); inn = np.array([(0, .70), (.15, .52), (.24, .34), (.20, .02), (.12, -.45), (.05, -.88), (-.05, -.88), (-.12, -.45), (-.20, .02), (-.24, .34), (-.15, .52)])
def rainbow(y): st = [(.96, (1, .30, .86)), (.55, (.92, .18, 1)), (.25, (.30, .42, 1)), (0, (.10, .86, .92)), (-.25, (.22, .92, .34)), (-.50, (1, .88, .16)), (-.75, (1, .52, .10)), (-.96, (1, .90, .55))][::-1]; return np.array([np.interp(y, [a for a, _ in st], [c[k] for _, c in st]) for k in range(3)])
def pane(pts, lift):
    pts = np.array(pts); c = pts.mean(0); l = np.clip(lift + rng.uniform(-.10, .10), 0, 1); y0, y1 = pts[:, 1].min(), pts[:, 1].max(); m = np.zeros((S, S), np.uint8); cv2.fillPoly(m, [px(pts)], 255, cv2.LINE_AA, 4); ys = np.where(m.any(1))[0]
    for a in range(ys[0], ys[-1] + 1):
        q = m[a].astype(np.float32)[:, None] / 255; r = rainbow(1 - (a + .5) / S * 2); r = r * (.42 + l) if l < .58 else r + (1 - r) * (l - .58) * 1.7; G[a] = G[a] * (1 - q) + r * q
M_ = len(out)
for i in range(M_):
    j = (i + 1) % M_; mid_ = (out[i] + out[j]) / 2; lit_ = .50 + .34 * float(nrm(mid_ + 1e-6) @ np.array([-.62, .62])); pane([out[i], out[j], inn[i]], lit_); pane([out[j], inn[i], inn[j]], lit_ - .14)
for a, b, c, l in ((0, 1, 10, .80), (1, 2, 10, .62), (2, 9, 10, .74), (2, 3, 9, .46), (3, 8, 9, .66), (3, 4, 8, .40), (4, 7, 8, .60), (4, 5, 7, .52), (5, 6, 7, .72)): pane([inn[a], inn[b], inn[c]], l)
e = np.zeros((S, S), np.float32)
for i in range(M_): j = (i + 1) % M_; [cv2.line(e, tuple(int(q) for q in px(a)), tuple(int(q) for q in px(b)), k, 6, cv2.LINE_AA, 4) for a, b, k in ((inn[i], inn[j], .8), (out[i], inn[i], .6), (out[i], out[j], 1.))]
G += (1 - G) * (e * .8)[..., None]; yy, xx = np.mgrid[0:S, 0:S].astype(np.float32); u, v = (xx + .5) / S * 2 - 1, 1 - (yy + .5) / S * 2
q = u + v * .35; G += (1 - G) * (np.clip((.022 - np.abs(q + .02)) / .006, 0, 1) * .45)[..., None]
for x0, y0, s_ in ((-.16, .56, .05), (.17, .30, .032), (-.06, -.50, .028)): f = np.exp(-((u - x0) ** 2 + (v - y0) ** 2) / (2 * (s_ * .55) ** 2)) + .9 * np.exp(-np.abs(u - x0) / (s_ * .16) - np.abs(v - y0) / (s_ * 1.8)) + .9 * np.exp(-np.abs(v - y0) / (s_ * .16) - np.abs(u - x0) / (s_ * 1.8)); G += (1 - G) * np.clip(f, 0, 1)[..., None]
m = np.zeros((S, S), np.uint8); cv2.fillPoly(m, [px(out)], 255, cv2.LINE_AA, 4); save('RainbowCrystal', np.dstack([G.clip(0, 1), m / 255.]), 1024)
# --- both stones in pieces, so that they can fly together and shatter
import glob; rows = []
for name, key, count in (('HeartCrystal', 'heart', 13), ('RainbowCrystal', 'prism', 11)):
    [os.remove(f) for f in glob.glob(f'{X}/{name}Piece*/*')]
    p = cv2.imread(f'{M4}/{name}.png', -1).astype(np.float32); p[..., :3] *= p[..., 3:] / 255; T_ = p.shape[0]; ys, xs = np.where(p[..., 3] > 128); pts = np.stack([xs, ys], 1).astype(np.float32); cv2.setRNGSeed(4); _, lab, cen = cv2.kmeans(pts[rng.permutation(len(pts))[:9000]], count, None, (3, 60, .1), 6, cv2.KMEANS_PP_CENTERS); cen = cen + rng.uniform(-22, 22, cen.shape)
    Y, X_ = np.mgrid[0:T_, 0:T_].astype(np.float32); ds = np.stack([np.hypot(X_ - c[0], Y - c[1]) for c in cen]); own = ds.argmin(0); L_ = []
    for k in range(count):
        a = cv2.dilate((own == k).astype(np.uint8), np.ones((5, 5), np.uint8)).astype(np.float32); a = cv2.GaussianBlur(a, (0, 0), .8); q = p * a[..., None]; ys, xs = np.where(q[..., 3] > 6); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; q = q[y0:y1, x0:x1]; q[..., :3] = np.where(q[..., 3:] > .5, q[..., :3] / np.maximum(q[..., 3:], .5) * 255, 0)
        n = f'{name}Piece{k + 1}'; d_ = f'{X}/{n}.imageset'; os.makedirs(d_, exist_ok=True); cv2.imwrite(f'{d_}/{n}.png', q.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9]); json.dump({'images': [{'idiom': 'universal', 'filename': n + '.png'}], 'info': {'author': 'xcode', 'version': 1}}, open(d_ + '/Contents.json', 'w'))
        L_.append(f'        .init(art: "{n}", x: {((x0 + x1) / 2 / T_ - .5):.4f}, y: {(.5 - (y0 + y1) / 2 / T_):.4f}, wide: {(x1 - x0) / T_:.4f}, tall: {(y1 - y0) / T_:.4f})')
    rows.append(f'    static let {key}: [CrystalPiece] = [\n' + ',\n'.join(L_) + '\n    ]')
open(X + '/../../CrystalPieces.swift', 'w').write('// Written by Tools/Assets/gem_render/heart.py. Do not edit by hand.\n\n/// One piece of a cut stone: its picture and its place in the whole, as shares of the stone\'s side, from its middle.\nstruct CrystalPiece {\n    let art: String, x: Double, y: Double, wide: Double, tall: Double\n\n' + '\n'.join(rows) + '\n}\n')
