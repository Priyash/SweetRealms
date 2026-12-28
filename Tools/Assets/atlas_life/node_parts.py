import sys; sys.path.insert(0,'/tmp/cut')
from matte import *
def put(n,o,w):
    a=o[...,3]; ys,xs=np.where(a>8); o=o[max(0,ys.min()-3):ys.max()+4,max(0,xs.min()-3):xs.max()+4]; k=w/o.shape[1]
    p=o.astype(np.float32); p[...,:3]*=p[...,3:]/255; p=cv2.resize(p,(w,int(round(o.shape[0]*k))),interpolation=cv2.INTER_AREA); A=p[...,3:]; p[...,:3]=np.where(A>0,p[...,:3]*255/np.maximum(A,1),0); p=p.clip(0,255).astype(np.uint8); cv2.imwrite(f'/tmp/cut/out/{n}.png',p); print(n,p.shape); return p
import os; os.makedirs('/tmp/cut/out',exist_ok=True)
fr=cv2.imread('/tmp/cut/NodeFrame.png',-1); A=put('NodeFrame',fr,420)
# silver: the same frame without colour, darker in the middle
g=fr.copy().astype(np.float32); hsv=cv2.cvtColor(fr[...,:3],cv2.COLOR_BGR2HSV); gold=((hsv[...,0]<40)&(hsv[...,1]>40)).astype(np.float32); gold=cv2.GaussianBlur(gold,(0,0),1.2)[...,None]; L=cv2.cvtColor(fr[...,:3],cv2.COLOR_BGR2LAB)[...,:1].astype(np.float32)
sil=np.clip((L-40)*1.02,0,255)*np.float32([1.04,1.0,.98]); drk=np.clip(L*.95+14,0,255)*np.float32([1.06,.92,.90]); g[...,:3]=sil*gold+drk*(1-gold); B=put('NodeFrameLocked',g.clip(0,255).astype(np.uint8),420)
# the crest
c=cv2.imread('/tmp/cut/crest4.png')[...,:3]; m=matte(c); h=cv2.cvtColor(c,cv2.COLOR_BGR2HSV); key=(((h[...,2]>150)&(h[...,0]>5)&(h[...,0]<40))|((h[...,2]>120)&(h[...,0]>140)&(h[...,0]<172)&(h[...,1]>60)&(np.hypot(np.mgrid[:c.shape[0],:c.shape[1]][1]-460,np.mgrid[:c.shape[0],:c.shape[1]][0]-235)<190))).astype(np.uint8); key=cv2.morphologyEx(key,cv2.MORPH_CLOSE,np.ones((25,25),np.uint8)); n,lab,sta,_=cv2.connectedComponentsWithStats(key); key=(lab==1+np.argmax(sta[1:,4])).astype(np.uint8); cs,_=cv2.findContours(key,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); key[:]=0; cv2.drawContours(key,cs,-1,1,-1); key=cv2.GaussianBlur(cv2.erode(key,np.ones((5,5),np.uint8)).astype(np.float32),(0,0),1.8)
a=np.clip(key*1.3-.15,0,1); C=put('NodeCrest',np.dstack([clean_edge(c,a),(a*255).astype(np.uint8)]),260)
# crown with its gem
b=cv2.imread('/tmp/cut/boss4.png',-1)[:420]; k=np.zeros(b.shape[:2],np.uint8)
cv2.fillPoly(k,[np.int32([(100,0),(480,0),(480,120),(432,150),(422,204),(398,212),(292,316),(186,212),(160,208),(150,150),(100,120)])],255); k=cv2.GaussianBlur(k,(0,0),1.5).astype(np.float32)/255
a=np.clip((b[...,3].astype(np.float32)/255-.55)/.35,0,1)*k; D=put('NodeCrown',np.dstack([clean_edge(b[...,:3],a),(a*255).astype(np.uint8)]),250)
S=cv2.imread(__import__('glob').glob('/home/claude/sweetrealms/SweetRealms/Assets.xcassets/*/NodeStar.imageset/*.png')[0],-1)
cv2.imwrite('/tmp/x.jpg',np.hstack([cv2.copyMakeBorder((lambda o:(o[...,:3]*(o[...,3:]/255.)+np.float32([90,140,60])*(1-o[...,3:]/255.)).astype(np.uint8))(o),0,420-o.shape[0],0,10,0) for o in (A,B,C,D,cv2.resize(S,(300,300)))]))
