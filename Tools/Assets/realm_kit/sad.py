"""The sad fox: his back rounds off where the sheet ended, and the last of the painted plate under him goes."""
import cv2,numpy as np
R='/home/claude/sweetrealms/'
i=cv2.imread(R+'Art/Masters/Realm/ResultFoxSad.png',-1); h,w=i.shape[:2]; m=np.full((h,w),255,np.uint8)
def cut(P): cv2.fillPoly(m,[np.int32(np.array(P)*16)],0,cv2.LINE_AA,4)
cut([(-5,480),(66,512),(40,528),(25,550),(23,574),(34,596),(62,613),(110,626),(180,632),(318,634),(330,641),(345,648),(372,650),(372,710),(-5,710)]); cut([(-5,-5),(180,-5),(180,104),(70,190),(-5,190)]); cut([(792,500),(815,500),(815,640),(770,625),(788,610),(797,585),(798,540)])
m=cv2.GaussianBlur(m,(0,0),1.1); i[...,3]=np.minimum(i[...,3],m)
for f in ('Art/Masters/Realm/ResultFoxSad.png','SweetRealms/Assets.xcassets/Result/ResultFoxSad.imageset/ResultFoxSad.png'): cv2.imwrite(R+f,i)
