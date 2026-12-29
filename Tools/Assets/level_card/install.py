"""Enlarges the parts and puts them into the app: python3 install.py PARTS_FOLDER ASSET_FOLDER"""
import sys, os, json, subprocess, numpy as np, cv2
parts, assets = sys.argv[1:3]
NAMES = dict(frame=('LevelFrame', 1.5), ribbon=('LevelRibbon', 1.6), ring=('LevelRing', 2), plate=('LevelTag', 2), check=('LevelCheck', 2), add=('LevelAdd', 2), button=('LevelPlay', 1.6))
for part, (name, k) in NAMES.items():
    c = cv2.imread(f'{parts}/{part}.png', -1); h, w = c.shape[:2]; solid = (c[..., 3] > 200).astype(np.uint8)
    # Colour goes on past the edge, so that no dark or white line appears round it.
    rgb = cv2.inpaint(c[..., :3], ((solid == 0) & (cv2.dilate(solid, np.ones((13, 13), np.uint8)) > 0)).astype(np.uint8), 3, cv2.INPAINT_TELEA); t = f'/tmp/lvl_{part}'
    rgb[..., ::-1].tofile(t + '.in'); subprocess.check_call(['node', '/opt/up/up.js', 'esrgan-thick', '2', t + '.in', str(w), str(h), t + '.out'], stdout=subprocess.DEVNULL)
    big = np.fromfile(t + '.out', np.uint8).reshape(h * 2, w * 2, 3)[..., ::-1]; size = (round(w * k), round(h * k))
    big = cv2.resize(big, size, interpolation=cv2.INTER_AREA); a = cv2.resize(c[..., 3], size, interpolation=cv2.INTER_CUBIC); folder = f'{assets}/{name}.imageset'; os.makedirs(folder, exist_ok=True)
    big[a == 0] = 0; cv2.imwrite(f'{folder}/{name}.png', np.dstack([big, a]), [cv2.IMWRITE_PNG_COMPRESSION, 9]); print(name, size, os.path.getsize(f'{folder}/{name}.png') // 1024, 'kB')
    json.dump(dict(images=[dict(filename=name + '.png', idiom='universal')], info=dict(author='xcode', version=1)), open(folder + '/Contents.json', 'w'), indent=2)
