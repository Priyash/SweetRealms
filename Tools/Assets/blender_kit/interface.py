"""Interface, map and booster art. Usage: python interface.py OUT_DIR [name …]"""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from kit import *
from pieces import motif, heart, coarse, lathe, night, rocket, bump_m, rounded, rainbow, flowers, stone, chain

def pill(w, h, material, rim=.055, crown=None, r=None):
    """Glossy enamel lozenge with a raised gold rim and pointed jewel ends."""
    r = r or h / 2 - .01; p = rrect(w, h, r, 14); o = prism(p, .22, 0, material, .11, 8); tube([(x, y, .05) for x, y in p], rim, gold(), closed=True)
    return o

def button_green():
    pill(4.0, 1.10, green(), .085)
    for s in (-1, 1): stud(s * 2.0, 0, .13, 'citrine', .10, 1.2); leaf(s * 1.94, .16, .40, .07, math.pi / 2 + s * .55, .06, gold(), .04); leaf(s * 1.94, -.16, .40, .07, -math.pi / 2 - s * .55, .06, gold(), .04)
def button_purple():
    pill(4.2, .82, purple(), .055)
    for s in (-1, 1): stud(s * 2.1, 0, .085, 'pink', .10, 1.2)

def medal(R=1.0, enamel_=None, rim=.10, laurel=True):
    lathe_ = prism([(R * math.cos(TAU * i / 90), R * math.sin(TAU * i / 90)) for i in range(90)], .22, 0, enamel_ or purple(), .08, 6); frame([(R * math.cos(TAU * i / 120), R * math.sin(TAU * i / 120)) for i in range(120)], rim, z=.06)
    tube([(R * .86 * math.cos(TAU * i / 120), R * .86 * math.sin(TAU * i / 120), .115) for i in range(120)], .022, darkgold(), closed=True)
    if laurel:
        for s in (-1, 1):
            for i in range(6): a = -math.pi / 2 + s * (.30 + i * .24); leaf(R * 1.03 * math.cos(a), R * 1.03 * math.sin(a), .30, .075, a + s * 1.15, .10, gold(), .05)

def gear():
    o = []
    for i in range(8):
        for d, r in ((-.21, .60), (-.13, .82), (.13, .82), (.21, .60)): o.append((r * math.cos(TAU * i / 8 + d), r * math.sin(TAU * i / 8 + d)))
    medal(1.0, laurel=False); prism(o, .16, .20, gold(), .05, 5); lathe_ = prism([(.26 * math.cos(TAU * i / 40), .26 * math.sin(TAU * i / 40)) for i in range(40)], .08, .28, purple(), .03); tube([(.29 * math.cos(TAU * i / 60), .29 * math.sin(TAU * i / 60), .30) for i in range(60)], .045, darkgold(), closed=True)
def cross(material, w=.17, L=.62, rot=math.pi / 4, z=.22):
    p = [(w, w), (w, L), (-w, L), (-w, w), (-L, w), (-L, -w), (-w, -w), (-w, -L), (w, -L), (w, -w), (L, -w), (L, w)]; return move(prism(p, .16, z, material, .06, 5), rot=rot)
def close(): medal(1, red(), .12, False); cross(ivory())
def plus(): medal(1, green(), .12, False); cross(ivory(), rot=0)
def haptics():
    medal(1, purple(), .1, False); prism(rrect(.62, 1.04, .14, 6), .14, .18, gold(), .05); prism(rrect(.46, .74, .05, 4), .05, .26, enamel('b', (.0, .10, .40), (.0, .34, .80), (.2, .7, 1)), .02)
    for s in (-1, 1):
        for r in (.48, .64): tube([(s * r * math.cos(t), r * .8 * math.sin(t), .2) for t in [(-.6 + 1.2 * i / 14) for i in range(15)]], .04, gold())
def note():
    medal(1, enamel('b', (.0, .10, .40), (.0, .34, .80), (.2, .7, 1)), .1)
    for x, y in ((-.30, -.36), (.30, -.26)): ball(x, y, .24, .19, gold(), 1.15, .85, .7)
    for x, y in ((-.13, -.34), (.47, -.24)): tube([(x, y, .26), (x, y + .84, .26)], .045, gold())
    tube([(-.13, .48, .26), (.47, .58, .26)], .09, gold(), flat=.7)
def effects():
    medal(1, enamel('o', (.45, .10, .0), (.86, .28, .0), (1, .60, .08)), .1); prism([(-.58, -.18), (-.34, -.18), (.0, -.50), (.0, .50), (-.34, .18), (-.58, .18)][::1], .16, .20, gold(), .05)
    for r in (.24, .42, .60): tube([(.06 + r * math.cos(t), r * math.sin(t), .22) for t in [(-.75 + 1.5 * i / 14) for i in range(15)]], .045, gold())
def ambience():
    medal(1, green(), .1)
    for a, s in ((90, .74), (35, .54), (145, .54)): leaf(0, -.36, s, s * .30, math.radians(a), .20, once('sp', lambda: mat('sp', (.40, .80, .05), rough=.2, coat=1, emit=.35)), .06)
    tube([(0, -.62, .22), (0, -.30, .24)], .04, leafmat())
def text_glyph(ch, z=.22, size=1.3, material=None, x=0, y=0):
    c = bpy.data.curves.new('t', 'FONT'); c.body = ch; c.size = size; c.extrude = .06; c.bevel_depth = .035; c.bevel_resolution = 3; c.align_x = 'CENTER'; c.align_y = 'CENTER'; c.offset = .02; o = link(bpy.data.objects.new('t', c)); c.materials.append(material or gold()); return move(o, x, y, z)
def helpicon(): medal(1, purple(), .1); text_glyph('?')

