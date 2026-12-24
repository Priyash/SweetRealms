"""The play screen's top bar and round buttons, painted after the owner's Level 31 picture: slim amber gold that runs
from the ring into panel, plate and shield as one line, cream silk, violet glass. Drawn from curves, so every edge is
sharp at any size. Sizes match a 440-point screen at 3x: larger files only cost memory and shimmer when scaled down.
python painted_ui.py OUT_DIR"""
import sys, os, math, numpy as np, cv2, cairocffi as cairo
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); SS = 3
GOLD = [(0, '4f1d04'), (.14, '8a3f06'), (.32, 'c8740e'), (.52, 'eea322'), (.70, 'f8bb3c'), (.88, 'ffdc7c'), (1, 'fff3c4')]
hexa = lambda h: np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)
def ramp(t, stops): xs = [s[0] for s in stops]; c = np.stack([hexa(s[1]) for s in stops]); return np.stack([np.interp(t, xs, c[:, i]) for i in range(3)], -1).astype(np.float32)
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)

class Canvas:
    """`u` pixels a unit, rows from the top; colours are premultiplied floats."""
    def __init__(s, w, h, u): s.u = u * SS; s.w, s.h = int(round(w * s.u)), int(round(h * s.u)); s.rgb = np.zeros((s.h, s.w, 3), np.float32); s.a = np.zeros((s.h, s.w), np.float32); s.noise = s.cloud(5)
    def cloud(s, seed, cell=70):
        r = np.random.default_rng(seed); n = cv2.resize(r.random((int(s.h / s.u / cell) + 3, int(s.w / s.u / cell) + 3)).astype(np.float32), (s.w, s.h), interpolation=cv2.INTER_CUBIC); return n
    def mask(s, draw):
        f = cairo.ImageSurface(cairo.FORMAT_A8, s.w, s.h); c = cairo.Context(f); c.scale(s.u, s.u); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_cap(cairo.LINE_CAP_ROUND); draw(c); f.flush(); return np.frombuffer(f.get_data(), np.uint8).reshape(s.h, f.get_stride())[:, :s.w].astype(np.float32) / 255
    def lay(s, col, m): s.rgb = s.rgb * (1 - m[..., None]) + col * m[..., None]; s.a = s.a * (1 - m) + m
    def shadow(s, m, dx, dy, blur_, k, colour='2a0a08', inside=None):
        q = blur(np.roll(m, (int(dy * s.u), int(dx * s.u)), (0, 1)), blur_ * s.u) * k
        if inside is not None: q = q * inside
        s.lay(np.broadcast_to(hexa(colour), s.rgb.shape), np.clip(q, 0, 1))
    def gold(s, curves, outline=3.2, deep=1.0):
        """curves: (draw path, width). One height field for all of them, so crossings melt into each other."""
        H = np.zeros((s.h, s.w), np.float32); M = np.zeros_like(H); out = np.zeros_like(H)
        for path, width in curves:
            m = s.mask(lambda c: (c.set_line_width(width), path(c), c.stroke())); out = np.maximum(out, s.mask(lambda c: (c.set_line_width(width + outline * 2), path(c), c.stroke())))
            d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5) / (s.u * width / 2); t = np.clip(d, 0, 1); h = np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)) * width * .5
            H = np.maximum(H, h); M = np.maximum(M, m)
        H = blur(H, 1.5 * s.u); g = s.u; gx = cv2.Sobel(H, cv2.CV_32F, 1, 0, ksize=3) / 8 * g; gy = cv2.Sobel(H, cv2.CV_32F, 0, 1, ksize=3) / 8 * g; nz = 1 / np.sqrt(1 + (gx * gx + gy * gy) * 1.35); nx, ny = -gx * nz * 1.16, -gy * nz * 1.16
        lit = nx * -.42 + ny * -.74 + nz * .52                                                         # key from the upper left
        tone = .44 + .42 * lit; tone += .10 * (s.noise - .5)                                            # a painter's uneven hand
        tone += .36 * np.exp(-((lit - .90) / .060) ** 2) - .15 * np.exp(-((lit - .34) / .14) ** 2)       # bright crest, darker turn
        tone += .20 * np.clip(ny * .8 + nx * .3 - .45, 0, 1)                                            # warm light from below
        col = ramp(np.clip(tone, .02, 1), GOLD); s.shadow(M, 0, 5, 5, .55 * deep, '1c0610'); s.lay(np.broadcast_to(hexa('4a1804'), s.rgb.shape), out * .95); s.lay(col, M)
        crest = np.clip((lit - .955) / .03, 0, 1) * M * np.clip(s.noise * 1.8 - .35, 0, 1); s.rgb += (1 - s.rgb) * (blur(crest, .35 * s.u) * .75)[..., None]
        return M
    def save(s, name):
        im = np.dstack([s.rgb[..., ::-1] * s.a[..., None] if False else s.rgb[..., ::-1], s.a]); w, h = s.w // SS, s.h // SS
        p = cv2.resize(im, (w, h), interpolation=cv2.INTER_AREA); a = np.maximum(p[..., 3:], 1e-4); p[..., :3] = p[..., :3] / a; cv2.imwrite(f'{OUT}/{name}.png', (np.clip(p, 0, 1) * 255 + .5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9]); print(name, w, h)

