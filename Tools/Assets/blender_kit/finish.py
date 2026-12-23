"""Grade, outline, trim and size a raw render for the game. Usage: finish.py RAW_DIR OUT_DIR [px] [name …]"""
import sys, glob, os, cv2, numpy as np

def grade(raw, outline=True, sat=1.22, contrast=.55):
    im = raw.astype(np.float32) / 255; c, a = im[..., :3], im[..., 3:]
    s = c * c * (3 - 2 * c); c = c * (1 - contrast) + s * contrast                      # gentle S-curve
    g = c.mean(2, keepdims=True); c = np.clip(g + (c - g) * sat, 0, 1)
    k = max(1.0, raw.shape[1] / 1024); blur = cv2.GaussianBlur(c * a, (0, 0), 1.6 * k); c = np.clip(c + (c - blur / np.maximum(cv2.GaussianBlur(a, (0, 0), 1.6 * k)[..., None], 1e-3)) * .5 * (a > .98), 0, 1)
    if outline:                                                                            # ink line keeps pieces readable at 40 pt
        r = int(7 * k) | 1; d = cv2.GaussianBlur(cv2.dilate(a[..., 0], cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (r, r))), (0, 0), .9 * k)[..., None]
        ink = np.float32([.10, .035, .16]) * .9; o = a + d * .92 * (1 - a); c = (c * a + ink * d * .92 * (1 - a)) / np.maximum(o, 1e-4); a = o
    return (np.dstack([c, a]).clip(0, 1) * 255 + .5).astype(np.uint8)

def sheen(im, strength=.42):
    """Soft window light across the upper half of a glossy button."""
    h, w = im.shape[:2]; m = np.zeros((h, w), np.float32); r = int(h * .135); cv2.rectangle(m, (int(w * .11) + r, int(h * .22)), (int(w * .89) - r, int(h * .22) + 2 * r), 1, -1); [cv2.circle(m, (x, int(h * .22) + r), r, 1, -1) for x in (int(w * .11) + r, int(w * .89) - r)]
    m = cv2.GaussianBlur(m, (0, 0), h * .020); y = np.mgrid[0:h, 0:w][0].astype(np.float32) / h; m *= np.clip(1.25 - (y - .20) / .27, .12, 1); a = (m * strength)[..., None]; o = im.astype(np.float32); o[..., :3] = o[..., :3] * (1 - a) + 255 * a; return o.clip(0, 255).astype(np.uint8)

def fit(im, px, pad=.012, square=True):
    ys, xs = np.where(im[..., 3] > 8); im = im[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; h, w = im.shape[:2]
    if square: s = max(h, w); H = W = int(s * (1 + 2 * pad))
    else: H, W = h, w
    o = np.zeros((H, W, 4), np.uint8); y, x = (H - h) // 2, (W - w) // 2; o[y:y + h, x:x + w] = im
    p = o.astype(np.float32); p[..., :3] *= p[..., 3:] / 255; size = (px, int(round(px * H / W))); p = cv2.resize(p, size, interpolation=cv2.INTER_AREA if px < W else cv2.INTER_CUBIC)
    p[..., :3] /= np.maximum(p[..., 3:], 1) / 255; return p.clip(0, 255).astype(np.uint8)

if __name__ == '__main__':
    raw, out, px = sys.argv[1], sys.argv[2], int(sys.argv[3]); os.makedirs(out, exist_ok=True)
    for f in sorted(glob.glob(raw + '/*.png')):
        n = os.path.basename(f)
        if len(sys.argv) > 4 and n[:-4] not in sys.argv[4:]: continue
        cv2.imwrite(f'{out}/{n}', fit(grade(cv2.imread(f, -1)), px), [cv2.IMWRITE_PNG_COMPRESSION, 9])
