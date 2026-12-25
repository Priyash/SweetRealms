"""Glossy gel candies for the UI kit, shaded from an inflated height field.

Each outline is inflated by solving a membrane equation (so it swells like a
filled candy), then lit with a key light, a soft window reflection, a rim and
an inner glow opposite the light. Usage: gel_pieces.py OUT_DIR [size]
"""
import sys, os, math, numpy as np, cv2, cairocffi as cairo
OUT = sys.argv[1]; PX = int(sys.argv[2]) if len(sys.argv) > 2 else 320
S = PX * 2                                             # work at twice the size


def mask(draw, blur=0):
    s = cairo.ImageSurface(cairo.FORMAT_A8, S, S); c = cairo.Context(s)
    c.translate(S / 2, S / 2); c.scale(S / 2.3, S / 2.3); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_cap(cairo.LINE_CAP_ROUND)
    draw(c); s.flush()
    m = np.frombuffer(s.get_data(), np.uint8).reshape(S, s.get_stride())[:, :S].astype(np.float32) / 255
    return cv2.GaussianBlur(m, (0, 0), blur) if blur else m.copy()


def round_poly(c, pts, r):
    n = len(pts)
    for i in range(n):
        a, b, d = np.array(pts[i - 1]), np.array(pts[i]), np.array(pts[(i + 1) % n])
        u = (a - b) / np.linalg.norm(a - b); v = (d - b) / np.linalg.norm(d - b)
        k = min(r, np.linalg.norm(a - b) * .48, np.linalg.norm(d - b) * .48); p, q = b + u * k, b + v * k
        (c.move_to if i == 0 else c.line_to)(*p); c.curve_to(*(p + (b - p) * .66), *(q + (b - q) * .66), *q)
    c.close_path(); c.fill()


def star_pts(n, R, r, rot=-math.pi / 2): return [((R if i % 2 == 0 else r) * math.cos(rot + i * math.pi / n), (R if i % 2 == 0 else r) * math.sin(rot + i * math.pi / n)) for i in range(2 * n)]
def heart(c):
    c.move_to(0, .92); c.curve_to(-.30, .66, -1.02, .30, -1.02, -.28); c.curve_to(-1.02, -.72, -.72, -.90, -.48, -.90); c.curve_to(-.24, -.90, -.08, -.76, 0, -.56)
    c.curve_to(.08, -.76, .24, -.90, .48, -.90); c.curve_to(.72, -.90, 1.02, -.72, 1.02, -.28); c.curve_to(1.02, .30, .30, .66, 0, .92); c.fill()
def star(c): c.translate(0, .06); round_poly(c, star_pts(5, 1.10, .56), .30)
def drop(c):
    c.move_to(0, -1.0); c.curve_to(.10, -.72, .92, -.10, .92, .34); c.curve_to(.92, .78, .50, .96, 0, .96); c.curve_to(-.50, .96, -.92, .78, -.92, .34); c.curve_to(-.92, -.10, -.10, -.72, 0, -1.0); c.fill()
def leafshape(c):
    c.move_to(-.86, .66); c.curve_to(-1.04, -.10, -.40, -.86, .98, -.92); c.curve_to(1.02, .20, .56, .98, -.40, .84); c.curve_to(-.58, .82, -.76, .76, -.86, .66); c.fill()
    c.set_line_width(.13); c.move_to(-.72, .66); c.line_to(-.98, .94); c.stroke()
def moon(c):
    c.rotate(-.30); c.arc(0, 0, .98, .62, 2 * math.pi - .62 - .5 + .25)
    c.new_path(); c.arc(0, 0, .98, .70, 5.05); c.curve_to(.02, -.70, -.18, -.36, -.10, .02); c.curve_to(-.02, .44, .36, .66, .98 * math.cos(.70), .98 * math.sin(.70)); c.fill()


def inflate(m, soft=1.0):
    """Membrane height: solves lap(u) = -1 inside the outline, coarse to fine."""
    u = None
    for k in (32, 16, 8, 4, 2):
        w = S // k; q = cv2.resize(m, (w, w), interpolation=cv2.INTER_AREA); inside = (q > .5).astype(np.float32)
        u = np.zeros((w, w), np.float32) if u is None else cv2.resize(u, (w, w), interpolation=cv2.INTER_LINEAR)
        h2 = (k / S) ** 2
        for _ in range(500 if k > 4 else 120):
            u = (cv2.blur(u, (3, 1)) * 3 - u + cv2.blur(u, (1, 3)) * 3 - u + h2) * .25 * inside
    u = cv2.resize(u, (S, S), interpolation=cv2.INTER_CUBIC); u = np.sqrt(np.maximum(u, 0)) * soft
    return cv2.GaussianBlur(u, (0, 0), S / 170)


