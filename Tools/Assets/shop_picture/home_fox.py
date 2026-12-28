"""The living face of the Home fox, from the owner's sheet of 28 December 2026 (home-fox-sheet.png). The open eyes of the large fox
are laid on the fox of the game; each iris becomes a part that can look about, the laughing lids one that can close, and two
more mouths are painted. The effects of the sheet become particles.   python3 home_fox.py CACHE  (fox.png and vfx.png, four times enlarged)"""
import cv2, numpy as np, sys, os, json, math, cairocffi as C
from scipy import ndimage as nd
R = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../..'); X = R + '/SweetRealms/Assets.xcassets/FoxParts/'; os.makedirs(X, exist_ok=True); json.dump({'info': {'author': 'xcode', 'version': 1}}, open(X + 'Contents.json', 'w'))
def store(n, p):
    d = f'{X}{n}.imageset'; os.makedirs(d, exist_ok=True); cv2.imwrite(f'{d}/{n}.png', p.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9]); json.dump({'images': [{'idiom': 'universal', 'filename': n + '.png'}], 'info': {'author': 'xcode', 'version': 1}}, open(d + '/Contents.json', 'w'), indent=2)
BOX = {}
def part(n, rgb, a, box=None):   # a piece of the painting, with its place on it
    if box is None: ys, xs = np.where(a > .01); box = (max(0, xs.min() - 2), max(0, ys.min() - 2), min(W, xs.max() + 3), min(H, ys.max() + 3))
    x0, y0, x1, y1 = box; store(n, np.dstack([rgb, a * 255])[y0:y1, x0:x1]); BOX[n] = [int(v) for v in box]
q = cv2.imread(R + '/SweetRealms/Assets.xcassets/Realm/HomeFox.imageset/HomeFox.png', -1).astype(np.float32); H, W = q.shape[:2]; al = q[..., 3] / 255; ind = nd.distance_transform_edt(al < .9, return_distances=False, return_indices=True); A = q[..., :3][tuple(ind)]
F = np.float32([[0.77716296, -0.03017722, -37.757], [-0.05600043, 0.72916436, 24.635]]) if not os.path.exists(sys.argv[1] + '/F.npy') else np.load(sys.argv[1] + '/F.npy')[:2]
N = cv2.warpAffine(cv2.imread(sys.argv[1] + '/fox.png'), F, (W, H), flags=cv2.INTER_AREA).astype(np.float32); yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
def spline(p, n=12):
    p = np.array(p, float); o = []; k = len(p)
    for i in range(k):
        a, b, c, d = p[i - 1], p[i], p[(i + 1) % k], p[(i + 2) % k]
        for t in np.linspace(0, 1, n, endpoint=False): o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return o
def mask(p, k=1.0, curved=True): m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [np.int32(np.array(spline(p) if curved else p) * 16)], 255, cv2.LINE_AA, 4); m = m.astype(np.float32) / 255; return cv2.GaussianBlur(m, (0, 0), k) if k else m
OPEN = dict(L=[(509, 398), (512, 375), (521, 353), (536, 337), (553, 327), (576, 322), (600, 322), (620, 327), (635, 338), (646, 354), (654, 373), (652, 383), (638, 394), (614, 408), (590, 420), (566, 431), (546, 435), (529, 430), (516, 418)],
            R=[(776, 308), (773, 290), (775, 270), (782, 258), (793, 252), (806, 252), (821, 258), (835, 269), (846, 283), (852, 299), (853, 314), (848, 326), (837, 333), (823, 334), (806, 328), (789, 319)])
AREA = dict(L=[(446, 418), (470, 396), (482, 360), (498, 326), (530, 296), (575, 286), (625, 296), (660, 330), (676, 372), (672, 396), (640, 420), (590, 446), (545, 456), (490, 448), (456, 436)],
            R=[(758, 300), (757, 268), (766, 240), (786, 224), (812, 222), (838, 232), (864, 238), (880, 250), (878, 274), (870, 290), (872, 312), (862, 338), (838, 350), (812, 342), (794, 330), (770, 318)])
IRIS = dict(L=(595.5, 365, 49.5, 43.5, 0), R=(804.5, 287, 32.5, 35, 0))
face = A.copy(); alpha = al.copy()
for s in 'LR':
    area = mask(AREA[s], 7); dark = (N.max(2) < 96) & (mask(AREA[s], 0) > .5); lash = cv2.GaussianBlur(nd.binary_opening(dark, iterations=1).astype(np.float32), (0, 0), 1)
    ring = (area > .06) & (area < .5) & (al > .95) & ~nd.binary_dilation(dark, iterations=8); w = np.exp(-0.0 * xx)[ring]; B = np.stack([np.ones_like(xx), xx / W, yy / H], -1)
    tone = np.stack([B @ np.linalg.lstsq(B[ring], (A - N)[..., k][ring], rcond=None)[0] for k in range(3)], -1); keep = 1 - np.clip(mask(OPEN[s], 3) + nd.gaussian_filter(dark.astype(np.float32), 2), 0, 1)[..., None]
    M = N + tone.clip(-60, 60) * keep; t = np.clip(area * 1.6 - .3, 0, 1)[..., None]; face = face * (1 - t) + M * t
