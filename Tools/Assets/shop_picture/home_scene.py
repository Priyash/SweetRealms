"""The painting behind Home from the owner's picture of 27 December 2026: everything that is a layer of its own in the game (fox,
buttons, flag, balloon, island) is taken out, the sky goes on above it and the lake sinks into the garden below it.
Also writes the water map: red = falling water, green = the lake, blue = the castle's flags.
python3 home_scene.py SCENE2X.png   (the strip y 262...1060 of home-animated.png, restored and doubled)"""
import cv2, numpy as np, sys, os
from scipy import ndimage as nd
R = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../..'); A = R + '/SweetRealms/Assets.xcassets/Realm/'
s = cv2.imread(sys.argv[1]); V0 = 262; H, W = s.shape[:2]; P = lambda l: np.int32([(x * 2, (y - V0) * 2) for x, y in l])
m = np.zeros((H, W), np.uint8)
def rect(x0, y0, x1, y1): cv2.fillPoly(m, [P([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])], 255)
def egg(x0, y0, x1, y1): cv2.ellipse(m, (x0 + x1, y0 + y1 - 2 * V0), (x1 - x0, y1 - y0), 0, 0, 360, 255, -1)
for b in ((12, 268, 196, 424), (8, 420, 178, 566), (8, 566, 178, 700), (832, 200, 1024, 386), (832, 384, 1024, 524), (832, 528, 1024, 672), (832, 668, 1024, 812), (232, 316, 362, 432), (716, 280, 838, 424)): rect(*b)
for b in ((184, 540, 284, 630), (776, 610, 818, 654), (418, 712, 460, 748), (332, 610, 372, 640), (192, 495, 214, 520)): egg(*b)
rect(832, 200, 1024, 812); rect(0, 262, 178, 700); rect(0, 690, 112, 900); rect(486, 262, 560, 292); rect(370, 270, 470, 356); rect(0, 262, 60, 330)
cv2.fillPoly(m, [P([(676, 648), (704, 648), (712, 676), (830, 672), (862, 706), (846, 726), (850, 770), (800, 772), (704, 780), (706, 794), (720, 806), (716, 816), (660, 816), (658, 800), (678, 786), (672, 690)])], 255)
cv2.fillPoly(m, [P([(20, 1062), (20, 860), (100, 850), (108, 800), (62, 710), (80, 694), (170, 716), (214, 632), (238, 632), (290, 680), (360, 690), (392, 740), (436, 790), (500, 812), (500, 860), (470, 890), (516, 930), (516, 962), (650, 984), (650, 1062)])], 255)
rect(742, 884, 1024, 1062); cv2.fillPoly(m, [P([(8, 1062), (8, 690), (150, 700), (208, 628), (300, 640), (380, 672), (450, 716), (470, 760), (486, 800), (520, 860), (520, 1062)])], 255); cv2.fillPoly(m, [P([(648, 640), (716, 640), (866, 664), (872, 800), (800, 786), (728, 800), (724, 824), (650, 824), (650, 796), (664, 780)])], 255)
def heal(i, m):   # small to large: far places first from a small picture, then the edges from the full one
    q = 8; t = cv2.resize(i, None, fx=1 / q, fy=1 / q, interpolation=cv2.INTER_AREA); mt = (cv2.resize(m, (t.shape[1], t.shape[0]), interpolation=cv2.INTER_AREA) > 2).astype(np.uint8); f = cv2.inpaint(t, cv2.dilate(mt, np.ones((3, 3), np.uint8)), 5, cv2.INPAINT_TELEA); f = cv2.resize(cv2.GaussianBlur(f, (0, 0), 1.0), (i.shape[1], i.shape[0]), interpolation=cv2.INTER_CUBIC)
    w = cv2.GaussianBlur(cv2.dilate(m, np.ones((9, 9), np.uint8)).astype(np.float32) / 255, (0, 0), 5)[..., None]; return i * (1 - w) + f * w
