import cv2,numpy as np,time; exec(open('/tmp/m/up2.py').read().split('J=[')[0])
M='/tmp/up2/RealESRGAN_x4plus_anime_6B.pth'
i=cv2.imread('/tmp/m/R4.png',-1); r=restore(bleed(i),M); cv2.imwrite('/tmp/m/R4x4.png',np.dstack([r,cv2.resize(i[...,3],r.shape[1::-1],interpolation=cv2.INTER_CUBIC)])); print('R4',flush=True)
i=cv2.imread('/tmp/m/RF_b.png'); cv2.imwrite('/tmp/m/RFx4.png',restore(i,M)); print('RF',flush=True)