def star5(r=1, material=None, z=0, depth=.3):
    """Puffy five-point star with creased faces."""
    from shapely.geometry import Polygon
    p = list(Polygon(star(5, r, r * .54)).buffer(-.07).buffer(.07 + .02, quad_segs=6).exterior.coords)[:-1]; p = p if Polygon(p).exterior.is_ccw else p[::-1]
    prism(p, depth, z, material or gold(), .10, 7); q = star(5, r * .74, r * .37); v = [(x, y, z + depth / 2 + .02) for x, y in q] + [(0, 0, z + depth / 2 + .16)]
    m = once('starface', lambda: mat('starface', (1, .66, .06), .35, .16, 1, .32, (1, .52, .03))); 
    return mesh('st', v, [(i, (i + 1) % 10, 10) for i in range(10)], m if material is None else material)
def star_full(): star5()
def star_empty(): star5(1, once('dim', lambda: mat('dim', (.16, .06, .20), .25, .35, .4, .05)))

def node(top, rim, locked=False):
    """Level medallion seen in perspective: thick coin with a domed face."""
    b = objs(); R = 1.08; n = 100; lathe([(.001, .10), (R * .70, .10), (R * .86, .07), (R * .90, .0), (R * .92, -.10)], top, n); lathe([(R * .84, .06), (R * .90, .13), (R * 1.0, .12), (R * 1.05, .03), (R * 1.05, -.10), (R * .97, -.20), (R * .80, -.24)], rim, n)
    lathe([(R * .98, -.18), (R * 1.0, -.30), (R * .80, -.42), (.001, -.44)], darkgold() if not locked else rim, n)
    for i in range(16): a = TAU * i / 16; ball(R * 1.02 * math.cos(a), -.02, R * 1.02 * math.sin(a), .045, rim)
    for o in objs() - b: o.matrix_world = Matrix.Rotation(math.radians(52), 4, 'X') @ o.matrix_world
def node_done(): node(enamel('am', (.62, .20, .01), (.93, .40, .03), (1, .66, .14), .30), gold())
def node_current(): node(enamel('pk', (.55, .0, .30), (.92, .05, .50), (1, .35, .70), .38), gold())
def node_locked(): node(enamel('gy', (.12, .10, .24), (.22, .19, .38), (.36, .32, .54), .16), once('silver', lambda: mat('silver', (.50, .46, .62), .9, .28, .2, .05)), True)
def padlock():
    prism([(-.62, .16), (-.68, -.46), (-.46, -.80), (.46, -.80), (.68, -.46), (.62, .16)], .32, 0, gold(), .09, 6); tube(spline([(-.40, .12, 0), (-.41, .48, 0), (-.22, .78, 0), (.22, .78, 0), (.41, .48, 0), (.40, .12, 0)], 60), .12, gold())
    k = once('hole', lambda: mat('hole', (.05, .01, .01), rough=.6)); ball(0, -.22, .16, .14, k, 1, 1, .3); prism([(-.07, -.25), (-.12, -.55), (.12, -.55), (.07, -.25)], .05, .17, k, .01)

def coin(z=0, glyph=True):
    n = 80; prism([(math.cos(TAU * i / n), math.sin(TAU * i / n)) for i in range(n)], .20, z, darkgold(), .06, 5); frame([(.92 * math.cos(TAU * i / 100), .92 * math.sin(TAU * i / 100)) for i in range(100)], .10, z=z + .07)
    for i in range(24): a = TAU * i / 24; ball(.75 * math.cos(a), .75 * math.sin(a), z + .11, .03, gold())
    if glyph: b = objs(); star5(.56, None, z + .12, .14)
def heart_icon():
    h = heart(1.0); m = enamel('hr', (.50, .0, .03), (.92, .01, .08), (1, .16, .22), .34); o = prism(h, .5, 0, m, .24, 10); hi = once('hi', lambda: mat('hi', (1, 1, 1), rough=.3, emit=.5, alpha=.5)); ball(-.48, .46, .30, .17, hi, 1.25, .75, .2).rotation_euler.z = .6
def gem_icon():
    o = [(0, 1), (.86, .52), (.86, -.52), (0, -1), (-.86, -.52), (-.86, .52)]; f = [q for i in range(6) for q in (o[i], tuple((o[i][k] + o[(i + 1) % 6][k]) / 2 for k in (0, 1)))]; gem(f[::-1], PAL['amethyst'], .52, .78, .45, 3)

def tilt(before, x=0, y=0, z=0):
    R = Matrix.Rotation(z, 4, 'Z') @ Matrix.Rotation(x, 4, 'X') @ Matrix.Rotation(y, 4, 'Y')
    for o in objs() - before: o.matrix_world = R @ o.matrix_world

def mallet():
    b = objs(); lathe([(.10, -1.30), (.14, -1.22), (.09, -1.12), (.085, -.10), (.10, .10)], wood('honey')); lathe([(.001, -1.42), (.12, -1.38), (.16, -1.28), (.12, -1.18), (.10, -1.17)], gold()); lathe([(.11, -.30), (.15, -.26), (.15, -.16), (.11, -.12)], gold())
    c = objs(); lathe([(.001, -.66), (.36, -.66), (.42, -.58), (.44, 0), (.42, .58), (.36, .66), (.001, .66)], night())
    for y in (-.50, .50): lathe([(.40, y - .10), (.46, y - .09), (.49, y), (.46, y + .09), (.40, y + .10)], gold())
    for y in (-.70, .70): lathe([(.001, y - .02), (.30, y - .03), (.34, y), (.30, y + .03), (.001, y + .02)], gold())
    for o in objs() - c: o.matrix_world = Matrix.Translation((0, .32, 0)) @ Matrix.Rotation(math.pi / 2, 4, 'Z') @ o.matrix_world
    star5(.26, None, .50, .10); tilt(b, z=-.62)
