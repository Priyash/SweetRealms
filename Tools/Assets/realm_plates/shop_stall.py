"""The owner's shop screen, cleared of words and split into a stall and its cards.
Input: ShopNew.png, a 4x ESRGAN enlargement of the shop screen. python shop_stall.py ShopNew.png OUT_DIR"""
import cv2,numpy as np,sys,os
I=cv2.imread(sys.argv[1]).astype(np.float32); O=sys.argv[2]; X0=36; I=I[:,X0:1884]; H,W=I.shape[:2]
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def grain(h,w,a=2.0,s=3): return (cv2.GaussianBlur(np.random.default_rng(s).normal(0,1,(h,w)).astype(np.float32),(0,0),1.5)*a)[...,None]
def spread(c,good,sig):
    f=None
    for s in sig:
        k=max(1,int(s/6)); g=cv2.resize(good,None,fx=1/k,fy=1/k,interpolation=cv2.INTER_AREA); q=cv2.resize(c*good[...,None],(g.shape[1],g.shape[0]),interpolation=cv2.INTER_AREA); b=cv2.GaussianBlur(g,(0,0),s/k); v=cv2.GaussianBlur(q,(0,0),s/k)/np.maximum(b,1e-5)[...,None]; b=cv2.resize(b,(c.shape[1],c.shape[0])); v=cv2.resize(v,(c.shape[1],c.shape[0]),interpolation=cv2.INTER_CUBIC); w=sm(.02,.2,b)[...,None]; f=v if f is None else f*(1-w)+v*w
    return f
def cloth(hue,sat=110,lo=60,hi=245): return lambda h:((h[...,0]>=hue[0])&(h[...,0]<=hue[1])&(h[...,1]>sat)&(h[...,2]>lo)&(h[...,2]<hi)) if hue[0]<hue[1] else (((h[...,0]>=hue[0])|(h[...,0]<=hue[1]))&(h[...,1]>sat)&(h[...,2]>lo)&(h[...,2]<hi))
def wipe(c,boxes,pad=70,sig=(90,45,22),soft=7,only=None):
    """Paints boxes over with the surface around them."""
    for x0,y0,x1,y1 in boxes:
        a,b,d,e=max(0,x0-pad),max(0,y0-pad),min(c.shape[1],x1+pad),min(c.shape[0],y1+pad); r=c[b:e,a:d]; k=np.zeros(r.shape[:2],np.float32); k[y0-b:y1-b,x0-a:x1-a]=1; good=1-cv2.dilate(k,np.ones((9,9),np.uint8)); good=good if only is None else good*cv2.erode(only(cv2.cvtColor(r.clip(0,255).astype(np.uint8),cv2.COLOR_BGR2HSV).astype(int)).astype(np.uint8),np.ones((13,13),np.uint8)); f=spread(r,good,sig)+grain(*k.shape); m=np.clip(cv2.GaussianBlur(cv2.dilate(k,np.ones((9,9),np.uint8)),(0,0),soft),0,1)[...,None]; c[b:e,a:d]=r*(1-m)+f*m
def rows(c,x0,y0,x1,y1,cols,soft=12):
    """Rebuilds a band line by line from clean columns; good for pills and cards lit from above."""
    xs=np.arange(x0,x1,dtype=np.float32); band=np.stack([np.median(c[y0:y1,v-4:v+5],1) for v in cols],1); g=np.hanning(9); g/=g.sum(); band=np.stack([np.stack([np.convolve(np.pad(band[:,i,ch],4,'edge'),g,'valid') for ch in range(3)],1) for i in range(len(cols))],1)
    f=np.stack([np.stack([np.interp(xs,cols,band[y,:,ch]) for ch in range(3)],1) for y in range(y1-y0)]); w=(sm(x0,x0+soft,xs)*(1-sm(x1-soft,x1,xs)))[None,:,None]; ys=np.arange(y1-y0,dtype=np.float32); w=w*(sm(-1,soft,ys)*(1-sm(y1-y0-soft,y1-y0,ys)))[:,None,None]; c[y0:y1,x0:x1]=c[y0:y1,x0:x1]*(1-w)+(f+grain(*f.shape[:2]))*w
def rounded(h,w,r,inset=2):
    z=4; m=np.zeros((h*z,w*z),np.uint8); a,b=inset*z,r*z; cv2.rectangle(m,(a+b,a),(w*z-a-b,h*z-a),255,-1); cv2.rectangle(m,(a,a+b),(w*z-a,h*z-a-b),255,-1); [cv2.circle(m,(x,y),b,255,-1) for x in(a+b,w*z-a-b) for y in(a+b,h*z-a-b)]; return cv2.GaussianBlur(cv2.resize(m,(w,h),interpolation=cv2.INTER_AREA).astype(np.float32)/255,(0,0),.9)
def save(n,c,a): cv2.imwrite(f'{O}/{n}.png',np.dstack([c.clip(0,255),a.clip(0,1)*255]).round().astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9]); print(n,c.shape[1],c.shape[0])
b=lambda x0,y0,x1,y1:(x0-X0,y0,x1-X0,y1)
# ---- cards, cut on their own outline
def card(n,box,r,edit):
    x0,y0,x1,y1=b(*box); c=I[y0:y1,x0:x1].copy(); edit(c,x0,y0); save(n,c,rounded(y1-y0,x1-x0,r))
