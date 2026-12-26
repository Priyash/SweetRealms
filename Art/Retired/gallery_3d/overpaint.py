"""Paints over the 3D render of gallery_scene.py, the way casual game art is finished: smooth tones, richer colour, a coloured
line around every petal and leaf, light along its upper left edge and depth along its lower right one.
python overpaint.py RENDER.png OUT.png      (RENDER_who.png must lie beside it)
For a single piece add the number of pixels in a hundredth of a page unit: python overpaint.py Ruby.png out.png 3.4"""
import cv2, sys, numpy as np
src, out = sys.argv[1:3]; im = cv2.imread(src, -1).astype(np.float32) / 255; who = cv2.imread(src.replace('.png', '_who.png'), -1).astype(np.float32) / 65535; H, W = im.shape[:2]; k = float(sys.argv[3]) if len(sys.argv) > 3 else W / 1000
a = im[..., 3]; c = im[..., :3]; ident, nx, ny = who[..., 2], who[..., 1] * 2 - 1, who[..., 0] * 2 - 1; ident = np.where(who[..., 3] > .5, ident + .05, 0); blur = lambda q, s: cv2.GaussianBlur(q, (0, 0), max(.3, s * k))
# smooth tones inside, sharp borders kept
f = c.copy()
for _ in range(2): f = cv2.bilateralFilter(f, 0, .055, 2.2 * k)
c = f * .78 + c * .22
# borders between things, and which side of a border a pixel is on
def step(dx, dy): return (np.abs(np.roll(ident, (round(dy), round(dx)), (0, 1)) - ident) > .0012).astype(np.float32)
r = max(1, .62 * k); line = np.maximum.reduce([step(r, 0), step(-r, 0), step(0, r), step(0, -r)]); crease = np.clip((np.abs(cv2.Sobel(nx, cv2.CV_32F, 1, 0, ksize=3)) + np.abs(cv2.Sobel(ny, cv2.CV_32F, 0, 1, ksize=3)) - 2.2) / 2.5, 0, 1); line = blur(np.maximum(line, crease * .22), .36)
d = 2.6 * k; lit = blur(np.maximum(step(d, d), step(d * 1.3, d * .4)) * (1 - np.maximum(step(-d, -d), 0)), .7); low = blur(np.maximum(step(-d * 1.6, -d * 1.6), step(-d * .5, -d * 2)), 1.5)
paper = blur((np.abs(ident - ident[int(800 * k), W // 2]) < .0012).astype(np.float32), .5) if len(sys.argv) < 4 else np.zeros_like(a); lit *= 1 - paper; low *= 1 - paper
# deep edge, light edge
grey = c @ np.float32([.114, .587, .299]); sat = lambda q, s: (q.mean(2, keepdims=True) + (q - q.mean(2, keepdims=True)) * s)
c = c * (1 - .34 * low[..., None]) + (c * np.float32([.62, .30, .48])) * (.34 * low[..., None])
glow = np.clip(c * 1.25 + np.float32([.20, .24, .28]), 0, 1); c = c + (glow - c) * (.55 * lit * np.clip(.25 + 1.2 * grey, 0, 1))[..., None]
# light from above over every form, colour kept in the shadows
top = np.clip(ny * .55 - nx * .35, -1, 1) * (1 - paper) * (who[..., 3] > .5); c = c * (1 + .13 * top[..., None]); c = np.clip(c, 0, 1)
p3 = paper[..., None]; rich = np.clip(sat(c, 1.07), 0, 1); rich = np.clip(rich + (rich - .5) * .10 * (1 - np.abs(rich * 2 - 1)) + rich * (1 - rich) * .16, 0, 1); c = rich * (1 - p3) + c * p3
# the line itself: a dark tone of the colour it borders
ink = np.clip(sat(blur(c, 1.2), 1.35), 0, 1) ** 1.7 * np.float32([.42, .26, .38]); g = (.56 * line * (1 - .72 * paper * (1 - line)))[..., None]; c = c * (1 - g) + ink * g
edge = np.clip(1 - cv2.erode((a > .5).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * round(1.1 * k) + 1,) * 2)), 0, 1).astype(np.float32); edge = blur(edge, .4)[..., None] * .82; c = c * (1 - edge) + np.clip(sat(c, 1.2), 0, 1) ** 1.6 * np.float32([.34, .20, .32]) * edge
# a little bloom where it shines
hi = np.clip(c - .86, 0, 1) * 4 * a[..., None] * (1 - p3); c = np.clip(c + cv2.GaussianBlur(hi, (0, 0), 3.2 * k) * .30, 0, 1)
cv2.imwrite(out, (np.dstack([c, a]).clip(0, 1) * 255 + .5).astype(np.uint8))
