"""Install the booster shelf: python install_shelf.py PAINTED_DIR CHEST.png ../../../SweetRealms/Assets.xcassets"""
import cv2, os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from finish import grade
from install_level_screens import install, resize
painted, chest, cat = sys.argv[1:4]
for n in ('BoosterShelf', 'BoosterShelfGlow', 'BoosterTray', 'BoosterTrayGlow'): install(cat, 'Play', n, cv2.imread(f'{painted}/{n}.png', -1))
im = grade(cv2.imread(chest, -1), outline=False, sat=1.10, contrast=.50); a = im[..., 3] > 8; y, x = np.where(a.any(1))[0], np.where(a.any(0))[0]; im = im[y[0]:y[-1] + 1, x[0]:x[-1] + 1]
install(cat, 'Play', 'BoosterChest', resize(im, 240))
