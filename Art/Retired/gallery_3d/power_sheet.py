"""The sheet of power gems and boosters: 4 x 3 pieces of 1024 pixels on slate, 4096 x 3072, without words.
python power_sheet.py DIR_WITH_RENDERS OUT.png     (renders: blender_kit/gallery_icons.py with SIZE=1024)"""
import cv2, math, os, sys, numpy as np
def aura(n=1024):
    """Pure light: rays, two rings, swirling arms, sparks and cut stars. Premultiplied, drawn at size."""
    y, x = np.mgrid[:n, :n].astype(np.float32); x = (x - n / 2) / (n / 2); y = (y - n / 2) / (n / 2); d = np.hypot(x, y) + 1e-6; a = np.arctan2(y, x); g = lambda v, w: np.exp(-(v / w) ** 2); L = np.zeros((n, n, 3), np.float32); add = lambda m, c: L.__iadd__(m[..., None] * np.float32(c[::-1]))
    add(g(d, .34) * .9, (1, .30, .85)); add(g(d, .15) * 1.3, (1, .95, .80)); rays = np.clip(np.cos(a * 12 + .3), 0, 1) ** 14 * .55 + np.clip(np.cos(a * 7 - 1.1), 0, 1) ** 26 * .5; add(rays * np.exp(-d * 2.5) * np.clip((.93 - d) / .25, 0, 1), (1, .60, .14))
    for r, w, c, k in ((.62, .012, (1, .86, .40), 1.3), (.62, .060, (1, .16, .72), .85), (.74, .008, (.62, .56, 1), 1.2), (.74, .045, (.30, .12, 1), .75)): add(g(d - r, w) * k * (.72 + .28 * np.sin(a * 3 + r * 20)), c)
    for i in range(3):   # arms
        s = (a - i * math.tau / 3 - 5.2 * d) % math.tau; s = np.minimum(s, math.tau - s) * d; f = np.clip((d - .16) / .12, 0, 1) * np.clip((.60 - d) / .10, 0, 1); add(g(s, .016) * f * 1.2, (1, .92, .72)); add(g(s, .060) * f * .95, ((1, .10, .85), (.10, .50, 1), (1, .55, .05))[i])
    r = np.random.default_rng(11)
    for i in range(64): q, t = r.uniform(.20, .86), r.uniform(0, math.tau); s = r.uniform(.005, .015); e = np.hypot(x - q * math.cos(t), y - q * math.sin(t)); add(g(e, s) + .45 * g(e, s * 3.4), ((1, .74, .20), (1, .35, .85), (.45, .70, 1))[i % 3])
    for q, t, s in ((.62, -.9, .15), (.62, 1.75, .12), (.74, 2.9, .10), (.74, .35, .11), (.0, 0, .26), (.62, -2.4, .09)): u, v = np.abs(x - q * math.cos(t)), np.abs(y - q * math.sin(t)); add(np.clip(1 - (np.sqrt(u / s) + np.sqrt(v / s)), 0, 1) ** .7 * 1.4 + g(np.hypot(u, v), s * .28) * .5, (1, .98, .92))
    L = 1 - np.exp(-L * 1.7); L *= np.clip((.985 - d) / .06, 0, 1)[..., None]; A = L.max(2); return np.dstack([L, A])
if __name__ == '__main__':
    src, out = sys.argv[1:3]; C = 1024; N = ['Ruby', 'Sapphire', 'Emerald', 'Amethyst', 'BlastRow', 'BlastColumn', 'WrappedBomb', 'RainbowPrism', 'Rocket', 'Hammer', 'Hourglass', 'Aura']; sheet = np.zeros((3 * C, 4 * C, 3), np.float32) + np.float32([.235, .185, .155])
    cv2.imwrite(f'{src}/Aura.png', (lambda q: (np.dstack([q[..., :3] / np.maximum(q[..., 3:], 1e-3), q[..., 3]]).clip(0, 1) * 255).round().astype(np.uint8))(aura()))
    for i, n in enumerate(N):
        s = cv2.imread(f'{src}/{n}.png', -1).astype(np.float32) / 255; s[..., :3] *= s[..., 3:]; ys, xs = np.where(s[..., 3] > .02); s = s[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; k = min(1, 768 / max(s.shape[:2])); s = cv2.resize(s, None, fx=k, fy=k, interpolation=cv2.INTER_AREA) if k < 1 else s
        h, w = s.shape[:2]; y0, x0 = i // 4 * C + (C - h) // 2, i % 4 * C + (C - w) // 2; tile = sheet[i // 4 * C:i // 4 * C + C, i % 4 * C:i % 4 * C + C]
        if n != 'Aura': m = np.zeros((C, C), np.float32); m[(C - h) // 2:(C - h) // 2 + h, (C - w) // 2:(C - w) // 2 + w] = s[..., 3]; m = cv2.resize(cv2.GaussianBlur(cv2.resize(m, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA), (0, 0), 7), (C, C), interpolation=cv2.INTER_LINEAR); tile *= 1 - .55 * np.roll(m, 26, 0)[..., None]
        r = sheet[y0:y0 + h, x0:x0 + w]; r[:] = s[..., :3] + r * (1 - s[..., 3:]) if n != 'Aura' else 1 - (1 - r) * (1 - s[..., :3])
    cv2.imwrite(out, (sheet.clip(0, 1) * 255).round().astype(np.uint8)); print(sheet.shape)
