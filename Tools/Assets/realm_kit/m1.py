from common import *
from isnet import matte
import os,sys; sys.path.insert(0,'/home/claude/sweetrealms/Tools/Assets/shop_picture')
S=2
def L(n): return cv2.imread(n+'2.png',-1)
def b2(b): return [int(v*S) for v in b]
def crop(i,b): a,t,c,d=b2(b); return i[t:d,a:c].copy()
def cols(im,x0,x1,ya,yb,ca,cb,w=3):
    im=im.astype(np.float32) if im.dtype==np.uint8 else im; x0,x1,ya,yb,ca,cb=[int(v*S) for v in (x0,x1,ya,yb,ca,cb)]; A=im[ya:yb,ca-w:ca+w+1,:3].mean(1); B=im[ya:yb,cb-w:cb+w+1,:3].mean(1); t=np.linspace(0,1,x1-x0)[None,:,None]; im[ya:yb,x0:x1,:3]=A[:,None]*(1-t)+B[:,None]*t; return im
def field(im,area,boxes,good,order=4,feather=9):
    """Smooth ground fitted to the clean pixels of `area`, laid over `boxes`."""
    H,W=im.shape[:2]; a,t,c,d=b2(area); ys,xs=np.mgrid[0:H,0:W]; X=(xs-(a+c)/2)/(c-a)*2; Y=(ys-(t+d)/2)/(d-t)*2; T=[X**i*Y**j for i in range(order+1) for j in range(order+1) if i+j<=order]; g=np.zeros((H,W),bool); g[t:d,a:c]=good[t:d,a:c]; s=np.where(g.ravel())[0]; s=s[np.random.default_rng(0).choice(len(s),min(60000,len(s)),False)]
    P=np.stack([q.ravel()[s] for q in T],1); y=im[...,:3].reshape(-1,3)[s].astype(float); w=np.ones(len(s))
    for _ in range(10): q=np.linalg.lstsq(P*w[:,None],y*w[:,None],rcond=None)[0]; e=np.abs(P@q-y).sum(1); w=1/(1+(e/10)**2)
    f=sum(T[k][...,None]*q[k] for k in range(len(T))).clip(0,255); m=np.zeros((H,W),np.uint8)
    for b in boxes: x0,y0,x1,y1=b2(b); cv2.rectangle(m,(x0,y0),(x1,y1),255,-1)
    w=cv2.GaussianBlur(cv2.dilate(m,np.ones((feather,feather))).astype(np.float32)/255,(0,0),feather/2)[...,None]; o=im.copy().astype(np.float32); o[...,:3]=o[...,:3]*(1-w)+f*w; return o.clip(0,255).astype(np.uint8)
def crisp(m,lo=.35,hi=.75): t=((m-lo)/(hi-lo)).clip(0,1); return cv2.GaussianBlur((t*t*(3-2*t)).astype(np.float32),(0,0),.8)
def big(m,k=.03): l,n=nd.label(m>.5); z=nd.sum(m>.5,l,range(1,n+1)); return m*nd.binary_dilation(np.isin(l,1+np.where(z>z.max()*k)[0]),iterations=5)
def save(n,im,a=None,trim=True):
    if a is None: o=im
    else:
        s=a>.97; i=nd.distance_transform_edt(~s,return_distances=False,return_indices=True); r=im[i[0],i[1],:3]; w=((.97-a)/.97).clip(0,1)[...,None]**.5; o=np.dstack([(im[...,:3]*(1-w)+r*w),a*255]).clip(0,255).astype(np.uint8)
    if trim: y,x=np.where(o[...,3]>5); o=o[max(0,y.min()-2):y.max()+3,max(0,x.min()-2):x.max()+3]
    cv2.imwrite(f'out/{n}.png',o); print(n,o.shape[1],'x',o.shape[0],flush=True); return o
