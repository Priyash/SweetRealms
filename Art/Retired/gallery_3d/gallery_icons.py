"""Pieces for the Collections page and for the power gem sheet, as 3D models. Rendered at the size they are asked for,
never enlarged.   SIZE=1024 SPP=48 python gallery_icons.py OUT_DIR [name ...]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import pieces, interface, shop_set, home_dock, counters
from counters import GOLD, DEEP, puff, grow, mix, shine, mount
from home_dock import ring, ccw, violet
from pieces import lathe
from treasure import resample

def white(): return once('icwhite', lambda: mat('icwhite', (1, .98, 1), rough=.12, coat=1, emit=.55, emit_color=(1, .97, 1)))
def shard(x, y, L, w, rot, z=0, tone=0, seed=1):
    """A cut crystal lying in the picture's plane: six sides, a shoulder and an off-centre point."""
    n = 6; rows = [(0, .62), (.10, .92), (.66, 1.0), (.80, .80)]; v = [(w * k * math.cos(TAU * i / n + .30), L * t, w * k * math.sin(TAU * i / n + .30) * .8) for t, k in rows for i in range(n)] + [(w * .10, L, w * .12)]
    f = [(r * n + i, r * n + (i + 1) % n, (r + 1) * n + (i + 1) % n, (r + 1) * n + i) for r in range(len(rows) - 1) for i in range(n)] + [((len(rows) - 1) * n + i, (len(rows) - 1) * n + (i + 1) % n, len(rows) * n) for i in range(n)]
    R = random.Random(seed); stops = [(0, (.004, .05, .36)), (.35, (.01, .20, .82)), (.65, (.08, .52, 1)), (.88, (.45, .86, 1)), (1, (.92, .99, 1))]; col = []
    for q in f:
        P = [Vector(v[i]) for i in q]; m = (P[1] - P[0]).cross(P[2] - P[0]).normalized(); m = -m if m.z < 0 else m; m = Matrix.Rotation(rot, 3, 'Z') @ m; l = max(0, min(1, .31 - m.x * .46 + m.y * .28 + tone + R.uniform(-.09, .09)))
        col.append([mix(stops, max(0, min(1, l + (p.y / L - .5) * .34))) for p in P])
    o = mesh('shard', v, f, mat('shard', rough=.06, coat=1, emit=.46, attr='Col'), col); bevel(o, .012, 2); o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rot, 4, 'Z'); return o
def crystals():
    for a in ((-.10, -.84, 1.92, .40, -.10, .10, .06, 3), (-.48, -.86, 1.18, .29, .46, .22, -.02, 5), (.46, -.86, 1.24, .30, -.56, .26, .00, 8), (-.78, -.80, .74, .21, .86, .40, .05, 2), (.86, -.78, .68, .20, -.96, .42, .04, 9), (.16, -.96, .84, .23, -.20, .56, .10, 4), (-.26, -.98, .62, .19, .22, .62, .12, 6)): shard(*a)
    for a in ((-.96, -.98, .42, .15, 1.05, .52, .0, 12), (1.00, -.96, .40, .14, -1.10, .52, .0, 14), (.44, -1.04, .46, .17, -.40, .66, .16, 15), (-.56, -1.04, .44, .16, .52, .66, .12, 17)): shard(*a)
    for x, y, q, r in ((-.62, -1.10, .34, 2.95), (.64, -1.10, .34, .20)): leaf(x, y, q * 1.7, q * .72, r, .72)
