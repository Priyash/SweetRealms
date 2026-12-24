"""The garden around the play screen, and the bouquet behind the portrait ring.
Usage: python play_magic.py OUT_DIR [name ...]. K scales, SPP sets samples."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from win_screen import *

def loop(p): c = list(p.exterior.coords)[:-1]; return c
def bouquet():
    """Blossoms and leaves that peep out from behind the portrait ring."""
    from random import Random
    r = Random(3); X, Y = -.04, -.12
    for i in range(20): a = 2.0 + r.uniform(-1.5, 1.2); L = r.uniform(.17, .28); leaf(X + r.uniform(-.16, .16), Y + r.uniform(-.08, .04), L, L * .34, a, .02 + r.uniform(0, .05), leafmat(), .05)
    for x, y, q, c in ((0, 0, .125, ((.62, .05, .60), (1, .62, .96))), (-.22, -.10, .100, ((.86, .05, .36), (1, .62, .82))), (.20, .06, .090, ((.86, .05, .36), (1, .62, .82))), (-.36, -.24, .075, ((.42, .10, .82), (.88, .74, 1)))): blossom(x, y, q, .12, r.uniform(0, 1), c)

# ---------------------------------------------------------------- the garden around the play screen, 440 x 956 points
def shade_leaf(k): return once('dl%d' % k, lambda: tint(mat('dl%d' % k, rough=.42, coat=.35, emit=.10), [(.28, [(.006, .040, .030), (.012, .060, .022), (.010, .035, .050)][k]), (.52, [(.018, .110, .050), (.045, .150, .030), (.022, .085, .100)][k]), (.78, [(.070, .230, .070), (.140, .300, .050), (.060, .180, .160)][k])], 2.0))
def garden():
    from random import Random
    r = Random(17); W, H = 2.2, 4.78
    def clump(x, y, n, reach, size, face):
        for _ in range(n): a = face + r.uniform(-1.3, 1.3); L = size * r.uniform(.7, 1.3); leaf(x + r.gauss(0, reach), y + r.gauss(0, reach), L, L * r.uniform(.26, .36), a, r.uniform(0, .35), shade_leaf(r.randrange(3)), .10)
    for s in (-1, 1):
        inward = 0 if s < 0 else math.pi
        for i in range(17): y = -H + 9.4 * i / 16; t = abs(y) / H; clump(s * (W + .10 - .10 * t), y, 7 if t > .55 else 4, .13, .42 + .22 * t, inward + r.uniform(-.6, .6))
        clump(s * 1.70, -4.42, 26, .26, .62, math.pi / 2 - s * .5); clump(s * 1.10, -4.72, 14, .22, .50, math.pi / 2); clump(s * 1.75, 4.50, 24, .24, .60, -math.pi / 2 - s * .4); clump(s * 1.05, 4.74, 10, .20, .44, -math.pi / 2)
    pink, blue, lilac, rose = ((.70, .05, .52), (1, .55, .90)), ((.06, .10, .62), (.40, .56, 1)), ((.30, .07, .70), (.80, .62, 1)), ((.86, .05, .34), (1, .60, .78))
    for x, y, s, c in ((-1.62, -4.18, .34, pink), (-1.98, -3.72, .20, blue), (-1.20, -4.52, .24, lilac), (-2.02, -4.46, .24, rose), (1.66, -4.22, .30, lilac), (2.00, -3.78, .24, pink), (1.24, -4.54, .22, rose), (2.04, -4.55, .22, blue), (-1.72, -3.62, .13, blue), (1.60, -3.72, .13, blue),
                       (-1.92, 4.22, .22, rose), (1.86, 4.30, .24, pink), (1.44, 4.52, .16, lilac), (-1.40, 4.54, .16, pink), (-2.08, 1.62, .14, lilac), (2.08, .40, .15, pink), (-2.10, -1.30, .15, pink), (2.10, -2.10, .13, blue), (2.10, 2.70, .13, rose)): blossom(x, y, s, .50, r.uniform(0, 1), c)

MAGIC = dict(MagicBouquet=(bouquet, 640, 480, 1.14), MagicGarden=(garden, 1320, 2868, 9.56))
if __name__ == '__main__':
    k = float(os.environ.get('K', 1)); spp = int(os.environ.get('SPP', 40)); os.makedirs(sys.argv[1], exist_ok=True)
    for n in sys.argv[2:] or MAGIC:
        f, w, h, span = MAGIC[n]; reset(int(w * k), int(h * k), span, spp); f(); render(f'{sys.argv[1]}/{n}.png'); print('rendered', n, flush=True)
