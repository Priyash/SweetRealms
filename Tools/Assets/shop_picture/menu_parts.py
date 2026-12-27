"""Cuts the moving parts of the two bottom bars out of the owner's sheets of 27 December 2026 (menu-play.png,
menu-home.png). Each part is enlarged four times and gets its own outline, so that MenuLife.swift can move it.
python3 menu_parts.py RealESRGAN_x4plus.pth"""
import cv2, numpy as np, sys, os, json
from scipy import ndimage as nd
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H_); from restore import restore
ROOT = os.path.abspath(H_ + '/../../..'); X = ROOT + '/SweetRealms/Assets.xcassets/MenuParts/'; os.makedirs(X, exist_ok=True); json.dump({'info': {'author': 'xcode', 'version': 1}}, open(X + 'Contents.json', 'w'))
PLAY = cv2.imread(ROOT + '/Art/References/menu-play.png')[..., :3]; q = cv2.imread(ROOT + '/Art/References/menu-home.png', -1); al = q[..., 3:] / 255.; HOME = (q[..., :3] * al + np.array([110, 60, 60]) * (1 - al)).astype(np.uint8)
BOX = dict(gear=(PLAY, 182, 68, 396, 282), horn=(PLAY, 504, 314, 676, 482), bag=(PLAY, 656, 66, 892, 284), orb=(PLAY, 994, 314, 1164, 484), chest=(PLAY, 1146, 60, 1396, 290), badge=(PLAY, 546, 46, 634, 130),
           shop=(HOME, 150, 215, 470, 440), potion=(HOME, 520, 195, 790, 440), map=(HOME, 890, 165, 1290, 405), quests=(HOME, 1370, 195, 1670, 440), book=(HOME, 1705, 205, 2030, 450))
CACHE = os.environ.get('MENU_CACHE')
def big(n):
    if CACHE and os.path.exists(f'{CACHE}/{n}.png'): return cv2.imread(f'{CACHE}/{n}.png')
    i, x0, y0, x1, y1 = BOX[n]; return restore(i[y0:y1, x0:x1].copy(), sys.argv[1])
def poly(shape, pts): m = np.zeros(shape[:2], np.uint8); cv2.fillPoly(m, [np.int32(pts)], 255, cv2.LINE_AA); return m
def disc(shape, x, y, r): m = np.zeros(shape[:2], np.uint8); cv2.circle(m, (int(x * 16), int(y * 16)), int(r * 16), 255, -1, cv2.LINE_AA, 4); return m
def cut(i, rough, loose=16, tight=16):
    """The outline is known to within a few points; the colours decide the rest."""
    s = .5; a = cv2.resize(i, None, fx=s, fy=s, interpolation=cv2.INTER_AREA); r = cv2.resize(rough, (a.shape[1], a.shape[0])) > 127; d = nd.distance_transform_edt(r) - nd.distance_transform_edt(~r); g = np.where(d > tight * s, 1, np.where(d < -loose * s, 0, np.where(d > 0, 3, 2))).astype(np.uint8)
    cv2.grabCut(a, g, None, np.zeros((1, 65)), np.zeros((1, 65)), 6, cv2.GC_INIT_WITH_MASK); m = np.isin(g, (1, 3)); l, c = nd.label(m); m = l == 1 + np.argmax(nd.sum(m, l, range(1, c + 1))); m = nd.binary_fill_holes(m); m = nd.binary_opening(m, iterations=2) | (m & (d > 4))
    m = cv2.GaussianBlur(cv2.resize(m.astype(np.float32), (i.shape[1], i.shape[0]), interpolation=cv2.INTER_CUBIC), (0, 0), 3.2); return np.clip((m - .5) * 3.4 + .22, 0, 1)
