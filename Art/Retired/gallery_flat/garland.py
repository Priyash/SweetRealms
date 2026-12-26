"""Paints flowers, buds and leaves in the manner of the Collections picture, at full resolution, for the places where
the picture itself holds too little detail to be restored. Everything is drawn, nothing is enlarged.
garland(shape, scale, pieces) returns premultiplied BGRA, 0...1. Positions are on the page's 1000-wide view."""
import cairocffi as cairo, cv2, math, numpy as np
TAU = 2 * math.pi
rgb = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
class Pen:
    def __init__(s, w, h, k): s.k = k; s.sf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); s.c = cairo.Context(s.sf); s.c.scale(k, k); s.c.set_line_join(cairo.LINE_JOIN_ROUND); s.c.set_line_cap(cairo.LINE_CAP_ROUND)
    def pixels(s): s.sf.flush(); return np.frombuffer(s.sf.get_data(), np.uint8).reshape(s.sf.get_height(), -1, 4).astype(np.float32) / 255
def lin(x0, y0, x1, y1, stops):
    g = cairo.LinearGradient(x0, y0, x1, y1); [g.add_color_stop_rgba(p, *(rgb(c) if isinstance(c, str) else c[:1] and rgb(c[0])), 1 if isinstance(c, str) else c[1]) for p, c in stops]; return g
def rad(x, y, r, stops, x0=None, y0=None):
    g = cairo.RadialGradient(x if x0 is None else x0, y if y0 is None else y0, 0, x, y, r); [g.add_color_stop_rgba(p, *(rgb(c) if isinstance(c, str) else rgb(c[0])), 1 if isinstance(c, str) else c[1]) for p, c in stops]; return g
def petal_path(c, L, W, notch=.05):
    """From the heart of the flower along +x."""
    c.new_path(); c.move_to(0, 0); c.curve_to(L * .16, -W * .30, L * .34, -W * .62, L * .64, -W * .56); c.curve_to(L * .90, -W * .50, L * 1.03, -W * .20, L * (1 - notch), W * .02); c.curve_to(L * 1.02, W * .26, L * .88, W * .54, L * .62, W * .57); c.curve_to(L * .34, W * .60, L * .16, W * .28, 0, 0); c.close_path()
def petal(c, L, W, a, light, P):
    """Shaded for a light that falls from the upper left, whatever way the petal points."""
    c.save(); c.rotate(a); lx, ly = math.cos(light - a), math.sin(light - a); petal_path(c, L, W); c.set_source(rad(L * .62, 0, L * .98, [(0, P[2]), (.45, P[1]), (1, P[0])], L * .62 + lx * L * .22, ly * W * .22)); c.fill_preserve(); c.save(); c.clip()
    c.set_source(rad(0, 0, L * .62, [(0, (P[4], .95)), (.45, (P[4], .45)), (1, (P[4], 0))])); c.paint()
    c.set_source(lin(L * .55 + lx * W * .5, ly * W * .6, L * .55 - lx * W * .5, -ly * W * .6, [(0, (P[3], .0)), (.55, (P[4], .0)), (1, (P[4], .62))])); c.paint()
    for t, w in ((-.30, .8), (-.15, 1.0), (0, 1.25), (.15, 1.0), (.30, .8)):   # veins
        c.new_path(); c.move_to(L * .20, W * t * .22); c.curve_to(L * .42, W * t * .95, L * .62, W * t * 1.25, L * (.88 - abs(t) * .25), W * t * 1.38); c.set_source_rgba(*rgb(P[4]), .26); c.set_line_width(w * L / 60); c.stroke()
    sx, sy = L * .66 + lx * L * .14, ly * W * .24; c.save(); c.translate(sx, sy); c.rotate(math.atan2(ly, lx) + math.pi / 2); c.scale(W * .24, W * .10); c.arc(0, 0, 1, 0, TAU); c.restore(); c.set_source_rgba(1, 1, 1, .50); c.fill()
    c.restore(); petal_path(c, L, W); c.save(); c.clip(); c.translate(-lx * L * .026, -ly * L * .026); petal_path(c, L, W); c.set_source_rgba(1, .95, 1, .80); c.set_line_width(L * .040); c.stroke(); c.restore()
    petal_path(c, L, W); c.set_source_rgba(*rgb('5a0a5e'), .92); c.set_line_width(L * .024); c.stroke(); c.restore()
