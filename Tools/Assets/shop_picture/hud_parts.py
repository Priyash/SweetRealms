"""The bar of lives, coins and diamonds, from the owner's hud-bar.png of 27 December 2026. The numbers are taken off (the game
writes its own), and heart, diamond and gear become parts that can move.   python3 hud_parts.py"""
import cv2, numpy as np, os, json
from scipy import ndimage as nd
R = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../..'); X = R + '/SweetRealms/Assets.xcassets/HudParts/'; os.makedirs(X, exist_ok=True); json.dump({'info': {'author': 'xcode', 'version': 1}}, open(X + 'Contents.json', 'w'))
q = cv2.imread(R + '/Art/References/hud-bar.png', -1); i = q[..., :3].astype(np.float32); al = q[..., 3] / 255.; H, W = al.shape; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); hsv = cv2.cvtColor(q[..., :3], cv2.COLOR_BGR2HSV); sat, val = hsv[..., 1].astype(int), hsv[..., 2].astype(int)
def store(n, p):
    d = f'{X}{n}.imageset'; os.makedirs(d, exist_ok=True); cv2.imwrite(f'{d}/{n}.png', p.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9]); json.dump({'images': [{'idiom': 'universal', 'filename': n + '.png'}], 'info': {'author': 'xcode', 'version': 1}}, open(d + '/Contents.json', 'w'), indent=2)
def save(n, rgb, a):
    ind = nd.distance_transform_edt(a < .97, return_distances=False, return_indices=True); rgb = rgb[tuple(ind)]; ys, xs = np.where(a > .02); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; store(n, np.dstack([rgb, a * 255])[y0:y1, x0:x1]); print(f'{n}: x {x0} {x1} y {y0} {y1}'); return x0, x1, y0, y1
smooth = lambda m, k=1.0: np.clip((cv2.GaussianBlur(m.astype(np.float32), (0, 0), k) - .5) * 2 + .5, 0, 1)
print('alpha', [(t, round(float((al > t).mean()), 3)) for t in (.05, .5, .9, .98)])
# the whole bar: what has colour, without the paper and its bloom
m = (al > .9) & ((sat > 95) | (val < 120)); m |= (al > .96) & (sat > 48) & nd.binary_dilation(m, iterations=5); m |= cv2.fillPoly(np.zeros((H, W), np.uint8), [np.int32([(1290, 344), (1334, 268), (1360, 262), (1436, 262), (1458, 268), (1500, 346), (1394, 458)])], 1) > 0; m = nd.binary_closing(m, iterations=4); m = nd.binary_fill_holes(m); m = nd.binary_opening(m, iterations=2); l, c = nd.label(m); m = l == 1 + np.argmax(nd.sum(m, l, range(1, c + 1))); m = nd.binary_erosion(m, iterations=1); whole = smooth(m)
# numbers off: every column goes on from the clean purple above it to the clean purple below it
def wipe(x0, x1, y0=326, y1=406):
    t = (yy[y0:y1, x0:x1] - y0) / (y1 - y0); up = np.median(i[y0 - 5:y0 + 1, x0:x1], 0); dn = np.median(i[y1 - 1:y1 + 5, x0:x1], 0); up, dn = [cv2.GaussianBlur(u[None], (0, 0), 14)[0] for u in (up, dn)]; f = up[None] * (1 - t[..., None]) + dn[None] * t[..., None]
    w = np.zeros((H, W), np.float32); w[y0 + 3:y1 - 3, x0 + 4:x1 - 4] = 1; w = cv2.GaussianBlur(w, (0, 0), 2)[y0:y1, x0:x1, None]; i[y0:y1, x0:x1] = i[y0:y1, x0:x1] * (1 - w) + f * w
wipe(458, 590); wipe(926, 1152); wipe(1510, 1690)
red = ((hsv[..., 0] < 8) | (hsv[..., 0] > 168)) & (sat > 120) & (np.hypot(xx - 281, yy - 360) < 150); red = nd.binary_fill_holes(nd.binary_opening(red, iterations=2)); l, c = nd.label(red); red = l == 1 + np.argmax(nd.sum(red, l, range(1, c + 1)))
digit = nd.binary_dilation((sat < 130) & (np.abs(xx - 283) < 46) & (yy > 302) & (yy < 418), iterations=8) | ((np.abs(xx - 283) < 44) & (yy > 306) & (yy < 416)); good = red & ~digit & (np.hypot(xx - 283, yy - 366) < 84) & (sat > 170)
B = np.stack([np.ones_like(xx), xx / W, yy / H, (xx / W) ** 2, (yy / H) ** 2, xx * yy / W / H], -1); f = np.stack([B @ np.linalg.lstsq(B[good], i[..., k][good], rcond=None)[0] for k in range(3)], -1).clip(0, 255); w = cv2.GaussianBlur(nd.binary_dilation(digit, iterations=8).astype(np.float32), (0, 0), 11)[..., None]; w = np.clip(w * 1.25, 0, 1); i = i * (1 - w) + f * w
save('HudHeart', i, smooth(nd.binary_erosion(red, iterations=2)))
gem = (hsv[..., 0] > 138) & (hsv[..., 0] < 165) & (val > 165) & (np.abs(xx - 1394) < 122) & (yy > 250) & (yy < 472); gem &= cv2.fillPoly(np.zeros((H, W), np.uint8), [np.int32([(1284, 344), (1330, 262), (1356, 256), (1440, 256), (1462, 264), (1507, 346), (1394, 466)])], 1) > 0; gem = nd.binary_fill_holes(nd.binary_closing(nd.binary_opening(gem, iterations=1), iterations=5)); l, c = nd.label(gem); gem = l == 1 + np.argmax(nd.sum(gem, l, range(1, c + 1))); save('HudGem', i, smooth(gem))
d = np.hypot(xx - 1940, yy - 358); gold = (hsv[..., 0] > 5) & (hsv[..., 0] < 35) & (sat > 110) & (val > 110); gear = (((gold | ((val > 200) & (sat > 40) & (hsv[..., 0] < 40))) & (d < 90)) | (d < 40)); gear = nd.binary_fill_holes(nd.binary_closing(nd.binary_opening(gear, iterations=1), iterations=3)); l, c = nd.label(gear); gear = l == 1 + np.argmax(nd.sum(gear, l, range(1, c + 1))); save('HudGear', i, smooth(gear))
u = np.clip(d / 104, 0, 1)[..., None]; plum = np.array([112, 26, 92.]) * (1 - u ** 3) + np.array([66, 4, 52.]) * u ** 3 + np.array([40, 20, 40.]) * np.exp(-(((xx - 1940) / 60) ** 2 + ((yy - 306) / 26) ** 2))[..., None]; w = np.clip((96 - d) / 5, 0, 1)[..., None]; i = i * (1 - w) + plum * w
save('HudBar', i, whole)
