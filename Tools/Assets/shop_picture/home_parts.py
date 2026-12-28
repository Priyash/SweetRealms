"""The moving parts of Home from the owner's picture and sheets of 27 December 2026 (home-animated.png). The balloon and the
campaign flag are cut out and enlarged; the flag's words are taken off, because the game writes the real level on it. The wheel
and the rainbow are drawn here at full size.   python3 home_parts.py CACHE   (CACHE holds balloon.png and flag.png, four times enlarged)"""
import cv2, numpy as np, sys, os, json, math, cairocffi as C
from scipy import ndimage as nd
R = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../..'); X = R + '/SweetRealms/Assets.xcassets/HomeParts/'; os.makedirs(X, exist_ok=True)
json.dump({'info': {'author': 'xcode', 'version': 1}}, open(X + 'Contents.json', 'w'))
def store(n, p):
    d = f'{X}{n}.imageset'; os.makedirs(d, exist_ok=True); cv2.imwrite(f'{d}/{n}.png', p.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9]); json.dump({'images': [{'idiom': 'universal', 'filename': n + '.png'}], 'info': {'author': 'xcode', 'version': 1}}, open(d + '/Contents.json', 'w'), indent=2); print(n, p.shape)
def soft(shape, polys, k=1.4):
    m = np.zeros(shape[:2], np.uint8)
    for p in polys: cv2.fillPoly(m, [np.int32(np.array(p) * 16)], 255, cv2.LINE_AA, 4)
    return cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), k)
def curve(pts, n=14, closed=True):
    p = np.array(pts, float); o = []; N = len(p)
    for i in range(N):
        a, b, c, d = p[(i - 1) % N], p[i], p[(i + 1) % N], p[(i + 2) % N]
        for t in np.linspace(0, 1, n, endpoint=False): o.append(.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t ** 3))
    return o
def out(i, a, n, side=None):
    ind = nd.distance_transform_edt(a < .9, return_distances=False, return_indices=True); rgb = i[tuple(ind)].astype(np.float32); ys, xs = np.where(a > .02); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1; o = np.dstack([rgb * a[..., None], a * 255])[y0:y1, x0:x1]
    k = min(1, side / max(o.shape[:2])) if side else 1; o = cv2.resize(o, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); o[..., :3] /= np.maximum(o[..., 3:], 1) / 255; store(n, o); print('  box', x0, x1, y0, y1)
K = 700 / 560.   # the points below were read off a view 700 high
cache = sys.argv[1]
b = cv2.imread(cache + '/balloon.png'); q = lambda l: [(x / K, y / K) for x, y in l]
bag = curve(q([(303, 62), (370, 72), (435, 98), (492, 145), (530, 200), (540, 250), (528, 310), (490, 365), (440, 410), (400, 445), (388, 470), (310, 482), (232, 470), (218, 440), (180, 405), (128, 350), (95, 295), (86, 235), (100, 172), (145, 118), (200, 80), (250, 64)]))
basket = q([(202, 558), (250, 560), (330, 560), (382, 566), (374, 578), (360, 578), (356, 632), (300, 640), (216, 632), (214, 574), (203, 572)]); ropes = [q([(214, 460), (222, 460), (232, 560), (224, 560)]), q([(392, 455), (401, 455), (370, 566), (360, 562)]), q([(248, 480), (350, 480), (345, 520), (300, 505), (255, 520)]), q([(240, 530), (262, 516), (300, 512), (338, 520), (350, 545), (348, 562), (238, 562)])]
out(b, soft(b.shape, [bag, basket] + ropes), 'HomeBalloon', 420)
f = cv2.imread(cache + '/flag.png'); q = lambda l: [(x - 625, y) for x, y in l]; w = f.shape[1]
cloth = q([(770, 180), (900, 165), (1010, 153), (1100, 150), (1200, 160), (1302, 188), (1300, 222), (1396, 279), (1312, 346), (1338, 440), (1290, 430), (1290, 484), (1200, 462), (1100, 456), (1000, 460), (900, 474), (772, 497)])
g = f.astype(np.float32); hsv = cv2.cvtColor(f, cv2.COLOR_BGR2HSV); yy, xx = np.mgrid[0:f.shape[0], 0:w].astype(np.float32)
area = soft(f.shape, [q([(806, 208), (1000, 186), (1240, 200), (1240, 408), (1000, 408), (806, 430)])], 1) > .5   # the plain middle of the cloth, words included
words = area & ((hsv[..., 1] < 150) | (hsv[..., 2] < 95)); words = nd.binary_dilation(words, iterations=9); good = area & ~words
B = np.stack([np.ones_like(xx), xx / w, yy / 700, (xx / w) ** 2, (yy / 700) ** 2, xx * yy / w / 700], -1)
fill = np.stack([B @ np.linalg.lstsq(B[good], g[..., k][good], rcond=None)[0] for k in range(3)], -1); t = cv2.GaussianBlur(nd.binary_dilation(words, iterations=3).astype(np.float32), (0, 0), 4)[..., None]; g = g * (1 - t) + fill * t
out(g, soft(f.shape, [cloth]), 'HomeFlagCloth')
finial = q([(743, 56), (798, 112), (768, 152), (770, 176), (716, 176), (718, 152), (688, 112)]); pole = q([(712, 174), (776, 174), (776, 222), (770, 224), (770, 452), (776, 456), (776, 498), (756, 500), (756, 566), (770, 580), (800, 598), (817, 615), (817, 630), (795, 641), (740, 647), (680, 643), (640, 632), (636, 618), (655, 600), (700, 584), (716, 566), (712, 500), (708, 498), (708, 458), (716, 452), (716, 222), (712, 220)])
out(f, soft(f.shape, [finial, pole]), 'HomeFlagPole')