PINK = ('c42fc0', 'ef74e4', 'ffb9f4', 'ffffff', '8a1390'); ROSE = ('d9489c', 'fb8fd0', 'ffd0ee', 'ffffff', '9c1a68'); LILAC = ('9a44d8', 'c98af6', 'ecd0ff', 'ffffff', '5c1a9c')
def flower(c, r, turn=0, tilt=(1, 1), P=PINK, light=-2.2, petals=6):
    c.save(); c.scale(*tilt); order = [i for i in range(petals) if i % 2] + [i for i in range(petals) if not i % 2]
    for i in order: a = turn + TAU * i / petals; petal(c, r * (1 + .05 * math.sin(i * 2.4)), r * .80, a, light, P)
    c.arc(0, 0, r * .30, 0, TAU); c.set_source(rad(0, 0, r * .30, [(0, (P[4], .85)), (1, (P[4], 0))])); c.fill()
    for ring, n, s in ((.215, 11, .060), (.12, 7, .062)):   # stamens
        for i in range(n):
            a = TAU * i / n + ring * 9; x, y = r * ring * math.cos(a), r * ring * math.sin(a); c.arc(x, y, r * s, 0, TAU); c.set_source(rad(x, y, r * s, [(0, 'fff3a0'), (.55, 'ffb822'), (1, 'd06a00')], x - r * s * .4, y - r * s * .4)); c.fill_preserve(); c.set_source_rgba(*rgb('8a3c00'), .9); c.set_line_width(r * .014); c.stroke()
    c.arc(0, 0, r * .10, 0, TAU); c.set_source(rad(0, 0, r * .10, [(0, 'fff7b8'), (.6, 'ffc63a'), (1, 'e58310')], -r * .03, -r * .04)); c.fill(); c.restore()
def leaf(c, L, W, bend=.12, G=('2f7a10', '66b51f', 'b9e24a', '16450a'), light=-2.2, a=0):
    """Along +x; two halves that catch the light differently, a rib and side veins."""
    tip, b = (L, bend * L * .55), bend * L
    def side(s): c.move_to(0, 0); c.curve_to(L * .16, s * W * .62 + b * .2, L * .58, s * W * .72 + b * .9, *tip)
    def rib(back=False): c.curve_to(L * .66, b * .95, L * .30, b * .55, 0, 0) if back else c.curve_to(L * .30, b * .55, L * .66, b * .95, *tip)
    def whole(): c.new_path(); side(-1); c.curve_to(L * .58, W * .72 + b * .9, L * .16, W * .62 + b * .2, 0, 0); c.close_path()
    up = -1 if math.sin(light - a) < 0 else 1; whole(); c.set_source(lin(0, 0, L, 0, [(0, G[0]), (.5, G[1]), (1, G[1])])); c.fill()
    for s in (-1, 1):
        c.new_path(); side(s); rib(True); c.close_path(); lit = s == up; c.set_source(lin(L * .4, b * .5, L * .5, s * W * .66 + b * .6, [(0, (G[1] if lit else G[0], 1)), (1, (G[2] if lit else G[1], 1))])); c.fill_preserve(); c.save(); c.clip()
        for i in range(1, 7):
            t = i / 7.4; x, y = L * t, b * (1.75 * t * (1 - t) * 1.6 + .55 * t * t); c.new_path(); c.move_to(x, y); c.curve_to(x + L * .07, y + s * W * .16, x + L * .13, y + s * W * .32, x + L * .22, y + s * W * .50); c.set_source_rgba(*rgb(G[2] if lit else G[3]), .55 if lit else .38); c.set_line_width(L * .014); c.stroke_preserve(); c.new_path()
        c.restore()
    whole(); c.save(); c.clip(); c.set_source(rad(L * .45, up * W * .26 + b * .7, W * .5, [(0, (('fbffc0'), .50)), (1, (('fbffc0'), 0))])); c.paint(); c.translate(0, -up * W * .035); whole(); c.set_source_rgba(.97, 1, .70, .75); c.set_line_width(L * .026); c.stroke(); c.restore()
    whole(); c.save(); c.clip(); c.new_path(); c.move_to(0, 0); rib(); c.set_source_rgba(*rgb('e6f58a'), .95); c.set_line_width(L * .030); c.stroke(); c.restore(); whole(); c.set_source_rgba(*rgb(G[3]), 1); c.set_line_width(L * .020); c.stroke()