hsv=lambda i:cv2.cvtColor(i[...,:3],cv2.COLOR_BGR2HSV)
def dark(i): h=hsv(i); return (h[...,0]>118)&(h[...,0]<150)&(h[...,2]<118)
if __name__=='__main__':
    C,D,G=L('C_nobadge'),L('D_nobadge'),L('G')
    p=field(C,(84,300,1048,1318),[(222,320,905,416),(92,416,1046,1098),(740,372,1048,440),(196,1090,938,1300)],dark(C)); p=cols(p,325,806,176,250,312,818).clip(0,255).astype(np.uint8) if 0 else field(p,(275,160,862,285),[(334,166,804,260)],(lambda h:(h[...,0]>138)&(h[...,0]<160)&(h[...,1]>120))(hsv(p)),3,7); save('PanelPowerUps',p,trim=False)
    q=field(D,(84,300,1040,1300),[(218,332,914,418),(205,424,905,490),(905,446,1000,490),(100,484,1026,758),(100,758,1024,1074),(232,1074,894,1290)],dark(D)); q=field(q,(285,165,850,310),[(330,186,806,278)],(lambda h:(h[...,0]>138)&(h[...,0]<166)&(h[...,1]>120))(hsv(q)),3,7)
    a=q[...,3].astype(np.float32); z=np.ones(a.shape,np.float32); z[:206*S,:258*S]=0; z[:104*S,:470*S]=0; z[:104*S,660*S:]=0; z[:92*S]=0; q[...,3]=(a*cv2.GaussianBlur(z,(0,0),3)).astype(np.uint8); save('PanelPowerGems',q[88*S:],trim=False)
    h=hsv(G); cream=(h[...,0]<22)&(h[...,1]<95)&(h[...,2]>205); g=field(G,(62,440,962,1310),[(66,464,960,892),(66,898,960,1304)],cream,3); g=field(g,(215,205,820,395),[(246,226,792,346)],(lambda h:(h[...,0]>138)&(h[...,0]<166)&(h[...,1]>120))(h),4,7); save('PanelCollections',g,trim=False)
    c=crop(G,(68,466,364,892)); H,W=c.shape[:2]; k=field(c,(12,14,284,414),[(16,30,280,268),(30,266,266,320),(32,322,268,400)],cream[466*S:892*S,68*S:364*S],2,7); save('PanelCard',np.dstack([k[...,:3],IMG((H,W),lambda c:rr(c,3*S,3*S,290*S,418*S,38*S))*255]).astype(np.uint8))
    e=cols(G,150,290,1204,1280,146,294); e=e[1204*S:1280*S,104*S:334*S]; save('PanelPill',np.dstack([e[...,:3],IMG(e.shape[:2],lambda c:rr(c,4*S,6*S,222*S,64*S,32*S))*255]).clip(0,255).astype(np.uint8))
    for n,b in dict(FamilyBloom=(80,494,346,734),FamilyCrystals=(396,490,634,732),FamilyElixirs=(704,486,914,732),FamilyArtifacts=(98,916,338,1144),FamilyCompanions=(390,930,642,1142),FamilyRelics=(686,918,942,1136)).items(): i=crop(G,b); save(n,i,crisp(big(matte(i[...,:3]))))
    u=cols(C,305,832,1180,1286,300,838); u=u[1088*S:1316*S,190*S:944*S].clip(0,255).astype(np.uint8); save('PanelButton',u,crisp(big(matte(u[...,:3]))))
    u=cols(C,306,826,332,404,300,832); u=u[314*S:420*S,214*S:914*S].clip(0,255).astype(np.uint8); m=crisp(big(matte(u[...,:3]))); save('PanelBanner',u,cv2.GaussianBlur(nd.binary_fill_holes(m>.5).astype(np.float32),(0,0),1))
    u=cols(C,482,670,712,766,476,676); u=u[698*S:780*S,424*S:726*S].clip(0,255).astype(np.uint8); m=crisp(big(matte(u[...,:3]))); save('PanelLabel',u,cv2.GaussianBlur(nd.binary_fill_holes(m>.5).astype(np.float32),(0,0),1))
    u=crop(C,(440,630,578,712)); u=np.hstack([u,u[:,::-1]]); save('Pedestal',u,crisp(big(matte(u[...,:3]))))
