"""The painting behind Home: the owner's picture of 27 December 2026 without the things that are layers of their own in the game (home_mask.py,
home_fill.py), the sky carried on above it and the lake sinking into the garden below it.
Also writes the water map: red = falling water, green = the lake, blue = the castle's flags.
python3 home_scene.py CLEAN2X.png   (y 90...1050 of the picture, filled and doubled)"""
import cv2, numpy as np, sys, os
from scipy import ndimage as nd
R = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../..'); A = R + '/SweetRealms/Assets.xcassets/Realm/'
s = cv2.imread(sys.argv[1]).astype(np.float32); V0 = 90
# on the canvas: 783 x 1700 units, 1321 x 2868 points; one point of the picture is one and a half
CW, CH = 1321, 2868; M = np.float32([[.75, 0, 660.5 - 512 * 1.5], [0, .75, V0 * 1.5 + 254.7]]); c = cv2.warpAffine(s, M, (CW, CH), flags=cv2.INTER_AREA, borderMode=cv2.BORDER_REPLICATE)
yy = np.arange(CH)[:, None, None].astype(np.float32); top, foot = V0 * 1.5 + 254.7, 1040 * 1.5 + 254.7; rng = np.random.default_rng(3); ease = lambda t: (lambda t: t * t * (3 - 2 * t))(np.clip(t, 0, 1))
line = cv2.GaussianBlur(c[int(top) + 30:int(top) + 120].mean(0)[None], (0, 0), 260)[0]; above = line[None] * (.80 + .20 * np.clip(yy / (top + 80), 0, 1)); c = c * ease((yy - top - 4) / 150) + above * (1 - ease((yy - top - 4) / 150))
line = cv2.GaussianBlur(c[int(foot) - 120:int(foot) - 20].mean(0)[None], (0, 0), 330)[0]; deep = np.array([64, 24, 42.]); u = np.clip((yy - (foot - 60)) / 620, 0, 1); below = line[None] * (1 - u) ** 1.4 + deep * (1 - (1 - u) ** 1.4)
n = sum(cv2.resize(rng.normal(0, 1, (CH // q, CW // (q * 3))).astype(np.float32), (CW, CH), interpolation=cv2.INTER_CUBIC) * a for q, a in ((60, 5), (24, 3))); below = below + n[..., None] * (1 - u) * np.array([1.2, 1, .8])
t = ease((yy - (foot - 230)) / 220); c = c * (1 - t) + below * t; c = (c + rng.normal(0, 1.1, c.shape[:2])[..., None]).clip(0, 255).astype(np.uint8)
cv2.imwrite(A + 'HomeScene.imageset/HomeScene.jpg', c, [cv2.IMWRITE_JPEG_QUALITY, 93])
# --- the water map
FLAGS = ((567, 290, 594, 312), (515, 333, 545, 352), (470, 356, 496, 376), (408, 388, 434, 404), (689, 384, 718, 402))   # where each cloth hangs, from its pole on
h = cv2.cvtColor(c, cv2.COLOR_BGR2HSV); Y, X = np.mgrid[0:CH, 0:CW]; u, v = (X - 660.5) / 1.5 + 512, (Y - 254.7) / 1.5; box = lambda x0, y0, x1, y1: (u > x0) & (u < x1) & (v > y0) & (v < y1)
blue = (h[..., 0] > 84) & (h[..., 0] < 112) & (h[..., 1] > 50) & (h[..., 2] > 120)
falls = blue & (box(232, 466, 326, 560) | box(352, 508, 430, 600) | box(404, 568, 474, 690) | box(590, 524, 652, 640) | box(690, 522, 732, 590) | box(726, 596, 778, 676) | box(776, 792, 818, 836)); falls = nd.binary_closing(nd.binary_opening(falls, iterations=2), iterations=6)
lake = (h[..., 0] > 84) & (h[..., 0] < 125) & (h[..., 1] > 60) & (v > 684) & (v < 1075); lake &= ~nd.binary_dilation(falls, iterations=4); lake = nd.binary_opening(nd.binary_closing(lake, iterations=4), iterations=6)
flag = np.zeros((CH, CW), np.float32)
for x0, y0, x1, y1 in FLAGS: flag = np.maximum(flag, (box(x0, y0, x1, y1) * np.clip((u - x0) / (x1 - x0), 0, 1)).astype(np.float32))
w = np.dstack([flag * 255, lake * 255., falls * 255.]).astype(np.float32); w[..., 1:] = cv2.GaussianBlur(w[..., 1:], (0, 0), 5); w[..., 0] = cv2.GaussianBlur(w[..., 0], (0, 0), 2); w[..., 1] *= np.clip((1050 - v) / 130, 0, 1).astype(np.float32); cv2.imwrite(A + 'HomeWater.imageset/HomeWater.png', cv2.resize(w, (660, 1434), interpolation=cv2.INTER_AREA).clip(0, 255).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
