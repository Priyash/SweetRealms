"""Grade, crop and install the parts made by play_magic.py. The top bar and buttons come from Tools/Assets/painted_ui.py.
python install_play_magic.py RAW_DIR ../../../SweetRealms/Assets.xcassets"""
import cv2, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from finish import grade
from install_level_screens import install
BOX = dict(MagicBouquet=(0, 0, 640, 480), MagicGarden=(0, 0, 1320, 2868))
def dusk(im, k): im = im.astype('float32'); im[..., 0] *= k + (1 - k) * .45; im[..., 1] *= k; im[..., 2] *= k + (1 - k) * .12; return im.clip(0, 255).astype('uint8')
if __name__ == '__main__':
    raw, cat = sys.argv[1:3]
    for name, (x0, y0, x1, y1) in BOX.items(): install(cat, 'Play', name, dusk(grade(cv2.imread(f'{raw}/{name}.png', -1), outline=False, sat=1.06, contrast=.42)[y0:y1, x0:x1], .66 if name == 'MagicGarden' else 1))