def bud(c, L, P=PINK):
    leaf(c, L * .55, L * .30, .3); leaf(c, L * .55, L * .30, -.3)
    for s in (-.34, .34, 0): c.save(); c.translate(L * .16, 0); petal(c, L * .86, L * .46, s, -2.2, P); c.restore()
    c.save(); c.scale(1, 1); leaf(c, L * .44, L * .30, 0); c.restore()
def tendril(c, L):
    c.new_path(); c.move_to(0, 0); c.curve_to(L * .4, -L * .30, L * .8, -L * .15, L * .82, L * .08); c.curve_to(L * .82, L * .24, L * .60, L * .22, L * .62, L * .08)
    for col, w in (('16450a', .085), ('7cc12a', .055), ('d5f27a', .018)): c.set_source_rgba(*rgb(col), 1); c.set_line_width(L * w); c.stroke_preserve()
KIND = dict(flower=flower, leaf=leaf, bud=bud, tendril=tendril)
def garland(shape, k, pieces, ss=2):
    """Each piece is drawn in its own window and throws a shadow on what lies below it."""
    h, w = shape; out = np.zeros((h, w, 4), np.float32)
    for kind, x, y, turn, args in pieces:
        r = (args.get('L', 0) * 1.12 or args['r'] * 1.25) + 14; x0, y0, x1, y1 = [int(v) for v in (max(0, (x - r) * k), max(0, (y - r) * k), min(w, (x + r) * k), min(h, (y + r) * k))]
        if x1 <= x0 or y1 <= y0: continue
        p = Pen((x1 - x0) * ss, (y1 - y0) * ss, k * ss); p.c.translate(x - x0 / k, y - y0 / k)
        if kind == 'flower': flower(p.c, **{'turn': turn, **args})
        else: p.c.rotate(turn); KIND[kind](p.c, **({**args, 'a': turn} if kind == 'leaf' else args))
        a = cv2.resize(p.pixels(), (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA) if ss > 1 else p.pixels().copy(); s = cv2.GaussianBlur(a[..., 3], (0, 0), 4.2 * k); s = np.roll(np.roll(s, int(4 * k), 0), int(2 * k), 1) * .55; o = out[y0:y1, x0:x1]
        o[..., :3] *= 1 - (s * (o[..., 3] > 0))[..., None]; o[:] = a + o * (1 - a[..., 3:])
    return out
def through(P, n=14):
    """A smooth line through hand-set points."""
    q = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for j in range(n): t = j / n; q.append(tuple(.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ** 3) for m in (0, 1)))
    return q + [P[-1]]
def trace(c, pts, new=True): new and c.new_path(); [c.line_to(*p) for p in pts]
def gold_line(c, pts, w):
    for f, col, dy in ((1.16, '4a1c04', 0), (1, 'b9620a', 0), (.80, 'f6a21c', -.03), (.52, 'ffd45a', -.10), (.17, 'fffbdc', -.20)): c.save(); c.translate(0, dy * w); trace(c, pts); c.set_source_rgb(*rgb(col)); c.set_line_width(w * f); c.stroke(); c.restore()