def save(n, i, a, side=None, box=None):
    ind = nd.distance_transform_edt(a < .97, return_distances=False, return_indices=True); rgb = i[tuple(ind)].astype(np.float32); ys, xs = np.where(a > .02); x0, x1, y0, y1 = box or (max(0, xs.min() - 3), min(i.shape[1], xs.max() + 4), max(0, ys.min() - 3), min(i.shape[0], ys.max() + 4))
    o = np.dstack([rgb, a * 255])[y0:y1, x0:x1]; k = min(1, (side or 460) / max(o.shape[:2])); p = o.copy(); p[..., :3] *= p[..., 3:] / 255; p = cv2.resize(p, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); p[..., :3] = np.where(p[..., 3:] > .5, p[..., :3] / np.maximum(p[..., 3:], .5) * 255, 0); store(n, p)
    print(f'{n}: middle {((x0 + x1) / 2):.0f} {((y0 + y1) / 2):.0f} size {x1 - x0} {y1 - y0}', flush=True); return x0, x1, y0, y1
def store(n, p):
    d = f'{X}{n}.imageset'; os.makedirs(d, exist_ok=True); cv2.imwrite(f'{d}/{n}.png', p.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9]); json.dump({'images': [{'idiom': 'universal', 'filename': n + '.png'}], 'info': {'author': 'xcode', 'version': 1}}, open(d + '/Contents.json', 'w'), indent=2)
def under(i, m, grow=9): return cv2.inpaint(i, cv2.dilate((m > .02).astype(np.uint8), np.ones((3, 3), np.uint8), iterations=grow), 9, cv2.INPAINT_TELEA)
hsv = lambda i: cv2.cvtColor(i, cv2.COLOR_BGR2HSV)

