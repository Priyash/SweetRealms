import sys; sys.path.insert(0,'/tmp/m'); from lm import *
im,_=load('B'); L=[(10,10,222,232),(190,45,970,140),(966,36,1086,144),(222,126,856,402),(866,240,1086,956),(230,895,856,1176),(0,1166,1086,1448)]
m=rects(im.shape,L); f=cv2.imread('fox_a.png',0); m|=cv2.dilate((f>20).astype(np.uint8)*255,np.ones((15,15)))
def soft(im,m,s):
    a=cv2.resize(im,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); k=(cv2.resize(m,a.shape[1::-1],interpolation=cv2.INTER_AREA)>0).astype(np.uint8)*255; o=fill(a,k); O=cv2.resize(o,im.shape[1::-1],interpolation=cv2.INTER_CUBIC); w=cv2.GaussianBlur(cv2.dilate(m,np.ones((5,5))),(0,0),2)[...,None]/255.; return (im*(1-w)+O*w).astype(np.uint8)
r=soft(im,m,.30); r=soft(r,m,.5) if 0 else r; cv2.imwrite('B_scene.png',r)
