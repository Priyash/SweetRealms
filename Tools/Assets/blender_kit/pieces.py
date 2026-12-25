"""Board pieces: jewels, power-ups and blockers. Usage: python pieces.py OUT_DIR [name …]"""
import sys, os, math; sys.path.insert(0, os.path.dirname(__file__))
from kit import *

def motif(n, r, pal, z=.42, w=.34, rot=0, inner=.18):
    """Engraved light flower seen through the table."""
    m = once('motif' + pal, lambda: mat('motif', rough=.15, coat=1, emit=.34, attr='Col')); a, b, c = PAL[pal]; v, f, k = [], [], []
    for i in range(n):
        t = rot + TAU * i / n; L = r if i % 2 == 0 or n < 8 else r * .72; d, s = (math.cos(t), math.sin(t)), (-math.sin(t), math.cos(t)); q = len(v)
        v += [(0, 0, z), (d[0] * L * .45 + s[0] * L * w * .5, d[1] * L * .45 + s[1] * L * w * .5, z), (d[0] * L, d[1] * L, z), (d[0] * L * .45 - s[0] * L * w * .5, d[1] * L * .45 - s[1] * L * w * .5, z), (d[0] * L * .45, d[1] * L * .45, z + .05)]
        for x, y in ((0, 3), (3, 2), (2, 1), (1, 0)): f.append((q + x, q + y, q + 4)); k.append([lerp(b, c, .80 if x in (2, 1) else .30), lerp(b, c, .55), lerp(c, (1, 1, 1), .10)])
    return mesh('motif', v, f, m, k)

def heart(s=1, n=200):
    p = []
    for i in range(n):
        t = TAU * i / n; p.append((s * .0605 * 16 * math.sin(t) ** 3, s * (.0605 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) + .10)))
    return p[::-1]

def coarse(p, k): return [p[int(i * len(p) / k)] for i in range(k)]

def ruby():
    h = heart(.98); gem(coarse(h, 20), PAL['ruby'], .50, .78, .44, 4, center=(0, .06)); frame(h, .088)
    for s in (-1, 1):
        swirl(s * .52, -.42, .20, 1.25, 1.9 if s > 0 else math.pi - 1.9, s, .050, .24)
        for k, (x, y, a) in enumerate(((.90, -.12, 1.05), (.80, -.34, .85), (.62, -.56, .62))): leaf(s * x, y, .36, .085, a if s > 0 else math.pi - a, .10, gold(), .06)
    stud(0, .74, .135, 'pink'); stud(0, -.86, .12, 'pink')

def sapphire():
    o = [(.98 * math.cos(math.pi / 2 + TAU * i / 6), 1.02 * math.sin(math.pi / 2 + TAU * i / 6)) for i in range(6)]
    f = [q for i in range(6) for q in (o[i], tuple((o[i][k] + o[(i + 1) % 6][k]) / 2 for k in (0, 1)))]
    gem(f, PAL['sapphire'], .60, .82, .40, 7); motif(8, .56, 'ice', .43, .40, math.pi / 2)
    frame([q for i in range(6) for q in [tuple(o[i][k] + (o[(i + 1) % 6][k] - o[i][k]) * j / 8 for k in (0, 1)) for j in range(8)]], .072)
    stud(0, .90, .15, 'sapphire')
    for s in (-1, 1):
        stud(s * .84, -.45, .13, 'sapphire'); tube(spline([(s * .92, .05, .12), (s * .98, -.18, .2), (s * .90, -.42, .25), (s * .62, -.66, .24), (s * .36, -.78, .14)], 40), .070, gold(), taper=lambda t: .15 + math.sin(math.pi * t) * .95)

