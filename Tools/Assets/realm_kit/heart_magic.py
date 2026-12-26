"""Overdrive's own pictures: a heart-shaped wave of light and two faceted heart crystals. Drawn here, no source picture."""
import cairocffi as C, cv2, math, json, os, sys, numpy as np
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../SweetRealms/Assets.xcassets/FX')
def curve(n=240):
    p = [(math.sin(t) ** 3, (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16) for t in (i / n * 2 * math.pi for i in range(n))]
    return p
def canvas(s): f = C.ImageSurface(C.FORMAT_ARGB32, s, s); return f, C.Context(f)
def arr(f): return np.frombuffer(f.get_data(), np.uint8).reshape(f.get_height(), f.get_width(), 4).astype(np.float32) / 255
def trace(c, P): c.move_to(*P[0]); [c.line_to(*q) for q in P[1:]]; c.close_path()
def save(name, prem):
    a = prem[..., 3:].clip(0, 1); rgb = np.where(a > 1e-3, prem[..., :3] / np.maximum(a, 1e-3), 0).clip(0, 1)
    d = f'{OUT}/{name}.imageset'; os.makedirs(d, exist_ok=True)
    cv2.imwrite(f'{d}/{name}.png', np.dstack([rgb, a]) * 255)
    json.dump({'images': [{'filename': f'{name}.png', 'idiom': 'universal'}], 'info': {'author': 'xcode', 'version': 1}}, open(f'{d}/Contents.json', 'w'), indent=2)
def wave(S=1024):
    R = S * .36; P = [(S / 2 + x * R, S / 2 - (y + .08) * R) for x, y in curve()]
    def stroke(w, k=1.0):
        f, c = canvas(S); c.set_line_join(C.LINE_JOIN_ROUND); c.set_source_rgba(1, 1, 1, 1); c.set_line_width(w * S)
        trace(c, [(S / 2 + (x - S / 2) * k, S / 2 + (y - S / 2) * k) for x, y in P]); c.stroke(); return arr(f)[..., 3]
    def soft(m, r): q = cv2.resize(m, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA); return cv2.resize(cv2.GaussianBlur(q, (0, 0), r * S / 4), (S, S), interpolation=cv2.INTER_CUBIC)
    glow = np.zeros((S, S, 3), np.float32)                                   # BGR light
    for m, r, col, k in ((stroke(.050), .045, (.78, .22, 1.0), 1.5), (stroke(.030, .93), .030, (1.0, .35, .62), .75), (stroke(.026), .016, (.45, .52, 1.0), 1.4), (stroke(.012), .006, (.55, .88, 1.0), 1.3), (cv2.GaussianBlur(stroke(.006), (0, 0), 1.2), 0, (.95, 1, 1), 1.0)):
        glow += (soft(m, r) if r else m)[..., None] * np.float32(col) * k
    rng = np.random.default_rng(7); f, c = canvas(S)                         # ribbons that trail inward, and star dust on the line
    for i in range(64):
        j = int(rng.integers(0, 240)); x, y = P[j]; x += rng.normal(0, S * .012); y += rng.normal(0, S * .012); r = S * rng.uniform(.004, .016)
        c.set_source_rgba(1, 1, 1, rng.uniform(.5, 1)); c.move_to(x, y - r)
        for q in range(1, 8): a = -math.pi / 2 + q * math.pi / 4; rr = r if q % 2 == 0 else r * .2; c.line_to(x + rr * math.cos(a), y + rr * math.sin(a))
        c.close_path(); c.fill()
    st = arr(f)[..., 3]; glow += (st + soft(st, .008) * 1.6)[..., None] * np.float32((.72, .92, 1))
    f, c = canvas(S); c.set_line_cap(C.LINE_CAP_ROUND)
    for j in range(0, 240, 5):
        x, y = P[j]; k = .80 + .08 * math.sin(j * .7); c.set_line_width(S * .0035); g = C.LinearGradient(x, y, S / 2 + (x - S / 2) * k, S / 2 + (y - S / 2) * k); g.add_color_stop_rgba(0, 1, 1, 1, .75); g.add_color_stop_rgba(1, 1, 1, 1, 0); c.set_source(g); c.move_to(x, y); c.line_to(S / 2 + (x - S / 2) * k, S / 2 + (y - S / 2) * k); c.stroke()
    ray = cv2.GaussianBlur(arr(f)[..., 3], (0, 0), 1.6); glow += ray[..., None] * np.float32((.85, .55, 1)) * .9
    glow = 1 - np.exp(-1.5 * glow); a = glow.max(2, keepdims=True)
    yy, xx = np.mgrid[0:S, 0:S]; edge = np.minimum.reduce([xx, yy, S - 1 - xx, S - 1 - yy]).astype(np.float32); a = a * np.clip(edge / (S * .06), 0, 1)[..., None]; glow = glow * np.clip(edge / (S * .06), 0, 1)[..., None]
    save('VFXHeartWave', np.dstack([glow, a]))
def gem(name, dark, mid, light, S=256):
    R = S * .43; f, c = canvas(S); P = [(x, -y - .08) for x, y in curve(30)]; I = [(x * .56, y * .56) for x, y in P]; T = lambda p: (S / 2 + p[0] * R, S / 2 + p[1] * R)
    mix = lambda a, b, t: tuple(a[i] + (b[i] - a[i]) * t for i in range(3)); L = np.array([-.55, -.83])
    def shade(t): return mix(dark, mid, t * 2) if t < .5 else mix(mid, light, t * 2 - 1)
    trace(c, [T(p) for p in P]); c.set_source_rgb(*mid); c.fill()
    for i in range(30):                                                       # cut rim: each facet turns its own way to the light
        a, b, d, e = P[i], P[(i + 1) % 30], I[(i + 1) % 30], I[i]; n = np.array([a[0] + b[0], a[1] + b[1]]) / 2; n /= max(1e-3, np.hypot(*n)); t = float(np.clip(.5 + .48 * n @ L + (.10 if i % 2 else -.10), .02, .98))
        trace(c, [T(q) for q in (a, b, d, e)]); c.set_source_rgb(*shade(t)); c.fill_preserve(); c.set_line_width(.6); c.stroke()
    trace(c, [T(p) for p in I]); x0, y0 = T((-.3, -.5)); x1, y1 = T((.3, .5)); g = C.LinearGradient(x0, y0, x1, y1); g.add_color_stop_rgb(0, *mix(mid, light, .85)); g.add_color_stop_rgb(.45, *mid); g.add_color_stop_rgb(1, *mix(dark, mid, .55)); c.set_source(g); c.fill()
    for i in range(0, 30, 3): c.move_to(*T(I[i])); c.line_to(*T((0, .05))); c.set_source_rgba(*light, .22); c.set_line_width(S * .006); c.stroke()
    trace(c, [T(p) for p in curve_in(P, .965)]); c.set_line_width(S * .018); g = C.LinearGradient(0, S * .1, 0, S * .9); g.add_color_stop_rgba(0, 1, 1, 1, .95); g.add_color_stop_rgba(.5, *light, .35); g.add_color_stop_rgba(1, *light, .6); c.set_source(g); c.stroke()
    c.save(); c.translate(*T((-.46, -.52))); c.rotate(-.6); c.scale(S * .10, S * .045); c.arc(0, 0, 1, 0, 7); c.set_source_rgba(1, 1, 1, .9); c.fill(); c.restore()
    save(name, arr(f))
def curve_in(P, k): return [(x * k, y * k) for x, y in P]
wave(); gem('ChunkHeart1', (.48, .0, .22), (1.0, .18, .52), (1.0, .80, .90)); gem('ChunkHeart2', (.62, .28, .0), (1.0, .70, .10), (1.0, .96, .70))
