"""The wooden play layout: header, crossbeam and booster ledge, in the same timber, gold and jewels as the board.
Usage: python play_wood.py OUT_DIR [name ...]. K scales the size. Boxes are fixed, because Swift measures on them."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from win_screen import *
from board import bar as timber
from shapely.geometry import Polygon

def ringed(pts, d): p = list(Polygon(pts).buffer(d, quad_segs=14).exterior.coords)[:-1]; return p
def wooden(pts, fill, rim=.062, depth=.14, kind='oak', line=.0125):
    """A panel in a rounded timber moulding with a gold thread along both edges."""
    prism(pts, depth, 0, fill, .02, 3); z = depth / 2
    tube([(x, y, z) for x, y in pts], rim, wood(kind), closed=True, flat=.85)
    tube([(x, y, z + .030) for x, y in ringed(pts, rim * .98)], line, gold(), closed=True); tube([(x, y, z + .030) for x, y in ringed(pts, -rim * .98)], line, gold(), closed=True)
def round_pts(R, n=150): return [(R * math.cos(TAU * i / n), R * math.sin(TAU * i / n)) for i in range(n)]
def corner(x, y, sx, sy, k=1.0, z=.16):
    """Two gold leaves and a jewel, as on the board's corners."""
    a = math.atan2(-sy, -sx)
    for d in (-.62, .62): leaf(x, y, .24 * k, .050 * k, a + d, z, gold(), .03)
    stud(x, y, .046 * k, 'pink', z + .05, 1.1)

def header():
    """Same measurements as LevelHUD: portrait ring, goals panel, title plate, moves shield."""
    b = objs(); wooden(rrect(2.36, .88, .20, 14), cream(-.45, .45)); group(b, x=.06, y=-.10)
    title_plate(.02, .37, .70, .160)
    s = rounded([(-.38, .49), (.38, .49), (.41, .10), (.39, -.35), (0, -.58), (-.39, -.35), (-.41, .10)], .07); b = objs(); wooden(s, cream(-.6, .5), .060, .18); group(b, x=1.555, y=-.02, z=.07)
    b = objs(); wooden(round_pts(.480), ramp('well3', [(0, (.10, .008, .30)), (.6, (.26, .03, .56)), (1, (.52, .13, .80))], 'Y', -.5, .5), .064, .20); group(b, x=-1.50, y=-.02, z=.10)
    for a in (math.pi * .75, math.pi * 1.25): stud(-1.50 + .48 * math.cos(a), -.02 + .48 * math.sin(a), .036, 'emerald', .30, 1.2)
    for x in (-.80, .86):
        for k in (-1, 1): leaf(x, -.54, .17, .030, 0 if k > 0 else math.pi, .15, gold(), .02)
        stud(x, -.54, .034, 'sapphire', .17, 1.2)

def beam():
    """One timber above the board. Two dark wells hold the score and the surge; the menu button sits at the right end."""
    timber(3.98, .46, .12, 'oak')
    tube([(x, y, .055) for x, y in rrect(3.98, .455, .07, 8)], .0135, gold(), closed=True)
    for x, w in ((-1.135, 1.46), (.475, 1.60)):
        q = rrect(w, .315, .10, 12); b = objs(); prism(q, .05, .10, wood('plum'), .01, 2); tube([(a, c, .135) for a, c in q], .0125, gold(), closed=True); group(b, x=x)
    b = objs(); disc(0, 0, .205, wood('plum'), .05, .10); ring(0, 0, .205, .013, .135); group(b, x=1.66)
    for x in (-1.93, 1.93):
        for k in (-1, 1): leaf(x, 0, .17, .030, k * math.pi / 2, .14, gold(), .02)
        stud(x, 0, .032, 'emerald', .15, 1.2)

def ledge():
    """The shelf the boosters stand on. It runs off both sides and under the Home Indicator."""
    from random import Random
    r = Random(8); move(prism(rrect(4.7, 1.30, .02, 2), .04, 0, wood('walnut'), .005, 2), 0, -.10, -.14)
    for i in range(4):
        o = prism(rrect(4.6, .285, .02, 2), .10, 0, wood('walnut'), .014, 2); k = r.uniform(0, 9); o.data.transform(Matrix.Translation((k, k * .4, 0))); move(o, -k, .245 - .29 * i - k * .4, -.05)
    o = timber(4.7, .26, .17, 'honey'); move(o, 0, .515, .02)
    for y, t in ((.640, .016), (.392, .018)): tube([(-2.4, y, .10), (2.4, y, .10)], t, gold())
    for x in (-1.36, 0, 1.36):
        for k in (-1, 1): leaf(x, .515, .27, .046, 0 if k > 0 else math.pi, .19, gold(), .03)
        stud(x, .515, .052, 'emerald' if x else 'pink', .21, 1.2)
    for s in (-1, 1): corner(s * 1.93, .27, s, 1, 1.1, .10)

PLAY = dict(PlayHeader=(header, 2304, 780, 4.10), PlayBeam=(beam, 2304, 288, 4.10), PlayLedge=(ledge, 2304, 760, 4.10))
if __name__ == '__main__':
    k = float(os.environ.get('K', 1)); spp = int(os.environ.get('SPP', 40)); os.makedirs(sys.argv[1], exist_ok=True)
    for n in sys.argv[2:] or PLAY:
        f, w, h, span = PLAY[n]; reset(int(w * k), int(h * k), span, spp); f(); render(f'{sys.argv[1]}/{n}.png'); print('rendered', n, flush=True)
