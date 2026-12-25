"""Install the Home bottom menu: python install_dock.py RENDER_DIR ../../../SweetRealms/Assets.xcassets MASTERS_DIR
Bar, crest and plates keep their whole canvas, because HomeDock.swift is measured on it. Icons are trimmed."""
import cv2, os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from finish import grade
from install_level_screens import install, resize
src, cat, masters = sys.argv[1:4]; os.makedirs(masters, exist_ok=True)
def recess(im):
    """Soft shade where the wood meets the rim, as if the rim stood above it."""
    h, w = im.shape[:2]; u = w / 10.24; m = np.zeros((h, w), np.uint8); W, H = 9.47 * u, 1.43 * u; r = H / 2 * .93; x, y = (w - W) / 2, (h - H) / 2
    cv2.rectangle(m, (int(x + r), int(y)), (int(x + W - r), int(y + H)), 255, -1); cv2.rectangle(m, (int(x), int(y + r)), (int(x + W), int(y + H - r)), 255, -1); [cv2.circle(m, (int(a), int(b)), int(r), 255, -1) for a in (x + r, x + W - r) for b in (y + r, y + H - r)]
    d = cv2.distanceTransform(m, cv2.DIST_L2, 5) / u; k = np.where(m > 0, np.exp(-d / .16) * .55, 0); down = np.zeros_like(k); down[int(.05 * u):] = k[:-int(.05 * u)]; k = np.maximum(k * .7, np.where(m > 0, down, 0)); k = cv2.GaussianBlur(k.astype(np.float32), (0, 0), .012 * u)[..., None]
    o = im.astype(np.float32); o[..., :3] = o[..., :3] * (1 - k) + np.float32([20, 6, 30]) * k; return o.clip(0, 255).astype(np.uint8)
for n, px, whole in (('HomeDockBar', 1500, 1), ('HomeDockCrest', 640, 1), ('HomeDockPlate', 420, 1), ('HomeDockPlateMap', 460, 1), ('HomeShop', 320, 0), ('HomePotion', 320, 0), ('HomeChart', 480, 0), ('HomeClipboard', 320, 0), ('HomeBook', 320, 0)):
    im = grade(cv2.imread(f'{src}/{n}.png', -1), outline=False, sat=1.12, contrast=.44)
    if n == 'HomeDockBar': im = recess(im)
    if not whole: a = im[..., 3] > 8; y, x = np.where(a.any(1))[0], np.where(a.any(0))[0]; im = im[y[0]:y[-1] + 1, x[0]:x[-1] + 1]
    cv2.imwrite(f'{masters}/{n}.png', im); install(cat, 'HomeMenu', n, resize(im, min(px, im.shape[1])))