def ribbon(shape, k, ss=2):
    """The front of the title ribbon, on the picture's own outline."""
    u = lambda P: [((x + 170) / 1.62, (y + 330) / 1.62) for x, y in P]; h, w = shape; p = Pen(w * ss, h * ss, k * ss); c = p.c
    top = through(u([(166, 88), (178, 56), (212, 33), (270, 21), (420, 14), (650, 12), (880, 14), (1020, 21), (1082, 35), (1118, 60), (1130, 90)])); right = through(u([(1130, 90), (1112, 160), (1088, 230), (1068, 292)])); low = through(u([(1068, 292), (1040, 272), (960, 254), (820, 241), (650, 236), (480, 241), (330, 254), (246, 273), (222, 292)])); left = through(u([(222, 292), (204, 226), (184, 156), (166, 88)])); all_ = top + right + low + left
    x0, x1, y0, y1 = u([(166, 0)])[0][0], u([(1130, 0)])[0][0], u([(0, 12)])[0][1], u([(0, 292)])[0][1]; trace(c, all_); c.close_path(); c.set_source(lin(x0, 0, x1, 0, [(0, '5c0a78'), (.07, '84149c'), (.20, 'ad2cc0'), (.38, 'c83cd4'), (.52, 'd850e0'), (.68, 'c638d2'), (.84, 'a827ba'), (.94, '7e1296'), (1, '560872')])); c.fill_preserve(); c.save(); c.clip()
    c.set_source(lin(0, y0, 0, y1, [(0, ('ffd6ff', .30)), (.30, ('ffd6ff', .06)), (.55, ('3a0050', 0)), (1, ('3a0050', .34))])); c.paint()
    for t, col, wd, al in ((.045, '2c0040', 15, .22), (.085, 'ff9cf6', 7, .20), (.135, '2c0040', 11, .14), (.955, '2c0040', 15, .24), (.915, 'ff9cf6', 7, .18), (.865, '2c0040', 11, .14)):   # soft folds near the ends
        x = x0 + (x1 - x0) * t; b = (x0 + x1) / 2 - x; [(c.new_path(), c.move_to(x, y0), c.curve_to(x + b * .03, y0 + 50, x + b * .07, y1 - 50, x + b * .12, y1), c.set_source_rgba(*rgb(col), al / 4), c.set_line_width(wd * q), c.stroke()) for q in (1, .75, .5, .25)]
    for q in (26, 20, 15): trace(c, top); c.set_source_rgba(.16, 0, .24, .17); c.set_line_width(q); c.stroke()
    for d in (3.0,):   # a woven thread
        for i in range(70): x = x0 + (x1 - x0) * i / 70; c.new_path(); c.move_to(x, y0); c.line_to(x + ((x0 + x1) / 2 - x) * .12, y1); c.set_source_rgba(1, .80, 1, .035); c.set_line_width(1.1); c.stroke()
    mid = lambda L, dy, s: [((x - 505) * s + 505, y + dy) for x, y in L]; c.set_dash([8, 5.5])
    for L, dy, s in ((top[18:-18], 17, .972), (low[10:-10], -15, .972)): trace(c, mid(L, dy + 1.2, s)); c.set_source_rgba(.25, 0, .32, .6); c.set_line_width(2.2); c.stroke(); trace(c, mid(L, dy, s)); c.set_source_rgba(*rgb('ffd978'), .95); c.set_line_width(1.9); c.stroke()
    c.set_dash([]); c.restore()
    for S_ in (left, right): trace(c, S_); c.set_source_rgb(*rgb('4c0660')); c.set_line_width(4.6); c.stroke(); trace(c, S_); c.set_source_rgb(*rgb('ff86dc')); c.set_line_width(2.0); c.stroke()
    gold_line(c, low, 9.5); gold_line(c, top, 13); return cv2.resize(p.pixels(), (w, h), interpolation=cv2.INTER_AREA)
