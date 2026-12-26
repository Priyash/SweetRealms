"""The gift booster becomes the owner's gift box: the old picture had a hole in its side."""
import cv2,numpy as np; exec(open('/tmp/m/up2.py').read().split('J=[')[0])
R='/home/claude/sweetrealms/'; f=R+'Art/Masters/Realm/HomeGift.png'; i=cv2.imread(f,-1); print(i.shape)
if max(i.shape)<700:
    r=restore(bleed(i),'/tmp/up2/RealESRGAN_x4plus_anime_6B.pth'); a=cv2.resize(i[...,3],r.shape[1::-1],interpolation=cv2.INTER_CUBIC); i=np.dstack([r,a]); cv2.imwrite(f,i)
o=cv2.resize(i,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA); cv2.imwrite(R+'SweetRealms/Assets.xcassets/Realm/HomeGift.imageset/HomeGift.png',o)
h,w=o.shape[:2]; s=max(h,w)+12; q=np.zeros((s,s,4),np.uint8); q[(s-h)//2:(s-h)//2+h,(s-w)//2:(s-w)//2+w]=o; cv2.imwrite(R+'SweetRealms/Assets.xcassets/PowerUps/BoosterGift.imageset/BoosterGift.png',q); print(q.shape)
