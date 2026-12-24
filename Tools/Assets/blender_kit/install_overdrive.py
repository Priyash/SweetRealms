"""Puts the rendered Overdrive crown and turning heart into the catalogue. install_overdrive.py RAW_DIR XCASSETS"""
import sys, os, json, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from finish import grade, fit
import numpy as np
raw, cat = sys.argv[1:3]
def put(folder, name, im):
    d = f'{cat}/{folder}/{name}.imageset'; os.makedirs(d, exist_ok=True); cv2.imwrite(f'{d}/{name}.png', im, [cv2.IMWRITE_PNG_COMPRESSION, 9]); json.dump({'images': [{'filename': name + '.png', 'idiom': 'universal'}], 'info': {'author': 'xcode', 'version': 1}}, open(d + '/Contents.json', 'w'), indent=2)
put('FX', 'OverdriveCrown', fit(grade(cv2.imread(f'{raw}/OverdriveCrown.png', -1)), 1280))
# One frame size for the whole turn, or the stone would jump.
for i in range(20):
    g = grade(cv2.imread(f'{raw}/TurnHeart{i:02d}.png', -1)); p = g.astype(np.float32); p[..., :3] *= p[..., 3:] / 255; p = cv2.resize(p, (384, 384), interpolation=cv2.INTER_AREA); p[..., :3] /= np.maximum(p[..., 3:], 1) / 255; put('Treasure.spriteatlas', f'TurnHeart{i:02d}', p.clip(0, 255).astype(np.uint8))