o = heal(s, m).astype(np.float32)
# Under the large layers there is no picture to heal from: air, far hills and lake are painted there, in the colours round them.
u, v = np.mgrid[0:H, 0:W][1] / 2., np.mgrid[0:H, 0:W][0] / 2. + V0
def tone(x, y, r=7): p = s[int((y - V0) * 2) - r:int((y - V0) * 2) + r, int(x * 2) - r:int(x * 2) + r].reshape(-1, 3); return np.median(p, 0).astype(np.float32)
def ramp(keys): ys = [k for k, _ in keys]; return np.stack([np.interp(v, ys, [t[q] for _, t in keys]) for q in range(3)], -1).astype(np.float32)
air = ramp([(262, tone(350, 280)), (330, tone(365, 330)), (430, tone(330, 440)), (560, tone(338, 600) * .5 + tone(330, 440) * .5), (700, tone(338, 640))])
rng = np.random.default_rng(8); cloud = sum(cv2.resize(rng.normal(0, 1, (H // q, W // (2 * q))).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC) * k for q, k in ((90, 7), (40, 4), (18, 2)))[..., None]
def hills(o, line, top, foot, seed):
    r = np.random.default_rng(seed); x = np.arange(0, 1025, 16); y = np.interp(x, *zip(*line)) + cv2.GaussianBlur(r.normal(0, 16, len(x)).astype(np.float32)[None], (0, 0), 1.1)[0]; edge = np.interp(u, x, y); w = np.clip((v - edge) / 7, 0, 1)[..., None]; d = np.clip((v - edge) / 190, 0, 1)[..., None]
    grain = cv2.GaussianBlur(r.normal(0, 1, (H, W)).astype(np.float32), (0, 0), sigmaX=5, sigmaY=16); grain = (grain / grain.std())[..., None] * 2.5 * (1 - d); return o * (1 - w) + (top * (1 - d) + foot * d + grain) * w
mist = tone(338, 640); far = hills(air + cloud, [(0, 392), (70, 372), (150, 420), (230, 470), (300, 560), (380, 640), (640, 690), (760, 600), (840, 470), (900, 420), (960, 380), (1024, 400)], mist * .93, mist * 1.02, 4)
far = hills(far, [(0, 520), (90, 500), (170, 545), (240, 610), (330, 690), (700, 690), (800, 640), (880, 560), (960, 530), (1024, 560)], mist * np.float32([.86, .80, .74]), mist * .96, 9)
near = [tone(*p) for p in ((478, 700), (450, 745), (640, 720))]; lake = ramp([(684, tone(560, 700)), (740, tone(470, 742)), (850, tone(900, 868)), (950, tone(700, 960)), (1060, tone(720, 978) * .82)])
wave = cv2.GaussianBlur(rng.normal(0, 1, (H, W)).astype(np.float32), (0, 0), sigmaX=16, sigmaY=1.4); wave = (wave / wave.std())[..., None]; lake = lake + wave * 8 * np.array([1.2, 1, .5]) + np.clip(wave - 1.7, 0, 1) * 60
shore = np.clip((v - 690) / 3, 0, 1)[..., None]; base = far * (1 - shore) + lake * shore
q = cv2.GaussianBlur(cv2.dilate(m, np.ones((7, 7), np.uint8)).astype(np.float32) / 255, (0, 0), 3)[..., None]; big = np.zeros((H, W), np.float32)
for f in ((u < 182) & (v > 330), (u > 712) & (v < 430), (u > 800) & (v > 400), v > 640): big = np.maximum(big, f.astype(np.float32))
big = np.maximum(cv2.GaussianBlur(big, (0, 0), 16), (v > 640).astype(np.float32))[..., None]; o = o * (1 - q * big) + base * q * big
# on the canvas: 783 x 1700 units, 1321 x 2868 points; one point of the picture is one and a half
CW, CH = 1321, 2868; M = np.float32([[.75, 0, 660.5 - 512 * 1.5], [0, .75, V0 * 1.5 + 254.7]]); c = cv2.warpAffine(o, M, (CW, CH), flags=cv2.INTER_AREA, borderMode=cv2.BORDER_REPLICATE)
yy = np.arange(CH)[:, None, None].astype(np.float32); top, foot = V0 * 1.5 + 254.7, 1000 * 1.5 + 254.7
sky = cv2.imread(sys.argv[2]).astype(np.float32); sky = cv2.GaussianBlur(cv2.resize(sky, (CW, CH)), (0, 0), 9); seam = c[int(top) + 40:int(top) + 90].mean(0); seam = cv2.GaussianBlur(seam[None], (0, 0), 420)[0]; mean = sky[int(top) - 30:int(top) + 30].mean((0, 1)); k = np.clip(yy / top, 0, 1) ** 1.6
sky = np.repeat(sky.mean(1, keepdims=True), CW, 1); seam = seam * 0 + seam.mean(0); above = sky + (seam[None] - mean) * k; t = np.clip((yy - (top + 12)) / 90, 0, 1); t = t * t * (3 - 2 * t); c = above * (1 - t) + c * t
line = cv2.GaussianBlur(c[int(foot) - 90:int(foot) - 10].mean(0)[None], (0, 0), 330)[0]; deep = np.array([64, 24, 42.]); u = np.clip((yy - (foot - 60)) / 620, 0, 1); below = line[None] * (1 - u) ** 1.4 + deep * (1 - (1 - u) ** 1.4)
rng = np.random.default_rng(3); n = sum(cv2.resize(rng.normal(0, 1, (CH // q, CW // (q * 3))).astype(np.float32), (CW, CH), interpolation=cv2.INTER_CUBIC) * a for q, a in ((60, 5), (24, 3))); below = below + n[..., None] * (1 - u) * np.array([1.2, 1, .8])
t = np.clip((yy - (foot - 170)) / 190, 0, 1); t = t * t * (3 - 2 * t); c = c * (1 - t) + below * t; c = c + rng.normal(0, 1.1, c.shape[:2])[..., None]; c = c.clip(0, 255).astype(np.uint8)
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