def emerald():
    c, w, h = .34, .90, .92; o = [(w - c, h), (-w + c, h), (-w, h - c), (-w, -h + c), (-w + c, -h), (w - c, -h), (w, -h + c), (w, h - c)]
    f = [q for i in range(8) for q in (o[i], tuple((o[i][k] + o[(i + 1) % 8][k]) / 2 for k in (0, 1)))]
    gem(f, PAL['emerald'], .64, .84, .40, 9); L = once('sprout', lambda: mat('sprout', (.40, .80, .05), rough=.2, coat=1, emit=.35))
    for a, s in ((90, .62), (32, .46), (148, .46)): leaf(0, -.30, s * 1.15, s * .30, math.radians(a), .40, L, .05)
    tube([(0, -.55, .44), (0, -.28, .45)], .025, L); frame([q for i in range(8) for q in [tuple(o[i][k] + (o[(i + 1) % 8][k] - o[i][k]) * j / 8 for k in (0, 1)) for j in range(8)]], .072)
    for s in (-1, 1):
        swirl(s * .60, -.56, .17, 1.2, .6 if s > 0 else math.pi - .6, s, .046, .24)
        leaf(s * .70, -.80, .36, .13, -.15 if s > 0 else math.pi + .15, .16); leaf(s * .78, -.62, .34, .12, .45 if s > 0 else math.pi - .45, .12)
    stud(0, .92, .14, 'emerald'); stud(0, -.90, .13, 'emerald')

def rounded(poly, r=.2, n=8):
    from shapely.geometry import Polygon
    return list(Polygon(poly).buffer(-r).buffer(r, quad_segs=n).exterior.coords)[:-1]

def citrine():
    t = rounded([(0, 1.18), (-1.12, -.80), (1.12, -.80)], .17, 10); t = t[::-1] if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(t, t[1:] + t[:1])) < 0 else t
    k = [(0, .98), (-.52, .06), (-.96, -.72), (0, -.74), (.96, -.72), (.52, .06)]; f = [q for i in range(6) for q in (k[i], tuple((k[i][j] + k[(i + 1) % 6][j]) / 2 for j in (0, 1)))]
    gem(f, PAL['citrine'], .56, .80, .40, 5, center=(0, -.18)); move(motif(6, .46, 'citrine', .44, .46, math.pi / 2), 0, -.18)
    frame(t, .105); stud(0, -.76, .13, 'citrine')
    for s in (-1, 1): leaf(s * .16, -.80, .34, .07, .10 if s > 0 else math.pi - .10, .22, gold(), .05)

def clover(R=.52, d=.46, n=240):
    from shapely.geometry import Point; from shapely.ops import unary_union
    g = unary_union([Point(d * math.cos(a), d * math.sin(a)).buffer(R, quad_segs=40) for a in (0, math.pi / 2, math.pi, 1.5 * math.pi)]).exterior; return [g.interpolate(i / n, normalized=True).coords[0] for i in range(n)]

def amethyst():
    from shapely.geometry import Polygon
    c = clover(); c = c if Polygon(c).exterior.is_ccw else c[::-1]
    for i in range(4):
        a = i * math.pi / 2; p = [(.50 + .46 * math.cos(t), .46 * math.sin(t)) for t in [TAU * k / 12 for k in range(12)]]; p = [(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)) for x, y in p]
        gem(p, PAL['amethyst'], .52, .80, .34, 20 + i, center=(.50 * math.cos(a), .50 * math.sin(a)), z=.0)
    move(motif(8, .74, 'amethyst', .38, .36, 0), 0, 0); frame(c, .080)
    for i in range(4): a = i * math.pi / 2; stud(1.00 * math.cos(a), 1.00 * math.sin(a), .085, 'amethyst', .16, 1.25 if i % 2 else .85)
    stud(0, 0, .15, 'pink', .42, 1)