def rails(shape, k, ss=2):
    h, w = shape; p = Pen(w * ss, h * ss, k * ss); c = p.c
    for x, s in ((40, 1), (964, -1)):
        c.rectangle(x if s > 0 else x - 29, 476, 29, 830); c.set_source(lin(x, 0, x + s * 29, 0, [(0, '4a1c04'), (.05, '4a1c04'), (.07, 'c9750f'), (.18, 'f9b22a'), (.30, 'ffe583'), (.38, 'fffbdc'), (.46, 'ffd34e'), (.60, 'f0981a'), (.70, 'a9540a'), (.73, 'ffce58'), (.82, 'e28d18'), (.90, '6b2d05'), (.92, ('5a2406', .55)), (1, ('5a2406', 0))])); c.fill()
        c.rectangle(x if s > 0 else x - 27, 476, 27, 22); c.set_source(lin(0, 476, 0, 498, [(0, ('3c1602', .6)), (1, ('3c1602', 0))])); c.fill()
    return cv2.resize(p.pixels(), (w, h), interpolation=cv2.INTER_AREA)
def poly(c, P): trace(c, P); c.close_path()
def facets(c, cx, cy, rx, ry, pal, sides=((0, -1), (1, 0), (0, 1), (-1, 0)), table=.46):
    """A cut gem: crown facets around a table, each with its own light."""
    out = [(cx + x * rx, cy + y * ry) for x, y in sides]; mid = [((out[i][0] + out[(i + 1) % len(out)][0]) / 2, (out[i][1] + out[(i + 1) % len(out)][1]) / 2) for i in range(len(out))]; tb = [(cx + (x - cx) * table, cy + (y - cy) * table) for x, y in out]
    for i in range(len(out)):
        j = (i + 1) % len(out)
        for P in ((out[i], mid[i], tb[i]), (mid[i], out[j], tb[j]), (tb[i], mid[i], tb[j])):
            gx, gy = sum(q[0] for q in P) / 3 - cx, sum(q[1] for q in P) / 3 - cy; l = max(0, min(1, .5 - (gx / rx * .55 + gy / ry * .75))); poly(c, P); n = l * (len(pal) - 1); f = int(min(n, len(pal) - 2)); A, B = rgb(pal[f]), rgb(pal[f + 1]); col = [A[m] + (B[m] - A[m]) * (n - f) for m in range(3)]; c.set_source_rgb(*col); c.fill_preserve(); c.set_source_rgba(1, .9, 1, .35); c.set_line_width(.9); c.stroke()
    poly(c, tb); c.set_source(lin(cx - rx * .3, cy - ry * .4, cx + rx * .3, cy + ry * .4, [(0, pal[-1]), (.45, pal[-2]), (1, pal[1])])); c.fill(); poly(c, [(cx - rx * .30, cy - ry * .06), (cx - rx * .02, cy - ry * .38), (cx + rx * .10, cy - ry * .30), (cx - rx * .20, cy + ry * .02)]); c.set_source_rgba(1, 1, 1, .72); c.fill()
