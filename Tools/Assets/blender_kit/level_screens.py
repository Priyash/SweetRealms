"""Gameplay HUD, Level Complete and Events art, modelled to match the owner's boards.
Usage: python level_screens.py OUT_DIR [name ...]. Finish with finish.py."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from kit import *
from interface import star5, medal, pill, shard_crystal

def ramp(name, stops, axis='Y', lo=-1, hi=1, rough=.16, coat=1, emit=.32):
    """Smooth colour sweep across an object."""
    def make():
        m = mat(name, rough=rough, coat=coat, emit=emit); n, l = m.node_tree.nodes, m.node_tree.links; b = next(x for x in n if x.type == 'BSDF_PRINCIPLED')
        t = n.new('ShaderNodeTexCoord'); s = n.new('ShaderNodeSeparateXYZ'); r = n.new('ShaderNodeMapRange'); r.inputs[1].default_value, r.inputs[2].default_value = lo, hi; c = n.new('ShaderNodeValToRGB'); e = c.color_ramp.elements
        while len(e) < len(stops): e.new(.5)
        for el, (p, q) in zip(e, stops): el.position, el.color = p, (*q, 1)
        c.color_ramp.interpolation = 'EASE'; l.new(t.outputs['Object'], s.inputs[0]); l.new(s.outputs[axis], r.inputs[0]); l.new(r.outputs[0], c.inputs[0]); l.new(c.outputs[0], b.inputs['Base Color']); l.new(c.outputs[0], b.inputs['Emission Color']); return m
    return once('ramp' + name, make)
def plum(lo, hi): return ramp('plum%.2f' % hi, [(0, (.085, .008, .22)), (.55, (.22, .022, .42)), (1, (.40, .07, .62))], 'Y', lo, hi)
def ring(cx, cy, R, r, z=.06, m=None): return tube([(cx + R * math.cos(TAU * i / 160), cy + R * math.sin(TAU * i / 160), z) for i in range(160)], r, m or gold(), closed=True)
def disc(cx, cy, R, m, d=.10, z=0): o = prism([(R * math.cos(TAU * i / 128), R * math.sin(TAU * i / 128)) for i in range(128)], d, 0, m, .03, 4); return move(o, cx, cy, z)
def rounded(pts, r=.05, seg=10):
    from shapely.geometry import Polygon
    p = list(Polygon(pts).buffer(-r).buffer(r, quad_segs=seg).exterior.coords)[:-1]; return p if Polygon(p).exterior.is_ccw else p[::-1]
def framed(pts, fill, rim=.045, depth=.12, z=0, inner=True):
    """Plate, raised rim, and a thin dark line inside it."""
    from shapely.geometry import Polygon
    prism(pts, depth, z, fill, .03, 4); tube([(x, y, z + depth / 2) for x, y in pts], rim, gold(), closed=True)
    if inner:
        q = list(Polygon(pts).buffer(-rim * 1.25, quad_segs=10).exterior.coords)[:-1]; tube([(x, y, z + depth / 2 + .004) for x, y in q], rim * .22, darkgold(), closed=True)

# ---------------------------------------------------------------- gameplay
def night(lo, hi): return ramp('dusk%.2f' % hi, [(0, (.030, .006, .085)), (.6, (.070, .012, .18)), (1, (.13, .026, .30))], 'Y', lo, hi, .30, .5, .26)
def royal(lo, hi): return ramp('royal%.2f' % hi, [(0, (.12, .010, .34)), (.5, (.24, .022, .52)), (1, (.40, .07, .72))], 'Y', lo, hi, .14)
def sprig(x, y, side, k=1.0, z=.20):
    """Three gold leaves and a curl, the family ornament on every title plate."""
    for a, L, w in ((.95, .24, .060), (.35, .30, .070), (-.30, .26, .062), (-.95, .20, .052)): leaf(x, y, L * k, w * k, a if side > 0 else math.pi - a, z, gold(), .05)
    swirl(x - side * .05 * k, y + .10 * k, .060 * k, 1.1, .2 if side > 0 else math.pi - .2, side, .014 * k, z + .05, 1.2); swirl(x - side * .05 * k, y - .10 * k, .060 * k, 1.1, -.2 if side > 0 else math.pi + .2, -side, .014 * k, z + .05, 1.2); stud(x - side * .02 * k, y, .036 * k, 'pink', z + .06, 1.2)
def title_plate(x, y, w=.62, h=.155, k=1.0):
    q = rounded([(-w, -h), (0, -h * 1.12), (w, -h), (w * 1.05, 0), (w, h), (0, h * 1.22), (-w, h), (-w * 1.05, 0)], .05); b = objs(); framed(q, royal(-h, h), .030 * k, .14); group(b, x=x, y=y, z=.14)
    for s in (-1, 1): sprig(x + s * w * 1.02, y, s, k)
def oval(w, h, n=2.7, m=140): return [(w * abs(math.cos(t)) ** (2 / n) * (1 if math.cos(t) >= 0 else -1), h * abs(math.sin(t)) ** (2 / n) * (1 if math.sin(t) >= 0 else -1)) for t in [TAU * i / m for i in range(m)]]
def hud():
    b = objs(); framed(oval(.400, .350), royal(-.35, .35), .036); group(b, x=-1.545, y=-.05)
    for s in (-1, 1):
        for a, L in ((.5, .17), (1.2, .15), (-.2, .13)): leaf(-1.545 + s * .27, .235, L, .042, a if s > 0 else math.pi - a, .10, gold(), .04)
    b = objs(); framed(rrect(2.04, .69, .33, 18), night(-.34, .34), .034); group(b, x=-.025, y=-.125); title_plate(-.025, .33)
    disc(1.52, -.035, .425, ramp('well', [(0, (.10, .008, .30)), (.6, (.26, .03, .56)), (1, (.52, .13, .80))], 'Y', -.45, .45), .10, .02); ring(1.52, -.035, .430, .036, .08); ring(1.52, -.035, .383, .009, .08, darkgold())
def booster_ring(): disc(0, 0, .97, ramp('orb', [(0, (.10, .008, .32)), (.5, (.20, .02, .56)), (1, (.42, .12, .86))], 'Y', -1, 1, .10), .16); ring(0, 0, .97, .088, .09); ring(0, 0, .860, .018, .09, darkgold())
def count_badge(): disc(0, 0, .93, ramp('badge', [(0, (.16, .01, .40)), (1, (.46, .10, .78))], 'Y', -1, 1, .12), .2); ring(0, 0, .93, .12, .10)
def pause():
    framed(rrect(1.80, 1.80, .52, 16), royal(-.9, .9), .095, .2)
    for x in (-.27, .27): prism(rrect(.25, .92, .09, 8), .16, .20, ivory(), .06, 6); objs(); move(bpy.context.scene.collection.objects[-1], x)
def replay():
    disc(0, 0, .97, royal(-1, 1), .2); ring(0, 0, .97, .105, .10); ring(0, 0, .845, .020, .10, darkgold())
    for k in range(2):
        a = k * math.pi + .42; R = .47; tube([(R * math.cos(a + i * .118), R * math.sin(a + i * .118), .20) for i in range(18)], .085, gold(), flat=.7)
        c = Vector((R * math.cos(a), R * math.sin(a))); t = Vector((math.sin(a), -math.cos(a))); n = Vector((math.cos(a), math.sin(a))); prism([tuple(c + n * .22 - t * .02), tuple(c + t * .30), tuple(c - n * .22 - t * .02)], .13, .20, gold(), .03)
def shuffle():
    """Three jewels changing places inside two gold arrows."""
    for k in range(2):
        a = k * math.pi + .30; R = .80; tube([(R * math.cos(a + i * .125), R * math.sin(a + i * .125), .10) for i in range(19)], .115, gold(), flat=.75, taper=lambda t: .55 + .55 * (1 - t))
        c = Vector((R * math.cos(a), R * math.sin(a))); t = Vector((math.sin(a), -math.cos(a))); n = Vector((math.cos(a), math.sin(a))); prism([tuple(c + n * .30 - t * .04), tuple(c + t * .40), tuple(c - n * .30 - t * .04)], .18, .12, gold(), .05)
    for x, y, p_, s_ in ((-.24, -.16, 'pink', 2), (.24, -.16, 'sapphire', 3), (0, .25, 'citrine', 4)): b = objs(); gem(star(6, 1, .94), PAL[p_], .5, .78, .42, s_, emit=.42); group(b, x=x, y=y, z=.16, s=.27)
def name_plate(): framed(rrect(2.0, .60, .29, 18), night(-.3, .3), .048, .14)
def star_gold(): star5(1, None, 0, .34)
def star_grey():
    edge = once('lilac', lambda: mat('lilac', (.30, .22, .50), .45, .26, .8, .12)); face = once('lilac2', lambda: mat('lilac2', (.42, .33, .62), .10, .30, .7, .16)); star5(1, edge, 0, .34); bpy.data.objects['st'].data.materials.clear(); bpy.data.objects['st'].data.materials.append(face)
def green_pill():
    framed(rrect(3.60, 1.02, .50, 20), ramp('leafgreen', [(0, (.02, .20, .01)), (.45, (.07, .46, .02)), (1, (.34, .82, .10))], 'Y', -.5, .5, .12), .062, .24)
    for s in (-1, 1): stud(s * 1.80, 0, .070, 'citrine', .16, 1.25)
def level_card():
    """Dark violet card, thin gold rim, filigree in each corner, title plate on the top edge."""
    w, h = 3.0, 3.36; m = ramp('cardfill', [(0, (.050, .006, .13)), (.5, (.10, .012, .23)), (1, (.17, .022, .34))], 'Y', -h / 2, h / 2, .42, .3, .26); r = rrect(w, h, .30, 18); prism(r, .10, 0, m, .02)
    tube([(x, y, .06) for x, y in r], .038, gold(), closed=True); tube([(x, y, .058) for x, y in rrect(w - .13, h - .13, .25, 18)], .008, darkgold(), closed=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            b = objs(); X, Y = sx * (w / 2 - .16), sy * (h / 2 - .16)
            for a, L, q in ((0, .52, .055), (.38, .30, .05), (math.pi / 2, .52, .055), (math.pi / 2 - .38, .30, .05), (math.pi / 4, .24, .06)): d = (-sx * math.cos(a), -sy * math.sin(a)); leaf(X, Y, L, q, math.atan2(d[1], d[0]), .08, gold(), .05)
            for k in (0, 1): f = -sx * sy * (1 if k else -1); swirl(X - (sx * .30 if k else sx * .02), Y - (sy * .02 if k else sy * .30), .075, 1.25, math.atan2(-sy, -sx) + (.8 if k else -.8), f, .015, .10, 1.4)
            stud(X, Y, .060, 'pink', .14, 1.1)
    title_plate(0, h / 2 - .02, .82, .20, 1.15)

# ---------------------------------------------------------------- events
def card(name, stops):
    p = rrect(3.5, 1.16, .20, 16); prism(p, .10, 0, ramp(name, stops, 'Y', -.58, .58, .22, .7, .42), .03); tube([(x, y, .06) for x, y in p], .040, ivory(), closed=True); tube([(x, y, .055) for x, y in rrect(3.59, 1.25, .235, 16)], .018, gold(), closed=True)
def card_blossom(): card('cb', [(0, (.80, .16, .55)), (.5, (.42, .05, .52)), (1, (.20, .02, .42))])
def card_crystals(): card('cc', [(0, (.62, .14, .72)), (.5, (.22, .05, .62)), (1, (.07, .02, .40))])
def card_treasure(): card('ct', [(0, (.78, .22, .42)), (.5, (.40, .05, .50)), (1, (.16, .02, .40))])
def calendar():
    b = objs(); prism(rrect(1.62, 1.50, .16, 8), .30, 0, red(), .07, 5); prism(rrect(1.36, 1.10, .08, 6), .10, .16, parchment(), .03); o = objs() - b; [move(q, 0, -.10 if i else 0) for i, q in enumerate(sorted(o, key=lambda q: q.name))]
    c = objs(); star5(.42, None, 0, .16); group(c, x=0, y=-.16, z=.28)
    for x in (-.46, .46): tube([(x, .60 + .17 * math.cos(t), .22 + .17 * math.sin(t)) for t in [TAU * i / 40 for i in range(40)]], .042, gold(), closed=True)
    for s in (-1, 1): leaf(s * .72, -.62, .46, .13, -.5 if s > 0 else math.pi + .5, .20); blossom(s * .84, -.66, .20, .30, s)

JOBS = dict(LevelHUD=(hud, 2304, 760, 4.10), BoosterRing=(booster_ring, 640, 640, 2.16), CountBadge=(count_badge, 320, 320, 2.16), PauseButton=(pause, 512, 512, 2.1), WinStar=(star_gold, 1024, 1024, 2.3), WinStarEmpty=(star_grey, 768, 768, 2.3),
            ButtonLeaf=(green_pill, 1792, 580, 3.95), LevelCard=(level_card, 1700, 2000, 3.92), ReplayButton=(replay, 640, 640, 2.2), BoosterShuffle=(shuffle, 640, 640, 2.35), DockPlate=(name_plate, 768, 260, 2.2), EventBlossom=(card_blossom, 1536, 560, 3.72), EventCrystals=(card_crystals, 1536, 560, 3.72), EventTreasure=(card_treasure, 1536, 560, 3.72), EventCalendar=(calendar, 768, 768, 2.4))
if __name__ == '__main__':
    k = float(os.environ.get('K', 1)); spp = int(os.environ.get('SPP', 40)); os.makedirs(sys.argv[1], exist_ok=True)
    for n in sys.argv[2:] or JOBS:
        f, w, h, span = JOBS[n]; reset(int(w * k), int(h * k), span, spp); f(); render(f'{sys.argv[1]}/{n}.png'); print('rendered', n, flush=True)