def aqua():
    from shapely.geometry import Point
    g = Point(0, 0).buffer(.98, quad_segs=60).difference(Point(.48, .36).buffer(.70, quad_segs=60)); e = g.buffer(-.05).buffer(.05).exterior; o = [e.interpolate(i / 260, normalized=True).coords[0] for i in range(260)]
    if not e.is_ccw: o = o[::-1]
    body = g.buffer(-.02).exterior; m = once('moon', lambda: tint(mat('moon', rough=.10, coat=1, emit=.45), [(.30, (.0, .16, .30)), (.50, (.0, .46, .62)), (.70, (.16, .84, .90))], 1.6, distort=1.2))
    pts = [body.interpolate(i / 120, normalized=True).coords[0] for i in range(120)]; pts = pts if body.is_ccw else pts[::-1]; prism(pts, .44, .02, m, .20, 8)
    wave = once('wave', lambda: mat('wave', (.06, .66, .80), rough=.12, coat=1, emit=.30))
    for x, y, s, r, fl in ((-.50, -.02, .23, .4, 1), (-.34, -.48, .19, 1.1, 1), (-.62, .36, .13, .2, 1), (.10, -.62, .13, 1.6, 1)): swirl(x, y, s, 1.3, r, fl, .045, .24, 1.1, wave)
    frame(o, .085, z=.10); move(prism(star(4, .30, .10), .10, 0, once('sg', lambda: mat('sg', (1, .62, .08), .55, .2, .6, .35)), .02), -.02, -.24, .34)

def rainbow(c):
    a = (math.atan2(c[1], c[0]) / TAU + .06) % 1; q = [colorsys.hsv_to_rgb((.86 - a) % 1, 1, x) for x in (.35, .92)]; return q[0], q[1], lerp(q[1], (1, 1, 1), .35)

def prism_orb():
    n = 16; o = [(.82 * math.cos(TAU * i / n), .82 * math.sin(TAU * i / n)) for i in range(n)]; gem(o, PAL['pink'], .46, .76, .50, 3, rainbow, emit=.45)
    ring = [(.90 * math.cos(TAU * i / 120), .90 * math.sin(TAU * i / 120)) for i in range(120)]; frame(ring, .095)
    for i in range(20):
        a = TAU * i / 20
        if min(abs((a - k * math.pi / 2 + math.pi) % TAU - math.pi) for k in range(4)) > .22: leaf(.96 * math.cos(a), .96 * math.sin(a), .22, .06, a + (1.25 if math.cos(a) * 1 > 0 else -1.25), .14, gold(), .05)
    for i in range(4): stud(.98 * math.cos(i * math.pi / 2), .98 * math.sin(i * math.pi / 2), .12, 'pink', .22, 1.2 if i % 2 else .95)

def star_crystal():
    o = star(8, 1.0, .52); o = [(x * (1 if i % 4 == 0 else .84 if i % 2 == 0 else 1), y * (1 if i % 4 == 0 else .84 if i % 2 == 0 else 1)) for i, (x, y) in enumerate(o)]
    hue = lambda c: ((.20, .02, .50), lerp((.75, .16, .95), (.25, .62, 1), max(0, 1 - math.hypot(c[0], c[1]) * 1.5)), (.95, .70, 1)); gem(o, PAL['amethyst'], .42, .70, .46, 8, hue, emit=.40)
    frame([q for i in range(16) for q in [tuple(o[i][k] + (o[(i + 1) % 16][k] - o[i][k]) * j / 6 for k in (0, 1)) for j in range(6)]], .050, z=.02)
    move(prism(star(8, .40, .10), .08, 0, once('sg', lambda: mat('sg', (1, .62, .08), .55, .2, .6, .35)), .015), 0, 0, .48)

def lathe(profile, material, n=64, smooth=True, colors=None):
    """Revolve (radius, y) pairs around the Y axis."""
    v = [(r * math.cos(TAU * i / n), y, r * math.sin(TAU * i / n)) for r, y in profile for i in range(n)]; m = len(profile)
    f = [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n) for k in range(m - 1) for i in range(n)]; o = mesh('lathe', v, f, material, colors(v, f) if colors else None, smooth)
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o