def books(shape, k, ss=2):
    u = lambda P: [((x + 30) / 1.62, (y + 20) / 1.62) for x, y in P]; h, w = shape; p = Pen(w * ss, h * ss, k * ss); c = p.c
    def cover(P, a, b, d): P = u(P); poly(c, P); c.set_source(lin(P[0][0], P[0][1], P[2][0], P[2][1], [(0, a), (.5, b), (1, d)])); c.fill_preserve(); c.set_source_rgb(*rgb('3c0a3e')); c.set_line_width(2.2); c.stroke()
    def pages(P, n=9):
        a, b, d, e = u(P); poly(c, (a, b, d, e)); c.set_source(lin(*a, *b, [(0, 'c07a22'), (.25, 'ffe9b0'), (.7, 'ffd98a'), (1, 'b9731c')])); c.fill()
        for i in range(1, n): t = i / n; c.new_path(); c.move_to(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t); c.line_to(e[0] + (d[0] - e[0]) * t, e[1] + (d[1] - e[1]) * t); c.set_source_rgba(*rgb('8f4e10'), .55 if i % 2 else .28); c.set_line_width(1.0); c.stroke()
    c.set_dash([]); facets(c, *u([(806, 82)])[0], 56, 40, ('7a14a8', 'b43ae0', 'd976ff', 'f6ccff'), ((0, -1), (.86, -.16), (.5, .7), (-.5, .7), (-.86, -.12)), .5); g = u([(806, 82)])[0]; poly(c, [(g[0] + x * 56, g[1] + y * 40) for x, y in ((0, -1), (.86, -.16), (.5, .7), (-.5, .7), (-.86, -.12))]); c.set_source_rgb(*rgb('5c0a86')); c.set_line_width(2.4); c.stroke()
    cover([(478, 178), (598, 146), (650, 330), (548, 330)], '8a1fa8', '6d1290', '4a0868'); pages([(500, 184), (588, 160), (634, 330), (572, 330)]); gold_line(c, u([(548, 330), (480, 184), (484, 172), (598, 144)]), 5.2)
    cover([(1040, 150), (1092, 182), (1044, 330), (990, 330)], 'a01f86', '7c1470', '520a52'); cover([(1018, 126), (1060, 158), (1008, 330), (962, 330)], 'ff9d3c', 'd86a1a', 'a84410'); cover([(988, 106), (1034, 140), (982, 330), (930, 330)], '9a24b4', '741092', '4e086c'); pages([(934, 96), (996, 110), (944, 330), (868, 330)], 8)
    for L in ([(1034, 140), (982, 330)], [(1060, 158), (1008, 330)]): gold_line(c, u(L), 3.0)
    gold_line(c, u([(1040, 330), (1088, 190), (1086, 176), (1034, 138), (998, 108), (934, 95)]), 5.2)
    F = u([(618, 88), (928, 95), (940, 104), (938, 118), (874, 330), (630, 330), (600, 112), (604, 96)]); poly(c, F); c.set_source(lin(*F[0], *F[4], [(0, 'e06af0'), (.35, 'bf35d6'), (.75, '9418b4'), (1, '6c0c90')])); c.fill()
    c.save(); poly(c, F); c.clip(); g = u([(650, 130)])[0]; c.set_source(rad(*g, 62, [(0, ('ffffff', .62)), (.4, ('ffd9ff', .28)), (1, ('ffd9ff', 0))])); c.paint()
    I = u([(640, 114), (906, 120), (850, 330), (656, 330)]); poly(c, I); c.set_source_rgba(.24, 0, .32, .55); c.set_line_width(3.4); c.stroke(); poly(c, I); c.set_source_rgb(*rgb('ffd15c')); c.set_line_width(1.7); c.stroke()
    for (x, y), sx in ((u([(602, 88)])[0], 1), (u([(940, 94)])[0], -1)):   # gold corners
        T = [(x, y), (x + sx * 34, y), (x + sx * 24, y + 14), (x + sx * 13, y + 17), (x + sx * 12, y + 30), (x, y + 38)]; poly(c, T); c.set_source(lin(x, y, x + sx * 26, y + 30, [(0, 'fff3b0'), (.4, 'ffc63a'), (1, 'c8700c')])); c.fill_preserve(); c.set_source_rgb(*rgb('5a2406')); c.set_line_width(1.5); c.stroke(); c.arc(x + sx * 11, y + 11, 2.8, 0, TAU); c.set_source_rgb(*rgb('fffbdc')); c.fill_preserve(); c.set_source_rgb(*rgb('8a4a08')); c.set_line_width(.9); c.stroke()
    c.restore(); gold_line(c, F[5:] + F[:5], 6.0); return cv2.resize(p.pixels(), (w, h), interpolation=cv2.INTER_AREA)
