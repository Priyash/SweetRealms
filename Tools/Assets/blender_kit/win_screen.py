"""Level Complete and the gameplay top bar, modelled on the owner's "Level 31 / Level Complete" picture.
SPP=48 python win_screen.py OUT [name …]      then install_level_screens.py"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from level_screens import *
from shapely.geometry import Polygon, Point, LineString
from shapely.ops import unary_union

def outline(p):
    c = list(p.exterior.coords)[:-1]; return c if p.exterior.is_ccw else c[::-1]
def closed_spline(pts, n=160): return [(p[0], p[1]) for p in spline([(x, y, 0) for x, y in pts], n, closed=True)]
def cream(lo, hi): return ramp('cream%.2f' % hi, [(0, (.86, .62, .40)), (.45, (.97, .82, .62)), (1, (1, .93, .80))], 'Y', lo, hi, .42, .25, .34)
def orchid(lo, hi, axis='Y'): return ramp('orchid%.2f%s' % (hi, axis), [(0, (.17, .005, .24)), (.45, (.40, .015, .47)), (1, (.72, .10, .74))], axis, lo, hi, .42, .22, .36)

# ---------------------------------------------------------------- stars
def win_star():
    """Three layers: amber edge, honey cushion, and ten bright facets that meet at a point."""
    def soft(r, k, b): return outline(Polygon(star(5, r, r * k)).buffer(-b).buffer(b + .02, quad_segs=9))
    edge = once('amber', lambda: mat('amber', (.90, .24, .02), .25, .22, .9, .34, (1, .28, .02))); honey = once('honey', lambda: mat('honey', (1, .56, .04), .15, .16, 1, .46, (1, .50, .03)))
    prism(soft(1.0, .60, .11), .34, 0, edge, .075, 6); prism(soft(.90, .60, .10), .30, .13, honey, .07, 6)
    q = [Vector((x, y, 0)) for x, y in star(5, .80, .455)]; v = [(p.x, p.y, .33) for p in q] + [(0, 0, .56)]; f = [(i, (i + 1) % 10, 10) for i in range(10)]
    pal = [((1, .60, .04), (1, .86, .22)), ((1, .78, .14), (1, .97, .52))]; col = [[pal[(i + (i // 2 == 0)) % 2][0]] * 2 + [pal[i % 2][1]] for i in range(10)]
    m = once('sunface', lambda: mat('sunface', rough=.14, coat=1, emit=.62, attr='Col')); o = mesh('sun', v, f, m, col)

# ---------------------------------------------------------------- ribbon
def sheet(fn, n=70, m=12, material=None, thick=.03, name='sheet'):
    v = [fn(i / n, j / m) for i in range(n + 1) for j in range(m + 1)]; k = m + 1
    o = mesh(name, v, [(i * k + j, (i + 1) * k + j, (i + 1) * k + j + 1, i * k + j + 1) for i in range(n) for j in range(m)], material, smooth=True); s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = thick; return o
def band():
    """The arched front of the ribbon. 7.20 wide over the 9.2-unit picture."""
    W, H, B = 7.20, 1.52, .50
    def fn(t, u): x = t * 2 - 1; bow = B * (1 - x * x); sag = .05 * math.sin(u * math.pi); return (x * W / 2, bow + (u - .5) * H * (1 + .04 * x * x) - .25, .55 * (1 - x * x) + sag)
    sheet(fn, 90, 14, orchid(-1.0, 1.2), .05)
    for e in (0, 1): tube([tuple(Vector(fn(i / 90, e)) + Vector((0, (.03 if e else -.03), .05))) for i in range(91)], .050, gold())
    for u in (.10, .90): tube([tuple(Vector(fn(i / 90, u)) + Vector((0, 0, .05))) for i in range(91)], .014, gold())
    for s in (0, 1): tube([tuple(Vector(fn(s, j / 10)) + Vector((0, 0, .05))) for j in range(11)], .038, gold())
def tail():
    """Left tail with its fold. The right one is its mirror image."""
    def fn(t, u):
        notch = .62 * (1 - abs(u * 2 - 1)); L = 2.35 - notch * t ** 2; x = 1.05 - L * t; y = -.02 + .16 * math.sin(t * 3.4) - .34 * t + (u - .5) * (1.40 + .18 * t); return (x, y, -.30 + .22 * math.sin(t * 5.0) + .10 * u)
    sheet(fn, 60, 14, orchid(-1.3, 1.0), .05)
    for e in (0, 1): tube([tuple(Vector(fn(i / 60, e)) + Vector((0, (.02 if e else -.02), .05))) for i in range(61)], .048, gold())
    tube([tuple(Vector(fn(1, j / 20)) + Vector((-.02, 0, .05))) for j in range(21)], .048, gold())
    c = Vector(fn(1, 0)); swirl(c.x + .10, c.y + .04, .12, 1.2, math.pi * .9, -1, .042, c.z + .10, .6)
    d = once('foldm', lambda: mat('foldm', (.11, .003, .15), rough=.4, coat=.3, emit=.22)); prism([(.36, -1.00), (1.10, -.86), (1.10, .30), (.60, .10)][::1], .05, .10, d, .02); tube([(.36, -1.00, .14), (.74, -1.04, .14), (1.10, -.86, .14)], .045, gold())

# ---------------------------------------------------------------- plaque, crystals, moon, buttons
def plaque():
    h = [(0, -1.32), (.62, -1.10), (1.55, -1.02), (2.45, -.86), (2.94, -.40), (2.90, .05), (2.66, .40), (2.72, .70), (2.10, .92), (1.55, .98), (1.18, 1.22), (.60, 1.26)]
    p = closed_spline(h + [(0, 1.27)] + [(-x, y) for x, y in h[:0:-1]], 260); p = outline(Polygon(p).buffer(0))
    prism(p, .22, 0, cream(-1.3, 1.3), .04, 4); tube([(x, y, .12) for x, y in p], .125, gold(), closed=True); q = outline(Polygon(p).buffer(-.20)); tube([(x, y, .115) for x, y in q], .022, darkgold(), closed=True)
    for s in (-1, 1):
        swirl(s * 2.44, .56, .21, 1.3, math.pi * (.70 if s > 0 else .30), s, .050, .26, 1.0); swirl(s * 2.52, -.52, .17, 1.2, math.pi * (1.25 if s > 0 else 1.75), -s, .042, .26, .9)
        leaf(s * 1.36, 1.10, .52, .11, .35 if s > 0 else math.pi - .35, .20, gold(), .06); leaf(s * .30, -1.22, .50, .10, .42 if s > 0 else math.pi - .42, .20, gold(), .06)
    stud(0, -1.26, .15, 'pink', .26, 1.2)
def crystal(x, y, L, w, lean, pal, z=0, seed=1, emit=.30):
    """Six-sided column with a cut point, standing at (x, y)."""
    P = PAL[pal]; n = 6; v = []; r = random.Random(seed)
    for t, k in ((0, .72), (.12, .96), (.70, 1.0)): v += [(w * k * math.cos(TAU * i / n + .30), t * L + (.05 * L * math.sin(TAU * i / n) if t > .5 else 0), w * k * math.sin(TAU * i / n + .30)) for i in range(n)]
    tip = len(v); v += [(w * .10, L, w * .05)]; f = [(a * n + i, a * n + (i + 1) % n, (a + 1) * n + (i + 1) % n, (a + 1) * n + i) for a in range(2) for i in range(n)] + [(2 * n + i, 2 * n + (i + 1) % n, tip) for i in range(n)]; f = [q[::-1] for q in f] + [tuple(range(n))]
    col = []
    for q in f:
        c = sum((Vector(v[i]) for i in q), Vector()) / len(q); e = [Vector(v[i]) for i in q]; nr = (e[1] - e[0]).cross(e[2] - e[0]).normalized(); lit = nr.dot(Vector((-.55, .45, .70))); b = min(1, max(0, .30 + .56 * lit + r.uniform(-.16, .16))); row = []
        for i in q: k = min(1, max(0, b + .20 * (v[i][1] / L - .4))); row.append(lerp(P[0], P[1], k * 2) if k < .5 else lerp(P[1], P[2], (k * 2 - 1) * .8))
        col.append(row)
    m = once('crys%.2f' % emit, lambda: mat('crys', rough=.07, coat=1, emit=emit, attr='Col', trans=.25)); o = mesh('crystal', v, f, m, col); bevel(o, w * .05, 2, .3); o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(lean, 4, 'Z') @ Matrix.Rotation(.12, 4, 'X'); return o
def crystals():
    """Left-hand cluster: tall violet columns behind, golden ones at their feet."""
    for x, y, L, w, a, p, z in ((.12, -.95, 1.95, .40, .10, 'amethyst', -.3), (-.44, -.95, 1.35, .30, .42, 'amethyst', -.1), (.66, -.95, 1.25, .28, -.36, 'amethyst', -.1), (-.82, -1.0, .92, .24, .74, 'citrine', .25), (-.30, -1.05, .84, .23, .26, 'citrine', .45), (.26, -1.05, .72, .21, -.16, 'citrine', .5), (.76, -1.0, .74, .20, -.62, 'citrine', .35), (-1.02, -1.0, .52, .17, 1.05, 'citrine', .4)): crystal(x, y, L, w, a, p, z, int(x * 100) % 17 + 3)
def warm(): return once('warm', lambda: mat('warm', (1, .60, .13), .85, .24, .5, .26, (1, .50, .06)))
def moon():
    arc = [(.74 * math.cos(a), .74 * math.sin(a), 0) for a in [math.radians(68 + 250 * i / 80) for i in range(81)]]; tube(arc, .30, warm(), taper=lambda t: max(.03, math.sin(math.pi * t) ** .75), flat=.62)
    for k in (-1, 1): tube([(r_ * math.cos(a), r_ * math.sin(a), .13) for a, r_ in [(math.radians(80 + 226 * i / 60), .74 + k * .19 * math.sin(math.pi * i / 60) ** .75) for i in range(61)]], .020, darkgold())
    for x, y, s, r_, f in ((-.62, .10, .17, 1.2, 1), (-.56, -.38, .15, 2.4, -1), (-.10, -.74, .13, 3.6, 1)): swirl(x, y, s, 1.25, r_, f, .030, .30, .9)
    for x, y, L, a_ in ((-.50, -.02, .66, .95), (-.50, -.08, .70, .42), (-.50, -.14, .58, -.12)): leaf(x, y, L, .13, a_, .16, gold(), .08)
    b = objs(); star5(.24, None, 0, .12); group(b, x=.12, y=.62, z=.2)
def bar():
    """The gold bed that joins the two buttons. Drawn on a 7.6 x 2.5 field."""
    c = Point(-2.62, 0).buffer(1.16, quad_segs=40); r_ = LineString([(-.72, 0), (2.62, 0)]).buffer(1.10, quad_segs=40); n = Polygon([(-2.3, .62), (-.6, .62), (-.6, -.62), (-2.3, -.62)]); u = unary_union([c, r_, n]).buffer(.22).buffer(-.22, quad_segs=16)
    p = outline(u); prism(p, .30, 0, warm(), .12, 7); q = outline(u.buffer(-.10)); tube([(x, y, .17) for x, y in q], .018, darkgold(), closed=True)
    for s in (-1, 1): leaf(-1.40, s * .60, .44, .10, s * .5, .16, gold(), .05); leaf(-1.40, s * .60, .44, .10, math.pi - s * .5, .16, gold(), .05)
def again():
    disc(0, 0, .97, orchid(-1, 1), .22); ring(0, 0, .97, .055, .11)
    face = once('sunny', lambda: mat('sunny', (1, .74, .26), .2, .2, 1, .55, (1, .66, .16)))
    for k in range(2):
        a = k * math.pi + .52; R = .47; tube([(R * math.cos(a + i * .112), R * math.sin(a + i * .112), .22) for i in range(18)], .110, face, flat=.7)
        c = Vector((R * math.cos(a), R * math.sin(a))); t = Vector((math.sin(a), -math.cos(a))); n = Vector((math.cos(a), math.sin(a))); prism([tuple(c + n * .27 - t * .02), tuple(c + t * .37), tuple(c - n * .27 - t * .02)], .16, .22, face, .04)
def go():
    p = rrect(5.0, 1.62, .80, 30); prism(p, .34, 0, ramp('go', [(0, (.015, .19, .005)), (.42, (.05, .44, .01)), (.80, (.20, .70, .05)), (1, (.46, .90, .16))], 'Y', -.8, .8, .10, 1, .36), .16, 9); tube([(x, y, .10) for x, y in p], .035, once('limerim', lambda: mat('limerim', (.55, .85, .15), .3, .2, 1, .4)), closed=True)

# ---------------------------------------------------------------- gameplay top bar
def topbar():
    b = objs(); framed(rrect(2.36, .90, .20, 14), cream(-.45, .45), .042); group(b, x=.06, y=-.10); title_plate(.02, .37, .70, .160)
    s = rounded([(-.39, .50), (.39, .50), (.42, .10), (.40, -.36), (0, -.60), (-.40, -.36), (-.42, .10)], .07); b = objs(); framed(s, cream(-.6, .5), .044, .16); group(b, x=1.555, y=-.02, z=.06)
    disc(-1.50, -.02, .485, ramp('well2', [(0, (.10, .008, .30)), (.6, (.26, .03, .56)), (1, (.52, .13, .80))], 'Y', -.5, .5), .12, .08); ring(-1.50, -.02, .490, .050, .16); ring(-1.50, -.02, .428, .010, .16, darkgold())
def rose_badge(): disc(0, 0, .93, ramp('rose', [(0, (.42, .0, .16)), (.5, (.80, .02, .32)), (1, (1, .28, .58))], 'Y', -1, 1, .12), .2); ring(0, 0, .93, .12, .10)

WIN = dict(WinStar=(win_star, 960, 960, 2.36), RibbonBand=(band, 1800, 700, 7.6), RibbonTail=(tail, 820, 640, 2.9), ScorePlaque=(plaque, 1500, 720, 6.4), WinCrystals=(crystals, 800, 760, 2.9), WinMoon=(moon, 640, 640, 2.4), WinBar=(bar, 1900, 640, 7.8), WinReplay=(again, 512, 512, 2.12), WinNext=(go, 1500, 520, 5.3), LevelHUD=(topbar, 2304, 780, 4.10), CountBadge=(rose_badge, 320, 320, 2.16))
if __name__ == '__main__':
    k = float(os.environ.get('K', 1)); spp = int(os.environ.get('SPP', 40)); os.makedirs(sys.argv[1], exist_ok=True)
    for n in sys.argv[2:] or WIN:
        f, w, h, span = WIN[n]; reset(int(w * k), int(h * k), span, spp); f(); render(f'{sys.argv[1]}/{n}.png'); print('rendered', n, flush=True)
