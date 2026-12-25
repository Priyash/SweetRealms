import sys; sys.path.insert(0,'/tmp/art'); from inp import *
c=cv2.imread('/tmp/art/p2.png'); m=np.zeros(c.shape[:2],np.uint8); s=1/1.4
for x,y,rx,ry in [(515,565,56,48),(412,638,56,48),(320,757,60,50),(425,835,62,54),(350,953,68,60),(221,1078,78,64)]: ell(m,x*s,y*s,rx*s,ry*s)
m[0:70]=255; m[812:]=255
c=c[:905]; m=m[:905]
cv2.imwrite('/tmp/art/crystal0.png',inpaint(c,m,'c'))
c=cv2.imread('/tmp/art/p3.png'); m=np.zeros(c.shape[:2],np.uint8)
for x,y,rx,ry in [(568,372,74,66),(508,452,52,46),(428,510,54,48),(340,572,54,48),(241,637,56,50),(308,710,58,50),(401,772,58,52),(515,836,64,58),(432,926,68,60),(282,1012,68,60),(167,1113,76,64)]: ell(m,x*s,y*s,rx*s,ry*s)
m[0:52]=255; m[812:]=255; m[:70,:80]=255; m[50:70]=255; m[48:72,300:350]=0
c=c[:905]; m=m[:905]
cv2.imwrite('/tmp/art/celestial0.png',inpaint(c,m,'k'))
cv2.imwrite('/tmp/art/s1.jpg',np.hstack([cv2.resize(cv2.imread(f'/tmp/art/{n}0.png'),None,fx=1.4,fy=1.4) for n in ('crystal','celestial')]))