def clasp(shape, k, ss=2):
    """The gold swag and the pink gem at the foot, and the collars of the side rails."""
    h, w = shape; p = Pen(w * ss, h * ss, k * ss); c = p.c
    for s in (-1, 1): m = lambda P: [(511 + s * x, y) for x, y in P]; gold_line(c, through(m([(190, 1466), (130, 1466), (80, 1474), (30, 1496)])), 25); gold_line(c, through(m([(190, 1452), (130, 1452), (84, 1459), (44, 1474)])), 6)
    d = lambda r, q: [(511, 1477 - q), (511 + r, 1477), (511, 1477 + q), (511 - r, 1477)]
    poly(c, d(54, 51)); c.set_source_rgb(*rgb('4a1c04')); c.fill(); poly(c, d(51, 48)); c.set_source(lin(480, 1440, 545, 1515, [(0, 'fff0a0'), (.35, 'ffc63a'), (.7, 'e08a14'), (1, '9a4c08')])); c.fill(); poly(c, d(40, 38)); c.set_source_rgb(*rgb('6b2d05')); c.fill(); facets(c, 511, 1477, 37, 35, ('9c0c6c', 'e01c9c', 'ff62c8', 'ffd0f2'))
    for x in (54.5, 949.5): gold_line(c, [(x - 13, 481), (x + 13, 481)], 11)
    return cv2.resize(p.pixels(), (w, h), interpolation=cv2.INTER_AREA)
def icon(kind, size=640):
    """The flower and the star of the picture as pieces of their own, on a view of 200."""
    k = size / 200
    if kind == 'bloom':
        G = [dict(), dict(G=('1f5f12', '3f9a22', '8ed23c', '0f3308'))]; P = [('leaf', 100, 102, TAU * i / 9 + .25, dict(L=94 if i % 2 else 88, W=50, **G[i % 2])) for i in (1, 3, 5, 7, 0, 2, 4, 6, 8)]; return garland((size, size), k, P + [('flower', 100, 98, -.25, dict(r=68))], 2)
    p = Pen(size * 2, size * 2, k * 2); c = p.c; pt = lambda i, r: (100 + r * math.sin(TAU * i / 10), 106 - r * math.cos(TAU * i / 10)); S_ = [pt(i, 92 if i % 2 == 0 else 46) for i in range(10)]
    for w, col, d in ((22, '4a1c04', 3), (18, '9a4c08', 3), (15, 'e08a14', 0), (9, 'ffc63a', -1)): c.save(); c.translate(0, d); poly(c, S_); c.set_source_rgb(*rgb(col)); c.fill_preserve(); c.set_line_width(w); c.stroke(); c.restore()
    for i in range(10):
        for a, b in ((i, (i + 1) % 10),): (x, y), (u, v) = S_[a], S_[b]; l = max(0, min(1, .55 - ((x + u) / 2 - 100) / 150 - ((y + v) / 2 - 106) / 120 + (.20 if i % 2 else -.12))); poly(c, [(100, 106), S_[a], S_[b]]); pal = ('c06a08', 'f09a18', 'ffc936', 'ffe88a', 'fffbe0'); f = min(int(l * 4), 3); t = l * 4 - f; A, B = rgb(pal[f]), rgb(pal[f + 1]); c.set_source_rgb(*[A[m] + (B[m] - A[m]) * t for m in range(3)]); c.fill_preserve(); c.set_line_width(.8); c.stroke()
    for i in range(0, 10, 2): c.new_path(); c.move_to(100, 106); c.line_to(*S_[i]); c.set_source_rgba(1, 1, .9, .75); c.set_line_width(1.6); c.stroke()
    c.save(); c.translate(74, 78); c.rotate(-.7); c.scale(15, 6); c.arc(0, 0, 1, 0, TAU); c.restore(); c.set_source_rgba(1, 1, 1, .7); c.fill(); return cv2.resize(p.pixels(), (size, size), interpolation=cv2.INTER_AREA)