# irises, and the white that lies under them
for s in 'LR':
    cx, cy, rx, ry, _ = IRIS[s]; d = np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2); part('FoxIris' + s, face, np.clip((1 - d) * rx / 1.6 + .5, 0, 1))
    hole = mask(OPEN[s], .8); inside = mask(OPEN[s], 0) > .5; hsv = cv2.cvtColor(face.clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV); white = nd.binary_erosion(inside, iterations=4) & (d > 1.10) & (hsv[..., 2] > 200) & (hsv[..., 1] < 70)
    B = np.stack([np.ones_like(xx), xx / W, yy / H], -1); fill = np.stack([B @ np.linalg.lstsq(B[white], face[..., k][white], rcond=None)[0] for k in range(3)], -1).clip(205, 255)
    top = nd.distance_transform_edt(np.roll(inside, 0, 0)); up = np.zeros_like(xx)
    first = np.where(inside.any(0), np.argmax(inside, 0), 0); up = yy - first[None]; shade = .34 * np.exp(-np.clip(up, 0, 99) / (13 if s == 'L' else 9)); fill = fill * (1 - shade[..., None] * np.float32([.55, .9, .8]))
    t = np.clip((1.16 - d) * 12, 0, 1)[..., None] * hole[..., None]; face = face * (1 - t) + fill * t
    face_open = face
holes = np.maximum(mask(OPEN['L'], .7), mask(OPEN['R'], .7)); store('FoxOpen', np.dstack([face, alpha * 255]))
lids = {s: np.clip(mask(AREA[s], 6) * 1.9 - .15, 0, 1) for s in 'LR'}
for s in 'LR':
    near = cv2.dilate((mask(OPEN[s], 0) > .5).astype(np.uint8), np.ones((3, 3), np.uint8), iterations=14) > 0; part('FoxRim' + s, face, cv2.GaussianBlur(near.astype(np.float32), (0, 0), 2) * (1 - mask(OPEN[s], .8)) * alpha)
    part('FoxLid' + s, A, lids[s] * np.where(alpha > al + .02, 1, al))
# two more mouths: the open one is filled with the skin round it
mouth = mask([(692, 380), (712, 402), (736, 396), (764, 372), (782, 380), (808, 360), (818, 372), (816, 410), (806, 446), (786, 470), (756, 474), (730, 452), (712, 426), (694, 402)], 0, False) > .5
hsv = cv2.cvtColor(A.astype(np.uint8), cv2.COLOR_BGR2HSV); red = ((hsv[..., 1] > 118) & (hsv[..., 0] > 165) | (hsv[..., 1] > 118) & (hsv[..., 0] < 9) | (hsv[..., 2] < 150)) & (xx > 686) & (xx < 822) & (yy > 358) & (yy < 486) & ~((yy < 372) & (xx < 768)); m = nd.binary_dilation(nd.binary_fill_holes(nd.binary_closing(red | (mouth & (yy > 384)), iterations=4)), iterations=6)
ring = nd.binary_dilation(m, iterations=26) & ~nd.binary_dilation(m, iterations=3) & (yy > 385) & (al > .95); B = np.stack([np.ones_like(xx), xx / W, yy / H, (xx / W) ** 2, (yy / H) ** 2, xx * yy / W / H], -1); skin = np.stack([B @ np.linalg.lstsq(B[ring], A[..., k][ring], rcond=None)[0] for k in range(3)], -1).clip(0, 255)
t = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 3.4); t = np.clip(t * 1.5 - .1, 0, 1); plain = A * (1 - t[..., None]) + skin * t[..., None]
def draw(base, fn):
    s = C.ImageSurface(C.FORMAT_ARGB32, W, H); c = C.Context(s); c.set_line_cap(C.LINE_CAP_ROUND); c.set_line_join(C.LINE_JOIN_ROUND); fn(c); s.flush(); p = np.frombuffer(s.get_data(), np.uint8).reshape(H, W, 4).astype(np.float32); return base * (1 - p[..., 3:] / 255) + p[..., :3]