def swirl_orb():
    ball(0, 0, 0, .78, night())
    cols = [(.95, .05, .20), (1, .45, .02), (1, .85, .05), (.12, .80, .15), (.05, .55, 1), (.55, .10, 1)]
    for k, c in enumerate(cols):
        m = once('ar%d' % k, lambda c=c: mat('ar%d' % k, c, rough=.12, coat=1, emit=.45)); p = []
        for i in range(50):
            t = i / 49; a = TAU * k / 6 + t * 3.6; r = .05 + .70 * t; p.append((r * math.cos(a), r * math.sin(a), math.sqrt(max(.02, .66 - r * r)) + .03))
        tube(p, .155, m, taper=lambda t: .18 + 1.0 * t ** .7, flat=.7)
    ball(0, 0, .82, .13, starry()); frame([(.90 * math.cos(TAU * i / 120), .90 * math.sin(TAU * i / 120)) for i in range(120)], .09)
    for i in range(4): stud(.96 * math.cos(math.pi / 4 + i * math.pi / 2), .96 * math.sin(math.pi / 4 + i * math.pi / 2), .10, ('pink', 'sapphire')[i % 2], .16, 1)

def overdrive():
    """Winged crown-heart emblem for Heartlight Overdrive."""
    for s in (-1, 1):
        for k in range(5):
            a = .95 - k * .34; leaf(s * .34, -.02 - k * .07, .98 - k * .10, .14, a if s > 0 else math.pi - a, .02 + .03 * k, gold() if k % 2 == 0 else once('wing%d' % k, lambda: mat('wing', (.05, .50, .92), rough=.12, coat=1, emit=.4)), .08)
    h = heart(.66); b = objs(); gem(coarse(h, 20), PAL['pink'], .5, .78, .36, 4, center=(0, .04), emit=.45); frame(h, .075); group(b, y=-.10, z=.26)
    c = objs(); prism([(-.36, 0), (-.44, .34), (-.20, .18), (0, .46), (.20, .18), (.44, .34), (.36, 0)][::-1], .12, 0, gold(), .035, 5); [ball(x, y, .06, .055, once('rubydot', lambda: mat('rd', (.9, .02, .15), rough=.1, coat=1, emit=.4))) for x, y in ((-.44, .37), (0, .50), (.44, .37))]; group(c, y=.54, z=.36); stud(0, -.84, .10, 'sapphire', .40, 1.2)

# ---------------------------------------------------------------- effect models
def shard_crystal(seed, w=.42, h=1.12, lean=0.0):
    """Tall opal crystal with hexagonal faces, for the Heartlight eruption."""
    r = random.Random(seed); n = 6; prof = [(w * .70, -h), (w, -h * .55), (w * .92, h * .35), (w * .34, h * .86), (.001, h)]; v = [(q * math.cos(TAU * i / n + .3), y + r.uniform(-.05, .05) * (q > .01), q * math.sin(TAU * i / n + .3)) for q, y in prof for i in range(n)]
    f = [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n) for k in range(len(prof) - 1) for i in range(n)]; pal = [(.55, .38, 1), (.42, .62, 1), (.86, .60, 1), (.70, .82, 1), (.95, .55, .95)]
    col = [[lerp(lerp((.36, .04, .72), pal[k % 5], .35 + .65 * (v[i][1] + h) / (2 * h)), (1, 1, 1), .28 * max(0, v[i][1] / h)) for i in q] for k, q in enumerate(f)]
    o = mesh('cr', v, f, once('opal', lambda: mat('opal', rough=.12, coat=1, emit=.48, attr='Col')), col); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); bevel(o, .022, 3, .3); o.data.polygons.foreach_set('use_smooth', [False] * len(o.data.polygons)); return move(o, rot=lean)
def crystal_a(): shard_crystal(1)
def crystal_b(): shard_crystal(2, .34, 1.1, -.12); move(shard_crystal(5, .22, .70, .30), .36, -.40, .1)
def crystal_c(): shard_crystal(3, .52, .95)
def emblem():
    """Royal Overdrive crest: a prism stone held in a stepped gold frame."""
    hx = [(0, .86), (.70, .46), (.70, -.46), (0, -.86), (-.70, -.46), (-.70, .46)]; blue = enamel('b2', (.0, .06, .26), (.0, .22, .56), (.0, .50, .82))
    for a in range(4):
        b = objs(); L = 1.16 if a % 2 else 1.10; p = [(-.34, .52), (0, L), (.34, .52)]; prism(p[::-1], .14, 0, blue, .03); tube([(x, y, .06) for x, y in p], .062, gold(), closed=True); group(b, rot=a * math.pi / 2)
    prism(hx[::-1], .2, .08, blue, .05); tube([(x, y, .20) for q in range(6) for x, y in [tuple(hx[q][k] + (hx[(q + 1) % 6][k] - hx[q][k]) * j / 8 for k in (0, 1)) for j in range(8)]], .085, gold(), closed=True)
    t = [(0, .60), (-.27, .06), (-.50, -.34), (0, -.52), (.50, -.34), (.27, .06)]; f = [q for i in range(6) for q in (t[i], tuple((t[i][j] + t[(i + 1) % 6][j]) / 2 for j in (0, 1)))]
    hue = lambda c: ((lambda h: (colorsys.hsv_to_rgb(h, 1, .45), colorsys.hsv_to_rgb(h, 1, 1), colorsys.hsv_to_rgb(h, .35, 1)))((.42 - .52 * (c[0] + .5)) % 1)); b = objs(); gem(f, PAL['pink'], .5, .78, .34, 6, hue, center=(0, -.06), emit=.55); group(b, z=.24)
    for x, y in ((0, .93), (0, -.93)): stud(x, y, .10, 'pink', .22, 1.2)
