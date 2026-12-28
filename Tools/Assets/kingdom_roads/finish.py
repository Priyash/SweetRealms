# Last touches, made after seeing the pieces on the map: smoke under the lava bridge, dark sheet round the locked portal, the hidden sky.
import cv2, numpy as np
A = 'SweetRealms/Assets.xcassets/AtlasRoad/'
path = lambda name: f'{A}{name}.imageset/{name}.png'
save = lambda name, picture: cv2.imwrite(path(name), picture, [cv2.IMWRITE_PNG_COMPRESSION, 9])

# The arch of the lava bridge is open, and its falls fade out instead of ending in a straight line.
p = cv2.imread(path('BridgeLava'), -1); h, w = p.shape[:2]
hole = np.zeros((h, w), np.uint8); low = hole.copy()
cv2.fillPoly(hole, [np.array([(212,196),(228,168),(262,146),(315,136),(364,143),(402,165),(420,192),(404,206),(402,236),(410,262),(411,300),(247,300),(248,262),(256,232),(250,206)])], 255)
cv2.rectangle(low, (425, 272), (620, 300), 255, -1); cv2.rectangle(low, (0, 272), (188, 300), 255, -1)
keep = 255 - np.maximum(cv2.GaussianBlur(hole, (0, 0), 3.2), cv2.GaussianBlur(low, (0, 0), 4)); fade = np.clip((h - 1 - np.arange(h)) / 34, 0, 1)[:, None]
dark = np.clip((p[:, :, :3].max(2).astype(np.float32) - 40) / 60, 0, 1); near = np.clip((cv2.GaussianBlur((p[:, :, 3] > 200).astype(np.float32), (0, 0), 7) - 0.55) / 0.3, 0, 1)
p[:, :, 3] = (p[:, :, 3] * (keep / 255.) * fade * np.maximum(near, dark)).clip(0, 255).astype(np.uint8); save('BridgeLava', p)

# The right half of the locked portal was cut off by the sheet: it mirrors the left one. Dark sheet round the clouds is walked away from outside.
p = cv2.imread(path('PortalLocked'), -1); half = p[:, :int(p.shape[1] * .515)]; p = np.hstack([half, half[:, ::-1]]); h, w = p.shape[:2]
a = p[:, :, 3].copy(); v = p[:, :, :3].max(2).astype(int); r = p[:, :, 2].astype(int); out = np.pad(a < 40, 1, constant_values=True)
for step in range(21):
    rim = cv2.dilate(out.astype(np.uint8), np.ones((3, 3), np.uint8))[1:-1, 1:-1] > 0; new = rim & ((v < 135 if step < 9 else (r < 105) & (v < 185)) | (a < 40))
    if step >= 9: new[205:300] &= a[205:300] < 60; new[425:] &= a[425:] < 60
    out |= np.pad(new, 1, constant_values=True)
m = cv2.GaussianBlur(cv2.erode((~out[1:-1, 1:-1]).astype(np.uint8) * 255, np.ones((3, 3), np.uint8)), (0, 0), 1.1); p[:, :, 3] = np.minimum(a, m); save('PortalLocked', p)

# Behind the clouds: lilac, so that no gap between them looks like a hole.
s = cv2.imread(path('SkyHidden')); y = np.linspace(0, 1, s.shape[0])[:, None, None]
save('SkyHidden', np.repeat(np.array([186, 84, 122]) * (1 - y) + np.array([224, 134, 186]) * y, s.shape[1], 1).astype(np.uint8))