def smile(c):
    c.move_to(700, 388); c.curve_to(712, 408, 746, 404, 766, 374); c.curve_to(774, 398, 800, 392, 809, 364); c.set_line_width(6.2); c.set_source_rgb(.36, .09, .05); c.stroke()
    c.move_to(742, 414); c.curve_to(754, 421, 772, 419, 782, 408); c.set_line_width(4); c.set_source_rgba(.86, .42, .32, .55); c.stroke()
    c.arc(697, 387, 4.2, 0, 7); c.set_source_rgb(.36, .09, .05); c.fill(); c.arc(810, 362, 3.8, 0, 7); c.fill()
def oh(c):
    c.move_to(712, 392); c.curve_to(730, 402, 752, 394, 766, 374); c.curve_to(772, 386, 786, 388, 798, 378); c.set_line_width(5); c.set_source_rgb(.42, .12, .07); c.stroke()
    c.save(); c.translate(764, 422); c.rotate(-.12); c.scale(23, 29); c.arc(0, 0, 1, 0, 7); c.restore(); g = C.RadialGradient(764, 412, 3, 764, 424, 32); g.add_color_stop_rgb(0, .30, .03, .05); g.add_color_stop_rgb(1, .52, .08, .08); c.set_source(g); c.fill_preserve(); c.set_line_width(4.5); c.set_source_rgb(.36, .08, .05); c.stroke()
    c.save(); c.translate(764, 422); c.rotate(-.12); c.scale(23, 29); c.arc(0, 0, .93, 0, 7); c.restore(); c.clip(); c.save(); c.translate(765, 446); c.scale(17, 13); c.arc(0, 0, 1, 0, 7); c.restore(); c.set_source_rgb(.95, .42, .44); c.fill()
tm = np.clip(cv2.GaussianBlur(nd.binary_dilation(m, iterations=9).astype(np.float32), (0, 0), 3) * 1.4 - .1, 0, 1) * al
part('FoxSmile', draw(plain, smile), tm); part('FoxOh', draw(plain, oh), np.maximum(tm, mask([(730, 384), (800, 384), (800, 462), (730, 462)], 3, False)))
# --- the effects
V = cv2.imread(sys.argv[1] + '/vfx.png').astype(np.float32); hv = cv2.cvtColor(V.astype(np.uint8), cv2.COLOR_BGR2HSV); k = 2100 / 1800
def glow(n, x0, y0, x1, y1, side, solid=False):
    c = V[int(y0 * k):int(y1 * k), int(x0 * k):int(x1 * k)]; bg = np.float32([62, 18, 48]); d = (c - bg).clip(0); a = d.max(2) / (255 - bg.min()); a = np.clip(a * 1.46 - .34, 0, 1) ** 1.15
    if solid: g = nd.binary_fill_holes(nd.binary_opening(d.max(2) > (150 if n == 'FoxHeart' else 60), iterations=4)); l, z = nd.label(g); g = l == 1 + np.argmax(nd.sum(g, l, range(1, z + 1))); a = np.clip((cv2.GaussianBlur(g.astype(np.float32), (0, 0), 1.6) - .5) * 2.4 + .4, 0, 1); rgb = c[tuple(nd.distance_transform_edt(a < .95, return_distances=False, return_indices=True))]
    else: rgb = ((c - bg * (1 - a[..., None])) / np.maximum(a[..., None], .04)).clip(0, 255)
    h, w = a.shape; ex, ey = np.minimum(np.arange(w), np.arange(w)[::-1]) / 9., np.minimum(np.arange(h), np.arange(h)[::-1]) / 9.; a = a * np.clip(ex, 0, 1)[None] * np.clip(ey, 0, 1)[:, None] if not solid else a
    p = np.dstack([rgb * a[..., None], a * 255]); s = side / max(h, w); p = cv2.resize(p, None, fx=s, fy=s, interpolation=cv2.INTER_AREA); p[..., :3] /= np.maximum(p[..., 3:], 1) / 255; store(n, p)
