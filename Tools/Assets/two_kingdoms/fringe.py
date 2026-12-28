import cv2,numpy as np
W='/home/claude/sweetrealms/Art/Cast/Whole/'
for n in ('ReefIdle','EmberIdle'):
    p=cv2.imread(W+n+'.png',-1); a=p[...,3]; hv=cv2.cvtColor(p[...,:3],cv2.COLOR_BGR2HSV).astype(int); h,s,v=hv[...,0],hv[...,1],hv[...,2]
    c=((h>100)&(h<126)&(s>150)&(v<240)) if n[0]=='R' else ((h>112)&(h<156)&(s>60))
    c&=a>20; out=(a<40).astype(np.uint8); c=cv2.morphologyEx(c.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5)))
    k,l,st,_=cv2.connectedComponentsWithStats(c); touch=np.unique(l[cv2.dilate(out,np.ones((7,7)))>0]); dist=cv2.distanceTransform(1-out,cv2.DIST_L2,5)
    kill=np.isin(l,[t for t in touch if t])&(dist<(46 if n[0]=='R' else 60))
    if n[0]=='R': kill&=~((np.mgrid[0:a.shape[0],0:a.shape[1]][0]>260)&(np.mgrid[0:a.shape[0],0:a.shape[1]][0]<460)&(dist>26))
    else: q=np.zeros_like(kill); q[560:670,770:930]=True; kill|=q&(c>0)
    m=cv2.GaussianBlur(cv2.dilate(kill.astype(np.uint8)*255,np.ones((3,3))),(0,0),1.4).astype(np.float32)/255; A=a.astype(np.float32)/255*(1-np.clip(m*1.5-.2,0,1))
    k,l,st,_=cv2.connectedComponentsWithStats((A>.1).astype(np.uint8)); A*=l==1+np.argmax(st[1:,4])
    # colour under soft edges from inside
    solid=(A>.95).astype(np.float32); f=p[...,:3].astype(np.float32); num=cv2.GaussianBlur(f*solid[...,None],(0,0),3); den=cv2.GaussianBlur(solid,(0,0),3)[...,None]; t=np.clip((.95-A)/.3,0,1)[...,None]; f=np.where(den>.02,f*(1-t)+num/np.maximum(den,.02)*t,f)
    cv2.imwrite(W+n+'.png',np.dstack([f.clip(0,255),A*255]).round().astype(np.uint8))
AS='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/AtlasLife/'
for n,hue in (('SignSapphire',(100,130)),('SignEmber',(0,0))):
    P=f'{AS}{n}.imageset/{n}.png'; p=cv2.imread(P,-1); w=p.shape[1]//2; p=np.hstack([p[:,:w],p[:,:w][:,::-1]]); hv=cv2.cvtColor(p[...,:3],cv2.COLOR_BGR2HSV); y,x=np.mgrid[0:p.shape[0],0:p.shape[1]]
    c=(((hv[...,0]>100)&(hv[...,0]<130)&(hv[...,2]<190)) if n[4]=='S' else (((hv[...,0]>168)|(hv[...,0]<4))&(hv[...,2]<215)))&(y>p.shape[0]*.38)&(y<p.shape[0]*.88)
    k,l,st,_=cv2.connectedComponentsWithStats(cv2.erode(c.astype(np.uint8),np.ones((3,3)))); m=cv2.dilate((l==1+np.argmax(st[1:,4])).astype(np.uint8),np.ones((3,3))); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((31,31))).astype(np.float32); f=p[...,:3].astype(np.float32); z=cv2.erode(m,np.ones((9,9)))
    b=cv2.GaussianBlur(f*z[...,None],(0,0),40)/np.maximum(cv2.GaussianBlur(z,(0,0),40),.02)[...,None]; t=cv2.GaussianBlur(z,(0,0),5)[...,None]*z[...,None]*.92; p[...,:3]=(f*(1-t)+b*t).clip(0,255); cv2.imwrite(P,p); cv2.imwrite(f'/tmp/{n}.png',p); print(n,p.shape)