def night(): return once('night', lambda: tint(mat('night', rough=.12, coat=1, emit=.34), [(.30, (.05, .0, .18)), (.50, (.17, .01, .46)), (.66, (.05, .08, .66)), (.80, (.55, .10, .85))], 1.5, distort=.8))

def rocket():
    n = 10; lathe([(.36, -.42), (.40, -.10), (.38, .28)], night()); pal = PAL['pink']; purple = (PAL['amethyst'][0], (.78, .10, .92), (1, .55, 1))
    gm = once('gemmat0.55', lambda: mat('gem', rough=.10, coat=1, emit=.38, attr='Col')); cols = lambda v, f: facet_colors([(p[0], p[2] * 0 + p[1] * .2, p[2]) for p in v], f, purple, 5)
    lathe([(.39, .30), (.34, .56), (.17, .86), (.001, 1.04)], gm, n, False, cols); lathe([(.001, -.98), (.12, -.82), (.21, -.62), (.16, -.50)], gm, 8, False, cols)
    for y, r in ((.30, .425), (-.42, .40)): lathe([(r - .05, y - .10), (r, y - .10), (r + .025, y - .06), (r + .025, y + .06), (r, y + .10), (r - .05, y + .10)], gold())
    for s in (-1, 1): prism([(s * a, b) for a, b in ((.32, -.10), (.60, -.32), (.72, -.62), (.70, -.92), (.52, -.72), (.34, -.56))][:: s], .13, .05, gold(), .05, 5)
    move(prism(star(8, .24, .12), .10, 0, once('sg', lambda: mat('sg', (1, .62, .08), .55, .2, .6, .35)), .02), 0, -.06, .46)

def rocket_h():
    b = objs(); rocket(); group(b, rot=math.pi / 2)

def bomb():
    ball(-.04, -.16, 0, .80, night())
    for x, y, s, r, fl in ((-.44, .16, .24, 2.2, 1), (.34, -.46, .28, 5.2, 1), (-.36, -.56, .24, .4, -1)):
        o = swirl(x, y, s, .95, r, fl, .046, 0, .95); M = o.matrix_world.copy()
        for p in o.data.splines[0].points:
            q = M @ Vector(p.co[:3]); d = Vector((q.x + .04, q.y + .16)).length; h = math.sqrt(max(.02, .66 - d * d)) ; p.co = (q.x, q.y, h + .0, 1)
        o.matrix_world = Matrix.Identity(4)
    move(prism(star(8, .27, .13), .10, 0, once('sg', lambda: mat('sg', (1, .62, .08), .55, .2, .6, .35)), .02), -.04, -.10, .80)
    b = objs(); lathe([(.24, -.10), (.31, -.08), (.33, .0), (.31, .10), (.26, .13), (.24, .18), (.18, .19), (.001, .19)], gold()); group(b, x=.22, y=.62, z=.10, rot=-.42)
    tube(spline([(.30, .78, .15), (.40, .96, .2), (.58, 1.0, .2), (.72, .90, .2)], 30), .055, once('fuse', lambda: bump_m(mat('fuse', (.62, .38, .16), rough=.7), 30))); spark = once('spark', lambda: mat('spark', (1, .72, .12), rough=.5, emit=3.0, emit_color=(1, .55, .06)))
    move(prism(star(8, .27, .07), .04, 0, spark, 0), .80, .84, .35); move(prism(star(4, .17, .06), .04, 0, once('spark2', lambda: mat('spark2', (1, .97, .8), emit=4)), 0), .80, .84, .42)

def bump_m(m, s, k=.6, st=(1, 1, 1)): bump(m, s, k, st); return m

