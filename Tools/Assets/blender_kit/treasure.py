"""Solid treasure for the Level Complete card: gems and a coin filmed as they turn, and the chest used in the shop.
SPP=24 python treasure.py OUT gems [name …] 
Gems and coin look the same from both sides, so half a turn is a seamless loop."""
import sys, os, math, random, bpy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from interface import star5
FILM = 20
TAU = math.pi * 2

def circle(n, r=1, rot=0, sx=1, sy=1): return [(sx * r * math.cos(rot + TAU * i / n), sy * r * math.sin(rot + TAU * i / n)) for i in range(n)]
def resample(p, n):
    q = [Vector((*a, 0)) for a in p] + [Vector((*p[0], 0))]; d = [0]
    for a, b in zip(q, q[1:]): d.append(d[-1] + (b - a).length)
    out = []; k = 0
    for i in range(n):
        t = d[-1] * i / n
        while d[k + 1] < t: k += 1
        u = (t - d[k]) / max(1e-6, d[k + 1] - d[k]); c = q[k].lerp(q[k + 1], u); out.append((c.x, c.y))
    return out
def heart(n=18):
    p = [(16 * math.sin(t) ** 3, 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) for t in [-TAU * i / 240 for i in range(240)]]; p = [(x / 16.4, (y + 2.4) / 15.4) for x, y in p]; return resample(p, n)
def cushion(w, h, r, n=16): return resample(rrect(w, h, r, 8), n)
SHAPES = dict(Ruby=(heart(20), 'ruby', .40), Sapphire=(circle(12, 1, TAU / 24), 'sapphire', .52), Emerald=(resample([(-.62, -.95), (.62, -.95), (.86, -.70), (.86, .70), (.62, .95), (-.62, .95), (-.86, .70), (-.86, -.70)], 16), 'emerald', .46),
              Citrine=(resample([(1.02 * math.cos(math.pi / 2 + TAU * k / 9) * (1 if k % 3 == 0 else .80), 1.02 * math.sin(math.pi / 2 + TAU * k / 9) * (1 if k % 3 == 0 else .80)) for k in range(9)], 18), 'citrine', .46),
              Amethyst=(circle(10, 1, TAU / 20, .80, 1.0), 'amethyst', .48), Pearl=(cushion(1.76, 1.76, .52), 'aqua', .46))

def stone(outline, pal, table=.52, height=.44, seed=3, lustre=.30, emit=.30):
    """A brilliant with a crown on both faces and a thin girdle, in coloured crystal."""
    n = len(outline); v = []; f = []
    def ring(k, h, half): return [((p[0]) * k, (p[1]) * k, h) for p in ([((outline[i][0] + outline[(i + 1) % n][0]) / 2, (outline[i][1] + outline[(i + 1) % n][1]) / 2) for i in range(n)] if half else outline)]
    for s in (1, -1):
        o = len(v); v += ring(1, s * .05, False) + ring(.80, s * height * .70, True) + ring(table, s * height, False) + [(0, 0, s * height * 1.03)]; g = []
        for i in range(n): j = (i + 1) % n; g += [(i, j, n + i), (n + i, j, n + j), (n + i, n + j, 2 * n + j), (2 * n + i, n + i, 2 * n + j), (3 * n, 2 * n + i, 2 * n + j)]
        f += [tuple(o + q for q in (t if s > 0 else t[::-1])) for t in g]
    m_ = 3 * n + 1
    f += [(i, m_ + i, m_ + (i + 1) % n, (i + 1) % n) for i in range(n)]
    col = facet_colors(v, f, pal, seed, spread=.72); m = mat('stone', rough=.04, coat=1, emit=emit, attr='Col', trans=lustre)
    for k in ('IOR',):
        b = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); b.inputs[k].default_value = 1.9
    return mesh('stone', v, f, m, col)

def coin():
    p = circle(72); prism(p, .24, 0, starry('coin', .20), .05, 4)
    for s in (1, -1):
        tube([(x * .93, y * .93, s * .13) for x, y in p], .075, gold(), closed=True); tube([(x * .74, y * .74, s * .125) for x, y in p], .022, darkgold(), closed=True)
        b = objs(); star5(.54, gold(), 0, .10); bpy.context.view_layer.update(); o = objs() - b
        for q in o: q.matrix_world = (Matrix.Rotation(math.pi, 4, 'Y') if s < 0 else Matrix.Identity(4)) @ Matrix.Translation((0, 0, .12)) @ q.matrix_world

def turn(things, a, lean=.30):
    r = Matrix.Rotation(lean, 4, 'X') @ Matrix.Rotation(a, 4, 'Y')
    for q in things: q.matrix_world = r @ BASE[q.name]
BASE = {}