def poly(c, pts, r):
    """Closed outline with a radius for every corner."""
    n = len(pts); c.new_path()
    for i in range(n):
        a, b, e = (np.array(pts[k % n][:2], float) for k in (i - 1, i, i + 1)); q = pts[i][2] if len(pts[i]) > 2 else r; la, le = np.linalg.norm(a - b), np.linalg.norm(e - b); q = min(q, la * .49, le * .49); s, t = b + (a - b) / la * q, b + (e - b) / le * q
        (c.move_to if i == 0 else c.line_to)(*s); c.curve_to(*(s + (b - s) * .60), *(t + (b - t) * .60), *t)
    c.close_path()
def open_curve(pts): return lambda c: (c.new_path(), c.move_to(*pts[0]), [c.curve_to(*pts[i], *pts[i + 1], *pts[i + 2]) for i in range(1, len(pts) - 2, 3)])

# ---------------------------------------------------------------- top bar, in the picture's own proportions: 1660 x 530 units
def header():
    k = Canvas(1660, 530, 1320 / 1660)
    panel = [(424, 108, 74), (1322, 108, 74), (1330, 300, 60), (1322, 482, 84), (424, 482, 84), (416, 300, 60)]
    plate = [(592, 34, 26), (1118, 34, 26), (1166, 96, 20), (1118, 164, 26), (592, 164, 26), (544, 96, 20)]
    arch = [(1348, 168, 40), (1390, 112, 60), (1492, 78, 150), (1594, 112, 60), (1636, 168, 40), (1632, 398, 26), (1492, 500, 14), (1352, 398, 26)]
    ring = lambda c: (c.new_path(), c.arc(232, 296, 206, 0, 7))
    P, L, A = (lambda c: poly(c, panel, 60)), (lambda c: poly(c, plate, 24)), (lambda c: poly(c, arch, 30))
    yy, xx = np.mgrid[0:k.h, 0:k.w].astype(np.float32) / k.u
    def silk(path, top, bottom):
        m = k.mask(lambda c: (path(c), c.fill())); t = np.clip((yy - top) / (bottom - top), 0, 1); d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5) / k.u; e = np.exp(-np.maximum(d - 10, 0) / 26)
        col = ramp(t, [(0, 'fdeed6'), (.45, 'fae3c5'), (1, 'f3d0ab')]) * (1 - .20 * e[..., None] * np.array([.55, 1.0, 1.35], np.float32)); col += (.018 * (k.cloud(8, 120) - .5))[..., None]; k.lay(np.clip(col, 0, 1), m); return m
    m0 = silk(P, 108, 482); m1 = silk(A, 80, 500)
    # shade the plate throws on the silk
    lm = k.mask(lambda c: (L(c), c.fill())); k.shadow(lm, 0, 22, 14, .42, '6a2408', inside=m0)
    joints = [open_curve([(372, 166), (388, 128), (404, 116), (436, 112)]), open_curve([(372, 430), (388, 462), (404, 476), (440, 480)]), open_curve([(1304, 126), (1330, 118), (1346, 132), (1352, 160)]), open_curve([(1306, 470), (1330, 462), (1340, 440), (1350, 408)])]
    ties = [open_curve([(470, 108), (512, 108), (524, 112), (552, 96)]), open_curve([(484, 114), (516, 126), (538, 134), (570, 134)]), open_curve([(1240, 108), (1198, 108), (1186, 112), (1158, 96)]), open_curve([(1226, 114), (1194, 126), (1172, 134), (1140, 134)])]
    k.gold([(P, 33), (A, 32), (ties[0], 27), (ties[2], 27), (ties[1], 15), (ties[3], 15)] + [(j, 25) for j in joints])
    # violet plate with its own frame and the two curls that tie it to the panel
    d = cv2.distanceTransform((lm > .5).astype(np.uint8), cv2.DIST_L2, 5) / k.u; t = np.clip((yy - 34) / 130, 0, 1); glow = np.exp(-(((xx - 800) / 380) ** 2 + ((yy - 66) / 34) ** 2)); col = ramp(t, [(0, 'a63bb4'), (.35, '8c2a9f'), (1, '5c1478')]); col = col * (1 - .42 * np.exp(-np.maximum(d - 9, 0) / 11))[..., None]; col += (1 - col) * (glow * .14)[..., None]; k.lay(np.clip(col, 0, 1), lm)
    k.gold([(L, 25)])
    # portrait ring over everything
    rm = k.mask(lambda c: (ring(c), c.fill())); r = np.hypot(xx - 232, yy - 296) / 206; col = ramp(np.clip(.5 + (yy - 296) / 420 + .1 * (xx - 232) / 206, 0, 1), [(0, '4a35b0'), (.5, '2c1f82'), (1, '1c1258')]) * (1 - .35 * np.clip((r - .70) / .30, 0, 1) ** 2)[..., None]; k.lay(col, rm)
    k.gold([(ring, 34)]); k.save('MagicHeader')