def lantern():
    """Floating sky lantern with a warm glass body."""
    lit = once('lamp', lambda: tint(mat('lamp', rough=.25, coat=.6, emit=1.0), [(.3, (1, .30, .02)), (.55, (1, .58, .08)), (.8, (1, .86, .34))], 1.0)); lathe([(.001, -.66), (.34, -.62), (.50, -.30), (.52, .10), (.40, .46), (.24, .60)], lit)
    for y, r in ((-.62, .36), (.56, .30)): lathe([(r - .10, y - .07), (r + .04, y - .06), (r + .07, y), (r + .04, y + .06), (r - .10, y + .07)], gold())
    for i in range(8):
        a = TAU * i / 8 + .2
        if math.sin(a) > -.3: tube([(r * math.cos(a), y, r * math.sin(a)) for r, y in ((.35, -.60), (.52, -.30), (.54, .10), (.42, .46), (.28, .56))], .026, gold())
    lathe([(.30, .62), (.20, .82), (.06, .92), (.001, .93)], purple()); tube([(.10 * math.cos(TAU * i / 30), 1.02 + .10 * math.sin(TAU * i / 30), 0) for i in range(30)], .028, gold(), closed=True)
    lathe([(.001, -.92), (.06, -.88), (.10, -.76), (.05, -.68)], gold()); tube([(0, -.92, 0), (.02, -1.16, 0)], .022, red()); ball(.02, -1.18, 0, .055, gold())
SFX = dict(AtlasLantern=lantern, FXCrystalA=crystal_a, FXCrystalB=crystal_b, FXCrystalC=crystal_c, OverdriveEmblem=emblem)

# ---------------------------------------------------------------- navigation
def shop():
    s = stone('sand2', (.30, .18, .10), (.52, .36, .22), (.74, .56, .36)); prism([(-.80, -.86), (.80, -.86), (.80, .30), (-.80, .30)], .3, 0, purple(), .04)
    for x in (-.74, .74): prism([(x - .12, -.86), (x + .12, -.86), (x + .12, .32), (x - .12, .32)], .42, .02, wood('honey'), .04)
    prism(rrect(1.9, .20, .06, 5), .5, .06, s, .05).matrix_world = Matrix.Translation((0, -.92, .06)); d = [(-.32, -.80), (.32, -.80), (.32, -.18)] + [(.32 * math.cos(t), -.18 + .32 * math.sin(t)) for t in [math.pi * i / 16 for i in range(1, 16)]] + [(-.32, -.18)]
    prism(d, .08, .18, once('lit', lambda: mat('lit', (1, .62, .14), rough=.3, emit=1.0)), .02); tube([(x, y, .23) for x, y in d], .045, gold(), closed=True); tube([(0, -.80, .23), (0, .13, .23)], .025, gold())
    for i in range(6):
        m = red() if i % 2 == 0 else ivory(); x0, x1 = -.75 + i * .25, -.75 + (i + 1) * .25; X0, X1 = x0 * 1.36, x1 * 1.36; v = [(x0, .84, .10), (x1, .84, .10), (X1, .34, .52), (X0, .34, .52)]; o = mesh('aw', v, [(3, 2, 1, 0)], m); o.modifiers.new('s', 'SOLIDIFY').thickness = .05
        q = [((X0 + X1) / 2 + .17 * math.cos(math.pi + math.pi * k / 12), .34 + .19 * math.sin(math.pi + math.pi * k / 12)) for k in range(13)]; prism(q, .06, .52, m, .015)
    prism(rrect(1.72, .16, .07, 6), .3, .12, gold(), .05).matrix_world = Matrix.Translation((0, .90, .12))
    for s_ in (-1, 1): swirl(s_ * .52, .98, .13, 1.1, 0 if s_ > 0 else math.pi, s_, .04, .26, 1.2)
    stud(0, 1.04, .15, 'pink', .30); [leaf(x, -.90, .36, .12, a, .34) for x, a in ((-.86, 2.5), (-.90, 1.7), (.86, .6), (.90, 1.4))]; blossom(-.88, -.80, .16, .5); blossom(.88, -.80, .16, .5)
def potion():
    g = once('glass', lambda: mat('glass', (.42, .04, .78), rough=.05, coat=1, emit=.36)); ball(0, -.28, 0, .84, enamel('pt', (.26, .0, .50), (.62, .03, .86), (.98, .22, 1), .42), 1, .86, .8); up = once('up', lambda: mat('up', (.80, .66, 1), rough=.05, coat=1, emit=.25)); 
    b = ball(0, .10, .02, .66, up, 1, .46, .82); lathe([(.24, .30), (.22, .62), (.26, .66)], up); lathe([(.26, .56), (.33, .58), (.33, .68), (.26, .70)], gold()); lathe([(.20, .68), (.24, .74), (.27, 1.02), (.22, 1.08), (.001, 1.08)], wood('honey'))
    hi = once('hi', lambda: mat('hi', (1, 1, 1), rough=.3, emit=.6, alpha=.55)); ball(-.44, -.02, .60, .15, hi, .7, 1.2, .2)
    for x, y, r in ((.30, -.30, .06), (.10, -.10, .04), (.46, -.12, .045), (-.26, -.42, .04)): ball(x, y, .66, r, hi)
    tube([(.84 * math.cos(t), -.42 + .56 * math.sin(t), .40) for t in [math.pi + math.pi * i / 40 for i in range(41)]], .06, gold()); stud(0, -.72, .17, 'pink', .68); [leaf(s * .10, -.74, .46, .09, .35 if s > 0 else math.pi - .35, .62, gold(), .06) for s in (-1, 1)]
def pages(w=.92, h=1.22):
    b = objs(); prism(rrect(2.16, 1.52, .10, 6), .12, -.08, purple(), .05); [tube([(x + s * .0, y, 0) for x, y in ((s * 1.08, .5), (s * 1.08, .76), (s * .8, .76))], .06, gold()) or tube([(s * 1.08, -.5, 0), (s * 1.08, -.76, 0), (s * .8, -.76, 0)], .06, gold()) for s in (-1, 1)]
    for s in (-1, 1):
        for q in range(3):
            v, f = [], []; N = 16
            for i in range(N + 1): t = i / N; z = .06 + .20 * math.sin(math.pi * min(1, t * 1.15)) ** .8 * (1 - .35 * t) + .035 * q; v += [(s * (t * (1.0 - .02 * q)), -.68 + .05 * math.sin(math.pi * t), z), (s * (t * (1.0 - .02 * q)), .66 + .06 * math.sin(math.pi * t), z)]
            f = [((2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) if s > 0 else (2 * i + 1, 2 * i + 3, 2 * i + 2, 2 * i)) for i in range(N)]; mesh('pg', v, f, parchment(), smooth=True)
    return b
