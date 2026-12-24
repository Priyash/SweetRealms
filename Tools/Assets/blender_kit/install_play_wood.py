"""Grade, crop and install the parts made by play_wood.py. The boxes are fixed: PlayScreen.swift is measured on them.
python install_play_wood.py RAW_DIR ../../../SweetRealms/Assets.xcassets"""
import cv2, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from finish import grade
from install_level_screens import install
BOX = dict(PlayHeader=(0, 44, 2304, 770), PlayBeam=(24, 6, 2280, 282), PlayLedge=(0, 0, 2304, 760))
if __name__ == '__main__':
    raw, cat = sys.argv[1:3]
    for name, (x0, y0, x1, y1) in BOX.items():
        im = cv2.imread(f'{raw}/{name}.png', -1); k = im.shape[1] / 2304
        im = grade(im, outline=False, sat=1.16, contrast=.40)[round(y0 * k):round(y1 * k), round(x0 * k):round(x1 * k)]
        install(cat, 'Game', name, im); print(name, im.shape)
