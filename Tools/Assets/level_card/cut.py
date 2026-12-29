"""Takes the parts of the owner's level card apart: python3 cut.py PICTURE OUT_FOLDER
The words, numbers, pieces and characters are live in the game, so they are taken out of the painting here."""
import sys, os, numpy as np, cv2
from scipy.sparse import coo_matrix
from scipy.sparse.linalg import spsolve
src, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True)
P = cv2.imread(src, -1).astype(np.float32); H, W = P.shape[:2]; AXIS = 541
P[..., 3] = np.where(P[..., 3] > 245, 255, P[..., 3])

def poly(points):
    m = np.zeros((H * 4, W * 4), np.uint8); cv2.fillPoly(m, [np.int32(np.array(points, float) * 4)], 255, cv2.LINE_AA)
    return cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255

def smooth(img, hole, rim=None):
    """Fills a hole from its rim, as smooth as a soap film. Colours outside `rim` do not bleed in."""
    ys, xs = np.where(hole); n = len(ys); at = -np.ones(hole.shape, int); at[ys, xs] = np.arange(n)
    r, c, v, b = [], [], [], np.zeros((n, 3)); d = np.zeros(n)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        y, x = ys + dy, xs + dx; ok = (y >= 0) & (y < hole.shape[0]) & (x >= 0) & (x < hole.shape[1])
        if rim is not None: k = np.where(ok)[0]; ok[k] = rim[y[k], x[k]] | hole[y[k], x[k]]
        d += ok
        i = np.where(ok)[0]; j = at[y[i], x[i]]; ins = j >= 0
        r += list(i[ins]); c += list(j[ins]); v += [-1.0] * ins.sum(); np.add.at(b, i[~ins], img[y[i][~ins], x[i][~ins], :3])
    A = coo_matrix((np.r_[v, d], (np.r_[r, np.arange(n)], np.r_[c, np.arange(n)])), shape=(n, n)).tocsr()
    res = img.copy(); res[ys, xs, :3] = np.stack([spsolve(A, b[:, k]) for k in range(3)], 1); return res

def mirrored(img, axis, half, y0, y1):
    """The clean left half and its reflection. `axis` is the middle column."""
    left = img[y0:y1, axis - half:axis + 1]; return np.concatenate([left, left[:, -2::-1]], 1)

def letters(img, box, floor=150, grow=9):
    m = np.zeros((H, W), np.uint8); x0, y0, x1, y1 = box; m[y0:y1, x0:x1] = (img[y0:y1, x0:x1, :3].min(2) > floor)
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)); return cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (grow, grow))) > 0

def metal(img, box, bridge=0):
    """Gold and everything it encloses."""
    x0, y0, x1, y1 = box; c = img[y0:y1, x0:x1]; m = ((c[..., 2] - c[..., 0] > 26) & (c[..., 1] - c[..., 0] > -8)).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    if bridge: m = cv2.morphologyEx(cv2.copyMakeBorder(m, 9, 9, 9, 9, cv2.BORDER_CONSTANT), cv2.MORPH_CLOSE, np.ones((bridge, bridge), np.uint8))[9:-9, 9:-9]
    f = np.zeros((H, W), np.uint8); cs, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    big = max(cs, key=cv2.contourArea); cv2.drawContours(f, [big + np.array([x0, y0])], -1, 255, -1)
    f = cv2.morphologyEx(f, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7))); return cv2.GaussianBlur(cv2.erode(f, np.ones((3, 3), np.uint8)), (0, 0), 0.8)

def save(name, img): cv2.imwrite(f'{out}/{name}.png', np.clip(img, 0, 255).astype(np.uint8)); print(name, img.shape[1], img.shape[0])

