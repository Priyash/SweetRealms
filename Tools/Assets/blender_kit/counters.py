"""The three counters on Home: a ruby heart, a minted coin and a golden star, one family in gold mounts.
SPP=64 python counters.py OUT_DIR [px]
Heart and star are inflated like a cushion (the height comes from a Poisson solve over the outline),
so light rolls over them without a crease or a flat face."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from treasure import resample
import numpy as np
from shapely.geometry import Polygon, Point

GOLD = lambda: once('cgold', lambda: mat('cgold', (1.0, .62, .10), 1, .13, .5, .13, (1, .48, .03)))
DEEP = lambda: once('cdeep', lambda: mat('cdeep', (.62, .20, .02), 1, .28, .3, .06, (1, .26, .01)))

def heart_line(n=220):
    p = [(16 * math.sin(t) ** 3, 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) for t in [-TAU * i / 720 for i in range(720)]]
    q = Polygon([(x / 16.2, (y + 2.2) / 15.6) for x, y in p]).buffer(-.10).buffer(.16, quad_segs=24).buffer(-.05, quad_segs=24)   # soft point, soft cleft
    return resample(list(q.exterior.coords)[:-1], n)

def star_line(n=240, r=1.0, k=.60, soft=.13):
    q = Polygon(star(5, r, r * k)).buffer(-soft).buffer(soft * 2, quad_segs=24).buffer(-soft, quad_segs=24)
    return resample(list(q.exterior.coords)[:-1], n)

def cushion_height(line, N=220):
    """Height field over the outline: 0 on the edge, 1 at the summit."""
    import cv2
    s = N / 2.3; m = np.zeros((N, N), np.uint8); cv2.fillPoly(m, [np.int32([((x + 1.15) * s * 16, (y + 1.15) * s * 16) for x, y in line])], 1, shift=4)
    u = np.zeros((N, N), np.float32); inside = m > 0; k = np.float32([[0, .25, 0], [.25, 0, .25], [0, .25, 0]])
    for size in (N // 4, N // 2, N):   # coarse to fine
        ms = cv2.resize(m, (size, size), interpolation=cv2.INTER_NEAREST) > 0; v = cv2.resize(u, (size, size)); h = (2.3 / size) ** 2
        for _ in range(2500): v = (cv2.filter2D(v, -1, k) + h) * ms
        u = v
    u = np.sqrt(np.maximum(u, 0) / u.max())
    return lambda x, y: float(cv2.getRectSubPix(u, (1, 1), ((x + 1.15) * s, (y + 1.15) * s))[0, 0])

def puff(line, height, material, colour, center=(0, 0), z=0, ridge=None, rings=46):
    """Inflated body. `colour(x, y, h)` paints it, `ridge(x, y)` lifts a soft crease."""
    H = cushion_height(line); n = len(line); cx, cy = center; v, c = [], []
    for j in range(rings):
        t = 1 - (j / rings) ** 1.6 if j else 1.0
        for x, y in line:
            X, Y = cx + (x - cx) * t, cy + (y - cy) * t; h = H(X, Y) if j else 0
            v.append((X, Y, z + height * h * (1 + (ridge(X, Y) if ridge else 0)))); c.append(colour(X, Y, h))
    v.append((cx, cy, z + height * H(cx, cy) * (1 + (ridge(cx, cy) if ridge else 0)))); c.append(colour(cx, cy, 1))
    f = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(rings - 1) for i in range(n)] + [((rings - 1) * n + i, (rings - 1) * n + (i + 1) % n, rings * n) for i in range(n)]
    if Polygon(line).exterior.is_ccw is False: f = [q[::-1] for q in f]
    o = mesh('puff', v, f, material, [[c[i] for i in q] for q in f], smooth=True); s = o.modifiers.new('s', 'SMOOTH'); s.iterations = 6; s.factor = .5; return o

def scale(line, k, c=(0, 0)): return [(c[0] + (x - c[0]) * k, c[1] + (y - c[1]) * k) for x, y in line]
def grow(line, d, n=240): return resample(list(Polygon(line).buffer(d, quad_segs=16).exterior.coords)[:-1], n)
def mix(stops, t):
    t = min(1, max(0, t))
    for (a, p), (b, q) in zip(stops, stops[1:]):
        if t <= b: return lerp(p, q, (t - a) / (b - a))
    return stops[-1][1]
def shine(x, y, z, r, sx, sy, rot, a=.62):
    m = once('shine%.2f' % a, lambda: mat('shine', (1, 1, 1), rough=.4, emit=.75, alpha=a)); o = ball(x, y, z, r, m, sx, sy, .10); o.rotation_euler.z = rot; return o

def mount(line, r=.095, back=.13):
    """Gold setting: a rounded back plate, a thick bright rim and a fine darker bead inside it."""
    prism(grow(line, .172), .20, -.16, once('edge', lambda: mat('edge', (.20, .035, .012), .3, .35, .3, .02)), .08, 6)   # dark outline, so the shape reads on a bright sky
    prism(grow(line, back * .55), .26, -.12, DEEP(), .10, 7)
    tube([(x, y, .02) for x, y in grow(line, back * .30)], r, GOLD(), closed=True, res=10)
    tube([(x, y, .075) for x, y in grow(line, -.028)], .020, DEEP(), closed=True)

def home_heart():
    p = heart_line(); mount(p)
    ramp = [(0, (.10, .0, .012)), (.30, (.34, .0, .018)), (.60, (.74, .0, .035)), (.84, (.90, .008, .045)), (1, (1, .06, .12))]
    def paint(x, y, h): lit = .23 + .55 * h ** 2.4 - .14 * x + .20 * y; glow = .30 * math.exp(-((x - .16) ** 2 + (y + .46) ** 2) / .075); return mix(ramp, lit * .94 + glow)
    puff(grow(p, -.03, 220), .60, once('ruby', lambda: mat('ruby', rough=.16, coat=.55, emit=.34, attr='Col', sss=.0)), paint, (0, .02), .03)
    shine(-.47, .50, .54, .20, 1.25, .62, .62, .72); shine(-.74, .16, .40, .07, .8, 1.25, .2, .55)

def home_star():
    p = star_line(); mount(p, .088)
    ramp = [(0, (.52, .08, .0)), (.32, (.86, .21, .0)), (.60, (1, .50, .0)), (.84, (1, .78, .03)), (1, (1, .93, .26))]
    def arm(x, y): a = math.atan2(y, x) - math.pi / 2; return math.cos(5 * a)
    def paint(x, y, h): return mix(ramp, .17 + .78 * h ** 1.7 + .24 * y - .12 * x + .10 * arm(x, y) * min(1, math.hypot(x, y) / .4))
    puff(grow(p, -.03, 240), .44, once('sun', lambda: mat('sun', rough=.16, coat=.7, emit=.40, attr='Col')), paint, (0, 0), .03, ridge=lambda x, y: .22 * arm(x, y) * min(1, math.hypot(x, y) / .5))
    shine(-.20, .42, .42, .13, .62, 1.35, -.35); shine(-.52, .20, .36, .07, 1.5, .55, .15, .5)

def home_coin():
    b = objs(); n = 120; ring = lambda r, z=0: [(r * math.cos(TAU * i / n), r * math.sin(TAU * i / n), z) for i in range(n)]
    prism([(x, y) for x, y, _ in ring(1.075)], .16, -.24, once('edge', lambda: mat('edge', (.20, .035, .012), .3, .35, .3, .02)), .05, 5); prism([(x, y) for x, y, _ in ring(.99)], .40, -.06, DEEP(), .05, 5)
    for i in range(72): a = TAU * i / 72; o = tube([(.985 * math.cos(a), .985 * math.sin(a), -.20), (.985 * math.cos(a), .985 * math.sin(a), .10)], .030, GOLD(), res=3)   # milled edge
    face = once('mint', lambda: mat('mint', (.98, .40, .03), .80, .28, .6, .16, (1, .36, .0))); prism([(x, y) for x, y, _ in ring(.86)], .06, .13, face, .01)
    tube(ring(.90, .15), .105, GOLD(), closed=True, res=10); tube(ring(.755, .165), .022, GOLD(), closed=True)
    for i in range(20): a = TAU * (i + .5) / 20; ball(.690 * math.cos(a), .690 * math.sin(a), .17, .030, GOLD())
    p = scale(star_line(200), .56); ramp = [(0, (.70, .16, .0)), (.4, (1, .40, .0)), (.7, (1, .72, .04)), (1, (1, .92, .34))]
    q = objs(); s = star_line(200); puff(s, .52, once('relief', lambda: mat('relief', metallic=.55, rough=.14, coat=.8, emit=.34, attr='Col')), lambda x, y, h: mix(ramp, .12 + .78 * h ** 1.8 + .24 * y - .1 * x), (0, 0), 0, ridge=lambda x, y: .18 * math.cos(5 * (math.atan2(y, x) - math.pi / 2)) * min(1, math.hypot(x, y) / .5))
    tube([(x, y, .02) for x, y in grow(s, .02)], .06, GOLD(), closed=True, res=8); bpy.context.view_layer.update(); group(q, z=.17, s=.60)
    bpy.context.view_layer.update(); m = Matrix.Rotation(-.14, 4, 'X') @ Matrix.Rotation(.24, 4, 'Y')
    for o in objs() - b: o.matrix_world = m @ o.matrix_world

SET = dict(HomeHeart=(home_heart, 2.42, (0, -.02)), HomeCoin=(home_coin, 2.30, (0, 0)), HomeStar=(home_star, 2.34, (0, .08)))
if __name__ == '__main__':
    out, px = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 1024; os.makedirs(out, exist_ok=True)
    for name, (make, span, at) in SET.items():
        if len(sys.argv) > 3 and name not in sys.argv[3:]: continue
        reset(px, px, span, int(os.environ.get('SPP', 48))); cam = bpy.context.scene.camera; cam.location.x, cam.location.y = at
        make(); render(f'{out}/{name}.png'); print(name)
