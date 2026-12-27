"""Fills the places under the things on top with LaMa (big-lama.pt, Apache 2.0, github.com/enesmsahin/simple-lama-inpainting), then writes
clean.png (y 90...1050 of the picture). Enlarge it with restore.py to double size for home_scene.py.   python3 home_fill.py MODEL OUT"""
import sys
import cv2, numpy as np, torch
from home_mask import a, m
torch.set_num_threads(2); net = torch.jit.load(sys.argv[1], map_location='cpu').eval()
def lama(i, k):
    h, w = k.shape; H, W = -(-h // 8) * 8, -(-w // 8) * 8; i = cv2.copyMakeBorder(i, 0, H - h, 0, W - w, cv2.BORDER_REFLECT); k = cv2.copyMakeBorder(k, 0, H - h, 0, W - w, cv2.BORDER_REFLECT)
    with torch.no_grad(): o = net(torch.from_numpy(i[..., ::-1].copy()).permute(2, 0, 1)[None].float() / 255, torch.from_numpy((k > 0).astype(np.float32))[None, None])
    return (o[0].permute(1, 2, 0).numpy()[..., ::-1] * 255).clip(0, 255).astype(np.uint8)[:h, :w]
def two(i, k):
    s = cv2.resize(i, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA); ks = (cv2.resize(k, (s.shape[1], s.shape[0]), interpolation=cv2.INTER_AREA) > 0).astype(np.uint8) * 255
    c = cv2.resize(lama(s, ks), (i.shape[1], i.shape[0]), interpolation=cv2.INTER_CUBIC); return c
i = a[90:1050]; k = m[90:1050]
one = lama(i, k)
# the big holes a second time, seen from further away and laid in softly
half = two(i, k); d = cv2.distanceTransform(k, cv2.DIST_L2, 5); w = cv2.GaussianBlur(np.clip((d - 40) / 60, 0, 1).astype(np.float32), (0, 0), 12)[..., None] * .5
f = one * (1 - w) + half * w
g = cv2.bilateralFilter(f.clip(0, 255).astype(np.uint8), 9, 22, 5); lab = cv2.cvtColor(g, cv2.COLOR_BGR2LAB); lab[..., 1:] = cv2.GaussianBlur(lab[..., 1:], (0, 0), 5); g = cv2.cvtColor(lab, cv2.COLOR_LAB2BGR).astype(np.float32)
w = cv2.GaussianBlur(np.clip(d / 24, 0, 1).astype(np.float32), (0, 0), 4)[..., None]; f = f * (1 - w) + g * w; f = np.where(k[..., None] > 0, f, i)
cv2.imwrite(sys.argv[2], f.clip(0, 255).astype(np.uint8))
