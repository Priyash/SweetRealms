"""Treasures of the shop, modelled piece by piece on the owner's shop picture.
SPP=40 SCALE=1 python shop_set.py OUT_DIR [name …]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from counters import GOLD, DEEP, puff, mix, grow, star_line
from home_dock import ccw, ell, ring, EDGE
from market import place
from treasure import circle
from pieces import lathe

BRASS = lambda: once('brass', lambda: mat('brass', (1.0, .58, .09), .92, .24, .45, .16, (1, .46, .03)))
CRIMSON = lambda: once('crimson', lambda: bump_(tint(mat('crimson', rough=.36, coat=.4, emit=.20), [(.25, (.22, .004, .05)), (.52, (.46, .012, .10)), (.80, (.68, .050, .17))], 1.5, distort=.8), 2.4, .5))
PURPLE = lambda: once('royalp', lambda: bump_(tint(mat('royalp', rough=.36, coat=.4, emit=.16), [(.25, (.07, .004, .20)), (.52, (.17, .015, .40)), (.80, (.32, .05, .62))], 1.5, distort=.8), 2.4, .5))
INDIGO = lambda: once('indigo', lambda: bump_(tint(mat('indigo', rough=.36, coat=.4, emit=.16), [(.25, (.02, .012, .22)), (.52, (.06, .05, .46)), (.80, (.14, .16, .72))], 1.5, distort=.8), 2.4, .5))
LINING = lambda: once('lining', lambda: mat('lining', (.17, .018, .028), rough=.7, emit=.35, emit_color=(.50, .10, .03)))
STEEL = lambda: once('rivet', lambda: mat('rivet', (.92, .80, .74), .8, .25, .4, .15))
def bump_(m, a, b): bump(m, a, b); return m

VIOLET = ((.10, .0, .38), (.34, .012, .78), (.70, .16, 1)); ROSE = ((.22, .0, .34), (.54, .02, .74), (.92, .26, .96))
def view(before, x, y, z, s, turn, elev):
    """Turns a piece about its own upright axis, then looks at it from above."""
    place(before, 0, 0, 0, 1, 0, turn); place(before, x, y, z, s, 0, 0, elev)
def tumbled(pal=VIOLET, seed=0, edge=(.96, .52, 1), squash=.88):
    """A polished stone: a dozen broad faces with bright, rounded edges."""
    r = random.Random(seed); bm = bmesh.new(); pts = []; n = 16; off = r.random() * TAU
    for i in range(n):   # spread points, slightly disturbed
        y = 1 - 2 * (i + .5) / n; q = math.sqrt(1 - y * y); a = off + i * 2.39996; k = r.uniform(.93, 1.05); pts.append((q * math.cos(a) * k, y * k * squash, q * math.sin(a) * k))
    for p in pts: bm.verts.new(p)
    g = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    for v in [v for v in bm.verts if not v.link_faces]: bm.verts.remove(v)
    bmesh.ops.dissolve_limit(bm, angle_limit=.30, verts=bm.verts[:], edges=bm.edges[:]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    faces = [f for f in bm.faces]; bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.075, segments=4, profile=.55, affect='EDGES')
    big = {f for f in bm.faces if f.calc_area() > .10}; me = bpy.data.meshes.new('t'); lay = bm.loops.layers.float_color.new('Col'); L = Vector((-.45, .72, .52)).normalized(); dark, mid, light = pal
    for f in bm.faces:
        f.smooth = True; tone = .36 + .42 * f.normal.dot(L) + r.uniform(-.13, .17)
        for lp in f.loops:
            c = lp.vert.co; t = tone + .26 * c.y + .16 * c.dot(L); base = lerp(dark, mid, min(1, max(0, t * 2))) if t < .5 else lerp(mid, light, min(1, t * 2 - 1)); base = lerp(base, edge, .0 if f in big else .10 + .30 * max(0, f.normal.dot(L)) ** 1.5); lp[lay] = (*base, 1)
    bm.to_mesh(me); bm.free(); me.materials.append(once('polish', lambda: mat('polish', rough=.10, coat=.8, emit=.36, attr='Col'))); return link(bpy.data.objects.new('tumbled', me))
def gems(cells, s, seed=1, pals=(VIOLET, ROSE, VIOLET)):
    r = random.Random(seed)
    for i, (x, y, z, k) in enumerate(cells):
        b = objs(); tumbled(pals[i % len(pals)], seed * 31 + i); place(b, x, y, z, s * k, r.uniform(-.5, .5), r.uniform(0, 6), r.uniform(-.4, .4))

def slab(w, h, d, x, y, z, m, bev=.035):
    v = [(sx * w / 2 + x, sy * h / 2 + y, sz * d / 2 + z) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]; return bevel(mesh('slab', v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m), bev, 4)
def clasp(x, y, z, s, face='z', pal='pink'):
    """A gold lozenge with a cut stone in it."""
    b = objs(); d = lambda k: [(0, k * 1.22), (-k, 0), (0, -k * 1.22), (k, 0)]; prism(ccw(d(s * 1.72)), s * .55, 0, BRASS(), s * .16, 5); ring(d(s * 1.18), s * .13, s * .30, DEEP(), smooth=False)
    o = d(s * 1.02); o = [q for i in range(4) for q in (o[i], tuple((o[i][k] + o[(i + 1) % 4][k]) / 2 for k in (0, 1)))]; gem(o, PAL[pal], .46, .76, s * .55, 2, emit=.5, z=s * .22); place(b, x, y, z, 1, 0, {'z': 0, 'x-': -math.pi / 2, 'x': math.pi / 2}[face])
def rivet(x, y, z, r=.035): ball(x, y, z, r, STEEL())
def body(w, h, d, front, side, inside=True):
    """Open box: coloured panels in a riveted gold frame. The rim is at y = 0."""
    p, t = .20, .08
    for s in (-1, 1): slab(w - .1, h - .06, t, 0, -h / 2, s * (d / 2 - .07), front); slab(t, h - .06, d - .1, s * (w / 2 - .07), -h / 2, 0, side)
    slab(w - .1, t, d - .1, 0, -h + .06, 0, LINING())
    if inside: slab(w - .22, .02, d - .22, 0, -.20, 0, LINING(), .005)
    for sx in (-1, 1):
        for sz in (-1, 1):
            slab(p, h, p, sx * (w / 2 - p / 2 + .02), -h / 2, sz * (d / 2 - p / 2 + .02), BRASS(), .045)
            for y in (-.13, -h + .13):   # corner shoes with a rivet on each face
                slab(p * 1.55, .30, p * 1.55, sx * (w / 2 - p * .62), y, sz * (d / 2 - p * .62), BRASS(), .06); rivet(sx * (w / 2 - p * .62), y, sz * (d / 2 + p * .19)); rivet(sx * (w / 2 + p * .19), y, sz * (d / 2 - p * .62))
    for y, th in ((-.07, .16), (-h + .08, .15)):
        for s in (-1, 1): slab(w - .1, th, .14, 0, y, s * (d / 2 - .03), BRASS(), .045); slab(.14, th, d - .1, s * (w / 2 - .03), y, 0, BRASS(), .045)
def arch(x, w, r0, r1, d, m, n=36, bev=.03):
    """Half ring across the lid; the lid spans z = ±d/2 and rises along y."""
    k = d / 2 / r1 if d else 1; R = lambda q: [(q * math.sin(math.pi * i / n), q * math.cos(math.pi * i / n) * k) for i in range(n + 1)]; loop = R(r1) + R(r0)[::-1]; c = len(loop); v = [(x + s * w / 2, y, z) for s in (-1, 1) for y, z in loop]
    f = [(i, (i + 1) % c, c + (i + 1) % c, c + i) for i in range(c)]; f += [q for s in (0, 1) for i in range(n) for q in [tuple((s * c + j) for j in ((i, i + 1, c - 2 - i, c - 1 - i) if s else (c - 1 - i, c - 2 - i, i + 1, i)))]]
    o = mesh('arch', v, f, m); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return bevel(o, bev, 3)
def lid(w, d, r, skin, cap, angle, strap=True):
    """Domed lid, open by `angle` degrees about the back edge."""
    b = objs(); k = d / 2
    arch(0, w - .16, r - .10, r - .03, d - .06, skin); arch(0, w - .20, r - .13, r - .11, d - .14, LINING(), bev=.004)
    for s in (-1, 1):
        n = 30; v = [(s * (w / 2 - .12), 0, 0)] + [(s * (w / 2 - .12), (r - .08) * math.sin(math.pi * i / n), (k - .05) * math.cos(math.pi * i / n)) for i in range(n + 1)]; o = mesh('cap', v, [(0, i + 1, i + 2) for i in range(n)], cap); o.modifiers.new('s', 'SOLIDIFY').thickness = .05
        arch(s * (w / 2 - .06), .20, r - .20, r + .05, d + .06, BRASS(), bev=.045); slab(.24, .17, .30, s * (w / 2 - .06), .04, k - .08, BRASS(), .05); slab(.24, .17, .30, s * (w / 2 - .06), .04, -k + .08, BRASS(), .05); rivet(s * (w / 2 + .05), .05, k - .10); rivet(s * (w / 2 - .06), .05, k + .08)
        slab(w - .1, .14, .15, 0, .03, s * (k - .03), BRASS(), .045)
    if strap: arch(0, .34, r - .06, r + .06, d + .04, BRASS(), bev=.045); arch(0, .20, r + .02, r + .085, d + .06, skin, bev=.02)
    clasp(0, .06, k + .12, .155)
    bpy.context.view_layer.update(); h = Matrix.Translation((0, 0, -k)); m = h @ Matrix.Rotation(-math.radians(angle), 4, 'X') @ h.inverted()
    for q in objs() - b: q.matrix_world = m @ q.matrix_world

def heap(w, d, rows, s, seed, base=.02):
    r = random.Random(seed); c = []
    for lift_, nx, nz in rows:
        for j in range(nz):
            for i in range(nx): c.append(((i - (nx - 1) / 2) * w / max(nx, 1) + r.uniform(-.04, .04), base + lift_ + r.uniform(-.03, .03), (j - (nz - 1) / 2) * d / max(nz, 1) + r.uniform(-.04, .04), r.uniform(.88, 1.12)))
    gems(c, s, seed)
def sun(): area((-1.5, 3.5, 7), 60, 2.0, (1, .92, .80))
def big_chest():
    sun(); b = objs(); body(2.0, .98, 1.30, CRIMSON(), CRIMSON()); clasp(.12, -.16, .72, .20); lid(2.0, 1.30, .66, CRIMSON(), PURPLE(), 62); heap(1.74, 1.06, ((.02, 5, 3), (.24, 3, 2)), .27, 3); gems([(.05, .56, -.02, 1.35), (-.46, .34, .16, 1.10), (.52, .32, .16, 1.0)], .27, 9)
    glow = area((0, .9, .3), 9, .8, (1, .72, .30)); view(b, .30, -.10, 0, 1, .56, .44); glow.location = (.35, .55, .9)
    gems([(-1.62, -.98, 1.5, 1.0), (-1.12, -1.20, 1.9, 1.06), (-1.20, -.66, 1.3, 1.10), (-.74, -.92, 1.7, .96), (-.42, -1.30, 2.0, 1.02), (.34, -1.16, 1.9, .98)], .30, 5)
def coin2(x, y, z, s=.5, rx=-1.0, ry=0, rz=0):
    b = objs(); prism(circle(80, 1), .30, 0, BRASS(), .07, 5); ring(circle(80, .90), .085, .15); ring(circle(80, .68), .022, .15, DEEP()); q = objs(); p = [(x_ * .46, y_ * .46) for x_, y_ in star_line(160)]
    prism(ccw(p), .10, .17, BRASS(), .045, 5); place(q, 0, 0, 0, 1, rz); place(b, x, y, z, s, 0, ry, rx)
def coin_pile():
    sun(); r = random.Random(4); S, T = .52, .148
    def stack(x, y, z, n, s=S):
        for i in range(n): coin2(x + r.uniform(-.025, .025), y + i * T * s / .52, z, s, -1.04, r.uniform(-.03, .03), r.uniform(0, 1.2))
    stack(-.74, -.10, -.9, 4); stack(.74, -.18, -.9, 3); stack(0, .0, -1.2, 6, .56); stack(-.98, -.72, .4, 2); stack(1.0, -.74, .4, 2); coin2(.02, -.56, 1.2, .56, -.26, .05, .06)
def gem_box():
    sun(); b = objs(); body(1.62, .82, 1.62, CRIMSON(), PURPLE()); clasp(0, -.14, .87, .16); clasp(-.87, -.14, 0, .16, 'x-'); heap(1.36, 1.36, ((.0, 4, 4), (.24, 2, 2)), .29, 6); gems([(0, .60, 0, 1.40), (-.40, .36, .34, 1.08), (.44, .34, .08, 1.0)], .29, 12); view(b, 0, -.10, 0, .98, .785, .50)
def crown():
    b = objs(); R, D, n = .86, .58, 100; base = lambda q, y: [(q * R * math.cos(TAU * i / n), y, q * D * math.sin(TAU * i / n)) for i in range(n)]
    for y, t in ((0, .085), (.24, .060)): tube(base(1, y), t, BRASS(), closed=True)
    v = base(.985, .0) + base(1.0, .26); mesh('band', v, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], once('rose', lambda: mat('rose', (.62, .02, .20), rough=.2, coat=1, emit=.3)), smooth=True)
    for k in range(8):
        a = TAU * k / 8 + math.pi / 2; x, z = R * math.cos(a), D * math.sin(a); front = z > .1; tall = (.86 if k == 0 else .50 if k % 2 else .62)
        for s in (-1, 1): e = a + s * TAU / 16; tube(spline([(R * math.cos(e), .26, D * math.sin(e)), ((x + R * math.cos(e)) / 2 * 1.05, .30 + tall * .30, (z + D * math.sin(e)) / 2 * 1.05), (x * 1.14, .24 + tall, z * 1.14)], 24), .075, BRASS(), taper=lambda t: 1.1 - .45 * t)
        ball(x * 1.15, .30 + tall, z * 1.15, .085, BRASS())
        if front and k: c = objs(); clasp(0, 0, 0, .075, 'z', ('ruby', 'aqua')[k % 2]); place(c, x * 1.02, .12, z + .10)
    hue = lambda c: ((lambda h: (colorsys.hsv_to_rgb(h, 1, .55), colorsys.hsv_to_rgb(h, .85, 1), colorsys.hsv_to_rgb(h, .28, 1)))((.52 + .34 * (c[1] + .5)) % 1)); o = [(0, .40), (-.25, .10), (-.21, -.18), (0, -.36), (.21, -.18), (.25, .10)]; f = [q for i in range(6) for q in (o[i], tuple((o[i][k] + o[(i + 1) % 6][k]) / 2 for k in (0, 1)))]
    c = objs(); prism(ccw(grow(o, .10)), .14, -.02, BRASS(), .05, 5); gem(f, PAL['aqua'], .46, .76, .26, 4, hue, emit=.5, z=.06); place(c, 0, .58, D + .14)
def royal_box():
    sun(); b = objs(); body(1.62, .86, 1.50, INDIGO(), PURPLE()); clasp(.0, -.16, .81, .17); clasp(-.87, -.16, 0, .15, 'x-'); lid(1.62, 1.50, .74, PURPLE(), PURPLE(), 54); heap(1.3, 1.2, ((.0, 4, 3),), .23, 4); view(b, .02, -.22, -.3, .98, .62, .46)
    c = objs(); crown(); place(c, -.04, .14, 1.05, .88, -.03, -.10, .30)
    P = {'t': ((.0, .16, .24), (.0, .60, .62), (.55, 1, .85)), 'b': ((.0, .05, .40), (.02, .32, .95), (.5, .84, 1)), 'v': VIOLET, 'o': ((.40, .08, .0), (.95, .34, .02), (1, .80, .36))}
    for i, (x, y, k, p) in enumerate(((-1.06, -.98, .9, 'b'), (-.62, -1.16, .8, 'v'), (.50, -1.14, 1.15, 't'), (1.02, -.96, 1.05, 'v'), (.14, -1.24, .7, 'o'))): q = objs(); tumbled(P[p], 40 + i); place(q, x, y, 1.6, .23 * k, .3 * i, i, .2)
def royal_crown():
    sun(); b = objs(); crown(); place(b, 0, -.42, 0, 1.12, -.03, -.10, .30)
def rocket_tab():
    from pieces import rocket; b = objs(); rocket(); place(b, 0, 0, 0, 1, -.72)
def gift_tab():
    b = objs(); w = 1.44; paper_ = once('giftp', lambda: mat('giftp', (1, .42, .03), rough=.30, coat=.6, emit=.24)); red_ = once('giftr', lambda: mat('giftr', (.74, .012, .05), rough=.26, coat=.8, emit=.22))
    slab(w, 1.02, w, 0, -.32, 0, paper_, .05); slab(w + .18, .32, w + .18, 0, .32, 0, paper_, .06)
    slab(.30, 1.04, w + .04, 0, -.32, 0, red_, .02); slab(w + .04, 1.04, .30, 0, -.32, 0, red_, .02); slab(.32, .34, w + .23, 0, .32, 0, red_, .03); slab(w + .23, .34, .32, 0, .32, 0, red_, .03)
    for s in (-1, 1): tube(spline([(0, .50, 0), (s * .34, .98, .10), (s * .74, .96, .12), (s * .62, .58, .10), (0, .50, 0)], 50), .125, red_, flat=.75); tube(spline([(0, .52, .1), (s * .30, .60, .5), (s * .52, .48, .74)], 24), .085, red_, taper=lambda t: 1.1 - .5 * t, flat=.6)
    ball(0, .60, .08, .17, red_, 1.1, .9, 1); view(b, 0, -.10, 0, .94, .60, .40)

SET = dict(RoyalCrown=(royal_crown, 900, 760, 2.95, 0, 0), ShopHeroChest=(big_chest, 1200, 1100, 4.15, 0, 0), ShopCoinHeap=(coin_pile, 900, 700, 3.35, 0, .02), ShopGemBox=(gem_box, 900, 800, 3.0, 0, 0), ShopCrownChest=(royal_box, 900, 860, 3.15, 0, -.02), ShopTabRockets=(rocket_tab, 600, 600, 2.4, 0, 0), ShopTabGift=(gift_tab, 600, 640, 2.75, 0, 0))
if __name__ == '__main__':
    out = sys.argv[1]; S = float(os.environ.get('SCALE', 1)); os.makedirs(out, exist_ok=True)
    for n in sys.argv[2:] or SET:
        f, w, h, span, cx, cy = SET[n]; reset(int(w * S), int(h * S), span, int(os.environ.get('SPP', 40))); c = bpy.context.scene.camera; c.location.x, c.location.y = cx, cy; f(); render(f'{out}/{n}.png'); print('rendered', n, flush=True)