# The frame. Its left half is clean; the right half carries the close button, so the left one is reflected.
F = P.copy()
TOP = [(541, 223), (505, 266), (494, 258), (470, 264), (446, 279), (400, 283), (370, 287), (335, 293), (300, 299), (286, 299), (274, 291), (256, 287), (238, 289), (222, 297), (207, 309), (180, 310), (150, 316), (118, 330), (60, 380)]
keep = poly(TOP + [(0, 420), (0, H), (AXIS + 4, H), (AXIS + 4, 223)]); F[..., 3] *= keep
toes = np.zeros((H, W), np.uint8)
for x0, y0, x1, y1 in ((262, 280, 318, 300), (322, 284, 402, 299), (440, 262, 508, 278)): toes[y0:y1, x0:x1] = 1
bad = (toes > 0) & ((F[..., 0] > 95) | (F[..., 1] < F[..., 2] * 0.50) | (F[..., 2] < 120)); 
rgb = cv2.inpaint(np.clip(F[..., :3], 0, 255).astype(np.uint8), cv2.dilate(bad.astype(np.uint8), np.ones((3, 3), np.uint8)), 4, cv2.INPAINT_TELEA).astype(np.float32); F[..., :3] = np.where((toes > 0)[..., None], rgb, F[..., :3])
hole = poly([(298, 470), (330, 455), (470, 455), (500, 446), (520, 445), (532, 443), (541, 447), (546, 447), (546, 1309), (541, 1309), (522, 1331), (505, 1352), (496, 1358), (482, 1350), (465, 1345), (450, 1346), (435, 1352), (420, 1346), (264, 1345), (258, 1325), (246, 1300), (232, 1272), (180, 1180), (172, 1130), (172, 880), (145, 872), (145, 758), (172, 754), (215, 740), (215, 590), (290, 590)]) > 0.5
hole |= poly([(134, 1236), (146, 1208), (156, 1212), (152, 1236)]) > 0.5
Q = np.concatenate([F[:, :AXIS + 1], F[:, AXIS - 1::-1]], 1)[:, :W]; hole = np.concatenate([hole[:, :AXIS + 1], hole[:, AXIS - 1::-1]], 1)[:, :W]
violet = (Q[..., 0] > Q[..., 1] * 1.6) & (Q[..., 0] > Q[..., 2] * 1.05) & (Q[..., 2] < 150)
Q = smooth(Q, hole, violet)
# The name plate without its name: the quilt stays at both ends.
plate = poly([(362, 300), (720, 300), (720, 416), (362, 416)])[:, :Q.shape[1]] > 0.5
gold = lambda q: cv2.dilate(cv2.morphologyEx(((q[..., 1] > q[..., 2] * 0.42) & (q[..., 2] > q[..., 0] * 0.95)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)), np.ones((5, 5), np.uint8)) > 0
rim = gold(Q); rim[312:406, 362:720] = False; diamond = poly([(541, 200), (572, 268), (541, 316), (510, 268)])[:, :Q.shape[1]] > 0.02; low = poly([(541, 398), (572, 426), (541, 454), (510, 426)])[:, :Q.shape[1]] > 0.02; rim |= diamond | low
Q = smooth(Q, plate & ~rim, ~rim & (Q[..., 0] > Q[..., 1] * 1.6))
save('frame', Q[218:1440, AXIS - 506:AXIS + 507])

# The ribbon with the news, by its outline: its violet is that of the card behind it.
g = ((P[..., 2] - P[..., 0] > 40) & (P[..., 1] > P[..., 0])).astype(np.uint8); edge = {}
for x in range(250, 545, 6):
    ys = np.where(g[760:790, x])[0]; zs = np.where(g[828:856, x])[0]
    if len(ys) and len(zs): edge[x] = (760 + ys.min(), 828 + zs.max() + 1)
line = [(192, 782), (194, 776), (200, 771), (210, 767.5), (222, 766.5), (235, 767)] + [(x, v[0]) for x, v in edge.items()] + [(545, list(edge.values())[-1][0]), (545, list(edge.values())[-1][1])] + [(x, v[1]) for x, v in reversed(edge.items())]
line += [(239, 845), (241, 855), (236, 861), (225, 865), (213, 865.5), (200, 864), (185, 860), (170, 858.5), (160, 861), (154.5, 863), (155, 855), (157, 845), (165, 832), (178, 824), (168, 812), (155, 800), (148.5, 793), (152, 789.5), (163, 788), (175, 789), (188, 793), (195, 795)]
R = P.copy(); xs = np.arange(250, 547); top = np.interp(xs, list(edge), [v[0] for v in edge.values()]) + 9.5; low = np.interp(xs, list(edge), [v[1] for v in edge.values()]) - 13
column = cv2.GaussianBlur(P[int(top[0]):int(low[0]) + 1, 247:253, :3].mean(1, keepdims=True), (1, 5), 0)[:, 0]
for x, a, b in zip(xs, top, low):   # the violet beside the first letter goes on behind the words
    ys = np.arange(int(np.ceil(a)), int(b) + 1); u = (ys - a) / (b - a) * (len(column) - 1); new = np.stack([np.interp(u, np.arange(len(column)), column[:, k]) for k in range(3)], 1)
    w = min(1, (x - 249) / 8); R[ys, x, :3] = R[ys, x, :3] * (1 - w) + new * w
