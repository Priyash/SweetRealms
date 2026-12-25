"""Behind the play screen: each realm's own painting at dusk and out of focus, and the soft lights that move over it.
python play_scene.py SweetRealms/Assets.xcassets"""
import sys, os, json, math, random, cv2, numpy as np, cairocffi as cairo
CAT = sys.argv[1]
hexa = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))

def put(group, name, im, jpg=False):
    d = f'{CAT}/{group}/{name}.imageset'; os.makedirs(d, exist_ok=True); f = name + ('.jpg' if jpg else '.png')
    cv2.imwrite(f'{d}/{f}', im, [cv2.IMWRITE_JPEG_QUALITY, 92] if jpg else [cv2.IMWRITE_PNG_COMPRESSION, 9]); json.dump({"images": [{"filename": f, "idiom": "universal"}], "info": {"author": "xcode", "version": 1}}, open(d + '/Contents.json', 'w'), indent=2); print(name, im.shape)
def surface(n): s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n, n); return s, cairo.Context(s)
def pixels(s, n):
    s.flush(); a = np.frombuffer(s.get_data(), np.uint8).reshape(n, n, 4).astype(np.float32); k = np.maximum(a[..., 3:], 1) / 255; o = a.copy(); o[..., :3] /= k; return (o + .5).clip(0, 255).astype(np.uint8)
def rr(c, x, y, w, h, r):
    c.new_path(); c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi); c.arc(x + w - r, y + r, r, 1.5 * math.pi, 2 * math.pi); c.arc(x + w - r, y + h - r, r, 0, .5 * math.pi); c.arc(x + r, y + h - r, r, .5 * math.pi, math.pi); c.close_path()

