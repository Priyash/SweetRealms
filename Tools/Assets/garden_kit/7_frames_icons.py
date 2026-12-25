from cut import *
# card frames, opened in the middle
for n,b in dict(FrameBlue=(139,180,255,316)).items():
    im=crop('collection_f4',b); a=crisp(biggest(matte(im))); h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); H,W=a.shape
    gold=(h[...,0]<30)&(h[...,1]>95)&(h[...,2]>125)|(h[...,2]>225)&(h[...,0]<34); yy,xx=np.mgrid[0:H,0:W]
    near=((np.abs(xx-W/2)/(W*.375))**5+(np.abs(yy-H*.535)/(H*.352))**5)<1; o=~gold|near; l,_=nd.label(o&(a>.5)); hole=l==l[H//2,W//2]; hole=nd.binary_opening(hole|near,iterations=9); hole=nd.binary_fill_holes(hole)&nd.binary_erosion(a>.5,iterations=10)
    save(n,im,a*(1-cv2.GaussianBlur(hole.astype(np.float32),(0,0),1.2)))
f=cv2.imread('out/FrameBlue.png',-1); H,W=f.shape[:2]; y=int(H*.86); x0,x1=int(W*.30),int(W*.70); f[y:,x0:x1]=np.linspace(0,1,x1-x0)[None,:,None]*f[y:,x1:x1+1].astype(float)+(1-np.linspace(0,1,x1-x0))[None,:,None]*f[y:,x0-1:x0].astype(float); cv2.imwrite('out/FrameBlue.png',f)
g=f.copy(); h=cv2.cvtColor(g[...,:3],cv2.COLOR_BGR2HSV); m=(h[...,0]>85)&(h[...,0]<130)&(np.arange(H)[:,None]<H*.2); h[...,0]=np.where(m,156,h[...,0]); g[...,:3]=cv2.cvtColor(h,cv2.COLOR_HSV2BGR); cv2.imwrite('out/FramePink.png',g)
import cv2 as c
B=c.imread('/home/claude/restore/S/gems.png'); 
C=c.imread('/home/claude/restore/S/collection.png'); E=c.imread('/home/claude/restore/S/events.png')
for n,S,b in [('DockHome',B,(32,588,74,630)),('DockAtlas',B,(104,594,152,632)),('DockPlay',B,(180,590,228,632)),('DockEvents',B,(264,588,304,630)),('DockCollection',B,(336,592,388,632)),('Clock',E,(198,350,238,386))]:
    x0,y0,x1,y1=[4*v for v in b]; im=S[y0:y1,x0:x1,:3]; save(n,im,crisp(biggest(matte(im))))
