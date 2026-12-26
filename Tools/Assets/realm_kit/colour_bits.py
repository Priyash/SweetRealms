"""The colour layer's own pieces, drawn here: candy sprinkle, candy dot, paper curl (white, tinted in the game), soap bubble, rainbow ring."""
import cairocffi as C, cv2, math, json, os, numpy as np
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../SweetRealms/Assets.xcassets/FX')
def save(name, prem):
    a = prem[..., 3:].clip(0, 1); rgb = np.where(a > 1e-3, prem[..., :3] / np.maximum(a, 1e-3), 0).clip(0, 1); d = f'{OUT}/{name}.imageset'; os.makedirs(d, exist_ok=True)
    cv2.imwrite(f'{d}/{name}.png', (np.dstack([rgb, a]) * 255 + .5).astype(np.uint8)); json.dump({'images': [{'filename': f'{name}.png', 'idiom': 'universal'}], 'info': {'author': 'xcode', 'version': 1}}, open(f'{d}/Contents.json', 'w'), indent=2)
def solid(name, w, h, sdf):
    """A rounded solid lit from the upper left. White and grey only: the game multiplies the jewel's colour in."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); s, r = sdf(x - w / 2 + .5, y - h / 2 + .5); a = np.clip(.5 - s, 0, 1); z = np.sqrt(np.clip(1 - np.clip(1 + s / r, 0, 1) ** 2, 0, 1))
    n = np.dstack([-cv2.Sobel(z, cv2.CV_32F, 1, 0, ksize=5) * r / 128, -cv2.Sobel(z, cv2.CV_32F, 0, 1, ksize=5) * r / 128, np.ones_like(z) * .9]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    lit = np.clip(n @ np.float32([-.45, -.62, .64]), 0, 1); spec = np.clip(n @ np.float32([-.32, -.52, .79]), 0, 1) ** 38; v = np.clip(.60 + .42 * lit + spec, 0, 1)[..., None] * np.ones(3, np.float32); save(name, np.dstack([v * a[..., None], a]))
solid('FXSprinkle', 224, 104, lambda x, y: (np.hypot(np.maximum(np.abs(x) - 58, 0), y) - 46, 46.))
solid('FXCandyDot', 160, 160, lambda x, y: (np.hypot(x, y) - 74, 74.))
S = 256; f = C.ImageSurface(C.FORMAT_ARGB32, S, S); c = C.Context(f); N = 60   # a curl of ribbon seen from the side
for i in range(N):
    t0, t1 = i / N, (i + 1.6) / N; P = lambda t: (28 + 200 * t, 128 + 62 * math.sin(t * 3.1 * math.pi)); (x0, y0), (x1, y1) = P(t0), P(min(1, t1)); k = math.cos(t0 * 3.1 * math.pi); v = .66 + .34 * k; h = 26 * (1 - .55 * abs(2 * t0 - 1) ** 3)
    c.set_source_rgba(v, v, v, 1); c.move_to(x0, y0 - h); c.line_to(x1, y1 - h); c.line_to(x1, y1 + h); c.line_to(x0, y0 + h); c.close_path(); c.fill()
save('FXCurl', np.frombuffer(f.get_data(), np.uint8).reshape(S, S, 4).astype(np.float32) / 255)
def hue(h):
    h = (h % 1) * 6; return np.clip(np.stack([np.abs(h - 3) - 1, 2 - np.abs(h - 2), 2 - np.abs(h - 4)], -1), 0, 1)   # r g b
S = 384; y, x = np.mgrid[0:S, 0:S].astype(np.float32); x = (x - S / 2 + .5) / 176; y = (y - S / 2 + .5) / 176; r = np.hypot(x, y); an = np.arctan2(y, x) / (2 * math.pi)   # bubble
rim = np.clip((r - .55) / .45, 0, 1) ** 2.4 * np.clip((1.0 - r) * 60, 0, 1); col = .35 + .65 * hue(an * 1.0 + r * 1.3)[..., ::-1]
shine = np.exp(-(((x + .42) / .20) ** 2 + ((y + .50) / .11) ** 2)) + .5 * np.exp(-(((x - .46) / .10) ** 2 + ((y - .52) / .06) ** 2)); a = np.clip(rim * .95 + shine + .05 * (r < 1), 0, 1); save('FXBubble', np.dstack([np.clip(col * (rim * .95 + .05 * (r < 1))[..., None] + shine[..., None], 0, 1), a]))
S = 1024; y, x = np.mgrid[0:S, 0:S].astype(np.float32); x = (x - S / 2 + .5) / (S / 2); y = (y - S / 2 + .5) / (S / 2); r = np.hypot(x, y); an = np.arctan2(y, x)   # rainbow ring: seven fine bands, brighter where rays cross it
band = np.exp(-((r - .74) / .085) ** 2); line = np.exp(-((r - .82) / .012) ** 2); rays = .72 + .28 * np.cos(an * 14 + 3 * np.sin(an * 3)); inner = np.exp(-((r - .52) / .12) ** 2) * .25
col = .12 + .88 * hue((r - .62) / .30 * .86)[..., ::-1]; light = col * (band * rays * 1.25 + inner * rays)[..., None] + line[..., None] * np.float32([1, .97, .92]) * .9
rng = np.random.default_rng(3)
for i in range(70):
    q, d = rng.uniform(0, 2 * math.pi), rng.normal(.80, .06); px, py, s = d * math.cos(q), d * math.sin(q), rng.uniform(.004, .011); light += np.exp(-((x - px) ** 2 + (y - py) ** 2) / (2 * s * s))[..., None] * 1.1
light = np.clip(light, 0, 1) * np.clip((.985 - r) * 14, 0, 1)[..., None]; save('VFXRainbowRing', np.dstack([light, light.max(2)]))
for k in (1, 2):                                                          # candy splash: a wet star of colour with loose drops, white and grey, tinted in the game
    S = 640; rng = np.random.default_rng(20 + k); y, x = np.mgrid[0:S, 0:S].astype(np.float32); x = (x - S / 2) / (S / 2); y = (y - S / 2) / (S / 2); fld = np.zeros((S, S), np.float32); n = 11 + k
    def blob(cx, cy, r): global fld; fld += np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / (r * r))
    for i in range(26): t = i / 26 * 2 * math.pi; blob(.22 * math.cos(t), .22 * math.sin(t), .115)
    for i in range(n):
        t = (i + rng.uniform(-.25, .25)) / n * 2 * math.pi; L = rng.uniform(.52, .84)
        for j in range(12): u = j / 11; d = .24 + (L - .24) * u; blob(d * math.cos(t), d * math.sin(t), .078 * (1 - .62 * u) + (.040 if j == 11 else 0))
        if i % 2 == k % 2: d = L + rng.uniform(.06, .10); blob(min(.90, d) * math.cos(t), min(.90, d) * math.sin(t), rng.uniform(.030, .046))
    blob(0, 0, .24); a = np.clip((fld - .52) * 26, 0, 1); dt = cv2.distanceTransform((fld > .5).astype(np.uint8), cv2.DIST_L2, 5); q = np.clip(dt / 120, 0, 1); h = cv2.GaussianBlur(np.sqrt(np.clip(1 - (1 - q) ** 2, 0, 1)), (0, 0), 5) * 120
    gx, gy = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=5) / 128, cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=5) / 128; nn = np.dstack([-gx, -gy, np.ones_like(h) * .8]); nn /= np.linalg.norm(nn, axis=2, keepdims=True)
    lit = np.clip(nn @ np.float32([-.45, -.62, .64]), 0, 1); spec = np.clip(nn @ np.float32([-.36, -.56, .745]), 0, 1) ** 26; rim = np.clip(nn @ np.float32([.5, .7, .5]), 0, 1) ** 5
    v = np.clip(.70 + .24 * lit + .55 * spec + .22 * rim, 0, 1)[..., None] * np.ones(3, np.float32); save(f'VFXCandySplash{k}', np.dstack([v * a[..., None], a]))