R[..., 3] = poly(line) * 255; save('ribbon', mirrored(R, 543, 397, 762, 870))
# A ring for a power gem. Its left half is free of the badge.
c = 543; yy, xx = np.mgrid[0:H, 0:W]
G = P.copy(); oval = np.clip((1 - np.hypot((xx - c) / 103.8, (yy - 975.3) / 98.2)) * 100 + 0.5, 0, 1); gem = poly([(543, 860.5), (565.5, 883), (543, 906), (520.5, 883)])
G[..., 3] = np.maximum(oval, gem) * 255; clean = mirrored(G, c, 112, 850, 1085)
hy, hx = np.mgrid[0:clean.shape[0], 0:clean.shape[1]]; g = clean.copy(); jewel = poly([(543, 859), (567, 883), (543, 908), (519, 883)])[850:1085, c - 112:c + 113] > 0.01; hole = (np.hypot((hx - 112) / 82, (hy - 125.3) / 77) < 1) & ~jewel; g = smooth(g, hole, (g[..., 0] > g[..., 2] * 1.05) & ~jewel)
glow = np.clip(1 - np.hypot(hx - 112, hy - 112) / 84, 0, 1)[..., None] * hole[..., None]; g[..., :3] += glow * np.array([70, 22, 46]); save('ring', g)
# The plate under a gift, the badges, and the button.
T = P.copy(); T[..., 3] = metal(P, (190, 1064, 252, 1130), 7); left = T[1064:1130, 193:236]; tag = np.concatenate([left, np.repeat(left[:, -1:], 116, 1), left[:, ::-1]], 1)
full = np.zeros(tag.shape[:2], np.uint8); cs, _ = cv2.findContours((tag[..., 3] > 90).astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); cv2.drawContours(full, [max(cs, key=cv2.contourArea)], -1, 255, -1)
tag[..., 3] = np.maximum(tag[..., 3], cv2.erode(full, np.ones((3, 3), np.uint8))); save('plate', tag)
for name, x, y, r in (('check', 358, 1041.5, 34.5), ('add', 609, 1040, 34.5)):
    b = P[1000:1084, int(x) - 42:int(x) + 42].copy(); by, bx = np.mgrid[0:84, 0:84]; b[..., 3] = np.clip(r - np.hypot(bx - 42 - (x - int(x)), by - (y - 1000)) + 0.5, 0, 1) * 255; save(name, b)
B = P.copy(); spark = np.zeros((H, W), np.uint8)
for x, y, r in ((373, 1182, 17), (335, 1297, 13)): cv2.circle(spark, (x, y), r, 1, -1)
row = P[:, 415:416]
for x, y, r in ((373, 1182, 17), (335, 1297, 13)): B[y - r:y + r, x - r:x + r, :3] = (B[y - r:y + r, x - r - 3:x - r - 2, :3] * np.linspace(1, 0, 2 * r)[None, :, None] + B[y - r:y + r, x + r + 2:x + r + 3, :3] * np.linspace(0, 1, 2 * r)[None, :, None])
for x, y, r in ((257, 1184, 13), (281, 1188, 12)): cv2.circle(spark, (x, y), r, 2, -1)
B[..., :3] = np.where((spark == 2)[..., None], cv2.inpaint(np.clip(B[..., :3], 0, 255).astype(np.uint8), (spark == 2).astype(np.uint8), 5, cv2.INPAINT_TELEA), B[..., :3])
side = metal(P, (228, 1205, 300, 1295)); side[:, 262:] = 0
capsule = np.clip(94.3 - np.hypot(np.maximum(344 - xx, 0), yy - 1243.7) + 0.5, 0, 1) * 255; B[..., 3] = np.maximum(side, capsule); left = B[1140:1344, 228:421]; mid = np.repeat(B[1140:1344, 420:421], 236, 1); save('button', np.concatenate([left, mid, left[:, ::-1]], 1))