Y = 0; glow('FoxHeart', 10, 70, 212, 250, 190, True); glow('FoxSparkle', 352, 48, 492, 196, 150); glow('FoxRing', 500, 46, 812, 262, 330); glow('FoxStar', 816, 20, 1056, 286, 230); glow('FoxPaw', 1070, 44, 1256, 224, 170); glow('FoxPuff', 1276, 52, 1524, 244, 210, True)
c = V[int(30 * k):int(232 * k), int(1568 * k):int(1768 * k)]; glow('FoxWing', 1657, 34, 1770, 232, 170)   # one half: the wing beats about the body
# marks over his head, drawn at size
def sign(n, w, h, fn): s = C.ImageSurface(C.FORMAT_ARGB32, w, h); c = C.Context(s); fn(c); s.flush(); a = np.frombuffer(s.get_data(), np.uint8).reshape(h, w, 4).astype(np.float32).copy(); a[..., :3] /= np.maximum(a[..., 3:], 1) / 255; store(n, a)
def fat(c, fill, rim, w=16): c.set_line_join(C.LINE_JOIN_ROUND); c.set_line_width(w); c.set_source_rgb(*rim); c.stroke_preserve(); c.set_source(fill); c.fill()
def lin(y0, y1, a, b): g = C.LinearGradient(0, y0, 0, y1); g.add_color_stop_rgb(0, *a); g.add_color_stop_rgb(1, *b); return g
def bang(c):
    for dx, r in ((52, -.10), (122, .12)):
        c.save(); c.translate(dx, 0); c.rotate(r); c.move_to(-17, 22); c.curve_to(-18, 6, 18, 6, 17, 22); c.line_to(8, 112); c.curve_to(6, 122, -6, 122, -8, 112); c.close_path(); fat(c, lin(10, 120, (1, .95, .45), (1, .62, .08)), (.45, .14, .02), 13); c.arc(0, 146, 13, 0, 7); fat(c, lin(132, 160, (1, .90, .40), (1, .58, .06)), (.45, .14, .02), 13); c.restore()
def bubble(c): c.arc(90, 82, 70, math.radians(118), math.radians(442)); c.line_to(44, 172); c.close_path(); fat(c, lin(10, 160, (.74, .45, 1), (.42, .12, .82)), (.96, .88, 1), 10)
def ask(c): bubble(c); c.select_font_face('DejaVu Sans', C.FONT_SLANT_NORMAL, C.FONT_WEIGHT_BOLD); c.set_font_size(112); e = c.text_extents('?'); c.move_to(90 - e[2] / 2 - e[0], 82 + 41); c.set_source_rgb(1, 1, 1); c.show_text('?')
def bulb(c):
    for i in range(8): a = i * math.pi / 4 - math.pi / 2; c.move_to(90 + math.cos(a) * 68, 84 + math.sin(a) * 66); c.line_to(90 + math.cos(a) * 82, 84 + math.sin(a) * 78); c.set_line_cap(C.LINE_CAP_ROUND); c.set_line_width(8); c.set_source_rgb(1, .86, .30); c.stroke()
    c.arc(90, 74, 48, math.radians(125), math.radians(415)); c.line_to(108, 132); c.line_to(72, 132); c.close_path(); fat(c, lin(24, 130, (1, 1, .82), (1, .80, .20)), (.62, .34, .03), 8); c.rectangle(70, 134, 40, 24); fat(c, lin(134, 160, (.86, .84, .92), (.52, .48, .62)), (.30, .22, .36), 6); c.move_to(76, 78); c.line_to(86, 96); c.line_to(94, 78); c.line_to(104, 96); c.set_line_width(5); c.set_source_rgb(.95, .55, .06); c.stroke()
def zed(c): c.move_to(24, 26); [c.line_to(*p) for p in ((112, 26), (112, 46), (60, 106), (114, 106), (114, 130), (20, 130), (20, 110), (72, 50), (24, 50))]; c.close_path(); fat(c, lin(20, 130, (.72, .92, 1), (.34, .58, 1)), (.14, .12, .55), 12)
sign('FoxBang', 176, 176, bang); sign('FoxAsk', 180, 186, ask); sign('FoxBulb', 180, 176, bulb); sign('FoxZed', 136, 150, zed)
json.dump(BOX, open('/tmp/fx/box.json', 'w')); print(BOX)
# the crystal bubble in which a friend sleeps on the map until its quest is done
def ball(c):
    g = C.RadialGradient(210, 250, 60, 210, 210, 200); [g.add_color_stop_rgba(*k) for k in ((0, .70, .86, 1, .06), (.62, .62, .74, 1, .16), (.86, .74, .62, 1, .42), (.97, .96, .86, 1, .92), (1, 1, 1, 1, 0))]; c.arc(210, 210, 200, 0, 7); c.set_source(g); c.fill()
    for a0, a1, col, w in ((3.5, 4.5, (1, 1, 1, .85), 15), (4.62, 4.80, (1, 1, 1, .8), 13), (.35, 1.15, (.60, 1, 1, .55), 10), (1.3, 1.9, (1, .66, .96, .5), 9)): c.new_path(); c.arc(210, 210, 172, a0, a1); c.set_line_width(w); c.set_line_cap(C.LINE_CAP_ROUND); c.set_source_rgba(*col); c.stroke()
    c.save(); c.translate(132, 112); c.rotate(-.7); c.scale(40, 21); c.arc(0, 0, 1, 0, 7); c.restore(); c.set_source_rgba(1, 1, 1, .72); c.fill()
sign('FriendBubble', 420, 420, ball)