def heartlight():
    """Wrapped jewel: a rose-crystal heart bound by a gold ribbon and bow."""
    o = rrect(1.62, 1.62, .42, 5); gem(coarse(o, 24), ((.30, .0, .30), (.92, .10, .70), (1, .55, .86)), .60, .82, .44, 12, emit=.6); frame(rrect(1.68, 1.68, .44, 12), .075)
    h = heart(.50); b = objs(); gem(coarse(h, 20), PAL['ruby'], .50, .78, .26, 4, center=(0, .03), emit=.6); frame(h, .055); group(b, y=-.14, z=.44)
    g = gold()
    for s in (-1, 1):
        tube(spline([(s * .10, .70, .52), (s * .42, 1.00, .60), (s * .66, .86, .56), (s * .46, .66, .52), (s * .10, .70, .52)], 60), .085, g, taper=lambda t: .55 + .7 * math.sin(math.pi * t), flat=.8)
        tube(spline([(s * .06, .66, .48), (s * .26, .46, .52), (s * .46, .40, .50)], 30), .075, g, taper=lambda t: 1.1 - .7 * t, flat=.6)
    stud(0, .72, .12, 'pink', .60, 1)
    for i in range(4): stud(*((.80, 0), (0, -.82), (-.80, 0), (0, -.82))[i], .085, 'pink', .26, 1)

# ---------------------------------------------------------------- blockers
def block(m, w=1.84, r=.30, d=.6, bev=.13, wobble=0, seed=0):
    o = prism(rrect(w, w, r, 8), d, 0, m, bev, 6)
    return o

def flowers(items):
    for x, y, s in items:
        for k in range(4): leaf(x, y, s * 1.35, s * .48, k * 1.65 + x * 3, .38)
        blossom(x, y, s, .46, x + y)

def stone(name, a, b, c): return once(name, lambda: bump_m(tint(mat(name, rough=.62, emit=.10), [(.32, a), (.5, b), (.68, c)], 2.2), 5, .9))

def ice():
    o = rrect(1.80, 1.66, .34, 3); gem(o, PAL['ice'], .68, .86, .42, 14, emit=.55); motif(8, .60, 'ice', .46, .38, math.pi / 2); snow = once('snow', lambda: bump_m(mat('snow', (.90, .96, 1), rough=.55, emit=.22, sss=.2), 9, .3))
    for x, y, r in ((-.52, .80, .20), (-.26, .84, .17), (.30, .82, .22), (.58, .76, .16), (-.50, -.80, .22), (-.24, -.84, .17), (.36, -.80, .20), (.60, -.78, .24), (.10, -.86, .13)): ball(x, y, .28, r, snow, 1.35, .62, .8)
    for x, y, a, L in ((-.86, -.62, 2.0, .46), (-.94, -.74, 2.5, .34), (-.74, -.74, 1.75, .36), (.88, -.60, 1.1, .46), (.96, -.74, .62, .34)):
        q = [(0, .10), (0, -.10), (L * .7, -.085), (L, 0), (L * .7, .085)]; b = objs(); gem(q, PAL['ice'], .4, .7, .14, int(L * 100), center=(L * .45, 0), emit=.6); group(b, x=x, y=y, z=.30, rot=a)

def chain(p, q, z=.42, r=.105, n=None):
    a, b = Vector((*p, z)), Vector((*q, z)); L = (b - a).length; n = n or max(2, int(L / (r * 1.75))); ang = math.atan2(b.y - a.y, b.x - a.x)
    for i in range(n):
        c = a.lerp(b, (i + .5) / n); t = [(1.35 * r * math.cos(k * TAU / 28), r * .86 * math.sin(k * TAU / 28), 0) for k in range(28)]; o = tube(t, r * .34, gold(), closed=True); o.matrix_world = Matrix.Translation(c) @ Matrix.Rotation(ang, 4, 'Z') @ Matrix.Rotation(1.05 if i % 2 else .18, 4, 'X')

def crack(pts, z=.31, r=.022): tube(spline([(*p, z) for p in pts], 24), r, once('crack', lambda: mat('crack', (.03, .015, .03), rough=1)), taper=lambda t: 1.1 - .9 * t)