def film(out, name, px, spp):
    reset(px, px, 2.36, spp); b = objs()
    if name == 'Coin': coin()
    else: o, p, h = SHAPES[name]; stone(o, PAL[p], height=h)
    bpy.context.view_layer.update(); t = objs() - b; BASE.clear(); BASE.update({q.name: q.matrix_world.copy() for q in t}); return t

# ---------------------------------------------------------------- the chest
W_, H_, D_ = 1.96, .96, 1.24
def box(w, h, d, x, y, z, m, bev=.04):
    v = [(sx * w / 2 + x, sy * h / 2 + y, sz * d / 2 + z) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]; f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]; o = mesh('box', v, f, m); bevel(o, bev, 4); return o
def velvet(): return once('velvet', lambda: mat('velvet', (.36, .02, .16), rough=.75, emit=.30, emit_color=(.70, .10, .10)))
def barrel(x, w, r, m, inner=None, bev=.03, n=28):
    """Half a cylinder standing on the rim, hollow when `inner` is given."""
    R = lambda q: [(q * math.cos(math.pi * i / n) * (D_ / 2) / .62, q * math.sin(math.pi * i / n)) for i in range(n + 1)]; out = R(r); inn = R(inner or r * .985)[::-1]; ring = out + inn; k = len(ring)
    v = [(x + s * w / 2, y, z) for s in (-1, 1) for z, y in ring]; f = [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)] + [tuple(range(k))[::-1], tuple(range(k, 2 * k))]
    o = mesh('barrel', v, f, m); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); bevel(o, bev, 3); return o
def diamond(x, y, z, s, pal='pink', face='z'):
    b = objs(); ball(0, 0, 0, s * 1.32, gold(), 1, 1.15, .34); q = objs(); o = [(0, s * 1.05), (-s * .78, 0), (0, -s * 1.05), (s * .78, 0)]; o = [w for i in range(4) for w in (o[i], tuple((o[i][k] + o[(i + 1) % 4][k]) / 2 for k in (0, 1)))]; gem(o, PAL[pal], .5, .78, s * .62, 2, emit=.55, z=s * .30)
    for t in objs() - b: t.matrix_world = Matrix.Translation((x, y, z)) @ (Matrix.Rotation(math.pi / 2, 4, 'Y') if face == 'x' else Matrix.Identity(4)) @ t.matrix_world