# ---------------------------------------------------------------- round buttons, 200 x 200 units
def glass(k, r, stops, hi=.62):
    yy, xx = np.mgrid[0:k.h, 0:k.w].astype(np.float32) / k.u - 100; q = np.hypot(xx, yy) / r; m = k.mask(lambda c: (c.arc(100, 100, r, 0, 7), c.fill())); t = np.clip(.5 + (yy * .80 + xx * .22) / (2 * r), 0, 1); col = ramp(t, stops); col = col * (1 - .52 * np.clip((q - .66) / .34, 0, 1) ** 1.6)[..., None]
    low = np.exp(-(((xx - 10) / (r * .62)) ** 2 + ((yy - r * .60) / (r * .30)) ** 2)) * .30; col += (1 - col) * low[..., None] * np.array([.75, .45, 1], np.float32)
    s1 = np.exp(-(((xx * .80 + yy * .60 + r * .60) / (r * .15)) ** 2)) * np.exp(-(((xx * .60 - yy * .80) / (r * .46)) ** 2)) * (q < .93); col += (1 - col) * (blur(s1.astype(np.float32), 2.5 * k.u) * hi * .9)[..., None]; k.lay(np.clip(col, 0, 1), m); return m
RING = lambda c: (c.new_path(), c.arc(100, 100, 83, 0, 7))
def disc():
    k = Canvas(200, 200, 1.44); glass(k, 83, [(0, '7a4ae0'), (.40, '5226b4'), (1, '2c1178')]); k.gold([(RING, 21)], 2.0, deep=0); k.save('MagicDisc')
def gear():
    k = Canvas(200, 200, 1.44); glass(k, 83, [(0, 'b650cc'), (.40, '8c2aa6'), (1, '531270')], .45)
    def teeth(c):
        c.new_path()
        for i in range(8):
            for d, r in ((-.255, 35), (-.165, 50), (.165, 50), (.255, 35)): a = math.tau * i / 8 + d - math.pi / 2; c.line_to(100 + r * math.cos(a), 100 + r * math.sin(a))
        c.close_path()
    g = k.mask(lambda c: (teeth(c), c.set_line_width(7), c.stroke_preserve(), c.fill())); hole = k.mask(lambda c: (c.arc(100, 100, 18, 0, 7), c.fill())); g = np.clip(g - hole, 0, 1); k.shadow(g, 0, 4, 3, .60, '2a0640'); h = blur(g, 2.2 * k.u) * 7; gy = cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=3) / 8 * k.u; gx = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=3) / 8 * k.u; yy = np.mgrid[0:k.h, 0:k.w][0].astype(np.float32) / k.u
    k.lay(ramp(np.clip(.80 - (yy - 100) / 260 + (gy * .5 + gx * .3) * .45, 0, 1), [(0, '9d86cf'), (.45, 'd6c8f2'), (.75, 'f1eaff'), (1, 'ffffff')]), g); k.gold([(RING, 21)], 2.0, deep=0); k.save('MagicGear')
def badge():
    k = Canvas(200, 200, .64); glass(k, 88, [(0, 'ff6fa6'), (.40, 'ea3a7c'), (1, 'b81458')], .35); rim = k.mask(lambda c: (c.set_line_width(11), c.arc(100, 100, 86, 0, 7), c.stroke())); yy = np.mgrid[0:k.h, 0:k.w][0].astype(np.float32) / k.u; o = k.mask(lambda c: (c.set_line_width(4), c.arc(100, 100, 93.5, 0, 7), c.stroke())); k.lay(np.broadcast_to(hexa('7c0f3c'), k.rgb.shape), o * .8); k.lay(ramp(np.clip((yy - 14) / 172, 0, 1), [(0, 'ffd9e2'), (.5, 'ff9dba'), (1, 'e0658c')]), rim); k.save('MagicBadge')

if __name__ == '__main__': header(); disc(); gear(); badge()