# --- the wheel, eight slices, drawn at 1200
S = 1200; s = C.ImageSurface(C.FORMAT_ARGB32, S, S); c = C.Context(s); M = S / 2
def rad(x, y, r0, r1, stops):
    p = C.RadialGradient(x, y, r0, x, y, r1); [p.add_color_stop_rgba(o, *(list(k) + [1])[:4]) for o, k in stops]; return p
def circle(x, y, r): c.new_path(); c.arc(x, y, r, 0, 2 * math.pi)
circle(M, M, 592); c.set_source(rad(M - 120, M - 160, 60, 760, [(0, (1, .93, .58)), (.45, (1, .78, .26)), (.75, (.86, .48, .08)), (1, (.55, .25, .02))])); c.fill()
circle(M, M, 578); c.set_line_width(7); c.set_source_rgba(1, .97, .78, .85); c.stroke()
circle(M, M, 520); c.set_source(rad(M, M, 440, 526, [(0, (.42, .16, .02)), (.7, (.50, .22, .03)), (1, (.98, .74, .26))])); c.fill()
for k in range(8):
    a0 = math.radians(k * 45 - 112.5); a1 = a0 + math.pi / 4; gold = k % 2; c.new_path(); c.move_to(M, M); c.arc(M, M, 500, a0, a1); c.close_path()
    c.set_source(rad(M, M, 60, 505, [(0, (1, .92, .55)), (.55, (1, .80, .30)), (.9, (.97, .62, .12)), (1, (.80, .42, .05))] if gold else [(0, (.72, .36, .92)), (.5, (.52, .15, .76)), (.9, (.36, .06, .60)), (1, (.22, .02, .40))])); c.fill_preserve()
    c.save(); c.clip(); am = (a0 + a1) / 2; hx, hy = M + math.cos(am) * 330, M + math.sin(am) * 330; c.set_source(rad(hx, hy, 0, 250, [(0, (1, 1, 1, .20)), (1, (1, 1, 1, 0))])); c.paint(); c.restore()
for k in range(8):
    a = math.radians(k * 45 - 112.5); c.move_to(M, M); c.line_to(M + math.cos(a) * 500, M + math.sin(a) * 500)
    c.set_line_width(13); c.set_source_rgb(.62, .30, .03); c.stroke_preserve(); c.set_line_width(7); c.set_source_rgb(1, .84, .40); c.stroke()
circle(M, M, 500); c.set_line_width(10); c.set_source_rgba(1, .90, .52, 1); c.stroke(); circle(M, M, 491); c.set_line_width(9); c.set_source_rgba(.20, .02, .26, .45); c.stroke()
for k in range(16):
    a = math.radians(k * 22.5 - 101.25); x, y = M + math.cos(a) * 549, M + math.sin(a) * 549; circle(x, y, 25); c.set_source_rgb(.60, .30, .03); c.fill(); circle(x, y, 20); c.set_source(rad(x - 5, y - 7, 1, 22, [(0, (1, 1, 1)), (.45, (1, .97, .78)), (1, (1, .76, .30))])); c.fill()
circle(M, M, 122); c.set_source_rgba(.14, .0, .20, .38); c.fill(); circle(M, M, 108); c.set_source(rad(M - 34, M - 42, 8, 150, [(0, (1, .96, .66)), (.5, (1, .77, .26)), (1, (.62, .30, .03))])); c.fill(); circle(M, M, 82); c.set_source(rad(M, M, 10, 86, [(0, (.66, .20, .70)), (1, (.28, .03, .36))])); c.fill()
s.flush(); a = np.frombuffer(s.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32); a = a.copy(); a[..., :3] /= np.maximum(a[..., 3:], 1) / 255; store('SpinWheel', cv2.resize(a, (1080, 1080), interpolation=cv2.INTER_AREA))
# the pointer
s = C.ImageSurface(C.FORMAT_ARGB32, 300, 360); c = C.Context(s); c.set_antialias(C.ANTIALIAS_BEST)
def drop(g): c.new_path(); c.move_to(150, 350 - g * 1.9); c.curve_to(120 + g * .3, 270, 20 + g, 210, 20 + g, 140); c.arc(150, 140, 130 - g, math.pi, 2 * math.pi); c.curve_to(280 - g, 210, 180 - g * .3, 270, 150, 350 - g * 1.9); c.close_path()
drop(0); c.set_source_rgb(.55, .26, .02); c.fill(); drop(6); c.set_source(rad(110, 80, 10, 300, [(0, (1, .96, .66)), (.5, (1, .78, .27)), (1, (.78, .42, .05))])); c.fill(); drop(38); c.set_source(rad(120, 100, 6, 200, [(0, (1, .70, .92)), (.45, (.93, .20, .62)), (1, (.50, .02, .36))])); c.fill()
c.new_path(); c.save(); c.translate(118, 92); c.scale(46, 24); c.arc(0, 0, 1, 0, 2 * math.pi); c.restore(); c.set_source_rgba(1, 1, 1, .55); c.fill()
s.flush(); a = np.frombuffer(s.get_data(), np.uint8).reshape(360, 300, 4).astype(np.float32).copy(); a[..., :3] /= np.maximum(a[..., 3:], 1) / 255; store('SpinPointer', a)
