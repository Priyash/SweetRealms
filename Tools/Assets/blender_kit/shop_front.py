"""The shop front, its sign, the glowing offer card and the grove behind it, after the owner's shop picture.
SPP=40 SCALE=1 python shop_front.py OUT_DIR [name …]     then python shop_paint.py OUT_DIR"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from counters import GOLD, DEEP, grow
from home_dock import ccw, ring, EDGE
from market import place, X, Y, bouquet, crystal, ramp, sheet
from pieces import lathe

PAL.update(sky=((.0, .10, .52), (.03, .38, .96), (.42, .84, 1)), sun=((.50, .12, .0), (1, .44, .02), (1, .82, .32)), sea=((.0, .16, .40), (.02, .52, .84), (.48, .95, 1)))
def cloth(name, dark, mid): return once(name, lambda: ramp(name, [(0, dark), (.45, mid), (1, lerp(mid, (1, 1, 1), .22))], 'Y', Y(330), Y(90), .42, .30, .30))
def top_edge(x): return Y(120) + .34 * math.cos(x / 5.0 * math.pi / 2) - .10 * math.cos(x * 2.1) * (abs(x) > 2.4)
def stall():
    prism([(X(78), Y(2650)), (X(1770), Y(2650)), (X(1770), Y(230)), (X(78), Y(230))], .2, -1.0, ramp('den', [(0, (.16, .015, .28)), (.45, (.085, .008, .20)), (.80, (.10, .010, .24)), (1, (.045, .004, .11))], 'Y', -6.6, 6.6, .7, 0, .34), .02)
    for s in (-1, 1):
        x = X(74) if s < 0 else X(1774)
        tube([(x, Y(2670), -.62), (x, Y(300), -.62)], .150, GOLD()); tube([(x - s * .155, Y(2660), -.60), (x - s * .155, Y(320), -.60)], .030, DEEP()); tube([(x + s * .10, Y(2660), -.74), (x + s * .10, Y(320), -.74)], .12, EDGE())
        for y in (2630, 1950, 1240): b = objs(); lathe([(.15, -.10), (.20, -.05), (.21, .05), (.15, .10)], GOLD()); place(b, x, Y(y), -.62)
    rose, lilac = cloth('rose', (.34, .004, .12), (.72, .03, .30)), cloth('lilac', (.52, .16, .44), (.86, .46, .78))
    n = 9; x0, x1 = -4.92, 4.92; w = (x1 - x0) / n; B = Y(262)
    for k in range(n):
        a, e = x0 + k * w, x0 + (k + 1) * w; m = rose if k % 2 == 0 else lilac
        def fn(t, u, a=a, e=e): x = a + (e - a) * t; q = .88 + .12 * u; T = top_edge(x); return (x * q, T + (B - T) * u, -.40 + .95 * math.sin(u * math.pi / 2) + .10 * math.sin(math.pi * t) * u)
        sheet(fn, 12, 12, m, .05, 'aw')
        N = 18
        def lip(t, u, a=a, e=e): x = a + (e - a) * t; drop = .46 * math.sqrt(max(0, 1 - (2 * t - 1) ** 2)) + .04; return (x, B - drop * u, .55 + .10 * math.sin(math.pi * t) + .05 * math.sin(math.pi * u))
        sheet(lip, N, 6, m, .07, 'lip')
    rim = [(x * .885, top_edge(x) + .02, -.34) for x in [-5.0 + 10 * i / 80 for i in range(81)]]; tube(rim, .115, GOLD(), res=8); tube([(x, y - .13, z + .06) for x, y, z in rim], .030, DEEP())
    for s in (-1, 1):   # the rim runs down the side and curls
        tube(spline([(s * 4.42, top_edge(5) + .02, -.34), (s * 4.78, Y(190), .1), (s * 4.96, Y(290), .35), (s * 4.86, Y(372), .5)], 40), .115, GOLD(), taper=lambda t: 1 - .2 * t); swirl(s * 4.80, Y(420), .24, 1.35, math.pi / 2, s, .075, .56, .5, GOLD())
    # crystals
    for x, y, L, w_, a, p in ((250, 150, .85, .22, .62, 'emerald'), (334, 92, 1.62, .36, .22, 'sky'), (452, 70, 1.72, .34, -.02, 'sun'), (560, 86, 1.42, .32, -.24, 'sea'), (520, 120, .90, .26, -.52, 'sun'), (410, 128, .74, .24, .06, 'emerald'), (640, 122, .66, .20, -.62, 'sun')): crystal(X(x), Y(y), L, w_, a, p, .1 if L < 1 else -.1, int(x) % 13 + 2, .42)
    vine = spline([(X(58), Y(640), .55), (X(16), Y(560), .65), (X(28), Y(440), .72), (X(120), Y(340), .85), (X(220), Y(280), .85), (X(300), Y(190), .72), (X(400), Y(150), .6)], 80); tube(vine, .085, leafmat(), taper=lambda t: .35 + 1.0 * math.sin(math.pi * min(1, t * .9 + .12))); r = random.Random(4)
    tube(spline([(X(58), Y(640), .55), (X(96), Y(650), .55), (X(104), Y(610), .56), (X(80), Y(596), .56)], 24), .034, leafmat(), taper=lambda t: 1 - .5 * t)
    amber = once('amberleaf', lambda: tint(mat('amberleaf', rough=.32, coat=.5, emit=.26), [(.30, (.62, .10, .01)), (.55, (.95, .32, .02)), (.80, (1, .66, .10))], 2.0))
    for i in range(6, 80, 3): p = vine[i]; leaf(p[0], p[1], r.uniform(.42, .62), r.uniform(.14, .19), r.uniform(0, TAU), .90, amber if i % 5 == 0 else None)
    for i, s, k in ((22, .30, 1), (36, .36, 0), (50, .38, 1), (62, .30, 2), (74, .30, 0)): p = vine[i]; blossom(p[0], p[1], s, 1.1, k, (((.95, .40, .04), (1, .84, .36)), ((.86, .03, .36), (1, .50, .76)), ((1, .42, .30), (1, .80, .66)))[k])
    path(); r = random.Random(21)
    for s in (-1, 1):   # bushes at both sides
        for k in range(46): a = r.random(); leaf(X(924 + s * (930 - 330 * a * r.random())), Y(3080 - 330 * (1 - a) * r.random()), r.uniform(.5, .85), r.uniform(.14, .22), math.pi / 2 - s * r.uniform(-.3, 1.0), .3 + .01 * k)
    for x, y, s, sd, sg in ((120, 2690, .80, 1, 1), (1735, 2640, 1.0, 2, -1), (300, 2900, .62, 3, 1), (1500, 2905, .74, 5, -1), (1760, 2920, .60, 7, -1), (90, 2930, .66, 6, 1)): bouquet(X(x), Y(y), s, sd, sg, .9, sd != 3 and sd != 5)
    bouquet(X(620), Y(2950), .56, 9, 1, .9, False)
def path():
    """Cobbles laid in diamonds, narrowing toward the stall."""
    r = random.Random(3); top, bot = Y(2640), Y(3110)
    def at(u, v): q = v ** 1.35; return (u * (4.4 + 2.6 * q), top + (bot - top) * q)
    base = [at(-1.2, 0), at(-1.2, 1.05), at(1.2, 1.05), at(1.2, 0)]; prism(ccw(base), .1, -.6, once('grout', lambda: mat('grout', (.26, .07, .10), rough=.8, emit=.25)), 0); NX, NY = 9, 4; k = 0
    for j in range(-1, 2 * NY + 1):
        for i in range(-NX, NX + 1):
            if (i + j) % 2: continue
            u, v, du, dv = i / NX, (j + .5) / (2 * NY), 1 / NX * .985, 1 / (2 * NY) * .985; c = [(u - du, v), (u, v - dv), (u + du, v), (u, v + dv)]
            if v + dv < 0 or v - dv > 1.05: continue
            p = [at(a, max(0, min(1.05, b_))) for a, b_ in c]; from shapely.geometry import Polygon; q = Polygon(p)
            if q.area < .02: continue
            g = q.buffer(-.085).buffer(.068, quad_segs=5)
            if g.is_empty or g.geom_type != 'Polygon': continue
            t = r.random(); sunny = math.exp(-(u * 1.6) ** 2); col = lerp(lerp((.50, .15, .22), (.78, .32, .30), t), (1, .58, .30), .50 * sunny); prism(ccw(list(g.exterior.coords)[:-1]), .22, -.50, mat('cob%d' % k, col, rough=.55, coat=.15, emit=.26), .06, 4); k += 1
def sign():
    """A wide ribbon board with folded ends, set in gold."""
    W, H, B = 5.7, 1.50, .34; m = ramp('signm', [(0, (.26, .008, .30)), (.35, (.42, .015, .46)), (.75, (.60, .04, .62)), (1, (.74, .10, .74))], 'Y', -1.0, 1.0, .34, .5, .32); fold = once('foldm2', lambda: mat('foldm2', (.20, .006, .24), rough=.4, coat=.3, emit=.28))
    def fn(t, u): x = t * 2 - 1; waist = 1 - .05 * math.cos(math.pi * (u - .5)) ; return (x * W / 2 * waist, B * (1 - x * x) + (u - .5) * H - .12, .5 * (1 - x * x) + .06 * math.sin(math.pi * u))
    for s in (-1, 1):
        q = [(s * 2.55, -.92), (s * 3.22, -.74), (s * 3.02, -.26), (s * 3.36, .30), (s * 2.60, .52)]; prism(ccw(q), .08, -.24, m, .03); tube([(x, y, -.17) for x, y in q[:-1] + [q[-1]]], .055, GOLD()); prism(ccw([(s * 2.50, -.95), (s * 2.86, -.95), (s * 2.62, -.62)]), .08, -.10, fold, .02)
    sheet(fn, 60, 14, m, .06)
    for e in (0, 1): tube([tuple(Vector(fn(i / 60, e)) + Vector((0, 0, .05))) for i in range(61)], .095, GOLD(), res=8); tube([tuple(Vector(fn(i / 60, e + (.075 if e == 0 else -.075))) + Vector((0, 0, .05))) for i in range(61)], .018, DEEP())
    for s in (0, 1): tube([tuple(Vector(fn(s, j / 12)) + Vector((0, 0, .05))) for j in range(13)], .070, GOLD())
    for k in (-2, -1, 0, 1, 2): leaf(0, .98, .44 - .05 * abs(k), .11, math.pi / 2 + k * .52, .5 - .02 * abs(k), GOLD(), .07)
def offer_frame():
    w, h = 9.36, 4.50; p = rrect(w, h, .92, 28); ring(p, .150, .10); ring(grow(p, .10), .070, -.06, EDGE()); ring(grow(p, -.165), .030, .10, DEEP())
def tree():
    """Boughs that frame the grove; the light stands behind the stall."""
    bark = once('bark', lambda: tint(mat('bark', rough=.8, emit=.14), [(.3, (.07, .025, .03)), (.55, (.20, .08, .06)), (.8, (.46, .22, .13))], 2.2, (3, .7, 2))); bump(bark, 5, .7, (3, .6, 2)); r = random.Random(7)
    greens = [once('gr%d' % k, lambda c=c: mat('gr%d' % k, c, rough=.45, coat=.2, emit=.30)) for k, c in enumerate(((.020, .075, .030), (.045, .15, .030), (.10, .27, .035), (.24, .42, .05), (.55, .60, .10)))]
    proto = [leaf(0, 0, .52, .17, 0, 0, g, .12) for g in greens]
    for q in proto: q.location = (0, 0, -40)
    def tuft(x, y, z, n, spread, light):
        for _ in range(n):
            a = r.uniform(0, TAU); d = spread * r.random() ** .6; o = proto[min(4, max(0, int(light * 4 + r.uniform(-1.2, 1.6) + .9 * math.sin(a) * d / spread)))].copy(); link(o); o.matrix_world = Matrix.Translation((x + d * math.cos(a) * 1.15, y + d * math.sin(a) * .8, z + r.uniform(-.3, .5))) @ Matrix.Rotation(r.uniform(0, TAU), 4, 'Z') @ Matrix.Rotation(r.uniform(-.9, .9), 4, 'X') @ Matrix.Scale(r.uniform(.55, 1.15), 4)
    for s in (-1, 1):
        t = spline([(s * 4.6, -9, 0), (s * 4.35, -4, 0), (s * 4.7, 1, 0), (s * 4.3, 4.5, .1), (s * 3.2, 7.4, .2)], 60); tube(t, .62, bark, taper=lambda q: 1.15 - .75 * q)
        for pts in ([(s * 4.55, 3.4, .1), (s * 3.4, 5.2, .3), (s * 2.2, 5.9, .3)], [(s * 4.4, 4.8, .1), (s * 4.9, 7.2, .2)], [(s * 4.6, 1.6, .1), (s * 3.9, 3.0, .3), (s * 3.3, 3.5, .3)]): tube(spline(pts, 24), .24, bark, taper=lambda q: 1.1 - .75 * q)
        for x, y, n, sp in ((4.9, 9.4, 300, 1.9), (3.3, 9.9, 200, 1.2), (4.6, 7.4, 240, 1.3), (3.3, 8.2, 90, .75), (4.9, 5.4, 170, 1.0), (3.7, 5.6, 70, .6), (3.5, 3.4, 70, .6), (4.9, 3.0, 130, .9)): tuft(s * x, y + r.uniform(-.3, .3), .5, n, sp, .30 + .10 * (5 - x))
        for y in (-8.6, -7.4): tuft(s * 4.5, y, .5, 220, 1.5, .35)
    for q in proto: q.hide_render = True
SET = dict(ShopStall=(stall, 1848, 3100, 16.775), ShopBanner=(sign, 1400, 560, 7.2), OfferFrame=(offer_frame, 1760, 880, 9.8), GroveTrees=(tree, 1000, 2160, 21.6))
if __name__ == '__main__':
    out = sys.argv[1]; S = float(os.environ.get('SCALE', 1)); os.makedirs(out, exist_ok=True)
    for n in sys.argv[2:] or SET: f, w, h, span = SET[n]; reset(int(w * S), int(h * S), span, int(os.environ.get('SPP', 40))); f(); render(f'{out}/{n}.png'); print('rendered', n, flush=True)
