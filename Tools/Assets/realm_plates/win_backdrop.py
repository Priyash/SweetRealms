"""Night clearing behind Level Complete, one per realm, plus the star halo.
The realm's own painting is thrown far out of focus and lit violet, so the sharp things in front stand out.
python win_backdrop.py PAINTINGS_DIR WinStar.png OUT_DIR"""
import cv2, numpy as np, sys
src, star, out = sys.argv[1:4]; W, H = 780, 1690; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); u, v = xx / W, yy / H
for realm, tint, light in (('Emerald', (.60, .26, .40), (.36, .62, 1.0)), ('Crystal', (.72, .30, .36), (.60, .62, 1.0)), ('Celestial', (.60, .26, .46), (.30, .60, 1.0))):
    im = cv2.imread(f'{src}/WorldPreview{realm}.jpg'); k = max(W / im.shape[1], H / im.shape[0]); im = cv2.resize(im, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); y0 = (im.shape[0] - H) // 2; x0 = (im.shape[1] - W) // 2; im = im[y0:y0 + H, x0:x0 + W].astype(np.float32) / 255
    # a lens blur: bright points open into soft discs
    lum = im ** 2.6; disc = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (47, 47)).astype(np.float32); disc /= disc.sum(); b = cv2.filter2D(lum, -1, disc, borderType=cv2.BORDER_REFLECT) ** (1 / 2.6); b = cv2.GaussianBlur(b, (0, 0), 5)
    g = b.mean(2, keepdims=True); c = (g * .45 + b * .55) * np.float32(tint) * 1.05
    glow = np.exp(-(((u - .5) / .46) ** 2 + ((v - .50) / .24) ** 2))[..., None]; warm = np.exp(-(((u - .5) / .50) ** 2 + ((v - .15) / .17) ** 2))[..., None]; floor = np.exp(-(((u - .5) / .62) ** 2 + ((v - .92) / .16) ** 2))[..., None]
    c = c * (.42 + .50 * glow + .30 * floor) + glow * np.float32((.62, .20, .34)) * .55 + warm * np.float32(light) * .42 + floor * np.float32((.46, .10, .28)) * .30
    c *= (1 - .62 * np.clip(np.abs(u - .5) * 2, 0, 1) ** 2.2)[..., None] * (1 - .35 * np.clip((v - .86) / .14, 0, 1))[..., None]
    g = c.mean(2, keepdims=True); c = np.clip(g + (c - g) * 1.38, 0, 1) * 1.22
    r = np.random.default_rng(7); bok = np.zeros((H, W, 3), np.float32)
    for _ in range(46):
        x, y, s = int(r.uniform(0, W)), int(r.uniform(0, H)), int(r.uniform(6, 26)); col = [(.40, .72, 1), (1, .50, .86), (.95, .42, .60)][r.integers(3)]; m = np.zeros((H, W), np.uint8); cv2.circle(m, (x, y), s, 255, -1, cv2.LINE_AA); cv2.circle(m, (x, y), s, 255, 2, cv2.LINE_AA); bok += (m.astype(np.float32) / 255 * r.uniform(.05, .20))[..., None] * np.float32(col)
    c = c + cv2.GaussianBlur(bok, (0, 0), 1.6); c += r.normal(0, .006, (H, W, 1)); cv2.imwrite(f'{out}/WinBackdrop{realm}.jpg', (np.clip(c, 0, 1) * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 91])
# halo: the star's own outline, white hot at the rim and amber further out
a = cv2.imread(star, -1)[..., 3]; s = 512; pad = np.zeros((s, s), np.uint8); q = cv2.resize(a, (300, 300), interpolation=cv2.INTER_AREA); pad[106:406, 106:406] = q; f = pad.astype(np.float32) / 255
near = np.clip(cv2.GaussianBlur(cv2.dilate(f, np.ones((9, 9))), (0, 0), 5) * 1.15, 0, 1); mid = np.clip(cv2.GaussianBlur(cv2.dilate(f, np.ones((21, 21))), (0, 0), 16), 0, 1); far = cv2.GaussianBlur(f, (0, 0), 46) * 1.5; edge = np.clip(1.25 - np.hypot(*(np.mgrid[0:s, 0:s] - s / 2)) / (s / 2) * 1.25, 0, 1) ** .6
al = np.clip(near * .95 + mid * .62 + far * .75, 0, 1) * edge; w = np.clip(near, 0, 1)[..., None]; col = w * np.float32((190, 240, 255)) + (1 - w) * (mid[..., None] * np.float32((60, 170, 255)) + (1 - mid[..., None]) * np.float32((30, 120, 255)))
cv2.imwrite(f'{out}/WinStarHalo.png', np.dstack([col, al * 255]).clip(0, 255).astype(np.uint8))
