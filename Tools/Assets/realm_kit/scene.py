from common import *
s=cv2.imread('B_scene2.png').astype(np.float32); W,H=1572,3414; x0=2*236; T=500; c=np.zeros((H,W,3),np.float32)
w=s[:2*1150,x0:x0+W]; h=w.shape[0]; 
sky=np.stack([np.interp(np.arange(H),[0,500,1000,1500],v) for v in ([150,178,214,232],[42,66,118,168],[22,34,72,120])],1)   # b g r down the sky
c[:]=sky[:,None]; r=np.random.default_rng(3); n=cv2.resize(cv2.GaussianBlur(r.normal(0,1,(H//8,W//8)).astype(np.float32),(0,0),sigmaX=22,sigmaY=7),(W,H),interpolation=cv2.INTER_CUBIC); n/=np.abs(n).max(); c+=np.maximum(n,0)[...,None]*np.float32([50,44,52])*np.clip(1-np.abs(np.arange(H)-620)/620,0,1)[:,None,None]
t=np.clip((np.arange(h)-90)/420,0,1); t=(t*t*(3-2*t))[:,None,None]; c[T:T+h]=c[T:T+h]*(1-t)+w*t
foot=T+h; b=np.float32([58,40,22]); c[foot-60:]=b;  k=np.clip((np.arange(H)-(foot-520))/420,0,1)[:,None,None]; soft=cv2.GaussianBlur(cv2.resize(c,None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA),(0,0),24); soft=cv2.resize(soft,(W,H),interpolation=cv2.INTER_CUBIC); c=c*(1-k)+(soft*.35+b*.75)*k
cv2.imwrite('out/HomeScene.jpg',c.clip(0,255).astype(np.uint8),[1,93])
B=cv2.imread('B_scene2.png'); O=cv2.imread('B2.png')