def atlasmap():
    b = pages(); sea = enamel('sea', (.0, .28, .50), (.05, .56, .74), (.3, .85, .92)); land = once('land', lambda: mat('land', (.72, .40, .10), rough=.5, emit=.2))
    for pts, m in ((((-.80, .34), (-.60, .46), (-.36, .40), (-.30, .20), (-.52, .14), (-.74, .16)), sea), (((-.72, -.28), (-.46, -.16), (-.30, -.30), (-.44, -.46), (-.68, -.46)), land)): prism([(q.x, q.y) for q in spline(pts, 40, True)][::-1], .03, .34, m, .01)
    for i in range(7): t = i / 6; ball(-.40 + t * .30, -.05 + .12 * math.sin(t * 4), .36, .028, once('ink', lambda: mat('ink', (.35, .10, .04), rough=.6)))
    c = objs(); prism([(.36 * math.cos(TAU * i / 50), .36 * math.sin(TAU * i / 50)) for i in range(50)], .08, 0, sea, .03); frame([(.38 * math.cos(TAU * i / 70), .38 * math.sin(TAU * i / 70)) for i in range(70)], .055); prism(star(4, .32, .08), .06, .08, ivory(), .015); prism(star(4, .20, .07, math.pi / 4), .05, .06, starry(), .015); group(c, x=.50, y=.04, z=.42)
    stud(0, .82, .15, 'pink', .28); prism([(-.13, -.62), (.13, -.62), (.13, -1.06), (0, -.94), (-.13, -1.06)][::-1], .05, .30, red(), .015)
def quests():
    b = objs(); prism([(-.72, -.84), (.72, -.84), (.72, .80), (-.72, .80)], .06, 0, parchment(), .015)
    for y in (.86, -.90):
        c = objs(); lathe([(.15, -.76), (.16, 0), (.15, .76)], parchment()); [lathe([(.001, s * .74), (.17, s * .74), (.21, s * .80), (.21, s * .92), (.14, s * .98), (.001, s * .98)], gold()) for s in (-1, 1)]
        for o in objs() - c: o.matrix_world = Matrix.Translation((0, y, .08)) @ Matrix.Rotation(math.pi / 2, 4, 'Z') @ o.matrix_world
    for y in (.42, .0, -.42): tube([(-.48, y + .02, .08), (-.36, y - .11, .08), (-.12, y + .16, .08)], .055, gold()); tube([(.06, y, .05), (.52, y, .05)], .022, once('ln', lambda: mat('ln', (.60, .32, .14), rough=.6)))
    stud(0, .98, .15, 'pink', .30); prism([(-.14, -.98), (.14, -.98), (.14, -1.34), (0, -1.22), (-.14, -1.34)][::-1], .05, .26, red(), .015); tilt(b, z=-.10)
def codex():
    b = objs(); prism(rrect(1.50, 1.86, .10, 6), .10, -.24, purple(), .04); prism([(-.62, -.86), (.68, -.86), (.68, .86), (-.62, .86)], .34, -.04, parchment(), .02); prism(rrect(1.50, 1.86, .10, 6), .12, .18, purple(), .05); lathe([(.17, -.93), (.19, 0), (.17, .93)], purple())
    for o in list(objs() - b)[-1:]: pass
    tube([(x, y, .26) for x, y in rrect(1.22, 1.58, .08, 6)], .028, gold(), closed=True)
    for sx in (-1, 1):
        for sy in (-1, 1): prism([(sx * .78, sy * .96), (sx * .40, sy * .96), (sx * .46, sy * .84), (sx * .64, sy * .78), (sx * .68, sy * .58), (sx * .78, sy * .52)][::1 if sx * sy > 0 else -1][::-1 if False else 1], .10, .24, gold(), .03)
    prism(star(8, .50, .30), .08, .26, gold(), .03); o = [(0, .34), (.24, 0), (0, -.34), (-.24, 0)]; o = [q for i in range(4) for q in (o[i], tuple((o[i][k] + o[(i + 1) % 4][k]) / 2 for k in (0, 1)))][::-1]; c = objs(); gem(o, PAL['ice'], .45, .75, .20, 2, emit=.5); group(c, z=.32); tilt(b, x=.0, y=.0, z=.14)
def chest(open_=False):
    b = objs(); prism([(-.86, -.70), (.86, -.70), (.86, .06), (-.86, .06)], .9, 0, purple(), .05)
    for x in (-.82, 0, .82): prism([(x - .11, -.76), (x + .11, -.76), (x + .11, .10), (x - .11, .10)], .98, .02, gold(), .04)
    prism(rrect(1.98, .16, .05, 4), 1.0, .02, gold(), .04).matrix_world = Matrix.Translation((0, -.70, .02)); prism(rrect(1.98, .15, .05, 4), 1.0, .02, gold(), .04).matrix_world = Matrix.Translation((0, .06, .02))
    lid = objs(); n = 24
    for x, w, m, r in ((0, 1.72, purple(), .44), (-.82, .22, gold(), .50), (0, .22, gold(), .50), (.82, .22, gold(), .50)):
        v = [(x + s * w / 2, r * math.sin(math.pi * i / n), r * math.cos(math.pi * i / n)) for s in (-1, 1) for i in range(n + 1)]; f = [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)] + [tuple(range(n + 1)), tuple(range(2 * n + 1, n, -1))]; o = mesh('lid', v, f, m); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); bevel(o, .03, 3)
    group(lid, y=.12)
    stud(0, .30, .17, 'pink', .56); prism([(.20 * math.cos(TAU * i / 30), -.10 + .20 * math.sin(TAU * i / 30)) for i in range(30)], .10, .56, gold(), .03); k = once('hole', lambda: mat('hole', (.05, .01, .01), rough=.6)); ball(0, -.08, .62, .055, k, 1, 1, .3); prism([(-.03, -.09), (-.05, -.20), (.05, -.20), (.03, -.09)], .03, .62, k, 0); tilt(b, x=.30, y=-.22)

