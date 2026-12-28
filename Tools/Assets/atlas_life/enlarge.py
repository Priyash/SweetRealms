import sys,cv2,numpy as np
sys.path.insert(0,'/home/claude/sweetrealms/Tools/Assets/shop_picture')
from restore import restore
def up(bgr,s=4):
    p=cv2.copyMakeBorder(bgr,12,12,12,12,cv2.BORDER_REFLECT); o=restore(p,'/tmp/up2/RealESRGAN_x4plus_anime_6B.pth'); k=o.shape[0]/p.shape[0]; q=int(round(12*k)); o=o[q:-q,q:-q]
    return cv2.resize(o,(bgr.shape[1]*s,bgr.shape[0]*s),interpolation=cv2.INTER_AREA)
