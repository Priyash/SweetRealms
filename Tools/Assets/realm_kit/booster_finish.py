"""Finishes a native render: straight alpha, richer colour, brighter highlights, a soft light along the upper edge.
   booster_finish.py IN.png OUT.png"""
import cv2, numpy as np, sys
i = cv2.imread(sys.argv[1], -1); S = i.shape[0]; a = i[..., 3:].astype(np.float32) / np.iinfo(i.dtype).max; c = i[..., :3].astype(np.float32) / np.iinfo(i.dtype).max
# Clear glass is sampled by chance, which leaves a fine grain in its transparency. Smooth it, but only inside the glass.
k = max(3, S // 400) | 1; box = np.ones((k * 2 + 1, k * 2 + 1), np.uint8); inside = (cv2.erode((a[..., 0] > .01).astype(np.uint8), box) > 0) & (cv2.blur(a[..., 0], (k, k)) < .97)
inside = cv2.GaussianBlur(cv2.erode(inside.astype(np.float32), np.ones((k, k), np.uint8)), (0, 0), k / 2)[..., None]; p = np.dstack([c * a, a]); q = cv2.GaussianBlur(p, (0, 0), k * 1.2); p = p * (1 - inside) + q * inside; a = p[..., 3:]; c = p[..., :3] / np.maximum(a, 1e-4)
y = (c @ np.float32([.114, .587, .299]))[..., None]
c = np.clip(y + (c - y) * 1.30, 0, 1)                                  # saturation
c = np.clip(c * 1.10, 0, 1); c = c + .28 * (c * c * (3 - 2 * c) - c)     # light and contrast
def wide(m, r): q = cv2.resize(m, (512, 512), interpolation=cv2.INTER_AREA); return cv2.resize(cv2.GaussianBlur(q, (0, 0), r), (S, S), interpolation=cv2.INTER_LINEAR)
hot = np.clip((y[..., 0] - .80) * 4, 0, 1) * a[..., 0]; c = 1 - (1 - c) * (1 - .22 * wide(hot, 9)[..., None])   # glow around highlights
m = a[..., 0]; d = S // 170; up = np.zeros_like(m); up[d:, d:] = m[:-d, :-d]; rim = cv2.GaussianBlur(np.clip(m - up, 0, 1), (0, 0), S / 700) * m   # edge light, upper left
c = 1 - (1 - c) * (1 - .55 * rim[..., None] * np.float32([.80, .95, 1]))
# Colour bleeds under the transparent pixels, so no dark fringe appears when the picture is scaled.
k = 512; small = cv2.resize(np.dstack([c * a, a]), (k, k), interpolation=cv2.INTER_AREA); b = cv2.GaussianBlur(small, (0, 0), 6); fill = cv2.resize(b[..., :3] / np.maximum(b[..., 3:], 1e-4), (S, S)); c = np.where(a > .02, c, fill)
cv2.imwrite(sys.argv[2], (np.dstack([c, a]) * 255 + .5).clip(0, 255).astype(np.uint8))