def ramp(t, stops):
    xs = [s[0] for s in stops]; c = np.array([[int(s[1][i:i + 2], 16) / 255 for i in (0, 2, 4)] for s in stops])
    return np.stack([np.interp(t, xs, c[:, i]) for i in range(3)], -1).astype(np.float32)


Y, X = np.mgrid[0:S, 0:S].astype(np.float32); X = (X - S / 2) / (S / 2.3); Y = (Y - S / 2) / (S / 2.3)
L = np.array([-.46, -.62, .64]); L /= np.linalg.norm(L); H = L + [0, 0, 1]; H /= np.linalg.norm(H)


def shade(m, h, stops, gloss=1.0, facet=None):
    gx = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=5) / 128 * S / 2.3 * 2.6; gy = cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=5) / 128 * S / 2.3 * 2.6
    if facet is not None: gx = gx * .62 + facet[0] * .62; gy = gy * .62 + facet[1] * .62
    nz = 1 / np.sqrt(gx * gx + gy * gy + 1); nx, ny = -gx * nz, -gy * nz
    d = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1); inner = np.clip(-(nx * L[0] + ny * L[1]) * 1.15 - .10, 0, 1) * nz ** .5
    col = ramp(.10 + .66 * d ** 1.1 + .44 * inner, stops)
    fres = (1 - nz) ** 3; col = col * (1 - .42 * fres[..., None])
    spec = np.clip(nx * H[0] + ny * H[1] + nz * H[2], 0, 1); hot = np.clip((spec ** 70 - .28) / .34, 0, 1); broad = spec ** 12 * .28
    # soft window: a band of sky mirrored along the upper left shoulder
    r = np.clip((-ny * .80 - nx * .56), 0, 1); band = np.clip((r - .40) / .10, 0, 1) * np.clip((.80 - r) / .12, 0, 1); band = cv2.GaussianBlur(band, (0, 0), S / 260) * .50
    low = np.clip((ny * .72 + nx * .60 - .62) / .16, 0, 1) * np.clip((.97 - (ny * .72 + nx * .60)) / .08, 0, 1) * .34
    w = np.clip((hot * .95 + broad + band) * gloss, 0, 1)[..., None]; col = col + (1 - col) * w; tint = ramp(np.full_like(d, 1.0), stops); col = col + (tint - col) * low[..., None]
    return np.clip(col, 0, 1)