def hero(c,x,y):
    q=lambda *v:(v[0]-X0-x,v[1]-y,v[2]-X0-x,v[3]-y); wipe(c,[q(945,770,1712,934),q(925,1130,1720,1405)],90,(150,80,40),14,cloth((122,168),45,120,252)); a=q(1125,975,1545,1070); wipe(c,[a],30,(60,30,14),5,cloth((168,8),110,120,250)); a=q(930,1462,1330,1590); rows(c,a[0],a[1],a[2],a[3],[a[0]-26,a[2]+26])
card('StallHero',(100,712,1836,1704),142,hero)
for n,(x0,x1) in dict(StallCoins=(112,672),StallGems=(688,1240),StallRoyal=(1256,1814)).items():
    def edit(c,x,y,x0=x0,x1=x1):
        w=c.shape[1]; rows(c,40,2098-y,w-40,2362-y,[34,w-34]); mid=w//2; rows(c,mid-165,2392-y,mid+165,2524-y,[mid-180,mid+180])
    card(n,(x0,1732,x1,2598),84,edit)
# ---- the stall itself: open shelves
c=I.copy(); wipe(c,[b(765,120,1185,300)],110,(90,45,22),6,cloth((136,162),130,138,235))
L,R,T,B=150-X0,1796-X0,350,2618; yy=np.arange(H,dtype=np.float32)
col=np.float32([[96,26,76],[84,22,68],[78,20,64],[92,28,82]]); pts=[T,1100,1900,B]; purple=np.stack([np.interp(yy,pts,col[:,k]) for k in range(3)],1)[:,None]
xs=np.arange(W,dtype=np.float32); vig=(1-.20*np.abs((xs-W/2)/(W/2))**2.4)[None,:,None]; fill=np.repeat(purple,W,1)*vig; shade=1-.42*np.exp(-np.clip(yy-T,0,None)/70)[:,None,None]; fill=fill*shade+grain(H,W,1.6)
# frame posts hidden behind the big card
for x0,x1 in ((60-X0,154-X0),(1792-X0,W)):
    up=c[500:640,x0:x1].mean(0); a0,a1=620,(2606 if x0<200 else 2462); g=up*np.interp(yy[a0:a1],[a0,a1],[1,.94])[:,None,None]; ww=(sm(a0,a0+40,yy[a0:a1])*(1-sm(a1-26,a1,yy[a0:a1])))[:,None,None]; keep=np.ones(x1-x0,np.float32); keep=(sm(0,18,np.arange(x1-x0)) if x0<200 else 1-sm(x1-x0-60,x1-x0-34,np.arange(x1-x0)))[None,:,None]; ww=ww*keep; c[a0:a1,x0:x1]=c[a0:a1,x0:x1]*(1-ww)+(g+grain(a1-a0,x1-x0))*ww
m=np.zeros((H,W),np.float32); m[T:B,L:R]=1
# scallops of the awning and the front flowers stay in front of the shelf
hsv=cv2.cvtColor(I.clip(0,255).astype(np.uint8),cv2.COLOR_BGR2HSV).astype(int); aw=((hsv[...,2]>105)&(yy[:,None]<404)&((hsv[...,0]>150)|(hsv[...,0]<30)|(hsv[...,1]<140))).astype(np.uint8); aw=cv2.morphologyEx(aw,cv2.MORPH_OPEN,np.ones((9,9),np.uint8)); aw[364:][((hsv[364:,:,0]>7)&(hsv[364:,:,0]<45))]=0; aw=cv2.morphologyEx(aw,cv2.MORPH_OPEN,np.ones((9,9),np.uint8)); n_,l_,st,_=cv2.connectedComponentsWithStats(aw); aw=np.isin(l_,[i for i in range(1,n_) if st[i,1]<330 and st[i,4]>900]).astype(np.uint8); aw[398:]=0
# hand-placed lower edge of the cloth, so nothing of the painted tabs is left hanging under it
edge=np.interp(xs,[0,205,310,318,440,452,640,650,740,1150,1165,1320,1335,W],[362,362,362,374,374,367,367,383,384,384,373,373,385,385]); aw[yy[:,None]>edge[None]]=0; m[cv2.dilate(aw,np.ones((3,3),np.uint8))>0]=0
fl=(((hsv[...,0]>158)|(hsv[...,0]<8))&(hsv[...,1]>70)&(hsv[...,2]>190)).astype(np.uint8); fl[:2440]=0; fl[:, 260-X0:1640-X0]=0; fl=cv2.morphologyEx(cv2.morphologyEx(fl,cv2.MORPH_OPEN,np.ones((9,9),np.uint8)),cv2.MORPH_CLOSE,np.ones((21,21),np.uint8)); m[cv2.dilate(fl,np.ones((5,5),np.uint8))>0]=0
m=cv2.GaussianBlur(m,(0,0),3.5)[...,None]; c=c*(1-m)+fill*m
# top and bottom melt into the realm behind; side edges are soft for wide screens
a=np.ones((H,W),np.float32)*sm(0,150,yy)[:,None]*(1-sm(H-190,H-10,yy))[:,None]*np.minimum(sm(0,46,xs),1-sm(W-46,W,xs))[None]
save('MenuPanelStall',c,a)