# --- the play bar
i = big('gear'); h = hsv(i); yy, xx = np.mgrid[0:i.shape[0], 0:i.shape[1]]; r = np.hypot(xx - 412, yy - 406); g = ((h[..., 0] > 5) & (h[..., 0] < 38) & (h[..., 2] > 90) & (r < 345)) | (r < 140); g = nd.binary_fill_holes(nd.binary_opening(g, iterations=3)); save('PlayGear', i, cut(i, g.astype(np.uint8) * 255, 14, 14))
i = big('horn'); save('PlayHorn', i, cut(i, poly(i.shape, [(150, 285), (190, 262), (250, 283), (272, 268), (280, 235), (297, 240), (340, 180), (375, 110), (385, 60), (410, 47), (450, 50), (500, 80), (545, 130), (585, 190), (607, 250), (600, 300), (575, 325), (500, 345), (400, 362), (400, 385), (375, 398), (350, 400), (365, 440), (405, 485), (440, 495), (478, 490), (462, 525), (420, 580), (385, 572), (345, 540), (318, 480), (250, 482), (205, 470), (185, 495), (165, 498), (125, 485), (118, 450), (130, 425), (85, 395), (82, 365), (95, 335), (130, 332), (150, 345)]), 12, 12))
i = big('bag'); save('PlayBag', i, cut(i, poly(i.shape, [(205, 145), (235, 130), (310, 130), (500, 125), (640, 118), (700, 115), (745, 125), (765, 160), (765, 490), (775, 495), (770, 570), (750, 595), (700, 600), (660, 640), (560, 645), (490, 635), (460, 660), (390, 695), (350, 665), (310, 620), (250, 605), (180, 590), (150, 560), (145, 460), (160, 440), (160, 350), (185, 370), (185, 260), (200, 250)]), 14, 16))
i = big('orb'); star = poly(i.shape, [(338, 168), (398, 254), (491, 281), (424, 354), (439, 459), (338, 427), (234, 459), (251, 357), (186, 281), (277, 251)]); sa = cut(i, star, 9, 9); save('PlayStar', i, sa)
yy, xx = np.mgrid[0:i.shape[0], 0:i.shape[1]].astype(np.float32); r = np.hypot(xx - 333, yy - 333); gone = np.clip(cv2.GaussianBlur((nd.binary_dilation(star > 127, iterations=34)).astype(np.float32), (0, 0), 14) * 1.35, 0, 1)[..., None]
deep = np.array([148, 22, 92.]) + np.array([90, 50, 110.]) * np.exp(-(((xx - 250) / 95) ** 2 + ((yy - 215) / 80) ** 2))[..., None] + np.array([30, 10, 90.]) * np.exp(-(((xx - 270) / 110) ** 2 + ((yy - 430) / 80) ** 2))[..., None]; save('PlayOrb', (i * (1 - gone) + deep * gone).clip(0, 255).astype(np.uint8), np.clip((258 - r) / 10, 0, 1))
i = big('chest'); whole = cut(i, poly(i.shape, [(120, 350), (130, 335), (165, 200), (200, 145), (250, 125), (340, 125), (385, 145), (440, 150), (500, 148), (560, 158), (640, 155), (700, 150), (770, 155), (830, 200), (860, 260), (868, 380), (865, 460), (840, 465), (825, 600), (820, 640), (822, 690), (760, 720), (600, 765), (480, 755), (250, 725), (165, 700), (145, 660), (160, 600), (172, 580), (165, 430), (125, 420)]), 14, 14)
lid = poly(i.shape, [(60, 60), (940, 60), (940, 452), (866, 456), (650, 482), (478, 452), (470, 470), (440, 500), (365, 546), (302, 480), (296, 436), (165, 424), (60, 414)]) / 255.; box = save('PlayChestLid', i, whole * lid, box=(110, 880, 110, 780))
clasp = poly(i.shape, [(285, 425), (490, 455), (480, 480), (440, 512), (365, 560), (292, 490)]) / 255.; b2 = under(i, clasp, 2); save('PlayChestBase', b2, whole * (1 - lid), box=(110, 880, 110, 780))
inside = poly(i.shape, [(196, 330), (820, 306), (856, 420), (856, 470), (650, 496), (170, 452)]) / 255.; yy, xx = np.mgrid[0:i.shape[0], 0:i.shape[1]].astype(np.float32); warm = np.exp(-(((xx - 500) / 260) ** 2 + ((yy - 400) / 70) ** 2))[..., None]
heap = np.array([20, 70, 170.]) * (1 - warm) + np.array([150, 236, 255.]) * warm; rs = np.random.default_rng(2); src = i[590:760, 480:660]
for x, y, k, hue in ((300, 432, .52, 0), (420, 408, .66, 60), (540, 428, .58, 120), (655, 404, .66, 90), (765, 420, .5, 0)):   # its own stones, in other colours
    g = cv2.cvtColor(src, cv2.COLOR_BGR2HSV); g[..., 0] = (g[..., 0].astype(int) + hue) % 180; g = cv2.resize(cv2.cvtColor(g, cv2.COLOR_HSV2BGR), None, fx=k, fy=k, interpolation=cv2.INTER_AREA).astype(np.float32); hh, ww = g.shape[:2]; q = np.clip((1 - np.hypot((np.mgrid[0:hh, 0:ww][1] - ww / 2) / (ww * .47), (np.mgrid[0:hh, 0:ww][0] - hh / 2) / (hh * .47))) * 9, 0, 1)[..., None]; y0, x0 = int(y - hh / 2), int(x - ww / 2); heap[y0:y0 + hh, x0:x0 + ww] = heap[y0:y0 + hh, x0:x0 + ww] * (1 - q) + g * q
save('PlayChestInside', heap.clip(0, 255).astype(np.uint8), cv2.GaussianBlur(inside.astype(np.float32), (0, 0), 2), box=(110, 880, 110, 780))
i = big('badge'); h, w = i.shape[:2]; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); cx, cy = 178, 170; r = np.hypot(xx - cx, yy - cy); inner = np.array([92, 10, 214.]) * (1.12 - .42 * np.clip(r / 122, 0, 1) ** 2)[..., None] + np.array([90, 90, 60.]) * (np.exp(-(((xx - cx + 34) / 60) ** 2 + ((yy - cy + 62) / 26) ** 2)) * .55)[..., None]; t = np.clip((116 - r) / 5, 0, 1)[..., None]; save('PlayBadge', (i * (1 - t) + inner * t).clip(0, 255).astype(np.uint8), np.clip((157 - r) / 3, 0, 1), 150)

