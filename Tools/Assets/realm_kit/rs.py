import sys; sys.path.insert(0,'/tmp/m'); from lm import *
im,al=load('R4')
c=im[0:545,1024:1536].copy(); X=1024
f=cv2.cvtColor(c,cv2.COLOR_BGR2HSV)
L=[(1126,4,1418,100),(1130,118,1412,166),(1150,166,1384,298),(1206,300,1336,358),(1172,370,1362,440),(1080,438,1436,524)]
m=rects(c.shape,[(a-X,b,d-X,e) for a,b,d,e in L]); s=.5
a=cv2.resize(c,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); k=(cv2.resize(m,a.shape[1::-1])>0).astype(np.uint8)*255; o=cv2.resize(fill(a,k),c.shape[1::-1],interpolation=cv2.INTER_CUBIC); q=fill(c,m); w=cv2.GaussianBlur(m,(0,0),1.2)[...,None]/255.
cv2.imwrite('RF_a.png',(c*(1-w)+o*w).astype(np.uint8)); cv2.imwrite('RF_b.png',q); cv2.imwrite('RF_alpha.png',al[0:545,1024:1536])
