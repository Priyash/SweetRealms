"""The bottom menu on Home: mahogany bar, map crest, name plates and five icons.
SPP=32 SCALE=1 python home_dock.py OUT_DIR [name …]
One unit is 100 points of the 1000-point drawing that HomeDock.swift is measured on."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from counters import GOLD, DEEP, puff, mix, grow, shine, star_line
from pieces import lathe
from shapely.geometry import Polygon, Point, box as Box
from shapely.ops import unary_union
from treasure import resample

EDGE = lambda: once('edge', lambda: mat('edge', (.20, .035, .012), .3, .35, .3, .02))
def ring(line, r, z, m=None, **k): return tube([(x, y, z) for x, y in line], r, m or GOLD(), closed=True, res=8, **k)
def ccw(p): return p if Polygon(p).exterior.is_ccw else p[::-1]
def ell(rx, ry, n=100, x=0, y=0): return [(x + rx * math.cos(TAU * i / n), y + ry * math.sin(TAU * i / n)) for i in range(n)]
def plum(): return once('plum', lambda: tint(mat('plum', rough=.16, coat=.9, emit=.24), [(.25, (.10, .004, .17)), (.55, (.17, .010, .27)), (.85, (.26, .025, .38))], .7, distort=.4))
def violet(): return once('violet', lambda: tint(mat('violet', rough=.14, coat=1, emit=.34), [(.25, (.20, .008, .42)), (.55, (.33, .015, .60)), (.85, (.50, .05, .78))], .7, distort=.4))

# ---------------------------------------------------------------- bar, crest, plates
def mahogany():
    def make():
        m = tint(mat('mahogany', rough=.42, coat=.28, emit=.10), [(.22, (.085, .012, .005)), (.46, (.190, .034, .012)), (.62, (.260, .054, .018)), (.82, (.360, .090, .030))], .9, (.42, 3.4, 2), 7, .9); bump(m, 1.4, .30, (.8, 14, 6), 6, .012); return m
    return once('mahogany', make)
def bar(w=10.0, h=1.96):
    R = h / 2 - .06; line = rrect(w - .28, h - .28, R - .10, 26); inside = Polygon(line)
    prism(ccw(grow(line, .150)), .16, -.26, EDGE(), .06, 5); prism(ccw(grow(line, .02)), .16, -.18, DEEP(), .04, 4)
    H = h - .30; cuts = [H / 2 + .1, H / 6 + .02, -H / 6 - .01, -H / 2 - .1]
    for k in range(3):   # three planks with a soft seam between
        p = inside.intersection(Box(-w, cuts[k + 1] + .008, w, cuts[k] - .008)); o = prism(ccw(resample(list(p.exterior.coords)[:-1], 200)), .14, -.03, mahogany(), .022, 3)
        o.location.z += (0, .008, -.004)[k]
    ring(line, .112, .07); ring(grow(line, -.122), .024, .075, DEEP()); ring(grow(line, -.195), .015, .055)
    for s in (-1, 1): swirl(s * (w / 2 - .46), -.02, .16, 1.25, math.pi / 2 if s < 0 else math.pi / 2, -s, .038, .10, 1.0, GOLD())
def crest_line():
    half = [(.0, .94), (.32, 1.07), (.74, .99), (1.05, .64), (1.13, .14), (1.02, -.36), (.88, -.74), (.74, -1.02), (.40, -1.11), (.0, -1.12)]
    p = spline(half + [(-x, y) for x, y in half[-2:0:-1]], 360, True); return ccw(resample([(q.x, q.y) for q in p], 260))
def crest():
    p = crest_line(); prism(ccw(grow(p, .150)), .16, -.24, EDGE(), .06, 5); prism(ccw(grow(p, .03)), .20, -.14, DEEP(), .05, 5); prism(ccw(grow(p, -.02)), .10, -.02, plum(), .03, 4)
    ring(p, .108, .10); ring(grow(p, -.118), .024, .10, DEEP()); ring(grow(p, -.175), .015, .07)
    for s in (-1, 1):   # laurel, from the plate up the sides
        for i in range(5):
            t = i / 4; x, y = s * (.80 + .34 * t ** .8), -1.04 + .84 * t; a = .18 + .98 * t; L = .54 - .08 * t
            leaf(x, y, L, .135, a if s > 0 else math.pi - a, .25 + .03 * i, GOLD(), .10)
def plate(w=1.56, h=.50, m=None, r=.042):
    p = rrect(w - 2 * r - .03, h - 2 * r - .03, (h - 2 * r - .03) / 2 - .004, 18); prism(ccw(grow(p, r * 1.35)), .08, -.09, EDGE(), .025, 4); prism(ccw(p), .12, -.02, m or plum(), .05, 6); ring(p, r, .03); ring(grow(p, -r * 1.05), r * .22, .045, DEEP())
def plate_map(): plate(1.66, .60, violet(), .052)

# ---------------------------------------------------------------- icons, about two units each
def lean(before, x=0, y=0, z=0):
    R = Matrix.Rotation(z, 4, 'Z') @ Matrix.Rotation(x, 4, 'X') @ Matrix.Rotation(y, 4, 'Y'); bpy.context.view_layer.update()
    for o in objs() - before: o.matrix_world = R @ o.matrix_world
def paper(): return once('paper', lambda: tint(mat('paper', rough=.55, emit=.24), [(.25, (.90, .62, .33)), (.50, (.98, .76, .47)), (.78, (1, .86, .60))], .9))
def ink(): return once('sepia', lambda: mat('sepia', (.42, .13, .03), rough=.5, emit=.12))
def aqua(): return enamel('aq', (.0, .22, .38), (.02, .50, .66), (.30, .88, .92), .40)

def shop():
    b = objs(); prism(rrect(1.62, 1.16, .06, 5), .60, -.30, violet(), .04).matrix_world = Matrix.Translation((0, -.34, 0))
    for x in (-.80, .80): prism(ccw([(x - .10, -.92), (x + .10, -.92), (x + .10, .24), (x - .10, .24)]), .72, -.28, GOLD(), .05)
    prism(ccw(rrect(1.98, .26, .10, 8)), .86, -.22, GOLD(), .07, 5).matrix_world = Matrix.Translation((0, -.94, 0))
    for x in (-.46, .46):
        w = [(x + a, y - .36) for a, y in rrect(.40, .62, .09, 6)]; prism(ccw(w), .06, .03, aqua(), .02); ring(w, .038, .07)
    d = [(-.20, -.80), (.20, -.80), (.20, -.28)] + [(.20 * math.cos(t), -.28 + .20 * math.sin(t)) for t in [math.pi * i / 14 for i in range(1, 14)]] + [(-.20, -.28)]
    prism(ccw(d), .06, .05, once('lit', lambda: mat('lit', (1, .52, .10), rough=.3, emit=.9)), .02); ring(d, .038, .10); ball(.10, -.52, .12, .035, GOLD())
    N = 5; W0, W1 = .90, 1.10; top, bot = .92, .26
    for i in range(N):   # awning: each stripe bulges a little and ends in a scallop
        m = once('awr', lambda: mat('awr', (.80, .012, .035), rough=.22, coat=.8, emit=.22)) if i % 2 == 0 else once('aww', lambda: mat('aww', (1, .90, .78), rough=.28, coat=.6, emit=.24)); M, K = 8, 12; v, f = [], []
        for r_ in range(K + 1):
            t = r_ / K; W = W0 + (W1 - W0) * t
            for c in range(M + 1):
                u = c / M; x = -W + 2 * W * (i + u) / N; bulge = math.sin(math.pi * u); y = top + (bot - top) * t - .20 * bulge ** .7 * max(0, t - .72) / .28; v.append((x, y, .10 + .62 * math.sin(t * math.pi / 2) + .07 * bulge))
        for r_ in range(K):
            for c in range(M): a = r_ * (M + 1) + c; f.append((a, a + M + 1, a + M + 2, a + 1))
        o = mesh('aw', v, f, m, smooth=True); o.modifiers.new('s', 'SOLIDIFY').thickness = .07
    prism(ccw(rrect(1.94, .20, .09, 8)), .36, .10, GOLD(), .07, 5).matrix_world = Matrix.Translation((0, .96, .04)); lean(b, x=-.06)

def potion():
    b = objs(); c = ell(.84, .84, 160); level = .16
    ramp = [(0, (.08, .0, .20)), (.35, (.24, .0, .50)), (.65, (.48, .01, .78)), (1, (.86, .16, .95))]; glass = [(0, (.34, .20, .62)), (.5, (.62, .48, .90)), (1, (.92, .86, 1))]
    def paint(x, y, h):
        surface = level + .05 * math.cos(x * 3.2); q = min(1, max(0, (surface - y) / .035)); body = mix(ramp, .18 + .52 * h - .10 * x + .55 * math.exp(-((x - .22) ** 2 + (y + .40) ** 2) / .16)); body = lerp(body, (1, .52, .98), .55 * math.exp(-((y - surface + .05) / .05) ** 2)); return lerp(mix(glass, .15 + .75 * h * (.6 + .4 * y)), body, q)
    prism(ccw(grow(c, .115)), .16, -.22, EDGE(), .06, 5); prism(ccw(grow(c, .02)), .16, -.12, DEEP(), .04); ring(c, .070, .0)
    puff(c, .66, once('brew', lambda: mat('brew', rough=.07, coat=1, emit=.42, attr='Col')), paint, (0, 0), 0)
    g = once('neck', lambda: mat('neck', (.66, .55, .92), rough=.06, coat=1, emit=.28)); lathe([(.30, .66), (.245, .80), (.235, 1.02), (.28, 1.08)], g); lathe([(.24, 1.00), (.36, 1.01), (.385, 1.07), (.36, 1.13), (.24, 1.14)], GOLD()); lathe([(.235, 1.12), (.28, 1.22), (.31, 1.44), (.27, 1.50), (.001, 1.51)], wood('honey'))
    shine(-.40, .36, .62, .17, .62, 1.3, -.62, .72); shine(-.62, .02, .50, .06, .8, 1.4, -.2, .55); hi = once('fizz', lambda: mat('fizz', (1, .80, 1), rough=.2, emit=.7, alpha=.6))
    for x, y, r in ((.30, -.18, .055), (.10, -.36, .04), (.42, -.40, .035)): ball(x, y, .62, r, hi, 1, 1, .3)
    lean(b, z=-.14)

def chart():
    """An open chart: two pages that rise from the fold, with a compass."""
    b = objs(); X, Y, N, M = 1.30, .80, 60, 14
    def z(u): a = abs(u); return .34 * math.sin(math.pi * min(1, a * 1.02) ** .72) ** .9 * (1 - .28 * a) + .06
    def at(u, v): a = abs(u); return (X * u * (1 + .03 * v), Y * v + .17 * math.sin(math.pi * min(1, a * 1.0) ** .8) - .10 * (1 - a) ** 3 - .02 * a, z(u))
    for k, (gx, gy, dz, m) in enumerate(((1.045, 1.07, -.16, EDGE()), (1.02, 1.03, -.09, DEEP()), (1.0, 1.0, 0, paper()))):
        v, f = [], []
        for j in range(M + 1):
            for i in range(N + 1): p = at(i / N * 2 - 1, j / M * 2 - 1); v.append((p[0] * gx, p[1] * gy, p[2] + dz))
        for j in range(M):
            for i in range(N): a = j * (N + 1) + i; f.append((a, a + 1, a + N + 2, a + N + 1))
        o = mesh('page', v, f, m, smooth=True); s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = .05
    edge = [at(-1 + 2 * i / 80, 1) for i in range(81)] + [at(1, 1 - 2 * i / 24) for i in range(1, 25)] + [at(1 - 2 * i / 80, -1) for i in range(1, 81)] + [at(-1, -1 + 2 * i / 24) for i in range(1, 24)]
    tube([(x, y, q + .01) for x, y, q in edge], .030, GOLD(), closed=True); tube([(*at(0, -1 + 2 * i / 20)[:2], z(0) + .008) for i in range(21)], .016, ink())
    def line(pts, r=.020, closed=False): tube([(*(q := at(u, v))[:2], q[2] + .012) for u, v in [(p.x, p.y) for p in spline(pts, 50, closed)]], r, ink(), closed=closed)
    land = once('land', lambda: mat('land', (.80, .40, .12), rough=.5, emit=.16)); sea = once('sea', lambda: mat('sea', (.16, .56, .66), rough=.4, emit=.2))
    def shape(pts, m):
        q = [(p.x, p.y) for p in spline(pts, 40, True)]; c_ = [sum(k) / len(q) for k in zip(*q)]; v = [(*(w := at(a, b_))[:2], w[2] + .010) for a, b_ in q]; w = at(*c_); mesh('land', v + [(w[0], w[1], w[2] + .012)], [((i + 1) % len(q), i, len(q)) if Polygon(q).exterior.is_ccw is False else (i, (i + 1) % len(q), len(q)) for i in range(len(q))], m)
    shape([(-.84, .42), (-.70, .66), (-.46, .62), (-.24, .54), (-.22, .32), (-.42, .20), (-.68, .18)], land); shape([(-.80, -.34), (-.62, -.22), (-.52, -.44), (-.60, -.66), (-.78, -.60)], sea); shape([(.52, -.52), (.70, -.44), (.86, -.56), (.74, -.74), (.56, -.70)], land)
    trail = [(p.x, p.y) for p in spline([(-.44, -.50), (-.28, -.24), (-.10, -.34), (.10, -.20), (.26, -.42), (.46, -.56)], 66)]
    for k in range(0, len(trail) - 4, 7): tube([(*(w := at(*trail[q]))[:2], w[2] + .014) for q in range(k, k + 4)], .024, ink())
    for a, b_ in ((-.13, -.09), (-.13, .09)): line([(-.72 + a * .3, -.02 + b_ * .6), (-.64 - a * .3, -.02 - b_ * .6)], .018)
    c = objs(); prism(ccw(ell(.40, .40, 60)), .08, 0, aqua(), .03); ring(ell(.41, .41, 80), .070, .04)
    for i in range(8): a = TAU * i / 8; tube([(.44 * math.cos(a), .44 * math.sin(a), .03), (.60 * math.cos(a), .60 * math.sin(a), .02)], .038, GOLD(), taper=lambda t: 1.1 - .9 * t)
    prism(ccw(star(4, .33, .085)), .07, .07, once('needle', lambda: mat('needle', (.86, .98, 1), rough=.12, coat=1, emit=.5)), .015); prism(ccw(star(4, .19, .07, math.pi / 4)), .05, .055, aqua(), .012); ball(0, 0, .12, .05, GOLD()); group(c, x=.62, y=.24, z=.44)

def clipboard():
    b = objs(); p = rrect(1.52, 1.78, .22, 12); prism(ccw(grow(p, .12)), .14, -.22, EDGE(), .05, 5); prism(ccw(p), .20, -.08, violet(), .07, 6); ring(p, .062, .0)
    q = [(x, y - .08) for x, y in rrect(1.14, 1.34, .12, 10)]; prism(ccw(q), .08, .08, paper(), .025, 4); ring(q, .022, .11, DEEP())
    k = once('tick', lambda: mat('tick', (.92, .22, .02), .35, .18, .8, .26, (1, .24, .0))); tube([(-.30, .20, .20), (-.08, -.04, .22), (.34, .44, .20)], .088, k, smooth=False)
    for y in (-.32, -.54): ball(-.38, y, .14, .046, k, 1, 1, .6); tube([(-.22, y, .13), (.38, y, .13)], .030, ink())
    tube([(-.44, .92, .10), (.44, .92, .10)], .135, violet())
    for x in (-.44, .44): tube([(x, .92 + .20 * math.cos(t), .10 + .20 * math.sin(t)) for t in [TAU * i / 30 for i in range(30)]], .062, GOLD(), closed=True)
    lean(b, x=-.12, y=.10, z=-.15)

def book():
    b = objs(); w, h = 1.50, 1.74; cover = rrect(w, h, .12, 8); prism(ccw(grow(cover, .02)), .12, -.44, violet(), .05); prism(ccw([(x + .05, y + .0) for x, y in rrect(w - .14, h - .12, .06, 5)]), .56, -.20, paper(), .02)
    for i in range(5): z_ = -.36 + i * .075; tube([(-w / 2 + .10, -h / 2 + .052, z_), (w / 2 - .02, -h / 2 + .052, z_)], .010, DEEP())
    prism(ccw(cover), .14, .10, violet(), .06, 6); lathe([(.30, -h / 2), (.31, 0), (.30, h / 2)], violet()).matrix_world = Matrix.Translation((-w / 2 + .06, 0, -.17)) @ Matrix.Diagonal((.62, 1, 1.05, 1))
    ring(cover, .055, .13); ring(rrect(w - .34, h - .34, .06, 6), .018, .175); ring(rrect(w, h, .12, 8), .050, -.46)
    for sx in (-1, 1):
        for sy in (-1, 1): prism(ccw([(sx * (w / 2 + .02), sy * (h / 2 + .02)), (sx * (w / 2 - .34), sy * (h / 2 + .02)), (sx * (w / 2 - .22), sy * (h / 2 - .20)), (sx * (w / 2 + .02), sy * (h / 2 - .34))]), .10, .17, GOLD(), .035)
    d = lambda s: [(0, s * 1.05), (-s, 0), (0, -s * 1.05), (s, 0)]; prism(ccw(d(.50)), .10, .20, GOLD(), .04, 5); prism(ccw(star(4, .56, .30, 0)), .06, .18, GOLD(), .03); o = [q for i in range(4) for q in (d(.35)[i], tuple((d(.35)[i][k] + d(.35)[(i + 1) % 4][k]) / 2 for k in (0, 1)))]; c = objs(); gem(o, PAL['ice'], .45, .75, .22, 2, emit=.5); group(c, z=.27)
    lean(b, x=-.42, y=.26, z=.20)

SET = dict(HomeDockBar=(bar, 2200, 10.24, 2.24, 0), HomeDockCrest=(crest, 1100, 2.95, 2.85, -.02), HomeDockPlate=(plate, 700, 1.66, .60, 0), HomeDockPlateMap=(plate_map, 760, 1.78, .72, 0),
           HomeShop=(shop, 900, 2.55, 2.55, 0), HomePotion=(potion, 900, 2.75, 2.75, .30), HomeChart=(chart, 1100, 2.95, 2.40, .05), HomeClipboard=(clipboard, 900, 2.60, 2.60, .05), HomeBook=(book, 900, 2.70, 2.70, 0))
if __name__ == '__main__':
    out = sys.argv[1]; S = float(os.environ.get('SCALE', 1)); os.makedirs(out, exist_ok=True)
    for n in sys.argv[2:] or SET:
        f, px, w, h, cy = SET[n]; reset(int(px * S), int(round(px * S * h / w)), max(w, h), int(os.environ.get('SPP', 32))); bpy.context.scene.camera.location.y = cy; f(); render(f'{out}/{n}.png'); print('rendered', n, flush=True)
