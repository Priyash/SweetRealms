"""Cuts the particle elements and shock waves out of the owner's effects atlas of 27 December 2026 (effects-sheet-3.png),
enlarges them four times and keeps their own transparency. The game's simulations (LightFlow.swift) move them.
python3 atlas_sheet.py RealESRGAN_x4plus.pth"""
import cv2, numpy as np, sys, os, json
from scipy import ndimage as nd
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H_); from restore import restore
ROOT = os.path.abspath(H_ + '/../../..'); X = ROOT + '/SweetRealms/Assets.xcassets/EffectsAtlas/'; os.makedirs(X, exist_ok=True); json.dump({'info': {'author': 'xcode', 'version': 1}}, open(X + 'Contents.json', 'w'))
A = cv2.imread(ROOT + '/Art/References/effects-sheet-3.png', -1); assert A.shape[2] == 4
# left, top, right, bottom, in a view of the right half that was enlarged 2.6 times; the lower half starts at 1240
T = dict(Gem1=(26, 46, 174, 196), Gem2=(208, 73, 312, 196), Gem3=(353, 73, 472, 192), Gem4=(503, 73, 597, 192), Gem5=(623, 70, 727, 197), Arc1=(12, 205, 334, 398), Arc2=(250, 212, 652, 412), Ribbon1=(22, 488, 468, 612),
    Ring1=(812, 62, 1024, 268), Ring2=(1046, 62, 1254, 268), Oval1=(806, 283, 1038, 414), Oval2=(1052, 278, 1348, 422), Burst1=(822, 428, 1028, 616), Burst2=(1048, 438, 1274, 616), Burst3=(1294, 395, 1526, 614), Burst4=(1534, 414, 1728, 614),
    PillarViolet=(56, 706, 186, 1014), PillarBlue=(192, 742, 302, 1014), PillarGreen=(303, 742, 402, 1014), PillarGold=(403, 742, 508, 1014), Ground1=(842, 762, 1138, 898), Ground2=(866, 902, 1112, 1008), Fan=(36, 1036, 254, 1224), Disc=(276, 1108, 474, 1234), Sparkle1=(628, 498, 730, 592), Sparkle2=(608, 262, 680, 342))
B = dict(Heart1=(43, 138, 177, 258), Heart2=(333, 138, 457, 252), Ribbon2=(43, 333, 388, 462), Wing=(553, 436, 730, 584), HeartRing=(52, 468, 218, 588), HeartGlow=(832, 142, 1104, 328), HeartBurst=(1122, 342, 1424, 568), StarBurst=(1442, 322, 1732, 572),
    BeamViolet=(22, 762, 524, 858), BeamGold=(26, 882, 544, 978), SpikeGold=(533, 757, 642, 1048), SpikeViolet=(658, 747, 792, 1048), Ribbon3=(368, 1022, 694, 1138), Ribbon4=(602, 1067, 773, 1203), Shard=(37, 997, 168, 1118),
    Ring3=(832, 767, 1064, 998), Flare1=(1272, 752, 1502, 1012), Ring4=(852, 1022, 1134, 1274), Flare2=(1132, 967, 1428, 1290), Burst5=(1442, 997, 1724, 1270))
ALONE = 'Arc1 Arc2 Flare1 Flare2 Fan Wing Ribbon1 Ribbon2 Ribbon3 Ribbon4 Shard BeamGold BeamViolet Sparkle1 Sparkle2 Ring4 Heart1 Heart2 Gem1 Gem2 Gem3 Gem4 Gem5 HeartRing SpikeGold SpikeViolet'.split()
for table, down in ((T, 0), (B, 1240)):
    for n, (l, t, r, b) in table.items():
        x0, x1, y0, y1 = 860 + l / 2.6, 860 + r / 2.6, 20 + (t + down) / 2.6, 20 + (b + down) / 2.6; x0, y0, x1, y1 = int(x0), int(y0), min(1536, int(np.ceil(x1))), min(1024, int(np.ceil(y1)))
        i = A[y0:y1, x0:x1].astype(np.float32); al = np.clip((i[..., 3] / 255 - .02) / .96, 0, 1)
        if n in ALONE:   # neighbours that reach into the box go
            l, c = nd.label(al > .42); k = 1 + np.argmax(nd.sum(al, l, range(1, c + 1))); near = nd.distance_transform_edt(l == 0, return_distances=False, return_indices=True); own = nd.gaussian_filter((l[tuple(near)] == k).astype(np.float32), 1.0) if c > 1 else 1.; al = al * own
        ind = nd.distance_transform_edt(al < .06, return_distances=False, return_indices=True); rgb = i[..., :3][tuple(ind)]; big = restore(np.clip(rgb, 0, 255).astype(np.uint8), sys.argv[1]); H, W = big.shape[:2]
        a = np.clip(cv2.resize(al.astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC), 0, 1); a = cv2.GaussianBlur(a, (0, 0), 1.2); a = np.clip((a - .16) / .84, 0, 1)
        yy, xx = np.mgrid[0:H, 0:W]; e = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)) / 14.; e = np.clip(e, 0, 1); a *= e * e * (3 - 2 * e)
        if n[:4] in ('Burs', 'Ring', 'Star', 'Hear', 'Oval', 'Disc', 'Grou', 'Flar') and n not in ('Heart1', 'Heart2'): q = np.hypot((xx - W / 2) / (W / 2), (yy - H / 2) / (H / 2)); a *= np.clip((1.02 - q) / .16, 0, 1)
        d = f'{X}Sheet{n}.imageset'; os.makedirs(d, exist_ok=True); cv2.imwrite(f'{d}/Sheet{n}.png', np.dstack([big[..., :3], (a * 255).round().astype(np.uint8)]), [cv2.IMWRITE_PNG_COMPRESSION, 9])
        json.dump({'images': [{'idiom': 'universal', 'filename': f'Sheet{n}.png'}], 'info': {'author': 'xcode', 'version': 1}}, open(d + '/Contents.json', 'w'), indent=2); print(n, W, H, flush=True)
