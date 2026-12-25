"""The shop stall and the parchment pages, modelled on the owner's shop, Collections and Events pictures.
SPP=40 python market.py OUT [name …]      then install_level_screens.py"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from win_screen import *
from treasure import stone, coin, SHAPES, chest, diamond, box, velvet
from interface import codex, giftbox
from pieces import lathe

def place(before, x=0, y=0, z=0, s=1, rz=0, ry=0, rx=0):
    """Moves everything made since `before` as one rigid piece."""
    bpy.context.view_layer.update(); m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(ry, 4, 'Y') @ Matrix.Rotation(rx, 4, 'X') @ Matrix.Scale(s, 4)
    for q in objs() - before: q.matrix_world = m @ q.matrix_world
def bouquet(x, y, s, seed, side=1, z=.3, pink=True):
    """Leaves with one large and two small blossoms."""
    r = random.Random(seed); b = objs()
    for k in range(9): leaf(0, 0, r.uniform(.9, 1.3), r.uniform(.24, .32), TAU * k / 9 + r.uniform(-.2, .2), .1 + .02 * k)
    P = [((.80, .02, .36), (1, .52, .80)), ((.55, .04, .72), (.92, .56, 1))]; blossom(.05, .05, .62, .36, r.random(), P[0 if pink else 1]); blossom(.62 * side, -.36, .40, .34, r.random(), P[1 if pink else 0]); blossom(-.50 * side, .48, .34, .34, r.random(), P[0])
    place(b, x, y, z, s)
def stripes(m1, m2, k): return m1 if k % 2 else m2

# ---------------------------------------------------------------- shop. 10 units wide, the same grid as the Swift layout: px = 924 + x * 184.8
def X(px): return (px - 924) / 184.8
def Y(py): return (1550 - 236 - py) / 184.8  # 236 px of air above the awning for the crystals
def stall():
    rose = once('awr', lambda: mat('awr', (.62, .02, .25), rough=.5, coat=.15, emit=.40)); milk = once('awm', lambda: mat('awm', (1, .72, .84), rough=.5, coat=.15, emit=.40))
    prism([(X(70), Y(2640)), (X(1778), Y(2640)), (X(1778), Y(220)), (X(70), Y(220))], .2, -1.0, ramp('den', [(0, (.13, .010, .24)), (.5, (.075, .008, .19)), (1, (.040, .005, .11))], 'Y', -6.6, 6.6, .8, 0, .34), .02)
    for x in (72, 1776):
        tube([(X(x), Y(2660), -.6), (X(x), Y(250), -.6)], .165, gold()); tube([(X(x) + (.17 if x < 900 else -.17), Y(2650), -.62), (X(x) + (.17 if x < 900 else -.17), Y(300), -.62)], .030, darkgold())
        for y in (2620, 760, 1720): b = objs(); lathe([(.17, -.12), (.22, 0), (.17, .12)], gold()); place(b, X(x), Y(y), -.6)
    # awning: eleven striped panels that bulge and end in scallops
    n = 11; x0, x1 = -4.86, 4.86; w = (x1 - x0) / n
    for k in range(n):
        a, e = x0 + k * w, x0 + (k + 1) * w; T, B = Y(96), Y(300)
        def fn(t, u, a=a, e=e):
            x = a + (e - a) * t; mid = (a + e) / 2; top = T + .22 * (1 - (x / 5) ** 2); q = .93 + .07 * u; xx = x * (.90 + .10 * u); y = top + (B - top) * u; return (xx, y, -.25 + .75 * u - .30 * u * u + .06 * math.sin(math.pi * t))
        sheet(fn, 10, 10, stripes(rose, milk, k), .05, 'aw')
        c = [((a + e) / 2 + w / 2 * math.cos(t), B - .34 * abs(math.sin(t)) ** .8 - .16 * (abs(math.sin(t)) > .05)) for t in [-math.pi * i / 22 for i in range(23)]]; prism([(e, B + .02)] + c[1:-1] + [(a, B + .02)], .09, .24, stripes(rose, milk, k), .03); tube([(x, y, .30) for x, y in c], .024, gold())
    tube([(x, Y(96) + .24 * (1 - (x / 5) ** 2), -.12) for x in [-4.42 + 8.84 * i / 60 for i in range(61)]], .085, gold())
    for s in (-1, 1): swirl(s * 4.75, Y(330), .30, 1.3, 0 if s > 0 else math.pi, -s, .07, .35, .9)
    # crystals and a flowering vine on the left, blossoms at the foot
    for x, y, L, w_, a, p in ((X(330), Y(96), 1.05, .20, .30, 'ice'), (X(420), Y(80), 1.25, .22, .02, 'aqua'), (X(510), Y(86), .95, .19, -.28, 'citrine'), (X(270), Y(110), .70, .16, .62, 'emerald'), (X(1420), Y(92), .75, .15, -.15, 'pink'), (X(1490), Y(104), .55, .13, -.5, 'amethyst')): crystal(x, y, L, w_, a, p, -.1, int(x * 10) % 13 + 2, .42)
    vine = spline([(X(20), Y(640), .3), (X(10), Y(470), .35), (X(60), Y(330), .5), (X(170), Y(250), .55), (X(290), Y(170), .5), (X(330), Y(110), .4)], 60); tube(vine, .060, leafmat(), taper=lambda t: 1.1 - .7 * t); r = random.Random(4)
    for i in range(4, 60, 3): p = vine[i]; leaf(p[0], p[1], r.uniform(.34, .52), r.uniform(.10, .15), r.uniform(0, TAU), .55)
    for i, s, k in ((14, .24, 0), (28, .30, 1), (40, .22, 0), (52, .26, 1)): p = vine[i]; blossom(p[0], p[1], s, .75, k, ((.86, .03, .36), (1, .50, .76)) if k else ((.95, .40, .04), (1, .84, .36)))
    stones()
    for x, y, s, sd, sg in ((X(130), Y(2660), .94, 1, 1), (X(1722), Y(2620), 1.06, 2, -1), (X(350), Y(2770), .62, 3, 1), (X(1500), Y(2780), .72, 5, -1)): bouquet(x, y, s, sd, sg, .6, sd != 3)
    bouquet(X(690), Y(2790), .40, 9, 1, .5, False)
def stones():
    r = random.Random(8); k = 0
    for row, (y, h) in enumerate(((Y(2700), .44), (Y(2788), .56))):
        x = -4.9 + (row % 2) * .4
        while x < 4.9:
            w = r.uniform(.86, 1.4); c = lerp((.78, .44, .30), (1, .74, .50), r.random()); m = mat('cob%d' % k, c, rough=.6, coat=.1, emit=.28); k += 1; p = rrect(w * .96, h * .94, min(h, w) * .44, 8); b = objs(); prism(p, .2, 0, m, .07, 4); place(b, x + w / 2, y, -.2 + row * .02); x += w
def shop_banner():
    W, H, B = 5.0, 1.24, .30
    def fn(t, u): x = t * 2 - 1; return (x * W / 2, B * (1 - x * x) + (u - .5) * H - .12, .5 * (1 - x * x))
    for s in (-1, 1): prism([(s * 2.30, -.62), (s * 3.05, -.60), (s * 2.78, -.12), (s * 3.05, .40), (s * 2.30, .44)][::s], .06, -.22, once('foldm', lambda: mat('foldm', (.13, .004, .19), rough=.4, coat=.3, emit=.26)), .02); tube([(s * 2.30, -.62, -.16), (s * 3.05, -.60, -.16), (s * 2.78, -.12, -.16), (s * 3.05, .40, -.16), (s * 2.30, .44, -.16)], .036, gold())
    sheet(fn, 60, 12, orchid(-.8, .8), .05)
    for e in (0, 1): tube([tuple(Vector(fn(i / 60, e)) + Vector((0, 0, .05))) for i in range(61)], .062, gold())
    for s in (0, 1): tube([tuple(Vector(fn(s, j / 8)) + Vector((0, 0, .05))) for j in range(9)], .046, gold())
    for k in (-1, 0, 1): leaf(0, .74, .34, .09, math.pi / 2 + k * .8, .5, gold(), .05)
def tab(on):
    f = ramp('tabon', [(0, (.24, .02, .46)), (1, (.46, .08, .74))], 'Y', -.8, .8, .22, .6, .34) if on else ramp('taboff', [(0, (.10, .008, .24)), (1, (.20, .02, .38))], 'Y', -.8, .8, .3, .4, .30)
    p = rrect(2.24, 1.52, .30, 14); prism(p, .12, 0, f, .04); tube([(x, y, .07) for x, y in p], .060 if on else .034, gold() if on else once('lil', lambda: mat('lil', (.50, .22, .70), .5, .3, .5, .2)), closed=True)
def hero():
    """The wide offer card: gold frame around a violet dawn."""
    w, h = 9.40, 5.36; p = rrect(w, h, .76, 20); prism(p, .2, 0, ramp('dawn', [(0, (.62, .14, .66)), (.35, (.40, .10, .80)), (.7, (.22, .07, .66)), (1, (.42, .12, .78))], 'Y', -h / 2, h / 2, .5, .1, .52), .05)
    tube([(x, y, .12) for x, y in p], .135, gold(), closed=True); tube([(x, y, .12) for x, y in rrect(w - .34, h - .34, .62, 20)], .030, once('pearl', lambda: mat('pearl', (1, .82, .95), rough=.3, coat=.5, emit=.55)), closed=True)
    for sx in (-1, 1):
        for sy in (-1, 1): swirl(sx * (w / 2 - .36), sy * (h / 2 - .36), .22, 1.2, math.atan2(-sy, -sx), sx * sy, .050, .24, .8)
def deal_ribbon():
    m = once('scarlet', lambda: mat('scarlet', (.80, .03, .06), rough=.42, coat=.2, emit=.34)); dk = once('scarletd', lambda: mat('scarletd', (.34, .0, .02), rough=.5, emit=.3))
    for s in (-1, 1): prism([(s * 1.50, -.42), (s * 2.16, -.40), (s * 1.94, -.08), (s * 2.16, .24), (s * 1.50, .22)][::s], .05, -.12, m, .02); prism([(s * 1.50, -.42), (s * 1.74, -.42), (s * 1.74, -.26)][::s], .04, -.05, dk, .01)
    sheet(lambda t, u: ((t * 2 - 1) * 1.76, (u - .5) * .60 + .05 * (1 - (t * 2 - 1) ** 2), .2 * (1 - (t * 2 - 1) ** 2)), 40, 6, m, .05)
    for u in (.09, .91): tube([((t * 2 - 1) * 1.74, (u - .5) * .60 + .05 * (1 - (t * 2 - 1) ** 2), .24 * (1 - (t * 2 - 1) ** 2) + .02) for t in [i / 40 for i in range(41)]], .012, once('pinkline', lambda: mat('pinkline', (1, .55, .50), emit=.5)))
def heap(cells, pals, s=.30, seed=5, emit=.34):
    r = random.Random(seed); K = list(SHAPES.values())
    for i, (x, y, z, k) in enumerate(cells):
        q = stone(K[(i * 2 + seed) % 6][0] if len(pals) > 2 else K[(1, 4, 2)[i % 3]][0], PAL[pals[i % len(pals)]], height=.50, seed=i + seed, emit=emit); q.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(r.uniform(-.6, .4), 4, 'X') @ Matrix.Rotation(r.uniform(-.7, .7), 4, 'Y') @ Matrix.Rotation(r.uniform(0, 3), 4, 'Z') @ Matrix.Scale(s * k, 4)
V = ['amethyst', 'pink', 'amethyst']
def big_chest():
    b = objs(); chest(116, 'all', True, ('amethyst', 'amethyst', 'pink')); place(b, .12, .22, 0, 1.02)
    heap([(-1.62, -1.06, 1.0, 1.0), (-1.16, -1.18, 1.3, 1.12), (-1.40, -.74, .8, .92), (-.74, -1.26, 1.5, 1.0), (.95, -1.20, 1.4, .96), (1.38, -1.12, 1.1, .82)], V, .30, 3)
def coin_at(x, y, z, s=.4, tilt_=-1.22, ry=0, rz=0): b = objs(); coin(); place(b, x, y, z, s, rz, ry, tilt_)
def coin_pile():
    r = random.Random(2)
    for x, y0, n, z in ((-.62, -.46, 5, -.2), (.62, -.50, 4, -.2), (0, -.40, 7, -.5), (-1.05, -.66, 2, .2), (1.05, -.68, 2, .2), (.06, -.78, 3, .4)):
        for i in range(n): coin_at(x + r.uniform(-.03, .03), y0 + i * .155, z - i * .01, .44, -1.12, r.uniform(-.05, .05), r.uniform(0, 1))
    coin_at(-.34, -.66, 1.0, .46, -.22, .30, .1); coin_at(.52, -.74, 1.1, .42, -.30, -.35, -.2)
def gem_chest():
    from treasure import W_, H_, D_
    b = objs(); w, h, d = 1.9, .84, 1.2; box(w - .06, h - .08, d - .06, 0, -h / 2, 0, red())
    for x in (-w / 2 + .10, 0, w / 2 - .10): box(.20, h + .04, d + .04, x, -h / 2, 0, gold(), .05)
    box(w + .10, .18, d + .10, 0, -h + .05, 0, gold(), .06); [box(w + .10, .20, .17, 0, .02, s * (d / 2 - .02), gold(), .06) for s in (-1, 1)]; [box(.17, .20, d, s * (w / 2 - .02), .02, 0, gold(), .06) for s in (-1, 1)]
    diamond(0, -h / 2, d / 2 + .06, .20); [ball(s * (w / 2 - .06), -h - .04, d / 2, .13, gold(), 1.1, .7, 1.1) for s in (-1, 1)]
    r = random.Random(6); heap([((i - (c - 1) / 2) * 1.5 / c + r.uniform(-.04, .04), .14 + row * .20 + r.uniform(-.03, .03), z, 1) for row, c, z in ((0, 6, .34), (0, 6, .02), (0, 5, -.3), (1, 5, .16), (1, 4, -.12), (2, 3, 0), (3, 1, -.05)) for i in range(c)], V, .27, 4); place(b, 0, -.10, 0, 1.06, 0, -.32, .38)
def royal_chest():
    b = objs(); chest(0, 'all', False); place(b, 0, -.16, 0, .82)
    c = objs(); n = 90; pts = []
    band_ = [(.62 * math.cos(TAU * i / n), 0, .40 * math.sin(TAU * i / n)) for i in range(n)]; tube(band_, .085, gold(), closed=True)
    for k in range(9):
        a = TAU * k / 9 + math.pi / 2; x, z = .62 * math.cos(a), .40 * math.sin(a); tall = .52 if k % 2 == 0 else .36; tube([(x, 0, z), (x * 1.10, tall * .55, z * 1.10), (x * 1.16, tall, z * 1.16)], .10, gold(), taper=lambda t: 1.15 - .75 * t); ball(x * 1.18, tall + .07, z * 1.18, .085, gold())
        if z > 0: b2 = objs(); stud(0, 0, .085, ('ruby', 'aqua', 'pink')[k % 3], 0, 1.1); place(b2, x * 1.02, .02, z + .10)
    ball(0, .10, -.02, .52, once('capv', lambda: mat('capv', (.30, .03, .56), rough=.55, emit=.30)), 1.05, .72, .72); place(c, -.03, .40, .50, .92, 0, -.24, .34)
    heap([(-1.04, -.92, 1.3, 1), (-.70, -1.02, 1.5, .9), (.82, -1.00, 1.5, 1), (1.14, -.88, 1.2, .9), (.46, -1.06, 1.6, .75)], ['sapphire', 'emerald', 'pink', 'citrine', 'amethyst'], .25, 8)

# ---------------------------------------------------------------- parchment pages, 1240 x 1900
def PX(px): return (px - 620) / 200
def PY(py): return (950 - py) / 200
def page():
    """Parchment in a carved gold frame, with flowers where the frame turns."""
    w, h, cy = 5.56, 7.92, PY(1052); p = rrect(w, h, .44, 18); b = objs(); prism(p, .24, 0, ramp('leafpage', [(0, (.88, .60, .38)), (.18, (.97, .77, .54)), (.6, (.98, .78, .57)), (1, (.92, .66, .43))], 'Y', -h / 2, h / 2, .55, .1, .36), .05)
    tube([(x, y, .14) for x, y in p], .185, gold(), closed=True); tube([(x, y, .13) for x, y in rrect(w - .50, h - .50, .26, 16)], .028, darkgold(), closed=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            c = (sx * (w / 2 - .10), sy * (h / 2 - .10)); swirl(c[0] - sx * .34, c[1], .26, 1.3, 0 if sx < 0 else math.pi, sx * sy, .070, .26, 1.1); swirl(c[0], c[1] - sy * .34, .26, 1.3, -sy * math.pi / 2, -sx * sy, .070, .26, 1.1)
            for a in (.2, .8, 1.4): leaf(c[0], c[1], .62, .15, math.atan2(-sy * math.sin(a), -sx * math.cos(a)), .22, gold(), .08)
        for y in (-1.1, 1.1): leaf(sx * w / 2, y, .60, .11, math.pi / 2, .24, gold(), .06); leaf(sx * w / 2, y, .60, .11, -math.pi / 2, .24, gold(), .06); stud(sx * w / 2, y, .09, 'pink', .34)
    for a in (-1, 1): leaf(a * .16, -h / 2, .74, .15, 0 if a > 0 else math.pi, .24, gold(), .08)
    stud(0, -h / 2, .20, 'pink', .36, 1.25); place(b, 0, cy, 0)
    for x, y, s, sd, sg in ((PX(126), PY(330), .60, 1, 1), (PX(1114), PY(330), .60, 2, -1), (PX(126), PY(1776), .62, 3, 1), (PX(1114), PY(1776), .62, 4, -1), (PX(80), PY(1586), .36, 6, 1), (PX(1160), PY(1586), .36, 7, -1), (PX(330), PY(1840), .32, 8, 1), (PX(910), PY(1840), .32, 9, -1)): bouquet(x, y, s, sd, sg, .5, sd % 2 == 1)
def page_ribbon():
    """The whole ribbon in one piece, for page titles."""
    b = objs(); band(); place(b, 0, 0, .5, .62)
    for s in (-1, 1):
        b = objs(); tail(); bpy.context.view_layer.update()
        for q in objs() - b: q.matrix_world = Matrix.Translation((s * 2.34, -.42, 0)) @ Matrix.Diagonal((1 if s < 0 else -1, 1, 1, 1)) @ Matrix.Scale(.58, 4) @ q.matrix_world
def item_card():
    p = rrect(3.0, 3.9, .30, 14); prism(p, .14, 0, cream(-1.95, 1.95), .05, 5); tube([(x, y, .08) for x, y in p], .062, gold(), closed=True); tube([(x, y, .08) for x, y in rrect(2.78, 3.68, .22, 14)], .012, darkgold(), closed=True)
    for sx in (-1, 1):
        for sy in (-1, 1): swirl(sx * 1.28, sy * 1.73, .10, 1.2, math.atan2(-sy, -sx), sx * sy, .022, .14, .9)
def book():
    b = objs(); codex(); place(b, 0, 0, 0, 1, .10, -.30, .16)
def gift():
    import interface; keep = interface.purple; interface.purple = lambda: enamel('gift', (.62, .02, .22), (.92, .10, .38), (1, .34, .52), .38); giftbox(); interface.purple = keep; place(set(), 0, -.12, 0, .92)

def garden():
    """Night flowers for the lower corners of Level Complete."""
    r = random.Random(12)
    for k in range(26): leaf(r.uniform(-2.3, 1.2), r.uniform(-1.5, -.2), r.uniform(1.0, 1.7), r.uniform(.24, .36), r.uniform(.2, 2.8), .05 + .01 * k, once('nightleaf', lambda: tint(mat('nightleaf', rough=.4, coat=.4, emit=.16), [(.3, (.010, .06, .05)), (.6, (.03, .17, .10)), (.85, (.12, .32, .16))], 2)))
    N = (((.50, .02, .48), (.98, .44, .92)), ((.30, .02, .60), (.72, .40, 1)), ((.62, .02, .34), (1, .50, .78)))
    for x, y, s, k in ((-1.70, -.30, .72, 0), (-.80, -.72, .86, 2), (.14, -1.10, .62, 0), (-1.62, -1.24, .60, 1), (-1.10, .34, .42, 1), (.86, -1.38, .42, 1), (-.34, -.06, .34, 0)): blossom(x, y, s, .6, r.random(), N[k])

MARKET = dict(WinGarden=(garden, 1100, 860, 4.8), ShopStall=(stall, 1848, 3100, 16.775), ShopBanner=(shop_banner, 1240, 420, 6.6), ShopTabCellOn=(lambda: tab(True), 560, 400, 2.5), ShopTabCell=(lambda: tab(False), 560, 400, 2.5), ShopHeroCard=(hero, 1760, 1020, 9.8), ShopDealRibbon=(deal_ribbon, 900, 240, 4.6),
              ShopBigChest=(big_chest, 1000, 920, 4.0), ShopCoins=(coin_pile, 620, 520, 3.3), ShopGems=(gem_chest, 620, 520, 2.95), ShopRoyal=(royal_chest, 620, 560, 3.1), PageParchment=(page, 1240, 1900, 9.5), PageRibbon=(page_ribbon, 1240, 400, 7.0), PageItemCard=(item_card, 600, 780, 4.1), PageBook=(book, 560, 600, 2.7), PageGift=(gift, 560, 560, 2.7))
if __name__ == '__main__':
    k = float(os.environ.get('K', 1)); spp = int(os.environ.get('SPP', 40)); os.makedirs(sys.argv[1], exist_ok=True)
    for n in sys.argv[2:] or MARKET:
        f, w, h, span = MARKET[n]; reset(int(w * k), int(h * k), span, spp); f(); render(f'{sys.argv[1]}/{n}.png'); print('rendered', n, flush=True)
