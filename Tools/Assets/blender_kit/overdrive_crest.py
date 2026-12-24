"""Heartlight Overdrive: a winged gold crown, and the heart stone filmed as it turns inside it.
SPP=24 python overdrive_crest.py OUT crown|heart"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import treasure as T
from treasure import stone, heart, resample

def feather(root, a, L, w, z, material):
    """One curved plume: a flat gold blade with a raised spine and a jewelled enamel vein."""
    n = 26; spine = [(root[0] + L * t * math.cos(a + .62 * t * t), root[1] + L * t * math.sin(a + .62 * t * t)) for t in (i / n for i in range(n + 1))]; up, dn = [], []
    for i, (x, y) in enumerate(spine):
        t = i / n; q = spine[min(n, i + 1)]; p = spine[max(0, i - 1)]; dx, dy = q[0] - p[0], q[1] - p[1]; d = math.hypot(dx, dy) or 1; k = w * math.sin(math.pi * min(1, .10 + t * .92)) ** .62; up.append((x - dy / d * k, y + dx / d * k)); dn.append((x + dy / d * k * .62, y - dx / d * k * .62))
    o = up + dn[::-1]; o = o if sum(o[i][0] * o[(i + 1) % len(o)][1] - o[(i + 1) % len(o)][0] * o[i][1] for i in range(len(o))) > 0 else o[::-1]
    prism(o, .10, z, gold(), .035, 4); tube([(x, y, z + .13) for x, y in spine[2:-3]], w * .30, material, taper=lambda t: 1 - .75 * t)

def crown():
    reset(int(1400 * float(os.environ.get('K', 1))), int(1100 * float(os.environ.get('K', 1))), 5.7, int(os.environ.get('SPP', 40)))
    rose = enamel('rose', (.36, .0, .16), (.86, .03, .36), (1, .30, .62), .34); vio = purple()
    for s in (-1, 1):
        b = objs()
        for i, (a, L, w) in enumerate(((1.02, 1.62, .20), (.70, 1.78, .21), (.38, 1.72, .20), (.06, 1.46, .18), (-.26, 1.12, .15), (-.58, .80, .12))): feather((.78, -.02 - i * .13), a, L * 1.12, w * 1.05, -.46 - i * .04, rose if i % 2 == 0 else vio)
        for q in objs() - b: q.matrix_world = (Matrix.Scale(-1, 4, (1, 0, 0)) if s < 0 else Matrix.Identity(4)) @ q.matrix_world
    ring = [(1.02 * math.cos(TAU * i / 96), 1.02 * math.sin(TAU * i / 96)) for i in range(96)]
    tube([(x, y, .10) for x, y in ring], .15, gold(), closed=True); tube([(x * .86, y * .86, .16) for x, y in ring], .05, darkgold(), closed=True); tube([(x * 1.17, y * 1.17, .04) for x, y in ring], .045, gold(), closed=True)
    prism([(x * .90, y * .90) for x, y in ring], .06, -.12, enamel('well', (.05, .0, .12), (.13, .01, .26), (.26, .03, .42), .30), .01)
    for i in range(12):
        a = TAU * i / 12 + math.pi / 2; stud(1.02 * math.cos(a), 1.02 * math.sin(a), .125 if i % 3 else .20, 'pink' if i % 3 else 'aqua', .22, 1.15)
    for i, (x, h) in enumerate(((-.46, .42), (-.23, .60), (0, .80), (.23, .60), (.46, .42))): base = math.sqrt(1.17 ** 2 - x * x); prism([(x - .13, base - .10), (x + .13, base - .10), (x * 1.15, base + h)][::1], .12, .02, gold(), .035, 3); stud(x * 1.15, base + h, .11 if i != 2 else .17, 'amethyst' if i != 2 else 'pink', .10, 1.1)
    for s in (-1, 1): swirl(s * .34, -1.30, .20, 1.4, 0, s, .045, .06, 1.0)
    stud(0, -1.26, .19, 'aqua', .16, 1.3)

if __name__ == '__main__':
    out, what = sys.argv[1:3]; os.makedirs(out, exist_ok=True)
    if what == 'crown': crown(); render(f'{out}/OverdriveCrown.png')
    else:
        px = int(448 * float(os.environ.get('K', 1))); reset(px, px, 2.30, int(os.environ.get('SPP', 22))); b = objs(); o = heart(26); stone(o, PAL['ruby'], .50, .46, 5, lustre=.30, emit=.36); bpy.context.view_layer.update(); t = objs() - b; T.BASE.clear(); T.BASE.update({q.name: q.matrix_world.copy() for q in t})
        for i in range(0, T.FILM, int(os.environ.get('STEP', 1))): T.turn(t, math.pi * i / T.FILM, .16); render(f'{out}/TurnHeart{i:02d}.png')