def lock():
    block(stone('slate', (.07, .06, .13), (.16, .14, .25), (.30, .27, .42)))
    for c in (((-.9, .30), (-.55, .22), (-.35, .34), (.0, .9)), ((.9, .1), (.6, .18), (.42, .05)), ((-.3, -.9), (-.38, -.62), (-.62, -.44), (-.9, -.40)), ((.2, -.9), (.34, -.66), (.30, -.5))): crack(c)
    for p in ((-.82, .82), (.82, .82), (.82, -.72)): chain((p[0] * 1.02, p[1] * 1.02), (p[0] * .30, p[1] * .22 - .06))
    b = objs(); prism([(-.42, .30), (-.46, -.18), (-.30, -.40), (.30, -.40), (.46, -.18), (.42, .30)], .24, 0, gold(), .06, 6); prism([(-.32, .21), (-.35, -.15), (-.24, -.30), (.24, -.30), (.35, -.15), (.32, .21)], .06, .14, darkgold(), .02)
    tube(spline([(-.26, .28, 0), (-.27, .50, 0), (-.15, .70, 0), (.15, .70, 0), (.27, .50, 0), (.26, .28, 0)], 50), .075, gold()); k = once('hole', lambda: mat('hole', (.06, .015, .01), rough=.6)); ball(0, .02, .16, .095, k, 1, 1, .3); prism([(-.05, .0), (-.085, -.20), (.085, -.20), (.05, .0)], .05, .17, k, .01); group(b, y=-.12, z=.50)
    flowers([(-.72, -.70, .23)])

def vine():
    block(stone('sand', (.17, .11, .08), (.33, .23, .17), (.52, .40, .31)))
    for c in (((-.3, .5), (-.05, .28), (.10, .22)), ((.9, -.25), (.62, -.34), (.40, -.58), (.36, -.9)), ((.62, -.34), (.48, -.18))): crack(c)
    moss = once('moss', lambda: bump_m(tint(mat('moss', rough=.8, emit=.16), [(.3, (.07, .24, .02)), (.55, (.22, .50, .04)), (.8, (.52, .76, .10))], 5), 16, 1)); r = random.Random(3)
    for i in range(34): t = i / 33; ball(-.86 + 1.6 * t, .86 + r.uniform(-.06, .05), .22 + r.uniform(-.05, .08), r.uniform(.08, .15), moss, 1.2, .8, .7)
    for i in range(12): ball(-.90 + r.uniform(-.03, .06), .80 - i * .10, .20, r.uniform(.07, .13), moss)
    g = once('stem', lambda: bump_m(mat('stem', (.22, .42, .06), rough=.5, coat=.2, emit=.12), 12)); tube(spline([(-.80, -.70, .40), (-.35, -.20, .44), (.05, .02, .44), (.40, .30, .46), (.72, .72, .42)], 60), .045, g); tube(spline([(.60, .50, .4), (.74, .20, .42), (.68, -.10, .40)], 30), .03, g)
    for x, y, a, s in ((-.40, -.24, 2.2, .30), (-.10, -.06, -.9, .30), (.24, .16, 1.9, .28), (.70, .26, -.5, .28), (.70, .06, 3.6, .26), (.66, -.10, -1.4, .28), (-.74, .60, -.4, .36), (-.60, .72, -1.3, .34), (-.80, .48, -1.4, .32)): leaf(x, y, s * 1.2, s * .42, a, .42)
    flowers([(.60, .64, .30), (-.52, -.60, .32)])

