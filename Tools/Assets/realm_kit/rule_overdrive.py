"""The rule picture of Heartlight Overdrive: three power gems, then the heart wave over a board that has just been given new ones. Built from the game's own pictures."""
import cv2, numpy as np, os
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../SweetRealms/Assets.xcassets/')
R = lambda p: cv2.imread(A + p, -1).astype(np.float32) / 255
o, b = R('Rules/RuleOverdrive.imageset/RuleOverdrive.png'), R('Rules/RuleSurge.imageset/RuleSurge.png')
W = o.shape[1]; x0 = int(W * .545); o[:, x0:] = b[:, x0:]
def lay(art, cx, cy, side, add=False):
    k = side / max(art.shape[:2]); s = cv2.resize(np.dstack([art[..., :3] * art[..., 3:], art[..., 3]]), None, fx=k, fy=k, interpolation=cv2.INTER_AREA); h, w = s.shape[:2]; x, y = int(cx - w / 2), int(cy - h / 2)
    X0, Y0, X1, Y1 = max(0, x), max(0, y), min(W, x + w), min(o.shape[0], y + h); s = s[Y0 - y:Y1 - y, X0 - x:X1 - x]; d = o[Y0:Y1, X0:X1]
    d[..., :3] = np.clip(d[..., :3] * (1 if add else 1 - s[..., 3:]) + s[..., :3], 0, 1)
u = W / 900; cx, cy = 687 * u, 196 * u
import glob; crest = [cv2.imread(f, -1).astype(np.float32) / 255 for f in glob.glob(A + '**/HeartlightOverdrive.imageset/*.png', recursive=True)][0]
lay(R('FX/VFXHeartWave.imageset/VFXHeartWave.png'), cx, cy + 6 * u, 470 * u, True); lay(crest, cx, cy, 168 * u)
cv2.imwrite(A + 'Rules/RuleOverdrive.imageset/RuleOverdrive.png', (o * 255).round().astype(np.uint8)); cv2.imwrite('/tmp/x.jpg', ((o[..., :3] * o[..., 3:] + .8 * (1 - o[..., 3:])) * 255).astype(np.uint8))