# ---------------------------------------------------------------- the realm, out of focus
REALM = dict(Emerald=(440 / 760, 1345, 235, -190, 834, -30), Crystal=(440 / 707, 1136.8, 383.6, -226.8, 907.2, -86), Celestial=(440 / 705.6, 1136.8, 278.6, -162.4, 756, -86))
LIGHT = dict(Emerald=((.62, .95, .70), (1, .84, .46), (1, .62, .86)), Crystal=((.80, .62, 1), (1, .56, .90), (.56, .84, 1)), Celestial=((1, .84, .50), (1, .62, .78), (.80, .70, 1)))
def asset(n): import glob; return cv2.imread([f for f in glob.glob(f'{CAT}/World/{n}.imageset/*') if not f.endswith('json')][0], -1)
def dream(realm, W=1320, H=2868):
    s, src, lt, ft, fh, oy = REALM[realm]; pt = 3.0; w, h = W / pt, H / pt; top = (src - ft) * s; k = max(w / 440, h / (top - 84)) * 1.04; land = (src - lt) * s; fc = top - fh * s / 2; out = np.zeros((H, W, 3), np.uint8)
    def lay(im, cx, y_top, ww, hh):
        x0, y0 = (cx - ww / 2) * pt, y_top * pt; M = np.float32([[ww * pt / im.shape[1], 0, x0], [0, hh * pt / im.shape[0], y0]]); q = cv2.warpAffine(im, M, (W, H), flags=cv2.INTER_AREA, borderMode=cv2.BORDER_CONSTANT)
        if im.shape[2] == 3: a = cv2.warpAffine(np.full(im.shape[:2], 255, np.uint8), M, (W, H))
        else: a = q[..., 3]
        a = (a.astype(np.float32) / 255)[..., None]; out[:] = (out * (1 - a) + q[..., :3] * a).astype(np.uint8)
    Y = lambda y: h - oy - y * k
    lay(asset(f'World{realm}Far'), w / 2, Y(fc + fh * s * .54), 475.2 * k, fh * s * 1.08 * k); lay(asset(f'World{realm}Land'), w / 2, Y(land), 457.6 * k, land * k)
    q = 4; sm = cv2.resize(out, (W // q, H // q), interpolation=cv2.INTER_AREA).astype(np.float32) / 255; g = sm.mean(2, keepdims=True); sm = np.clip(g + (sm - g) * 1.22, 0, 1)
    soft = cv2.GaussianBlur(sm, (0, 0), 3.2); bloom = cv2.GaussianBlur(np.clip(sm - .52, 0, 1) * 2.0, (0, 0), 17); im = soft + (1 - soft) * np.clip(bloom, 0, 1) * .62
    hh, ww = im.shape[:2]; yy, xx = np.mgrid[0:hh, 0:ww].astype(np.float32); yy /= hh; xx = xx / ww - .5
    dusk = np.array(hexa('4a2a78')[::-1], np.float32); rose = np.array(hexa('ff8fd2')[::-1], np.float32); warm = np.array(LIGHT[realm][1][::-1], np.float32)
    v = np.clip(.62 - yy * 2.6, 0, .55) + np.clip((yy - .86) * 2.2, 0, .30) + np.clip(np.abs(xx) * 1.0 - .22, 0, .3) * .7; im = im * (1 - v[..., None]) + im * dusk * 1.5 * v[..., None]
    glow = np.exp(-((xx / .42) ** 2 + ((yy - .80) / .13) ** 2)) * .22; im = im + (1 - im) * glow[..., None] * rose; halo = np.exp(-((xx / .60) ** 2 + ((yy - .30) / .12) ** 2)) * .20; im = im + (1 - im) * halo[..., None] * warm
    night = np.array(hexa('1c1440')[::-1], np.float32); m = im.mean(2, keepdims=True); im = (m + (im - m) * 1.30) * .62 * np.array([1.12, .82, .96], np.float32) + night * .26      # dusk
    low = np.exp(-((xx / .34) ** 2 + ((yy - .82) / .10) ** 2)) * .30; im = im + (1 - im) * low[..., None] * np.array(hexa('ff6fae')[::-1], np.float32)
    rnd = random.Random(realm); b = np.zeros_like(im)                                       # bokeh: discs with a brighter rim, as a lens draws them
    for _ in range(46):
        r = rnd.choice((5, 7, 9, 12, 16, 22)) * rnd.uniform(.8, 1.2); x, y = rnd.uniform(0, ww), rnd.choice((rnd.uniform(.02, .32), rnd.uniform(.70, .98), rnd.uniform(0, 1))) * hh; d = np.hypot((xx + .5) * ww - x, yy * hh - y); a = np.clip(r - d, 0, 1.6) / 1.6 * (.45 + .55 * np.clip(d / r, 0, 1) ** 4); b += a[..., None] * np.array(LIGHT[realm][rnd.randrange(3)][::-1], np.float32) * rnd.uniform(.07, .24)
    im = im + (1 - im) * np.clip(b, 0, .8)
    for i in range(3):                                                                      # shafts of light from the upper left
        x0, a0, w0 = -.48 + .26 * i, .34 + .07 * i, .11 + .035 * i; d = (xx - x0) - (yy + .06) * math.tan(a0) * hh / ww; s = np.exp(-(d / (w0 * (.55 + .7 * yy))) ** 2) * np.clip(1.05 - yy * 1.15, 0, 1) * .17; im = im + (1 - im) * s[..., None] * np.array(LIGHT[realm][i][::-1], np.float32)
    ax, ay = np.abs(xx) / .47, np.abs(yy - .497) / (.47 * ww / hh); box = np.clip(1 - np.maximum(ax, ay), 0, 1); halo = cv2.GaussianBlur((np.maximum(ax, ay) < 1).astype(np.float32), (0, 0), 17); im = im + (1 - im) * (halo * .30)[..., None] * np.array(hexa('d86cff')[::-1], np.float32)
    cast = cv2.GaussianBlur(np.roll((np.maximum(ax, ay) < .97).astype(np.float32), 9, 0), (0, 0), 7) * .55; im = im * (1 - cast[..., None]) + cast[..., None] * np.array(hexa('1a0830')[::-1], np.float32)
    big = cv2.resize(im, (W // 2, H // 2), interpolation=cv2.INTER_CUBIC); big += np.random.default_rng(1).normal(0, .004, big.shape[:2])[..., None]; big = (big * 255 + .5).clip(0, 255).astype(np.uint8); put('Play', f'Dream{realm}', big, True)

if __name__ == '__main__':
    [dream(r) for r in REALM]
    n = 256; yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) - n / 2 + .5; d = np.hypot(xx, yy) / (n / 2 - 6); a = np.clip((1 - d) * 22, 0, 1) * (.42 + .58 * np.clip(d, 0, 1) ** 5); put('Play', 'BokehDisc', np.dstack([np.full((n, n, 3), 255, np.uint8), (cv2.GaussianBlur(a, (0, 0), 1.6) * 255).astype(np.uint8)]))
