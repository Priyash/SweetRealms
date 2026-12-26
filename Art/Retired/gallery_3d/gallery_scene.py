"""The page of Collections, Power Gems and Power-Ups as ONE 3D scene: frame, paper, ribbon, books, flower beds and
crystals share the same light and throw real shadows on each other, so nothing looks laid on.
WIDTH=2508 SPP=64 python gallery_scene.py OUT.png      Positions are on the owner's picture, 1000 wide and 1531 high."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from counters import GOLD, DEEP, puff, grow, mix, shine
from home_dock import ring, ccw
import gallery_set, gallery_icons
from treasure import resample
P = lambda x, y, z=0: ((x - 500) / 100, (765.5 - y) / 100, z)
mirror = lambda L: [(1010 - x, y) for x, y in L]
def curve(L, n=160): return [(q.x, q.y) for q in spline([(x, y, 0) for x, y in L], n)]
def surface(name, f, n, m, material, colour=None, thick=0, flip=False):
    """A smooth sheet from f(u, v) with u, v in 0...1."""
    v = [f(i / n, j / m) for i in range(n + 1) for j in range(m + 1)]; q = [(i * (m + 1) + j, (i + 1) * (m + 1) + j, (i + 1) * (m + 1) + j + 1, i * (m + 1) + j + 1) for i in range(n) for j in range(m)]; q = [t[::-1] for t in q] if flip else q
    c = [[colour(k // (m + 1) / n, k % (m + 1) / m) for k in t] for t in q] if colour else None; o = mesh(name, v, q, material, c, smooth=True)
    if thick: s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = thick; s.offset = -1
    return o

# ---------------------------------------------------------------- petals and leaves with real curvature
def petal_m(): return once('petal3', lambda: mat('petal3', rough=.34, coat=.40, emit=.17, attr='Col'))
def leaf_m(): return once('leaf3', lambda: mat('leaf3', rough=.26, coat=.65, emit=.16, attr='Col'))
PINK = ((.34, .0, .20), (.74, .015, .46), (.94, .13, .66), (1, .50, .88)); ROSE = ((.40, .0, .11), (.86, .03, .28), (1, .20, .48), (1, .62, .78)); LILAC = ((.12, .0, .34), (.32, .03, .74), (.54, .17, .96), (.84, .62, 1))
GREENS = (((.006, .075, .004), (.035, .26, .006), (.20, .56, .03), (.62, .88, .14)), ((.004, .05, .010), (.015, .17, .018), (.08, .38, .04), (.36, .70, .12)), ((.05, .09, .0), (.20, .30, .004), (.52, .60, .03), (.92, .92, .22)))
def petal(L, W, cup, pal, ruffle=.02, seed=0):
    N, M = 20, 14; r = random.Random(seed); ph = r.uniform(0, 6)
    def f(t, s):
        u = s * 2 - 1; w = W * (math.sin(math.pi * min(1, .055 + .93 * t ** 1.12)) ** .66); x = L * t * (1 - .035 * abs(u) ** 1.5 * (t > .5)); z = cup * L * t ** 1.55 - .55 * W * (1 - u * u) * math.sin(math.pi * min(1, t * .92)) * .52 - W * .10 * math.exp(-(u / .13) ** 2) * math.sin(math.pi * t) + ruffle * math.sin(u * 4.2 + ph) * t ** 2 * L
        return (x, u * w, z)
    def colour(t, s):
        u = s * 2 - 1; q = min(1, t ** .78 * .92 + .20 * abs(u) ** 2.4 * t + .05 * math.sin(u * 15) * (1 - t) * t * 3); return mix([(0, pal[0]), (.34, pal[1]), (.76, pal[2]), (1, pal[3])], max(0, q))
    return surface('petal', f, N, M, petal_m(), colour, .022 * L)
def flower(x, y, r, z, turn=0, tilt=(0, 0), pal=PINK, petals=6, open_=.30, seed=0):
    b = objs(); R = r / 100
    for layer, (n, k, c, dz, off) in enumerate(((petals, 1.0, open_, 0, 0), (petals, .56, open_ + .26, .05, .5))):
        for i in range(n): o = petal(R * k, R * k * (.47 if petals > 5 else .56), c + .05 * math.sin(i * 2.3 + seed), pal, seed=seed * 7 + i); o.matrix_world = Matrix.Translation((0, 0, dz * R + .012 * (i % 2) * R)) @ Matrix.Rotation(turn + TAU * (i + off) / n, 4, 'Z')
    st = once('stamen', lambda: mat('stamen', (1, .50, .02), rough=.30, coat=.6, emit=.42, emit_color=(1, .50, .02))); tip = once('anther', lambda: mat('anther', (1, .82, .20), rough=.25, coat=.8, emit=.60, emit_color=(1, .80, .18))); ball(0, 0, .06 * R, .15 * R, st, 1, 1, .8)
    for i in range(14): a = TAU * i / 14 + (i % 2) * .2; q = (.15 + .09 * (i % 2)) * R; ball(q * math.cos(a), q * math.sin(a), (.20 + .05 * (i % 2)) * R, .050 * R, tip)
    bpy.context.view_layer.update(); T = Matrix.Translation(P(x, y, z)) @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y')
    for o in objs() - b: o.matrix_world = T @ o.matrix_world
def leaf3(x, y, a, L, z, tone=0, bend=.16, lift=.30, roll=0, W=.27, seed=0):
    l = L / 100; pal = GREENS[tone]; N, M = 26, 12
    def f(t, s):
        u = s * 2 - 1; w = W * l * math.sin(math.pi * min(1, .02 + .98 * t ** .74)) ** .88; vein = .010 * l * math.cos((t * 9 - abs(u) * 2.2) * TAU / 1.25) * min(1, abs(u) * 4) * (1 - abs(u)) * math.sin(math.pi * t); return (l * t, u * w + bend * l * t * t, lift * l * math.sin(math.pi * t * .80) + .34 * w * abs(u) ** 1.35 + vein - .02 * l * math.exp(-(u / .08) ** 2))
    def colour(t, s): u = s * 2 - 1; rib = math.exp(-(u / .075) ** 2) * (1 - t * .6); v = max(0, math.cos((t * 9 - abs(u) * 2.2) * TAU / 1.25)) ** 9 * .20; q = .20 + .40 * t + .16 * u + .20 * abs(u) ** 3 + rib * .50 + v; return mix([(0, pal[0]), (.33, pal[1]), (.68, pal[2]), (1, pal[3])], max(0, min(1, q)))
    o = surface('leaf', f, N, M, leaf_m(), colour, .018 * l); o.matrix_world = Matrix.Translation(P(x, y, z)) @ Matrix.Rotation(a, 4, 'Z') @ Matrix.Rotation(roll, 4, 'X') @ Matrix.Rotation(-.10, 4, 'Y')
def bud(x, y, a, L, z, pal=ROSE, seed=0):
    b = objs(); l = L / 100
    for i in range(5): o = petal(l, l * .30, .02, pal, .01, seed + i); o.matrix_world = Matrix.Rotation(TAU * i / 5, 4, 'X') @ Matrix.Translation((0, 0, -.10 * l)) @ Matrix.Rotation(.10, 4, 'Y')
    bpy.context.view_layer.update(); T = Matrix.Translation(P(x, y, z)) @ Matrix.Rotation(a, 4, 'Z')
    for o in objs() - b: o.matrix_world = T @ o.matrix_world
    for d, t in ((-.5, 0), (.5, 0), (0, 2)): leaf3(x, y, a + d, L * .58, z + .10 * (d == 0), t, .0, .10)
def tendril(x, y, a, L, z):
    l = L / 100; pts = [((.2 + .8 * t) * l * math.cos(t * 1.1) * min(1, t * 2.2) - (max(0, t - .5) * 1.2) ** 1 * l * .55 * (1 - math.cos((t - .5) * 9)) * (t > .5), l * .42 * math.sin(t * 5.6) * t, z + .12 * math.sin(t * 3)) for t in [i / 50 for i in range(51)]]; o = tube(pts, .028, once('vine3', lambda: mat('vine3', (.16, .46, .03), rough=.3, coat=.5, emit=.16)), taper=lambda t: 1.15 - .75 * t); o.matrix_world = Matrix.Translation(P(x, y)) @ Matrix.Rotation(a, 4, 'Z')
CRY = dict(violet=[(0, (.10, .0, .30)), (.35, (.36, .02, .78)), (.65, (.70, .22, 1)), (.88, (.94, .66, 1)), (1, (1, .95, 1))], blue=[(0, (.004, .05, .36)), (.35, (.01, .22, .86)), (.65, (.08, .56, 1)), (.88, (.45, .88, 1)), (1, (.92, .99, 1))], pink=[(0, (.36, .0, .20)), (.35, (.86, .02, .50)), (.65, (1, .28, .74)), (.88, (1, .70, .92)), (1, (1, .96, 1))])
def crystal(x, y, a, L, z, hue='violet', w=.24, seed=1):
    l = L / 100; n = 6; k_ = w * l; rows = [(0, .66), (.12, .94), (.66, 1.0), (.79, .82)]; v = [(k_ * k * math.cos(TAU * i / n + .30), l * t, k_ * k * math.sin(TAU * i / n + .30) * .85) for t, k in rows for i in range(n)] + [(k_ * .12, l, k_ * .10)]
    f = [(r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i) for r in range(3) for i in range(n)] + [(3 * n + i, 3 * n + (i + 1) % n, 4 * n) for i in range(n)]; R = random.Random(seed); col = []; rot = a - math.pi / 2
    for q in f:
        V = [Vector(v[i]) for i in q]; m = (V[1] - V[0]).cross(V[2] - V[0]).normalized(); m = -m if m.z < 0 else m; m = Matrix.Rotation(rot, 3, 'Z') @ m; t = .34 - m.x * .46 + m.y * .28 + R.uniform(-.09, .09); col.append([mix(CRY[hue], max(0, min(1, t + (p.y / l - .5) * .40))) for p in V])
    o = mesh('cry', v, f, once('cry3', lambda: mat('cry3', rough=.05, coat=1, emit=.40, attr='Col')), col); bevel(o, .010 * l / .6, 2); o.matrix_world = Matrix.Translation(P(x, y, z)) @ Matrix.Rotation(rot, 4, 'Z') @ Matrix.Rotation(.12, 4, 'X')
def cluster(x, y, a, L, z, hue, seed=1):
    for d, k, dx, dz in ((0, 1, 0, 0), (.42, .72, -.10, -.05), (-.46, .66, .10, -.04), (.86, .46, -.16, .03), (-.90, .42, .16, .05), (.18, .44, .05, .14)): crystal(x + dx * L * math.sin(a), y + dx * L * math.cos(a), a + d, L * k, z + dz, hue, .23, seed + int(d * 10))

# ---------------------------------------------------------------- gold frame, paper, ribbon, books
def rim(L, r, z, m=None, n=200): return tube([P(x, y, z) for x, y in curve(L, n)], r, m or GOLD(), res=10)
SIDE = [(262, 262), (205, 270), (150, 290), (102, 322), (70, 366), (54, 420), (50, 480), (50, 560), (50, 700), (50, 900), (50, 1100), (50, 1200), (50, 1300), (54, 1370), (78, 1424), (130, 1456), (210, 1468), (320, 1470), (410, 1474), (462, 1488), (505, 1510)]
def offset(L, d):
    out = []
    for i, (x, y) in enumerate(L): a, b = L[max(0, i - 1)], L[min(len(L) - 1, i + 1)]; tx, ty = b[0] - a[0], b[1] - a[1]; q = math.hypot(tx, ty) or 1; out.append((x + ty / q * d, y - tx / q * d))
    return out
def frame3():
    base = curve(SIDE, 420)
    for f in (lambda L: L, mirror):
        line = lambda d, r, z, m, fl=1.0: tube([P(x, y, z) for x, y in f(offset(base, d))], r, m, res=10, flat=fl)
        line(0, .250, -.10, DEEP(), .5); line(0, .150, .12, GOLD()); line(-17, .062, .10, GOLD()); line(17, .062, .10, GOLD()); line(-9.6, .018, .215, DEEP()); line(9.6, .018, .215, DEEP())
        s = 1 if f([(0, 0)])[0][0] == 0 else -1
        for x, y, a, L in ((62, 424, 1.75, 62), (72, 376, 2.05, 66), (98, 334, 2.42, 68), (138, 304, 2.74, 68), (188, 284, 2.96, 64)):
            for d in (-.42, .42): X, Y = f([(x, y)])[0]; o = leaf(0, 0, L / 100, .15, 0, 0, GOLD(), .10); o.matrix_world = Matrix.Translation(P(X, Y, .24)) @ (Matrix.Rotation((a if s > 0 else math.pi - a) + math.pi + d, 4, 'Z'))
        X, Y = f([(60, 470)])[0]; pts = [((.36 - .30 * t) * s * math.cos(-1.9 - t * 9.6), (.36 - .30 * t) * math.sin(-1.9 - t * 9.6), .30 + .10 * t) for t in [i / 120 for i in range(121)]]; o = tube(pts, .082, GOLD(), taper=lambda t: 1.1 - .45 * t, res=10); o.matrix_world = Matrix.Translation(P(X, Y)); ball(*P(X, Y, .42), .085, once('pinkb', lambda: mat('pinkb', (1, .10, .55), rough=.05, coat=1, emit=.5)))
def paper():
    e = offset(curve(SIDE, 420), 0); L = [P(x, y)[:2] for x, y in e] + [P(x, y)[:2] for x, y in mirror(e)[::-1]]; m = mat('page', (.70, .47, .285), rough=.75, emit=.12, emit_color=(1, .66, .40)); prism(ccw(L), .10, -.34, m, .01, 2)
def ribbon3():
    satin = mat('satin', rough=.25, coat=.50, emit=.15, attr='Col'); silk = [(0, (.045, .0, .10)), (.30, (.13, .0, .23)), (.62, (.17, .002, .25)), (1, (.255, .007, .34))]; dye = lambda u, v: mix(silk, max(0, min(1, .16 + 2.3 * min(u, 1 - u) - .9 * max(0, min(u, 1 - u) - .22) + .10 * math.sin(u * 46) * max(0, 1 - 5 * min(u, 1 - u)) + .10 * (.5 - v)))); inner = mat('inner', (.24, .0, .24), rough=.3, coat=.4, emit=.12)
    top = curve([(212, 262), (222, 238), (250, 224), (300, 217), (400, 213), (505, 211)], 80); top = top + mirror(top)[::-1][1:]; low = curve([(244, 386), (262, 372), (310, 362), (400, 354), (505, 351)], 80); low = low + mirror(low)[::-1][1:]
    at = lambda L, u: (lambda q, i: tuple(L[i][k] + (L[min(i + 1, len(L) - 1)][k] - L[i][k]) * (q - i) for k in (0, 1)))(u * (len(L) - 1), int(u * (len(L) - 1))); Z = lambda u: 1.02 - .50 * abs(2 * u - 1) ** 3.2
    def front(u, v): (a, b), (c, d) = at(top, u), at(low, u); e = min(u, 1 - u); return P(a + (c - a) * v, b + (d - b) * v, Z(u) + .10 * math.sin(math.pi * v) - .07 * math.exp(-((e - .085) / .022) ** 2) + .035 * math.exp(-((e - .135) / .025) ** 2) - .03 * math.exp(-((e - .19) / .03) ** 2))
    surface('front', front, 160, 24, satin, dye, .05, True)
    for L, r, dz in ((top, .082, .02), (low, .068, .02)): n = len(L); tube([P(x, y, Z(i / (n - 1)) + dz) for i, (x, y) in enumerate(L)], r, GOLD(), res=10)
    for v in (.13, .87):   # stitches of gold thread
        for i in range(3, 61): u = .035 + .93 * i / 64; a, b = Vector(front(u, v)), Vector(front(u + .0085, v)); tube([a + Vector((0, 0, .012)), (a + b) / 2 + Vector((0, 0, .030)), b + Vector((0, 0, .012))], .0125, GOLD())
    for s in (1, -1):
        X = (lambda x: x) if s > 0 else (lambda x: 1010 - x)
        A, B = curve([(312, 284), (270, 288), (212, 300), (150, 324)], 40), curve([(312, 366), (302, 388), (276, 399), (222, 400), (166, 414)], 40)
        def tail(u, v): (a, b), (c, d) = at(A, u), at(B, u); n = (1 - abs(2 * v - 1)) * 40 * max(0, (u - .45) / .55); return P(X(a + (c - a) * v + n), b + (d - b) * v, .16 + .10 * math.sin(u * 6.4 + v * 1.1) - .10 * u)
        surface('tail', tail, 50, 14, satin, lambda u, v: mix(silk, max(0, min(1, .06 + .80 * u - .18 * math.sin(u * 6.4 + v)))), .04, s < 0); tube([tail(u / 30, 1) for u in range(31)], .040, GOLD(), res=8); tube([tail(u / 30, 0) for u in range(31)], .030, GOLD(), res=8); tube([tail(1, v / 30) for v in range(31)], .030, GOLD(), res=8)
        def roll(u, v): x, y = at(low, u * .22); w = math.pi * v; d = .34 * min(1, u * 3.2) ** .5 * (1 - max(0, u - .8) * 2.5); return (P(X(x), y)[0], P(x, y)[1] - d * math.sin(w), Z(u * .22) + (.14 - Z(u * .22)) * v)
        surface('roll', roll, 30, 24, mat('inner', rough=.28, coat=.5, emit=.12, attr='Col'), lambda u, v: mix([(0, (.05, .0, .07)), (.6, (.24, .0, .20)), (1, (.62, .02, .40))], v), .02, s > 0); tube([roll(u / 30, .62) for u in range(31)], .022, GOLD(), res=8)
def books3():
    vi = lambda n, c: mat(n, c, rough=.20, coat=.8, emit=.26); cream_ = tint(mat('pages', rough=.5, emit=.22), [(.3, (.80, .48, .18)), (.5, (1, .80, .46)), (.7, (1, .90, .66))], 9, (.3, 6, 1), 3)
    U = lambda L: [P((x + 30) / 1.62, (y + 20) / 1.62)[:2] for x, y in L]
    def slab(L, z, h, m, edge=.040): L = ccw(U(L)); prism(L, h, z, m, .035, 4); edge and tube([(x, y, z + h) for x, y in L], edge, GOLD(), closed=True, res=8)
    slab([(478, 176), (604, 142), (660, 380), (558, 380)], -.10, .16, vi('b1', (.15, .0, .28))); slab([(500, 188), (594, 162), (640, 380), (580, 380)], .0, .13, cream_, 0)
    slab([(1044, 152), (1094, 184), (1040, 380), (986, 380)], -.16, .16, vi('b4', (.40, .0, .28))); slab([(1012, 124), (1062, 160), (1004, 380), (952, 380)], -.08, .16, vi('b3', (.90, .22, .01))); slab([(978, 104), (1032, 138), (972, 380), (914, 380)], .0, .16, vi('b2', (.16, .004, .30))); slab([(930, 98), (990, 112), (934, 380), (852, 380)], .06, .18, cream_, 0)
    F = [(612, 90), (930, 96), (860, 380), (638, 380)]; slab(F, .12, .24, vi('cover', (.21, .006, .31)), .050); I = ccw(U([(640, 116), (902, 121), (842, 380), (662, 380)])); tube([(x, y, .385) for x, y in I], .016, GOLD(), closed=True)
    for (x, y), sx in (((616, 94), 1), ((926, 100), -1)): prism(ccw(U([(x, y), (x + sx * 58, y), (x + sx * 40, y + 26), (x + sx * 24, y + 40), (x, y + 62)])), .08, .33, GOLD(), .03, 3)
    cluster(516, 82, 1.57, 74, -.06, 'violet', 4)
top_ = [('c', 292, 206, 2.05, 118, -.10, 'violet'), ('c', 716, 206, 1.02, 118, -.10, 'blue'), ('c', 112, 262, 2.75, 92, -.14, 'pink'), ('c', 936, 232, .36, 86, -.16, 'violet')]
top_l = [(150, 250, 196, 118, 1), (176, 262, 168, 138, 1), (160, 238, 218, 108, 0), (196, 246, 182, 124, 0), (214, 190, -128, 104, 1), (262, 196, -62, 104, 1), (276, 214, -30, 100, 0), (190, 178, -100, 96, 0), (238, 168, -78, 88, 2), (176, 206, 236, 100, 0), (120, 226, 160, 78, 2), (146, 206, 204, 92, 1), (262, 178, -108, 86, 2),
         (720, 214, -122, 104, 1), (744, 214, -76, 112, 1), (760, 218, -48, 108, 0), (880, 176, -58, 114, 1), (896, 190, -28, 110, 0), (888, 214, 2, 100, 0), (836, 150, -100, 94, 1), (790, 200, -140, 88, 2), (806, 168, -112, 90, 0), (870, 150, -74, 92, 2), (920, 204, -14, 82, 1), (770, 186, -84, 84, 2)]
top_f = [(204, 176, 66, .3, (-.22, -.20), PINK, 6), (130, 230, 42, .9, (-.30, -.38), ROSE, 5), (276, 212, 40, .2, (-.45, .20), ROSE, 5), (160, 156, 27, .5, (-.55, -.30), LILAC, 5), (246, 140, 25, 1.1, (-.60, .10), PINK, 5),
         (842, 186, 67, .1, (-.24, .18), PINK, 6), (728, 204, 43, .6, (-.42, -.16), LILAC, 5), (784, 214, 36, 1.0, (-.35, .10), ROSE, 5), (910, 160, 32, .4, (-.50, .42), ROSE, 5), (776, 158, 25, .2, (-.60, -.10), PINK, 5), (926, 214, 27, .7, (-.30, .50), LILAC, 5)]
foot_c = [('c', 236, 1412, 1.25, 96, .20, 'violet'), ('c', 776, 1412, 1.90, 96, .20, 'blue'), ('c', 52, 1330, 1.75, 86, .16, 'pink'), ('c', 958, 1326, 1.38, 86, .16, 'violet')]
foot_l = [(92, 1392, -148, 84, 1), (66, 1352, -112, 104, 2), (58, 1330, -84, 98, 1), (84, 1366, -60, 96, 0), (84, 1440, 118, 78, 1), (118, 1452, 62, 84, 0), (158, 1410, -42, 112, 1), (176, 1424, -12, 122, 0), (170, 1446, 24, 116, 0), (238, 1446, -40, 98, 0), (300, 1472, 4, 100, 2), (310, 1462, -24, 92, 1), (262, 1480, 34, 62, 1), (140, 1430, 14, 96, 1), (60, 1420, 176, 60, 0), (330, 1478, 12, 78, 0),
          (916, 1396, -30, 84, 1), (946, 1352, -70, 104, 2), (952, 1330, -98, 96, 1), (924, 1366, -120, 96, 0), (930, 1448, 58, 78, 1), (886, 1458, 128, 80, 0), (850, 1412, -138, 112, 1), (836, 1432, -168, 118, 0), (840, 1450, 158, 112, 0), (690, 1472, 176, 100, 2), (690, 1462, -154, 92, 1), (742, 1480, 140, 62, 1), (752, 1444, -118, 92, 0), (868, 1430, 170, 96, 1), (950, 1420, 4, 52, 0), (676, 1478, 170, 78, 0)]
foot_f = [(102, 1402, 68, .2, (-.10, -.16), PINK, 6), (196, 1444, 36, .5, (-.16, .10), LILAC, 5), (288, 1458, 49, .1, (-.14, .16), ROSE, 6), (56, 1346, 28, .8, (-.26, -.30), ROSE, 5), (150, 1356, 24, .2, (-.40, .14), PINK, 5), (350, 1480, 23, .4, (-.10, .20), LILAC, 5),
          (904, 1404, 68, .5, (-.10, .16), PINK, 6), (812, 1446, 36, .2, (-.16, -.10), LILAC, 5), (718, 1454, 50, .6, (-.14, -.16), ROSE, 6), (952, 1344, 28, .3, (-.26, .30), ROSE, 5), (856, 1354, 24, .9, (-.40, -.14), PINK, 5), (656, 1482, 23, .1, (-.10, -.20), LILAC, 5)]
def bed(crystals_, leaves, flowers, z):
    for _, x, y, a, L, dz, h in crystals_: cluster(x, y, a, L, z + dz, h, int(x))
    for i, (x, y, a, L, t) in enumerate(leaves): leaf3(x, y, -math.radians(a), L, z + .02 + .012 * (i % 7), t, .14 * (1 if i % 2 else -1), .24 + .10 * (i % 3), (.25 if i % 2 else -.25), seed=i)
    for i, (x, y, r, t, tl, pal, n) in enumerate(flowers): flower(x, y, r, z + (.50 if r > 40 else .68), t, tl, pal, n, .30 if r > 40 else .42, i + int(x))
def light():
    for o in [o for o in bpy.context.scene.collection.objects if o.type == 'LIGHT']: bpy.data.objects.remove(o)
    for d, e, ang, c in (((-.52, .72, 1.0), 2.7, .20, (1, .95, .87)), ((.85, -.10, .62), .85, .5, (.72, .76, 1)), ((.10, -1, .55), .55, .6, (1, .62, .72))): L = bpy.data.lights.new('sun', 'SUN'); L.energy, L.angle, L.color = e, ang, c; o = bpy.data.objects.new('sun', L); o.rotation_euler = Vector(d).to_track_quat('Z', 'Y').to_euler(); bpy.context.scene.collection.objects.link(o)
def who(path):
    """A second, quick picture for the painter: every object its own tone, and which way each surface faces."""
    m = bpy.data.materials.new('who'); m.use_nodes = True; N, K = m.node_tree.nodes, m.node_tree.links; N.clear(); o = N.new('ShaderNodeOutputMaterial'); e = N.new('ShaderNodeEmission'); g = N.new('ShaderNodeNewGeometry'); i = N.new('ShaderNodeObjectInfo'); a = N.new('ShaderNodeSeparateXYZ'); c = N.new('ShaderNodeCombineXYZ'); K.new(g.outputs['Normal'], a.inputs[0]); K.new(i.outputs['Random'], c.inputs[0])
    for k, n in ((1, 'X'), (2, 'Y')): q = N.new('ShaderNodeMath'); q.operation = 'MULTIPLY_ADD'; q.inputs[1].default_value = .5; q.inputs[2].default_value = .5; K.new(a.outputs[n], q.inputs[0]); K.new(q.outputs[0], c.inputs[k])
    K.new(c.outputs[0], e.inputs[0]); K.new(e.outputs[0], o.inputs[0]); S = bpy.context.scene; S.view_layers[0].material_override = m; S.cycles.samples = 1; S.cycles.use_denoising = False; S.cycles.pixel_filter_type = 'BOX'; S.cycles.filter_width = .01; S.view_settings.view_transform = 'Raw'; S.render.image_settings.color_depth = '16'; render(path.replace('.png', '_who.png')); print('rendered who', flush=True)
if __name__ == '__main__':
    W = int(os.environ.get('WIDTH', 2508)); reset(W, round(W * 1.531), 15.31, int(os.environ.get('SPP', 64))); light(); bpy.context.scene.cycles.max_bounces = 5
    paper(); frame3(); bed(top_, top_l, top_f, -.05); books3(); ribbon3(); bed(foot_c, foot_l, foot_f, .26)
    for t in ((118, 196, 2.6, 62, .2), (292, 132, 1.2, 50, .1), (900, 118, .9, 54, .1), (726, 146, 2.0, 46, .1)): tendril(*t)
    b = objs(); prism(ccw([(0, .56), (.60, 0), (0, -.56), (-.60, 0)]), .24, .10, DEEP(), .06, 5); prism(ccw([(0, .52), (.56, 0), (0, -.52), (-.56, 0)]), .20, .24, GOLD(), .08, 6); gem([(0, .37), (.20, .185), (.40, 0), (.20, -.185), (0, -.37), (-.20, -.185), (-.40, 0), (-.20, .185)], ((.45, .0, .22), (1, .05, .52), (1, .72, .92)), z=.42, height=.30); shine(-.10, .14, .74, .05, 1.8, .6, .8, .9); bpy.context.view_layer.update()
    for o in objs() - b: o.matrix_world = Matrix.Translation(P(505, 1478)) @ Matrix.Scale(.90, 4) @ o.matrix_world
    from shapely.geometry import Polygon, box as Box; from shapely.affinity import rotate; from shapely.ops import unary_union
    b = objs(); gallery_set.disc(1.30, gallery_set.RED); X = unary_union([rotate(Box(-.36, -.095, .36, .095), t).buffer(.035) for t in (45, -45)]).buffer(-.03).buffer(.03); x_ = lambda g: ccw(resample(list(X.buffer(g).exterior.coords)[:-1], 160)); prism(x_(.035), .09, .13, DEEP(), .035, 4); prism(x_(0), .09, .20, mat('white', (1, .97, .90), rough=.25, coat=.8, emit=.55, emit_color=(1, .97, .92)), .035, 4); bpy.context.view_layer.update()
    for o in objs() - b: o.matrix_world = Matrix.Translation(P(892, 292, 1.15)) @ Matrix.Scale(1.10, 4) @ o.matrix_world
    render(sys.argv[1]); print('rendered', W, flush=True)
    who(sys.argv[1])