def honey():
    m = once('honey', lambda: tint(mat('honey', rough=.07, coat=1, emit=.50), [(.28, (.50, .11, .0)), (.50, (.86, .27, .0)), (.72, (1, .48, .03))], 1.3, distort=.6)); block(m, 1.70, .46, .56, .24); top = once('honeytop', lambda: mat('honeytop', (1, .50, .01), rough=.06, coat=1, emit=.26, sss=.12))
    from shapely.geometry import Polygon, Point, box; from shapely.ops import unary_union
    s = [box(-.80, .36, .80, .74), Point(-.52, .66).buffer(.24), Point(.02, .70).buffer(.24), Point(.56, .64).buffer(.24)]; [s.extend([box(x - w, .40 - L, x + w, .5), Point(x, .40 - L).buffer(w * 1.12)]) for x, w, L in ((-.74, .13, .40), (-.40, .12, .12), (-.02, .15, .42), (.36, .12, .10), (.72, .14, .52))]
    g = unary_union(s).buffer(.09).buffer(-.15).buffer(.08).exterior; p = [g.interpolate(i / 200, normalized=True).coords[0] for i in range(200)]; p = p if g.is_ccw else p[::-1]; prism(p, .34, .30, top, .135, 8)
    b = once('bub', lambda: mat('bub', (1, .84, .36), rough=.05, coat=1, emit=.7))
    for x, y, r in ((-.42, -.46, .05), (.24, -.30, .035), (.46, -.56, .055), (-.10, -.62, .03), (.05, -.42, .022), (-.56, -.22, .026)): ball(x, y, .27, r, b)

def thorn():
    bark = once('bark', lambda: bump_m(tint(mat('bark', rough=.45, coat=.3, emit=.16), [(.3, (.05, .16, .02)), (.52, (.17, .36, .04)), (.74, (.45, .62, .10))], 3), 7, .8)); sp = once('thorn', lambda: mat('thorn', (.78, .30, .10), .35, .28, .5, .18)); loops = []
    ring = [(.76 * math.cos(TAU * i / 90) * (1 + .05 * math.sin(3 * TAU * i / 90)), .76 * math.sin(TAU * i / 90), .10 * math.sin(4 * TAU * i / 90)) for i in range(90)]; tube(ring, .135, bark, closed=True); loops.append((ring, 14, .135))
    a = spline([(-.80, .10, .10), (-.42, .34, .26), (.02, .16, .32), (.40, .30, .24), (.80, .10, .12)], 60); b = spline([(-.70, -.36, .16), (-.30, -.20, .30), (.14, -.34, .36), (.52, -.12, .30), (.78, -.30, .14)], 60); c = spline([(-.30, .76, .10), (-.10, .42, .10), (-.24, -.02, .12), (.02, -.44, .14), (.26, -.76, .10)], 60)
    for q in (c, a, b): tube(q, .115, bark); loops.append((q, 6, .115))
    r = random.Random(5)
    for q, n, w in loops:
        for i in range(n):
            k = int((i + .5) * len(q) / n) % len(q); p = Vector(q[k]); t = Vector(q[(k + 1) % len(q)]) - p; d = Vector((t.y, -t.x, 0)).normalized() * (1 if i % 2 or q is ring else -1); h = r.uniform(.20, .30)
            bpy.ops.mesh.primitive_cone_add(vertices=7, radius1=.065, radius2=.0, depth=h, location=p + d * (w + h * .36) + Vector((0, 0, .06))); o = bpy.context.object; o.rotation_euler = (d + Vector((0, 0, .35))).to_track_quat('Z', 'Y').to_euler(); o.data.materials.append(sp)
    flowers([(-.60, .56, .27), (.20, -.48, .22)])

ALL = dict(Ruby=ruby, Sapphire=sapphire, Emerald=emerald, Citrine=citrine, Amethyst=amethyst, Pearl=aqua, PrismaticSurge=prism_orb, StarCrystal=star_crystal, RocketVertical=rocket, RocketHorizontal=rocket_h, Bomb=bomb, HeartlightWrappedJewel=heartlight,
           IceBlocker=ice, LockBlocker=lock, VineBlocker=vine, HoneyBlocker=honey, ThornBlocker=thorn)
if __name__ == '__main__':
    out = sys.argv[1]; size = int(os.environ.get('SIZE', 1024))
    for n in sys.argv[2:] or ALL: reset(size, span=2.5, samples=int(os.environ.get('SPP', 40))); ALL[n](); render(f'{out}/{n}.png'); print('rendered', n, flush=True)