# --- the Home bar
def deeper(i, a, y, more):   # a part that the plate cut off goes on a little below it
    o, b = i.copy(), a.copy(); o[y:y + more] = i[y - more:y][::-1]; b[y:] = 0; b[y:y + more] = a[y - more:y][::-1] * np.linspace(1, .96, more)[:, None]; return o, b
i = big('shop'); save('HomeShop', i, cut(i, poly(i.shape, [(290, 58), (960, 58), (990, 90), (988, 165), (1105, 330), (1145, 350), (1145, 470), (1110, 500), (1060, 495), (1035, 490), (1035, 690), (1075, 700), (1070, 800), (185, 800), (180, 700), (215, 685), (215, 490), (150, 495), (105, 470), (105, 360), (140, 320), (265, 140), (262, 90)]), 12, 12))
i = big('potion'); a = cut(i, poly(i.shape, [(455, 330), (440, 230), (450, 190), (500, 170), (520, 90), (545, 62), (620, 60), (730, 90), (850, 170), (845, 240), (830, 290), (840, 310), (835, 350), (770, 385), (745, 420), (850, 480), (920, 580), (935, 690), (915, 790), (865, 870), (850, 960), (165, 960), (110, 800), (85, 680), (95, 560), (150, 450), (240, 360), (350, 320)]), 12, 14); o, a = deeper(i, a, 876, 60); save('HomePotion', o, a)
i = big('map'); a = cut(i, poly(i.shape, [(205, 210), (215, 190), (300, 145), (400, 125), (520, 145), (640, 200), (740, 240), (780, 235), (860, 165), (960, 105), (1080, 80), (1200, 80), (1310, 120), (1350, 165), (1345, 260), (1380, 480), (1430, 720), (1465, 830), (1450, 870), (1400, 888), (1340, 870), (1240, 815), (1100, 810), (960, 840), (830, 890), (780, 895), (700, 870), (600, 830), (450, 805), (320, 830), (230, 880), (160, 885), (105, 860), (100, 800), (130, 700), (165, 520), (195, 340)]), 14, 14)
ring = disc(i.shape, 1022, 395, 180); [cv2.fillPoly(ring, [np.int32(p)], 255, cv2.LINE_AA) for p in ([(968, 220), (1000, 140), (1040, 220)], [(1190, 335), (1282, 372), (1195, 405)], [(1010, 545), (1045, 655), (1072, 545)], [(850, 400), (755, 442), (850, 465)])]; ca = cv2.GaussianBlur(ring.astype(np.float32) / 255, (0, 0), 2)
h = hsv(i); blue = (h[..., 0] > 84) & (h[..., 0] < 118) & (h[..., 1] > 45) & (np.hypot(*np.mgrid[0:i.shape[0], 0:i.shape[1]] - np.array([378, 1016])[:, None, None]) < 165); white = (h[..., 1] < 60) & (h[..., 2] > 215) & (np.hypot(*np.mgrid[0:i.shape[0], 0:i.shape[1]] - np.array([378, 1016])[:, None, None]) < 70); l, c = nd.label(nd.binary_closing(blue | white, iterations=5)); needle = nd.binary_fill_holes(l == 1 + np.argmax(nd.sum(l > 0, l, range(1, c + 1)))); na = np.clip((cv2.GaussianBlur(needle.astype(np.float32), (0, 0), 2.2) - .5) * 3.4 + .4, 0, 1)
clean = cv2.GaussianBlur(cv2.inpaint(i, nd.binary_dilation(ca > .02, iterations=34).astype(np.uint8), 5, cv2.INPAINT_NS), (0, 0), 12); w = cv2.GaussianBlur(nd.binary_dilation(ca > .02, iterations=30).astype(np.float32), (0, 0), 6)[..., None]; save('HomeMap', (i * (1 - w) + clean * w).astype(np.uint8), a, 640); save('HomeCompass', under(i, na, 5), ca, 300); save('HomeNeedle', i, na, 240)
i = big('quests'); o = i.copy()
rim = lambda k: [(780 - k * .1, 200 + k), (930 - k, 226 + k), (985 - k * 1.1, 245 + k), (1012 - k * 1.15, 285 + k * .8), (1004 - k * 1.1, 340 + k * .3), (985 - k * 1.1, 400), (940 - k * 1.1, 560), (700, 560), (700, 190 + k)]
gold = poly(i.shape, rim(0)); page = i.copy(); cv2.fillPoly(page, [np.int32(rim(0))], (18, 120, 214), cv2.LINE_AA); cv2.fillPoly(page, [np.int32(rim(10))], (60, 200, 252), cv2.LINE_AA); cv2.fillPoly(page, [np.int32(rim(24))], (20, 138, 236), cv2.LINE_AA); cv2.fillPoly(page, [np.int32(rim(38))], (196, 26, 200), cv2.LINE_AA); cv2.fillPoly(page, [np.int32(rim(62))], (160, 14, 160), cv2.LINE_AA); cv2.fillPoly(page, [np.int32(rim(84))], (150, 218, 253), cv2.LINE_AA)
b = cv2.GaussianBlur(disc(i.shape, 958, 218, 178).astype(np.float32) / 255, (0, 0), 3)[..., None]; o = (i * (1 - b) + cv2.GaussianBlur(page, (0, 0), 1.6) * b).astype(np.uint8)
a = cut(o, poly(i.shape, [(225, 185), (285, 145), (375, 140), (385, 110), (430, 95), (480, 105), (520, 150), (530, 165), (650, 185), (670, 150), (720, 130), (780, 145), (800, 200), (930, 226), (985, 245), (1012, 285), (1004, 340), (985, 400), (845, 960), (250, 960), (140, 865), (90, 830), (75, 760)]), 10, 12); o, a = deeper(o, a, 868, 60); save('HomeQuests', o, a); save('HomeAlert', i, np.clip((166 - np.hypot(*np.mgrid[0:i.shape[0], 0:i.shape[1]] - np.array([218, 958])[:, None, None])) / 3, 0, 1), 170)
i = big('book'); save('HomeBook', i, cut(i, poly(i.shape, [(165, 190), (200, 165), (390, 140), (780, 90), (850, 85), (900, 95), (960, 130), (1110, 400), (1160, 460), (1200, 500), (1200, 570), (1180, 620), (1120, 640), (1130, 680), (1170, 700), (1180, 760), (1140, 815), (760, 850), (640, 860), (660, 935), (590, 905), (545, 935), (500, 850), (380, 840), (330, 830), (105, 380), (110, 330), (145, 300)]), 12, 14))