def butterfly():
    UP = [(.07, .10), (.22, .50), (.62, .95), (1.02, 1.04), (1.20, .84), (1.14, .50), (.88, .18), (.46, .00), (.07, -.02)]; LO = [(.07, .00), (.46, -.02), (.80, -.16), (.94, -.44), (.82, -.78), (.60, -.98), (.46, -.78), (.28, -.46), (.07, -.10)]
    def wing(P, z, far):
        for s in (-1, 1):
            line = [(s * q.x, q.y) for q in spline([(x, y, 0) for x, y in P], 200, True)]; line = resample(ccw(line), 240); cx, cy = s * .10, .05
            prism(ccw(grow(line, .035)), .10, z - .12, DEEP(), .035, 4); prism(ccw(line), .10, z - .05, once('wingedge', lambda: mat('wingedge', (.15, .015, .42), rough=.12, coat=1, emit=.32, emit_color=(.22, .03, .60))), .03, 4); ring(line, .024, z + .035)
            inner = resample(ccw(grow(line, -.105)), 240); stops = [(0, (.86, .97, 1)), (.30, (.30, .80, 1)), (.62, (.03, .38, .98)), (.86, (.14, .10, .86)), (1, (.36, .05, .72))]
            puff(inner, .11, mat('wing', rough=.08, coat=1, emit=.46, attr='Col'), lambda x, y, h: mix(stops, min(1, math.hypot(x - cx, y - cy) / far)), center=(sum(x for x, _ in inner) / len(inner), sum(y for _, y in inner) / len(inner)), z=z + .03)
            ends = ((.42, .66), (.72, .82), (.96, .70), (.88, .42)) if P is UP else ((.62, -.22), (.76, -.48), (.62, -.74))
            for x, y in ends: tube(spline([(s * .14, .06 if P is UP else -.10, z + .10), (s * x * .55, y * .50, z + .185), (s * x, y, z + .13)], 24), .015, once('vein', lambda: mat('vein', (.05, .02, .40), rough=.2, coat=.8, emit=.25)), taper=lambda t: 1 - .6 * t)
            for x, y, r in (((1.03, .90, .055), (1.10, .68, .040), (.86, .97, .036)) if P is UP else ((.86, -.62, .040), (.74, -.82, .034))): ball(s * x, y, z + .06, r, white(), 1, 1, .5)
    wing(LO, 0, 1.08); wing(UP, .14, 1.30)
    body = once('bfly', lambda: mat('bfly', (.20, .03, .50), rough=.14, coat=1, emit=.30)); ball(0, .22, .36, .13, body, 1, 1, 1); ball(0, .02, .36, .115, GOLD(), 1, 1.25, 1); ball(0, -.30, .32, .10, body, 1, 2.5, 1)
    for y in (-.16, -.30, -.44): tube([(-.095, y, .37), (0, y - .02, .43), (.095, y, .37)], .016, GOLD())
    for s in (-1, 1): tube(spline([(s * .04, .32, .40), (s * .12, .58, .46), (s * .30, .74, .42)], 24), .018, GOLD()); ball(s * .31, .75, .42, .042, GOLD())
def bloom():
    """The flower of the page's own beds, on its leaves, with a few crystals."""
    import gallery_scene as g; b = objs(); O = (500, 765.5); at = lambda d, a: (O[0] + d * math.cos(a), O[1] - d * math.sin(a))
    for i in range(5): t = TAU * i / 5 + .35; g.leaf3(*at(26, t), t, 104, -.10, 1, .10, .16, seed=i)
    for i in range(7): t = TAU * i / 7 + .10; g.leaf3(*at(24, t), t, 98, .02 + .01 * i, 0 if i % 3 else 2, .12 * (1 if i % 2 else -1), .22, .2 if i % 2 else -.2, seed=i + 9)
    for t, h, L_ in ((2.25, 'violet', 104), (.95, 'blue', 100)): g.crystal(*at(20, t), t, L_, -.02, h, .20, 4); g.crystal(*at(20, t + .22), t + .22, L_ * .74, .02, h, .20, 6)
    g.flower(*O, 80, .42, .22, (-.10, -.08), g.PINK, 6, .30, 3)

def hourglass():
    glass = once('hglass', lambda: mat('hglass', (.62, .74, 1), rough=.05, coat=1, emit=.40, emit_color=(.72, .80, 1))); sand = once('sand', lambda: bump_only(mat('sand', (1, .52, .05), rough=.45, coat=.7, emit=.42, emit_color=(1, .55, .06))))
    r = lambda y: .055 + .52 * math.sin(min(1, abs(y) / .62) * math.pi / 2) ** 1.25 * (1 if abs(y) < .60 else math.sqrt(max(0, 1 - ((abs(y) - .60) / .26) ** 2)) * .25 + .75)
    seg = lambda a, b, m, k=1: lathe([(r(a + (b - a) * i / 40) * k, a + (b - a) * i / 40) for i in range(41)], m)
    seg(.34, .84, glass); seg(.0, .34, sand, 1.0); seg(-.50, 0, glass); seg(-.84, -.50, sand); lathe([(.0, .345), (r(.34) * .995, .335)], sand); lathe([(.02, -.24), (.16, -.40), (r(-.50) * .99, -.505)], sand); lathe([(.026, 0), (.026, -.44)], sand)
    for s in (-1, 1):
        lathe([(.0, s * .80), (.70, s * .80), (.76, s * .84), (.76, s * .92), (.68, s * .97), (.62, s * 1.04), (.50, s * 1.10), (.0, s * 1.10)][::s], GOLD()); lathe([(.775, s * .860), (.79, s * .88), (.775, s * .90)][::s], DEEP()); lathe([(.10, s * .055), (.13, s * .03), (.12, 0)][::s], GOLD())
        tube([(s * .66, y / 20 * .80, .10 + .02 * math.cos(y)) for y in range(-20, 21)], .058, violet()); [ball(s * .66, y, .12, .085, GOLD(), 1, .7, 1) for y in (-.72, -.02, .72)]
    for s in (-1, 1): stud(0, s * .95, .125, 'pink', .72)
    for x, y, a, b in ((-.27, .60, .055, 2.6), (-.30, -.62, .050, 2.4), (.22, .66, .03, 1.6)): shine(x, y, .62, a, 1, b, .25, .95)
