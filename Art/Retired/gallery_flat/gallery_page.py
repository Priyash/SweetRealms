"""The page of Collections, Power Gems and Power-Ups, drawn whole at the size asked for: no pixel of it is an enlargement.
The outlines were set over the owner's picture; positions are on its 1000-wide view, 1531 high.
python gallery_page.py OUT.png [WIDTH=2508]     2508 x 3840 is the master, the app carries a smaller copy."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from garland import *
here = os.path.dirname(os.path.abspath(__file__)); W = int(sys.argv[2]) if len(sys.argv) > 2 else 2508; k = W / 1000; H = round(1531 * k)
OLIVE = ('55720f', '8fae22', 'd6e25a', '2a3a06'); GREEN = ('1f5f12', '3f9a22', '8ed23c', '0f3308'); LEAFGOLD = ('b05c08', 'f2a020', 'ffe88e', '4a1c04')
over = lambda t, b: t + b * (1 - t[..., 3:])
def cast(t, b, r=6, dy=6, al=.45):
    a = cv2.resize(t[..., 3], None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA); a = cv2.resize(cv2.GaussianBlur(a, (0, 0), r * k / 4), (W, H), interpolation=cv2.INTER_LINEAR); a = np.roll(a, int(dy * k), 0) * al; b = b.copy(); b[..., :3] *= 1 - a[..., None]; return over(t, b)
def layer(draw): p = Pen(W, H, k); draw(p.c); return p.pixels().copy()
mirror = lambda P, c=505: [(2 * c - x, y) for x, y in P]
at = lambda P: [((x / 1.9 + 30) / 1.62, (y / 1.9 + 430) / 1.62) for x, y in P]
OUT = through(at([(640, 14), (590, 22), (450, 42), (300, 78), (180, 134), (92, 215), (52, 292), (36, 370), (22, 450), (26, 530), (56, 600)])); IN = through(at([(650, 88), (612, 97), (520, 130), (410, 186), (325, 246), (250, 324), (196, 404), (164, 488), (150, 540), (138, 580), (118, 602)]))
GOLD = [(0, '3a1402'), (.16, '8a4206'), (.34, 'd07c10'), (.52, 'f8b02a'), (.70, 'ffd85c'), (.86, 'fff0a6'), (1, 'fffdea')]
def ramp(v):
    v = max(0, min(1, v))
    for (a, A), (b, B) in zip(GOLD, GOLD[1:]):
        if v <= b: t = (v - a) / (b - a); return [x + (y - x) * t for x, y in zip(rgb(A), rgb(B))]
def molding(c, A, B, ridges=((.0, .10, .5), (.16, .40, 1.), (.46, .62, .6), (.68, .94, 1.)), n=150, m=54):
    """Carved gold between two lines: round ridges, lit from the upper left, every little face with its own light."""
    pick = lambda L, t: (lambda q, i: tuple(L[i][j] + (L[min(i + 1, len(L) - 1)][j] - L[i][j]) * (q - i) for j in (0, 1)))(t * (len(L) - 1), int(t * (len(L) - 1)))
    for i in range(n):
        a0, a1, b0, b1 = pick(A, i / n), pick(A, (i + 1) / n), pick(B, i / n), pick(B, (i + 1) / n); dx, dy = b0[0] - a0[0], b0[1] - a0[1]; q = math.hypot(dx, dy) or 1; dx, dy = dx / q, dy / q
        for j in range(m):
            t = (j + .5) / m; s = None
            for x0, x1, h in ridges:
                if x0 <= t <= x1: u = (t - x0) / (x1 - x0) * 2 - 1; s = u * h
            if s is None: v = .10
            else: nx, ny, nz = dx * s, dy * s, math.sqrt(max(0, 1 - s * s)); l = max(0, -.50 * nx - .62 * ny + .60 * nz); v = .16 + .62 * l + .55 * l ** 14 + .16 * max(0, .5 * nx + .6 * ny) ** 2
            f = lambda a, b, t: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t); P = [f(a0, b0, j / m), f(a1, b1, j / m), f(a1, b1, (j + 1) / m), f(a0, b0, (j + 1) / m)]; poly(c, P); c.set_source_rgb(*ramp(v)); c.fill_preserve(); c.set_line_width(.45); c.stroke()
    for L in (A, B): trace(c, L); c.set_source_rgb(*rgb('3a1402')); c.set_line_width(2.6); c.stroke()
PANEL = IN[6:] + [(66, 480), (64, 700), (64, 1330), (70, 1390), (110, 1440), (190, 1462), (330, 1462), (440, 1468), (511, 1490)]; PANEL = PANEL + [(1010 - x if y > 470 else 1010 - x, y) for x, y in PANEL[::-1]]
def paper():
    p = Pen(W, H, k); c = p.c; poly(c, PANEL); c.set_source(lin(0, 270, 0, 1480, [(0, 'f3bd92'), (.10, 'fcd3aa'), (.35, 'fbcfa3'), (.70, 'f9cb9e'), (1, 'fbd3ab')])); c.fill(); m = p.pixels().copy(); a = m[..., 3]
    s = cv2.resize(a, None, fx=.125, fy=.125, interpolation=cv2.INTER_AREA); edge = 1 - cv2.resize(cv2.GaussianBlur(s, (0, 0), 26 * k / 8), (W, H), interpolation=cv2.INTER_CUBIC); near = 1 - cv2.resize(cv2.GaussianBlur(s, (0, 0), 8 * k / 8), (W, H), interpolation=cv2.INTER_CUBIC)
    r = np.random.default_rng(7); grain = cv2.GaussianBlur(r.normal(0, 1, (H, W)).astype(np.float32), (0, 0), .7); fibre = cv2.GaussianBlur(r.normal(0, 1, (H, W)).astype(np.float32), (0, 0), sigmaX=6 * k / 2.5, sigmaY=.8); cloud = cv2.resize(cv2.GaussianBlur(r.normal(0, 1, (H // 16, W // 16)).astype(np.float32), (0, 0), 7), (W, H), interpolation=cv2.INTER_CUBIC)
    tone = 1 + .0035 * grain / grain.std() + .0025 * fibre / fibre.std() + .012 * cloud / cloud.std(); shade = np.stack([1 - .62 * edge * .9 - .55 * near, 1 - .44 * edge * .9 - .46 * near, 1 - .20 * edge * .9 - .30 * near], 2).clip(.15, 1); m[..., :3] *= tone[..., None] * shade; m[..., :3] = np.minimum(m[..., :3], m[..., 3:]); return m
def tails(c):
    u = lambda P: [((x + 170) / 1.62, (y + 330) / 1.62) for x, y in P]
    for f in (lambda P: P, lambda P: mirror(P)):
        T = f(through(u([(190, 140), (130, 162), (74, 192)])) + through(u([(74, 192), (108, 212), (136, 238)])) + through(u([(136, 238), (124, 290), (104, 336)])) + through(u([(104, 336), (150, 327), (200, 320), (250, 330), (300, 340), (324, 326), (330, 300), (320, 284)])) + u([(222, 292)])); x = [q[0] for q in T]; a, b = f([(min(x), 0), (max(x), 0)]) if f(((0, 0),))[0][0] == 0 else ((max(x), 0), (min(x), 0))
        poly(c, T); c.set_source(lin(a[0], 0, b[0], 0, [(0, 'a52aba'), (.22, 'c23cd0'), (.42, '8f1aa6'), (.62, '5a0c74'), (1, '3c0452')])); c.fill_preserve(); c.save(); c.clip()
        for q, al in ((22, .10), (14, .12), (7, .14)): L = f(through(u([(196, 150), (190, 220), (214, 300)]))); trace(c, L); c.set_source_rgba(.08, 0, .14, al * 1.6); c.set_line_width(q * 1.6); c.stroke()
        for off, al in ((0, .30), (16, .14)): L = f(through(u([(150 + off, 180), (152 + off, 250), (138 + off, 322)]))); trace(c, L); c.set_source_rgba(1, .72, 1, al); c.set_line_width(5); c.stroke()
        c.set_dash([6, 4.5]); L = f(through(u([(122, 318), (200, 304), (240, 310)]))); trace(c, L); c.set_source_rgba(*rgb('ffd978'), .8); c.set_line_width(1.6); c.stroke(); c.set_dash([]); c.restore()
        R = f(through(u([(222, 292), (246, 280), (290, 272), (320, 284), (330, 300), (324, 326), (300, 340), (262, 326), (232, 308), (222, 292)]))); poly(c, R); g0, g1 = f(u([(230, 280)]))[0], f(u([(326, 336)]))[0]; c.set_source(lin(*g0, *g1, [(0, '2c0430'), (.55, '6d0f5c'), (.85, 'b52a86'), (1, 'e86ab8')])); c.fill()
        E_ = f(through(u([(104, 336), (150, 327), (200, 320), (250, 330), (300, 340), (324, 326), (330, 300), (320, 284)]))); trace(c, T + T[:1]); c.set_source_rgb(*rgb('3c0452')); c.set_line_width(2.6); c.stroke(); trace(c, [(x_, y_ - 2.2) for x_, y_ in E_]); c.set_source_rgb(*rgb('ff9ade')); c.set_line_width(1.7); c.stroke()
def scrolls(c):
    for f in (lambda P: P, lambda P: mirror(P, 502)):
        molding(c, f(OUT), f(IN))
        s = 1 if f([(0, 0)])[0][0] == 0 else -1
        for x, y, a, L in ((60, 418, -66, 62), (62, 372, -52, 66), (84, 336, -36, 66), (118, 312, -22, 62), (156, 296, -12, 56)): c.save(); c.translate(*f([(x, y)])[0]); c.scale(s, 1); c.rotate(math.radians(a)); leaf(c, L, L * .40, .16, LEAFGOLD, a=math.radians(a)); c.restore()
        cx, cy = f([(65, 456)])[0]; spiral = [(cx + s * (27 - 23 * t) * math.cos(math.pi * .95 + t * 8.2), cy + (27 - 23 * t) * math.sin(math.pi * .95 + t * 8.2)) for t in [i / 90 for i in range(91)]]
        c.arc(cx, cy, 29, 0, TAU); c.set_source(rad(cx, cy, 30, [(0, 'ffe07a'), (.6, 'f2a020'), (1, 'a85a08')], cx - 8, cy - 10)); c.fill_preserve(); c.set_source_rgb(*rgb('3a1402')); c.set_line_width(2.4); c.stroke(); gold_line(c, spiral, 8); c.arc(cx, cy, 6.5, 0, TAU); c.set_source(rad(cx, cy, 6.5, [(0, 'fffdea'), (.5, 'ffc63a'), (1, '8a4206')], cx - 2, cy - 2)); c.fill()
L = lambda x, y, t, l, w=None, **q: ('leaf', x, y, math.radians(t), dict(L=l, W=w or l * .50, **q)); Fl = lambda x, y, r, t=0, **q: ('flower', x, y, math.radians(t), dict(r=r, **q)); Bd = lambda x, y, t, l, **q: ('bud', x, y, math.radians(t), dict(L=l, **q)); Td = lambda x, y, t, l: ('tendril', x, y, math.radians(t), dict(L=l)); D = dict(G=GREEN); O = dict(G=OLIVE)
exec(open(os.path.join(here, 'garland_beds.txt')).read())
if __name__ == '__main__':
    x_ = cv2.imread(os.path.join(here, '../../../Art/Masters/Shop/GalleryClose.png'), -1).astype(np.float32) / 255; x_[..., :3] *= x_[..., 3:]; n_ = round(164 * k); x_ = cv2.resize(x_, (n_, n_), interpolation=cv2.INTER_AREA if n_ < x_.shape[1] else cv2.INTER_LANCZOS4).clip(0, 1); X_ = np.zeros((H, W, 4), np.float32); cx, cy = round(892 * k - n_ / 2), round(292 * k - n_ / 2); X_[cy:cy + n_, cx:cx + n_] = x_
    S = (H, W); whole = paper(); whole = over(whole, garland(S, k, top, 1)); whole = cast(books(S, k, 1), whole, 4, 3, .4)
    whole = cast(rails(S, k, 1), whole, 5, 2, .3); whole = cast(layer(tails), whole, 9, 10, .5); whole = cast(layer(scrolls), whole, 6, 5, .5); whole = cast(clasp(S, k, 1), whole, 5, 5, .4); whole = cast(ribbon(S, k, 1), whole, 10, 10, .5); whole = cast(X_, whole, 5, 5, .5); whole = over(garland(S, k, foot, 1), whole)
    a = whole[..., 3:]; cv2.imwrite(sys.argv[1], (np.dstack([whole[..., :3] / np.maximum(a, 1e-3), a]).clip(0, 1) * 255 + .5).astype(np.uint8)); print(whole.shape)