def finish(m, col, dark):
    """Dark, slightly wider rim behind the candy keeps it readable on any board."""
    k = int(S * .012) * 2 + 1; big = cv2.GaussianBlur(cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k))), (0, 0), S / 420)
    a = np.maximum(big, m)[..., None]; dk = np.array([int(dark[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32); mm = m[..., None]
    rgb = (col * mm + dk * (1 - mm)); out = np.concatenate([rgb[..., ::-1] * a, a], -1)                # premultiplied while shrinking
    out = cv2.resize(out, (PX, PX), interpolation=cv2.INTER_AREA); al = np.maximum(out[..., 3:], 1e-4); out[..., :3] /= al
    return (np.clip(out, 0, 1) * 255 + .5).astype(np.uint8)


def star_facets(n=5):
    a = np.arctan2(Y - .06, X) + math.pi / 2; k = np.round(a / (2 * math.pi / n)); c = k * 2 * math.pi / n - math.pi / 2; side = np.sign(np.sin(a - k * 2 * math.pi / n))
    n1 = c + side * .94; soft = lambda q: cv2.GaussianBlur(q.astype(np.float32), (0, 0), S / 150); return soft(-np.cos(n1) * 1.15), soft(-np.sin(n1) * 1.15)


R = [(0, '4a0010'), (.22, '9c0318'), (.45, 'dd0f22'), (.72, 'ff2f33'), (1, 'ff8d73')]
B = [(0, '062a7c'), (.22, '0a55c4'), (.45, '1788ee'), (.72, '3db4ff'), (1, 'a4ecff')]
Yw = [(0, '8a3c00'), (.22, 'cf7400'), (.45, 'f8ab05'), (.72, 'ffcc22'), (1, 'fff29a')]
G = [(0, '064a08'), (.22, '107d10'), (.45, '2cae1a'), (.72, '5cd62b'), (1, 'c9ff7a')]
P = [(0, '560a78'), (.22, '9420b4'), (.45, 'c93fdc'), (.72, 'ea6cf0'), (1, 'ffc6fb')]
M = [(0, '03505e'), (.22, '0688a4'), (.45, '14b9d2'), (.72, '4fe4ee'), (1, 'd0ffff')]


def simple(name, fn, stops, dark, facet=None, gloss=1):
    m = mask(fn); cv2.imwrite(f'{OUT}/{name}.png', finish(m, shade(m, inflate(m), stops, gloss, facet), dark))


def leaf_piece():
    m = mask(leafshape); h = inflate(m)
    def veins(c):
        c.set_line_width(.060); c.move_to(-.80, .74); c.curve_to(-.30, .34, .30, -.24, .84, -.78); c.stroke(); c.set_line_width(.036)
        for x, y, a, b in ((-.46, .46, -.62, -.10), (-.14, .18, -.24, -.46), (.20, -.13, .16, -.70), (-.40, .40, .08, .66), (-.06, .10, .44, .40), (.26, -.18, .74, .02)): c.move_to(x, y); c.curve_to(x + (a - x) * .3, y + (b - y) * .55, a, b, a, b); c.stroke()
    v = mask(veins, S / 330) * m; col = shade(m, h - v * .016, G)
    light = np.array([.80, 1, .48], np.float32); col += (light - col) * (v * .42)[..., None]
    cv2.imwrite(f'{OUT}/leaf.png', finish(m, col, '063f06'))


def flower_piece():
    img = np.zeros((S, S, 3), np.float32); tot = np.zeros((S, S), np.float32); hs = []
    for i in range(7):
        a = -math.pi / 2 + i * 2 * math.pi / 7
        def petal(c, a=a): c.rotate(a + math.pi / 2); c.move_to(-.13, 0); c.curve_to(-.44, -.36, -.46, -1.04, 0, -1.04); c.curve_to(.46, -1.04, .44, -.36, .13, 0); c.fill()
        hs.append(mask(petal))
    for i in (1, 3, 5, 0, 2, 4, 6):
        m = hs[i]; sh = cv2.GaussianBlur(m, (0, 0), S / 60) * .55 * tot; img *= (1 - sh * (1 - m))[..., None]
        col = shade(m, inflate(m), P); img = img * (1 - m[..., None]) + col * m[..., None]; tot = np.maximum(tot, m)
    c0 = mask(lambda c: (c.arc(0, 0, .25, 0, 7), c.fill())); sh = cv2.GaussianBlur(c0, (0, 0), S / 40); img *= (1 - .55 * np.clip(sh * 1.6, 0, 1))[..., None]
    col = shade(c0, inflate(c0) * .9, Yw); img = img * (1 - c0[..., None]) + col * c0[..., None]
    cv2.imwrite(f'{OUT}/flower.png', finish(tot, img, '4d0a6e'))


def ice_piece():
    def sq(r, q): return lambda c: (c.new_path(), c.arc(-r + q, -r + q, q, math.pi, 1.5 * math.pi), c.arc(r - q, -r + q, q, 1.5 * math.pi, 0), c.arc(r - q, r - q, q, 0, .5 * math.pi), c.arc(-r + q, r - q, q, .5 * math.pi, math.pi), c.close_path(), c.fill())
    m = mask(sq(1.04, .20)); inner = mask(sq(.74, .10), S / 200)
    side = np.where(np.abs(X) > np.abs(Y), np.where(X < 0, .80, .40), np.where(Y < 0, 1.0, .26)).astype(np.float32); side = cv2.GaussianBlur(side, (0, 0), S / 260)
    I = [(0, '2d74cc'), (.3, '5aa6ee'), (.6, '9bd4ff'), (1, 'ecfbff')]
    rng = np.random.default_rng(4); n = cv2.resize(rng.random((9, 9)).astype(np.float32), (S, S), interpolation=cv2.INTER_CUBIC)
    face = ramp(np.clip(.42 + .30 * n + .22 * (-X - Y) * .5, 0, 1), I); rim = ramp(side, I); col = rim + (face - rim) * inner[..., None]
    def cr(c):
        c.set_line_width(.022)
        for p in (((-.62, -.10), (-.20, .16), (.02, .60)), ((-.20, .16), (.26, -.02), (.60, -.46)), ((.26, -.02), (.52, .30)), ((-.42, -.62), (-.20, -.30), (-.62, -.10)), ((-.20, -.30), (.26, -.02))):
            c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.stroke()
    v = mask(cr, S / 500); col += (1 - col) * (v * .62)[..., None]; e = cv2.GaussianBlur(cv2.Canny((inner * 255).astype(np.uint8), 60, 160).astype(np.float32) / 255, (0, 0), S / 330) * 2.6
    col += (1 - col) * np.clip(e, 0, .85)[..., None]
    g = np.clip(1 - np.hypot((X + .52) / .34, (Y + .56) / .16), 0, 1) ** .6 * .85; col += (1 - col) * g[..., None]
    o = finish(m, np.clip(col, 0, 1), '2257a4'); cv2.imwrite(f'{OUT}/ice.png', o)


def crate_piece():
    W = [(0, '3c1604'), (.25, '7a3608'), (.5, 'b45d16'), (.75, 'dc862c'), (1, 'ffc872')]
    rng = np.random.default_rng(7)
    def grain(seed, ang=0):
        g = np.random.default_rng(seed); n = cv2.resize(g.random((90, 5)).astype(np.float32), (S, S), interpolation=cv2.INTER_CUBIC) * .6 + cv2.resize(g.random((30, 3)).astype(np.float32), (S, S), interpolation=cv2.INTER_CUBIC) * .4
        return cv2.warpAffine(n, cv2.getRotationMatrix2D((S / 2, S / 2), ang, 1.45 if ang else 1), (S, S), borderMode=cv2.BORDER_REFLECT)
    img = np.zeros((S, S, 3), np.float32); tot = np.zeros((S, S), np.float32)
    def plank(fn, seed, ang, tone=.40, puff=.5):
        nonlocal img, tot
        m = mask(fn); h = cv2.GaussianBlur(m, (0, 0), S / 130) * .10; gx = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=5) / 128 * S * puff; gy = cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=5) / 128 * S * puff
        lit = tone + (grain(seed, ang) - .5) * .34 - (gx * -.45 + gy * -.65) * -.55 * -1; sh = np.clip(cv2.GaussianBlur(np.roll(m, (S // 70, S // 110), (0, 1)), (0, 0), S / 70) * .75, 0, 1)
        img = img * (1 - sh * (1 - m))[..., None]; img = img * (1 - m[..., None]) + ramp(np.clip(lit, 0, 1), W) * m[..., None]; tot = np.maximum(tot, m)
    rect = lambda x, y, w, h, r=.05: (lambda c: round_poly(c, [(x, y), (x + w, y), (x + w, y + h), (x, y + h)], r))
    base = rect(-1.03, -1.03, 2.06, 2.06, .18); plank(base, 1, 0, .22)
    for i in range(4): plank(rect(-.80, -.80 + i * .40, 1.60, .385, .03), 10 + i, 0, .38)
    def diag(s): return lambda c: (c.rotate(s * math.pi / 4), round_poly(c, [(-1.12, -.15), (1.12, -.15), (1.12, .15), (-1.12, .15)], .03))
    plank(diag(1), 21, -45, .50); plank(diag(-1), 22, 45, .54)
    for f, sd, a in ((rect(-1.03, -1.03, 2.06, .30, .10), 31, 0), (rect(-1.03, .73, 2.06, .30, .10), 32, 0), (rect(-1.03, -.76, .30, 1.52, .05), 33, 90), (rect(.73, -.76, .30, 1.52, .05), 34, 90)): plank(f, sd, a, .58)
    for x, y in ((-.88, -.88), (.88, -.88), (-.88, .88), (.88, .88)): c0 = mask(lambda c: (c.arc(x, y, .055, 0, 7), c.fill())); cc = shade(c0, inflate(c0), Yw); img = img * (1 - c0[..., None]) + cc * c0[..., None]
    cv2.imwrite(f'{OUT}/crate.png', finish(mask(base), np.clip(img, 0, 1), '2c0f02'))


os.makedirs(OUT, exist_ok=True)
simple('heart', heart, R, '4a0010'); simple('star', star, B, '06266e', star_facets()); simple('drop', drop, Yw, '7a3400'); simple('moon', moon, M, '04414e')
simple('gold_star', star, Yw, '8a3c00', star_facets()); leaf_piece(); flower_piece(); ice_piece(); crate_piece()