def chest(angle, part='all', hoard=True, names=('pink', 'amethyst', 'aqua', 'citrine', 'ruby', 'sapphire', 'emerald')):
    """`angle` in degrees. `part` 'front' keeps only what stands before the hoard."""
    w, h, d = W_, H_, D_; every = objs(); wood_ = purple()
    front = objs(); box(w - .06, h - .10, .10, 0, -h / 2, d / 2 - .05, wood_)
    for x in (-w / 2 + .11, w / 2 - .11): box(.26, h + .02, .20, x, -h / 2, d / 2 - .02, gold(), .05)
    for y in (-.06, -h + .06): box(w + .06, .17, .18, 0, y, d / 2 - .01, gold(), .05)
    # filigree on the enamel, lock plate and key hole
    for s in (-1, 1):
        for q, r_ in ((1, .15), (-1, .12)): swirl(s * .50, -h / 2 + q * .15, r_, 1.25, math.pi / 2 if s > 0 else math.pi / 2, s * q, .020, d / 2 + .02, 1.3)
        diamond(s * .52, -h / 2 - .01, d / 2 + .03, .075)
    lathe_ = [(.27 * math.cos(TAU * i / 40), .32 * math.sin(TAU * i / 40) - .20) for i in range(40)]; prism(lathe_, .12, d / 2 + .04, gold(), .05, 5); tube([(x * .78, (y + .20) * .78 - .20, d / 2 + .17) for x, y in lathe_], .020, darkgold(), closed=True)
    k = once('hole', lambda: mat('hole', (.05, .01, .02), rough=.6)); ball(0, -.15, d / 2 + .17, .070, k, 1, 1, .3); prism([(-.034, -.17), (-.058, -.33), (.058, -.33), (.034, -.17)], .03, d / 2 + .165, k, 0)
    for x in (-w / 2 + .10, w / 2 - .10): ball(x, -h - .02, d / 2 - .02, .15, gold(), 1.1, .72, 1.1)
    front = objs() - front
    if part != 'front':
        for s in (-1, 1):
            box(.10, h - .10, d - .08, s * (w / 2 - .06), -h / 2, 0, wood_)
            for y in (-.06, -h + .06): box(.17, .17, d + .02, s * (w / 2 - .02), y, 0, gold(), .05)
            box(.20, h, .24, s * (w / 2 - .02), -h / 2, -d / 2 + .08, gold(), .05); ball(s * (w / 2 - .10), -h - .02, -d / 2 + .08, .15, gold(), 1.1, .72, 1.1); diamond(s * (w / 2 + .02), -h / 2, .02, .10, face='x')
        box(w - .06, h - .06, .10, 0, -h / 2, -d / 2 + .05, velvet()); box(w - .10, .10, d - .06, 0, -h + .05, 0, velvet()); box(w - .16, h - .2, .02, 0, -h / 2, d / 2 - .12, velvet(), .01); box(w + .02, .16, .16, 0, -.06, -d / 2 + .03, gold(), .05)
        if hoard:
            r = random.Random(11)
            for row, (z, y, c, s) in enumerate(((-.34, .10, 6, .24), (-.06, .13, 6, .25), (.24, .04, 7, .23))):
                for i in range(c):
                    x = (i - (c - 1) / 2) * 1.62 / c + r.uniform(-.03, .03); b = objs(); q = stone(list(SHAPES.values())[(i + row * 2) % 6][0], PAL[names[(i * 3 + row) % len(names)]], height=.46, seed=i + row, emit=.34)
                    q.matrix_world = Matrix.Translation((x, y + r.uniform(-.03, .04) + .07 * math.cos(x * 1.7), z)) @ Matrix.Rotation(r.uniform(-.6, .5), 4, 'X') @ Matrix.Rotation(r.uniform(-.7, .7), 4, 'Y') @ Matrix.Rotation(r.uniform(0, 3), 4, 'Z') @ Matrix.Scale(s * r.uniform(.9, 1.12), 4)
            for i in range(9):
                b = objs(); coin(); m = Matrix.Translation(((i - 4) * .195, .02 + r.uniform(0, .10), .36 + r.uniform(-.04, .04))) @ Matrix.Rotation(r.uniform(-1.2, -.4), 4, 'X') @ Matrix.Rotation(r.uniform(-.6, .6), 4, 'Y') @ Matrix.Scale(.150, 4); bpy.context.view_layer.update()
                for q in objs() - b: q.matrix_world = m @ q.matrix_world
        lid = objs(); r_ = .52
        barrel(0, w - .10, r_, wood_, r_ - .10); barrel(0, w - .20, r_ - .10, velvet(), r_ - .13, .005)
        for x in (-w / 2 + .10, -.0, w / 2 - .10): barrel(x, .22 if x else .26, r_ + .055, gold(), r_ - .02, .035)
        for s in (-1, 1):
            n = 24; v = [(s * (w / 2 - .06), 0, 0)] + [(s * (w / 2 - .06), (r_ - .02) * math.sin(math.pi * i / n), (r_ - .02) * math.cos(math.pi * i / n) * (d / 2) / .62) for i in range(n + 1)]; o = mesh('cap', v, [(0, i + 1, i + 2) for i in range(n)], wood_); o.modifiers.new('s', 'SOLIDIFY').thickness = .06
        box(w + .06, .15, .16, 0, .05, d / 2 - .02, gold(), .05); [box(.17, .15, d, s * (w / 2 - .02), .05, 0, gold(), .05) for s in (-1, 1)]; box(w + .02, .14, .14, 0, .05, -d / 2 + .02, gold(), .05)
        diamond(0, .30, d / 2 - .02, .20); lid = objs() - lid; bpy.context.view_layer.update()
        hinge = Matrix.Translation((0, 0, -d / 2)); m = hinge @ Matrix.Rotation(-math.radians(angle), 4, 'X') @ hinge.inverted()
        for q in lid: q.matrix_world = m @ q.matrix_world
        if angle > 2:
            g = min(1, angle / 60); area_ = bpy.data.lights.new('glow', 'POINT'); area_.energy = 46 * g; area_.color = (1, .62, .22); area_.shadow_soft_size = .4; o = bpy.data.objects.new('glow', area_); o.location = (0, .30, .05); bpy.context.scene.collection.objects.link(o)
    else:
        for q in objs() - every - front: bpy.data.objects.remove(q)
    bpy.context.view_layer.update(); tiltm = Matrix.Translation((0, -.16, 0)) @ Matrix.Rotation(.40, 4, 'X') @ Matrix.Rotation(-.30, 4, 'Y')
    for q in objs() - every: q.matrix_world = tiltm @ q.matrix_world

if __name__ == '__main__':
    out, what, names = sys.argv[1], sys.argv[2], sys.argv[3:]; os.makedirs(out, exist_ok=True); spp = int(os.environ.get('SPP', 24)); k = float(os.environ.get('K', 1))
    if what == 'gems':
        for n in names or [*SHAPES, 'Coin']:
            t = film(out, n, int(256 * k), spp)
            for i in range(0, FILM, int(os.environ.get('STEP', 1))): turn(t, math.pi * i / FILM, .30 if n != 'Coin' else .22); render(f'{out}/Turn{n}{i:02d}.png')