def blast(pal, turn):
    """A jewel striped along the line it clears, with an arrow at both ends."""
    b = objs(); line = resample(ccw([(.80 * math.copysign(abs(math.cos(t)) ** .80, math.cos(t)), .74 * math.copysign(abs(math.sin(t)) ** .80, math.sin(t))) for t in [TAU * i / 240 for i in range(240)]]), 760); mount(line, .085)
    d, m, l = PAL[pal]; band = lambda y: max(max(0, min(1, (.100 - abs(y - c)) / .022)) for c in (-.40, 0, .40))
    def colour(x, y, h):
        k = max(0, min(1, .52 - x * .30 + y * .42)); base = mix([(0, d), (.5, m), (1, l)], k); return mix([(0, base), (1, (1, .97, .99))], .95 * band(y))
    puff(line, .46, mat('blast', rough=.07, coat=1, emit=.42, attr='Col'), colour, z=.02, rings=170)
    for y in (-.21, .21): tube([(x / 20 * .70, y, .36 - abs(x / 20) ** 3 * .30) for x in range(-20, 21)], .018, GOLD())
    for s in (-1, 1):
        p = [(s * 1.22, 0), (s * .92, .30), (s * .92, -.30)]; prism(ccw(grow(ccw(p), .05, 90)), .14, .04, DEEP(), .04, 4); prism(ccw(grow(ccw(p), .012, 90)), .14, .12, GOLD(), .05, 5); q = [(s * 1.14, 0), (s * .97, .17), (s * .97, -.17)]; prism(ccw(grow(ccw(q), .004, 60)), .06, .23, white(), .02, 3)
    bpy.context.view_layer.update()
    for o in objs() - b: o.matrix_world = Matrix.Rotation(turn, 4, 'Z') @ o.matrix_world
    shine(-.34, .44, .62, .15, 1.7, .55, .5, .85); shine(-.58, .20, .5, .05, 1, 1.5, .4, .85)
def blast_h(): blast('ruby', 0)
def blast_v(): blast('sapphire', math.pi / 2)
SET = dict(Ruby=(pieces.ruby, 2.6, 0, 0), Sapphire=(pieces.sapphire, 2.6, 0, 0), Emerald=(pieces.emerald, 2.6, 0, 0), Amethyst=(pieces.amethyst, 2.6, 0, 0), BlastRow=(blast_h, 2.75, 0, 0), BlastColumn=(blast_v, 2.75, 0, 0), WrappedBomb=(pieces.heartlight, 2.5, 0, 0), RainbowPrism=(pieces.prism_orb, 2.6, 0, 0),
           Rocket=(pieces.rocket, 2.45, 0, 0), Hammer=(interface.mallet, 2.55, 0, 0), Hourglass=(hourglass, 2.60, 0, 0), GalleryBloom=(bloom, 2.55, 0, 0), GalleryCrystals=(crystals, 2.75, 0, -.06), GalleryButterfly=(butterfly, 2.6, 0, .04), GalleryElixir=(home_dock.potion, 2.75, 0, .30), GalleryCrown=(shop_set.royal_crown, 2.95, 0, 0), GalleryStar=(counters.home_star, 2.5, 0, 0))
if __name__ == '__main__':
    out = sys.argv[1]; size = int(os.environ.get('SIZE', 1024)); os.makedirs(out, exist_ok=True)
    for n in sys.argv[2:] or SET: f, span, cx, cy = SET[n]; reset(size, size, span, int(os.environ.get('SPP', 48))); c = bpy.context.scene.camera; c.location.x, c.location.y = cx, cy; f(); render(f'{out}/{n}.png'); from gallery_scene import who; who(f'{out}/{n}.png'); print('rendered', n, flush=True)