def giftbox():
    b = objs(); o = prism(rrect(1.5, 1.24, .08, 4), 1.2, 0, purple(), .05); [prism([(x - .12, -.64), (x + .12, -.64), (x + .12, .64), (x - .12, .64)], 1.26, 0, gold(), .03) for x in (0,)]; prism([(-.77, -.12), (.77, -.12), (.77, .12), (-.77, .12)], 1.26, 0, gold(), .03); tilt(b, x=.62, y=.55)
    for a in (.5, 2.6, 1.55): tube(spline([(0, .78, .5), (.42 * math.cos(a), .80 + .50 * abs(math.sin(a)) + .06, .6), (.62 * math.cos(a + .35), .74 + .30 * abs(math.sin(a)), .6), (0, .78, .5)], 40), .085, gold(), flat=.7)
    ball(0, .80, .72, .12, gold())

def toggle(on):
    m = green() if on else enamel('off', (.20, .10, .22), (.36, .22, .38), (.52, .36, .54), .2); p = rrect(2.2, 1.04, .51, 14); prism(p, .2, 0, m, .06, 5); tube([(x, y, .05) for x, y in p], .075, gold(), closed=True); x = .56 if on else -.56; ball(x, 0, .20, .40, ivory(), 1, 1, .55); tube([(x + .40 * math.cos(TAU * i / 60), .40 * math.sin(TAU * i / 60), .16) for i in range(60)], .035, darkgold(), closed=True)

# ---------------------------------------------------------------- large surfaces (width x height in units)
def wood_dock(w, h, map_=False):
    b = objs(); r = h * .42
    o = prism(rrect(w - .12, h - .12, r, 16), .16, 0, wood('oak'), .06, 5); tube([(x, y, .06) for x, y in rrect(w - .12, h - .12, r, 16)], .062, gold(), closed=True); tube([(x, y, .085) for x, y in rrect(w - .36, h - .36, r - .10, 16)], .016, gold(), closed=True)
    for s in (-1, 1): swirl(s * (w / 2 - .28), 0, .13, 1.2, 0 if s < 0 else math.pi, s, .030, .11, 1.4); 
def dock(): wood_dock(8.8, 1.62)
def booster_dock(): wood_dock(8.0, 2.0); [flowers_small(s * 3.62, -.60) for s in (-1, 1)]
def flowers_small(x, y):
    for k in range(6): leaf(x, y, .46, .15, k * 1.05, .16)
    blossom(x, y, .24, .24, 1); blossom(x + (.30 if x < 0 else -.30), y - .08, .15, .22, 2, ((.55, .03, .75), (.88, .55, 1)))
def map_medal():
    p = [(1.42 * math.cos(TAU * i / 120), 1.02 * math.sin(TAU * i / 120)) for i in range(120)]; prism(p, .22, 0, purple(), .08, 6); tube([(x, y, .07) for x, y in p], .10, gold(), closed=True); tube([(x * .88, y * .86, .12) for x, y in p], .02, gold(), closed=True)
    for s in (-1, 1):
        for i in range(7): a = -math.pi / 2 + s * (.42 + i * .20); leaf(1.44 * math.cos(a), 1.04 * math.sin(a), .32, .08, a + s * 1.2, .12, gold(), .05)
def booster_base(): medal(1.0, wood('oak'), .10); [stud(math.cos(a), math.sin(a), .10, 'pink', .14, 1.1) for a in (math.pi / 2,)]

def ribbon_banner(w, h, y, z=.25, bend=.06):
    """Curved enamel banner with folded tails."""
    N = 40; v, f = [], []; m = purple()
    for i in range(N + 1): t = i / N * 2 - 1; yy = y + bend * (1 - t * t); v += [(t * w / 2, yy - h / 2, z + .05), (t * w / 2, yy + h / 2, z + .05)]
    o = mesh('rb', v, [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(N)], m, smooth=True); o.modifiers.new('s', 'SOLIDIFY').thickness = .08
    for e in (0, 1): tube([(v[2 * i + e][0], v[2 * i + e][1], z + .08) for i in range(N + 1)], .032, gold())
    for s in (-1, 1):
        tube([(s * w / 2, y - h / 2, z + .08), (s * w / 2, y + h / 2, z + .08)], .032, gold()); q = [(s * (w / 2 - .10), y - h * .72), (s * (w / 2 + h * .75), y - h * .72), (s * (w / 2 + h * .48), y - h * .24), (s * (w / 2 + h * .75), y + h * .24), (s * (w / 2 - .10), y + h * .24)]; prism(q if s > 0 else q[::-1], .05, z - .06, m, .012); tube([(a, b_, z - .03) for a, b_ in q], .022, gold(), closed=True)