# --- the bars themselves, with nothing in them
def outline(i, a):   # what is left of the paper round the edge goes
    ind = nd.distance_transform_edt(a < .985, return_distances=False, return_indices=True); return np.dstack([i[tuple(ind)], a * 255])
i = PLAY[:314].astype(np.float32); H, W = i.shape[:2]; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); S = [(288.6, 174, 101), (528.4, 175, 99), (779.5, 173, 105), (1021, 175, 99), (1271, 172, 114)]
for cx, x0, x1 in ((528.4, 542, 636), (1021, 1034, 1126)):   # the counts leave; the same corner on the other side of the ring takes their place
    m = np.clip((52 - np.hypot(xx - (589 if cx < 600 else 1078), yy - 88)) / 5, 0, 1)[..., None]; back = cv2.remap(i, 2 * cx - xx, yy, cv2.INTER_CUBIC); i = i * (1 - m) + back * m
for cx, cy, r in S:
    d = np.hypot(xx - cx, yy - cy); u = np.clip(d / r, 0, 1); up = np.clip((cy - yy) / r, -1, 1)
    base = np.array([112, 20, 66.]) * (1 - .52 * u ** 3)[..., None] + np.array([70, 22, 50.]) * (np.exp(-(((xx - cx + r * .18) / (r * .55)) ** 2 + ((yy - cy + r * .58) / (r * .30)) ** 2)))[..., None] + np.array([60, 30, 130.]) * (np.clip(-up - .45, 0, 1) ** 1.3 * u)[..., None]
    base += np.array([160, 90, 120.]) * (np.exp(-((d - r * .90) / 2.2) ** 2) * np.clip(up * 1.3 - .35, 0, 1))[..., None]; t = np.clip((r - 4 - d) / 5, 0, 1)[..., None]; i = i * (1 - t) + base * t
u8 = i.clip(0, 255).astype(np.uint8); paper = (hsv(u8)[..., 1] < 34) & (u8.min(2) > 205); l, c = nd.label(paper); edge = np.unique(np.r_[l[0], l[-1], l[:, 0], l[:, -1]]); out = np.isin(l, edge[edge > 0]); out |= (yy > 306); m = ~nd.binary_dilation(out, iterations=2); m = nd.binary_fill_holes(m); l, c = nd.label(nd.binary_opening(m, iterations=1)); m = l == 1 + np.argmax(nd.sum(m, l, range(1, c + 1))); a = np.clip((cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.1) - .5) * 2.2 + .42, 0, 1)
ys, xs = np.where(a > .05); print('PlayBar box', xs.min(), xs.max(), ys.min(), ys.max()); store('PlayBar', outline(i.clip(0, 255), a)[ys.min():ys.max() + 1, xs.min():xs.max() + 1])

q = cv2.imread(ROOT + '/Art/References/menu-home.png', -1); i, al = q[..., :3].astype(np.float32), q[..., 3] / 255.; H, W = al.shape; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
sat = hsv(q[..., :3]); bloom = (np.hypot(xx - 226, yy - 186) < 74) | (np.hypot(xx - 1946, yy - 186) < 74); m = (al > .93) & ~((sat[..., 1] < 60) & (sat[..., 2] > 225) & ~bloom) & ~((sat[..., 1] < 14) & bloom); m = nd.binary_fill_holes(nd.binary_opening(m, iterations=1)); l, c = nd.label(m); m = l == 1 + np.argmax(nd.sum(m, l, range(1, c + 1))); m = nd.binary_erosion(m, iterations=1); a = np.clip((cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.1) - .5) * 2.2 + .5, 0, 1)
# The wood behind the pictures: every row has its own grain, taken from where the bar is bare.
rim = 30; inside = (xx > 110) & (xx < 2062) & (yy > 224) & (yy < 540); bare = np.zeros_like(m)
for x0, x1, y0, y1 in ((470, 520, 236, 412), (780, 812, 236, 340), (1352, 1392, 236, 400), (1668, 1716, 300, 412), (462, 492, 420, 536), (1664, 1700, 420, 536), (130, 170, 250, 370)): bare[y0:y1, x0:x1] = True
bare &= ~((sat[..., 1] < 150) | (sat[..., 2] > 165)); rows = np.zeros((H, 3), np.float32)
for y in range(H): p = i[y][bare[y]]; rows[y] = np.median(p, 0) if len(p) > 6 else np.nan
for k in range(3): v = rows[:, k]; ok = ~np.isnan(v); rows[:, k] = np.interp(np.arange(H), np.where(ok)[0], v[ok])
rows = cv2.GaussianBlur(nd.median_filter(rows, (15, 1)), (0, 0), sigmaX=.01, sigmaY=5); rng = np.random.default_rng(5); slow = cv2.GaussianBlur(rng.normal(0, 1, (H, W)).astype(np.float32), (0, 0), sigmaX=90, sigmaY=1.3); slow /= slow.std(); fine = cv2.GaussianBlur(rng.normal(0, 1, (H, W)).astype(np.float32), (0, 0), sigmaX=26, sigmaY=.7); fine /= fine.std()
wood = np.repeat(rows[:, None], W, 1) * (1 + .075 * slow + .035 * fine)[..., None]
# shade under the upper rail and at both ends, as in the picture
room = 158 - np.hypot(np.maximum(np.maximum(230 - xx, xx - 1942), 0), yy - 387); wood *= (1.04 - .62 * np.exp(-np.clip(np.minimum(room, 999), 0, 99) / 11.))[..., None]
wood *= (1 - .30 * np.exp(-np.clip(np.abs(xx - 1086) - 272, 0, 999) / 26.))[..., None] * (1 - .22 * np.exp(-np.clip(np.minimum(xx - 143, 2031 - xx), 0, 999) / 30.))[..., None]
flower = (np.hypot(xx - 224, yy - 187) < 54) | (np.hypot(xx - 1946, yy - 187) < 56); area = (((xx > 143) & (xx < 813)) | ((xx > 1359) & (xx < 2031))) & (room > 1) & ~flower
# the heart's frame and leaves stay
keep = (np.hypot((xx - 1086) / 1.0, yy - 330) < 268) | ((np.abs(xx - 1086) < 276) & (yy > 340)); area &= ~keep
t = np.clip((cv2.GaussianBlur(area.astype(np.float32), (0, 0), 1.6) - .5) * 1.7 + .6, 0, 1); side = np.where((yy > 250) & (yy < 380), np.clip(np.minimum(np.abs(xx - 143), np.abs(xx - 2031)) / 12, 0, 1), 1); t = (t * side)[..., None]; j = i * (1 - t) + wood * t
rail = np.median(i[:, 770:812], 1); 
for x0, x1 in ((414, 780), (1395, 1708)): t = np.clip(np.minimum(xx - x0, x1 - xx) / 8, 0, 1) * np.clip(np.minimum(yy - 188, 235 - yy) / 2, 0, 1); j = j * (1 - t[..., None]) + rail[:, None] * t[..., None]
# the heart without its map
fx, fy = xx - 890, yy - 165; m = poly((H, W), [(890 + x / 4, 165 + y / 4) for x, y in ((205, 210), (215, 190), (300, 145), (400, 125), (520, 145), (640, 200), (740, 240), (780, 235), (860, 165), (960, 105), (1080, 80), (1200, 80), (1310, 120), (1350, 165), (1345, 260), (1380, 480), (1430, 720), (1465, 830), (1450, 870), (1400, 888), (1340, 885), (1240, 880), (780, 900), (330, 885), (160, 885), (105, 860), (100, 800), (130, 700), (165, 520), (195, 340))]); m = cv2.dilate(m, np.ones((3, 3), np.uint8), iterations=9) > 127
purple = ((sat[..., 0] > 138) | ((sat[..., 0] < 8) & (sat[..., 2] < 150))) & (sat[..., 1] > 120) & (np.hypot(xx - 1086, yy - 320) < 262) & (yy < 393); m = nd.binary_closing(nd.binary_opening(m & (yy < 396) | purple, iterations=2), iterations=6); l, c = nd.label(m); m = nd.binary_fill_holes(l == l[300, 1086]); far = nd.distance_transform_edt(m)
deep = np.array([78, 4, 78.]) + np.array([96, 14, 110.]) * np.exp(-(((xx - 1086) / 150) ** 2 + ((yy - 270) / 95) ** 2))[..., None]; deep = deep * (1.06 - .62 * np.exp(-far / 13.))[..., None]; t = np.clip(cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.6) * 1.6 - .5, 0, 1)[..., None]; low = np.clip((394 - yy) / 2, 0, 1)[..., None]; j = j * (1 - t * low) + deep * t * low
plate = np.median(np.concatenate([i[:, 950:1008], i[:, 1172:1222]], 1), 1); t = (np.clip(np.minimum(xx - 1006, 1172 - xx) / 14, 0, 1) * np.clip(np.minimum(yy - 425, 508 - yy) / 4, 0, 1))[..., None]; j = j * (1 - t) + plate[:, None] * t
ys, xs = np.where(a > .05); print('HomeBar box', xs.min(), xs.max(), ys.min(), ys.max()); store('HomeBar', outline(j.clip(0, 255), a)[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