def cluster(x, y, s, seed, pals=('amethyst', 'pink', 'aqua'), n=5, spread=1.1):
    """A bouquet of cut crystals growing out of leaves."""
    r = random.Random(seed)
    for k in range(7): leaf(x, y, s * r.uniform(1.0, 1.35), s * .34, math.pi * (k + .5) / 7 + r.uniform(-.1, .1), .16)
    for k in range(n):
        a = math.pi / 2 + (k - (n - 1) / 2) * spread / max(1, n - 1) * 1.5; L = s * (1.45 - .42 * abs(k - (n - 1) / 2)); w = s * .27; b = objs()
        o = [(0, w * .55), (0, -w * .55), (L * .62, -w), (L, 0), (L * .62, w)]; f = [q for i in range(5) for q in (o[i], tuple((o[i][t] + o[(i + 1) % 5][t]) / 2 for t in (0, 1)))]
        gem(f, PAL[pals[k % len(pals)]], .34, .70, w * .8, seed + k, center=(L * .55, 0), emit=.5); group(b, x=x, y=y - s * .1, z=.24 + .03 * (n - abs(k - n // 2)), rot=a)
def lotus(x, y, s=1.0):
    """Gold lotus crown holding a tall crystal."""
    for ring, (n, L, z) in enumerate(((7, .92, .22), (5, .74, .34))):
        for k in range(n): a = math.pi / 2 + (k - (n - 1) / 2) * (2.5 / (n - 1)); leaf(x + .10 * s * math.cos(a), y, L * s * (1 - .12 * abs(k - (n - 1) / 2) / n), .19 * s, a, z, gold(), .10)
    o = [(0, .92), (.30, .46), (.24, .06), (0, -.12), (-.24, .06), (-.30, .46)]; o = [(a * s, b * s) for a, b in o]; f = [q for i in range(6) for q in (o[i], tuple((o[i][t] + o[(i + 1) % 6][t]) / 2 for t in (0, 1)))][::-1]; b = objs(); gem(f, PAL['pink'], .45, .75, .26 * s, 5, center=(0, .36 * s), emit=.5); tube([(p[0], p[1], .02) for p in o], .035 * s, gold(), closed=True); group(b, x=x, y=y, z=.50)
def panel():
    """Parchment page in a gold frame, with ribbon, lotus crown, leaves and crystals. 5.32 x 8.84."""
    from shapely.geometry import box
    w, h, y0 = 4.70, 7.35, -.42; pts = []
    for x, y in rrect(w, h, .62, 16): pts.append((x * (1 + .018 * math.cos(y / h * math.pi * 2)), y + (.0 if abs(x) > w * .47 else (.10 if y < 0 else -.0) * -(1 - (2 * x / w) ** 2) * 1.6)))
    b = objs(); prism(pts, .16, 0, parchment(), .06, 5); tube([(x, y, .07) for x, y in pts], .115, gold(), closed=True, flat=.8); tube([(x * .945, y * .966, .10) for x, y in pts], .024, gold(), closed=True)
    for sx in (-1, 1):
        for sy in (-1, 1): swirl(sx * (w / 2 - .34), sy * (h / 2 - .30), .20, 1.15, (0 if sx > 0 else math.pi) + (.8 if sy * sx > 0 else -.8), sx * sy, .042, .16, 1.5)
    group(b, y=y0)
    ribbon_banner(3.30, .84, 3.13, .34, .13); lotus(0, 3.60, .80)
    for s in (-1, 1):
        for k in range(5): leaf(s * 2.16, 2.60 - k * .23, .44 - .03 * k, .15, (.9 if k % 2 else -.5) if s > 0 else math.pi - (.9 if k % 2 else -.5), .18 + .02 * k)
        blossom(s * 2.24, 2.44, .24, .36, s); blossom(s * 2.30, 1.98, .15, .34, s, ((.55, .03, .75), (.88, .55, 1)))
        for k in range(6): leaf(s * 2.18, -2.45 - k * .21, .42, .14, (1.9 if k % 2 else .5) if s > 0 else math.pi - (1.9 if k % 2 else .5), .18)
    cluster(-1.82, -3.96, .62, 3); cluster(1.84, -3.96, .60, 8, ('aqua', 'amethyst', 'pink')); stud(0, y0 - h / 2 + .02, .19, 'pink', .26)
    [leaf(s * .16, y0 - h / 2 + .02, .74, .12, .06 if s > 0 else math.pi - .06, .2, gold(), .05) for s in (-1, 1)]
def button_amber(): pill(4.0, 1.02, enamel('am2', (.62, .22, .0), (.90, .42, .02), (1, .68, .14), .32), .085)
def button_tan(): pill(4.0, 1.02, enamel('tn', (.60, .27, .07), (.80, .42, .14), (.95, .62, .28), .28), .085)
def button_ruby(): pill(4.0, 1.02, enamel('rb', (.42, .0, .05), (.76, .02, .12), (.96, .16, .24), .30), .085)
def icon_play(): p = rounded([(-.62, .86), (-.62, -.86), (.92, 0)], .16, 8); p = p[::-1] if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(p, p[1:] + p[:1])) < 0 else p; prism(p, .36, 0, gold(), .13, 8)
def icon_restart():
    a = [(.66 * math.cos(t), .66 * math.sin(t), 0) for t in [math.radians(70 + 285 * i / 60) for i in range(61)]]; tube(a, .155, gold(), flat=.9); e = a[0]; p = [(e[0] - .06, e[1] + .42), (e[0] + .52, e[1] - .02), (e[0] - .12, e[1] - .36)]; prism(p[::-1], .26, .04, gold(), .06, 5)
def icon_target():
    for k, (r, m) in enumerate(((.92, red()), (.70, ivory()), (.48, red()), (.24, ivory()))): prism([(r * math.cos(TAU * i / 80), r * math.sin(TAU * i / 80)) for i in range(80)], .16, .05 * k, m, .05, 5)
    tube([(.05, .05, .40), (.86, .86, .55)], .055, gold()); [prism([(.72, .72), (.72 + a, .72 + b), (1.02 + a, 1.02 + b), (1.02, 1.02)][:: 1 if a > b else -1], .06, .5 + .03 * k, purple(), .02) for k, (a, b) in enumerate(((.26, .0), (.0, .26)))]
def icon_gear():
    o = []
    for i in range(8):
        for d, r in ((-.21, .70), (-.13, .98), (.13, .98), (.21, .70)): o.append((r * math.cos(TAU * i / 8 + d), r * math.sin(TAU * i / 8 + d)))
    prism(o, .30, 0, purple(), .09, 7); prism([(.34 * math.cos(TAU * i / 40), .34 * math.sin(TAU * i / 40)) for i in range(40)], .1, .16, ivory(), .03); frame([(.36 * math.cos(TAU * i / 60), .36 * math.sin(TAU * i / 60)) for i in range(60)], .06, z=.20)
def icon_home():
    prism([(-.62, -.80), (.62, -.80), (.62, .16), (0, .66), (-.62, .16)], .34, 0, ivory(), .06, 5); tube(spline([(-.92, -.02, .14), (0, .82, .14), (.92, -.02, .14)], 2) and [(-.92, -.02, .14), (0, .82, .14), (.92, -.02, .14)], .145, red(), smooth=False); prism([(-.20, -.80), (.20, -.80), (.20, -.22), (0, -.04), (-.20, -.22)], .1, .18, wood('honey'), .03); ball(.12, -.46, .26, .035, gold()); prism([(.42, .40), (.62, .40), (.62, .78), (.42, .78)], .2, -.05, red(), .03)
def icon_access(): medal(1, purple(), .1, False); m = ivory(); ball(0, .46, .24, .17, m); tube([(-.52, .16, .22), (0, .10, .26), (.52, .16, .22)], .085, m); tube([(0, .10, .24), (0, -.18, .24)], .13, m); [tube([(0, -.16, .24), (s * .26, -.66, .22)], .085, m) for s in (-1, 1)]
def icon_profile():
    medal(1, enamel('b', (.0, .10, .40), (.0, .34, .80), (.2, .7, 1)), .1); star5(.60, None, .22, .16)
def hud():
    """Moves medallion, goal plaque and star plaque. 4.89 x 2.06; text positions follow ContentView.levelCard."""
    X = lambda f: (f - .5) * 4.89; Y = lambda f: (.5 - f) * 2.06; w1 = .74 * 4.89
    b = objs(); prism(rrect(4.45, 1.02, .30, 12), .14, 0, wood('oak'), .06, 5); tube([(x, y, .05) for x, y in rrect(4.45, 1.02, .30, 12)], .05, gold(), closed=True); group(b, x=.08, y=Y(.705))
    b = objs(); prism(rrect(2.36, .80, .20, 10), .08, .10, parchment(), .03, 4); tube([(x, y, .13) for x, y in rrect(2.36, .80, .20, 10)], .03, gold(), closed=True); group(b, x=X(.4785), y=Y(.735))
    b = objs(); prism(rrect(1.26, .82, .20, 10), .08, .10, purple(), .03, 4); tube([(x, y, .13) for x, y in rrect(1.26, .82, .20, 10)], .03, gold(), closed=True); group(b, x=X(.866), y=Y(.675))
    ribbon_banner(1.62, .34, Y(.452) - .025, .32, .03); stud(X(.5), Y(.30), .11, 'pink', .42); [leaf(X(.5) + s * .08, Y(.30), .40, .07, .22 if s > 0 else math.pi - .22, .36, gold(), .04) for s in (-1, 1)]
    b = objs(); R = .56; prism([(R * math.cos(TAU * i / 90), R * math.sin(TAU * i / 90)) for i in range(90)], .16, .14, purple(), .05); tube([(R * math.cos(TAU * i / 100), R * math.sin(TAU * i / 100), .20) for i in range(100)], .06, gold(), closed=True); tube([(.47 * math.cos(TAU * i / 100), .47 * math.sin(TAU * i / 100), .23) for i in range(100)], .012, gold(), closed=True); group(b, x=X(.1145) + .03, y=Y(.665))
    for k in range(5): leaf(X(.950), Y(.875), .24, .08, k * 1.25, .2)
    blossom(X(.950), Y(.875), .13, .28); [leaf(X(.050), Y(.885), .22, .07, k * 1.25, .24) for k in range(5)]; blossom(X(.050), Y(.885), .11, .32, 1)

def level_plaque(): pill(4.4, 1.0, purple(), .06)

SQ = dict(ButtonGear=gear, StoryClose=close, ButtonPlus=plus, IconHaptics=haptics, KitIconMusic=note, KitIconEffects=effects, KitIconAmbience=ambience, KitIconHelp=helpicon, NodeStar=star_full, NodeStarEmpty=star_empty, NodeDone=node_done, NodeCurrent=node_current,
          NodeLocked=node_locked, NodeLock=padlock, CurrencyCoin=coin, CurrencyHeart=heart_icon, CurrencyGem=gem_icon, MagicMallet=mallet, SwirlOrb=swirl_orb, HeartlightOverdrive=overdrive, NavShop=shop, NavPowerUps=potion, NavMap=atlasmap, NavQuests=quests,
          NavCollection=codex, NavRewards=chest, GiftChest=giftbox, KitMedallionSapphire=booster_base)
WIDE = dict(StoryButtonGreen=(button_green, 4.5, 1.40), StoryButtonPurple=(button_purple, 4.5, 1.02), KitToggleOn=(lambda: toggle(True), 2.5, 1.3), KitToggleOff=(lambda: toggle(False), 2.5, 1.3), StoryDock=(dock, 8.8, 1.667), BoosterDock=(booster_dock, 8.2, 2.3), DockMapMedallion=(map_medal, 3.3, 2.4), StoryPanel=(panel, 5.32, 8.84), StoryHUD=(hud, 4.89, 2.06))
SQ.update(SFX); SQ.update(MenuPlay=icon_play, MenuRestart=icon_restart, MenuGoals=icon_target, MenuGear=icon_gear, MenuHome=icon_home, MenuAccess=icon_access, MenuProfile=icon_profile)
WIDE.update(StoryButtonAmber=(button_amber, 4.3, 1.32), StoryButtonTan=(button_tan, 4.3, 1.32), StoryButtonRuby=(button_ruby, 4.3, 1.32))
if __name__ == '__main__':
    out = sys.argv[1]; S = float(os.environ.get('SCALE', 1)); spp = int(os.environ.get('SPP', 36))
    for n in sys.argv[2:] or [*SQ, *WIDE]:
        if n in SQ: reset(int(1024 * S), span=2.75, samples=spp); SQ[n]()
        else: f, w, h = WIDE[n]; px = {'StoryDock': 2048, 'BoosterDock': 2048, 'StoryPanel': 1240, 'StoryHUD': 1956}.get(n, 1200) * S; reset(int(px), int(round(px * h / w)), max(w, h), spp); f()
        render(f'{out}/{n}.png'); print('rendered', n, flush=True)
