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
def ground(im,area,boxes,like,tones,dim=.13,soft=5):
    """One smooth ground for the whole inside: under the old pieces and wherever the picture shows bare ground."""
    H,W=im.shape[:2]; a,t,c,d=b2(area); R=np.zeros((H,W),bool); R[t:d,a:c]=1; m=np.zeros((H,W),np.uint8)
    for b in boxes: x0,y0,x1,y1=b2(b); cv2.rectangle(m,(x0,y0),(x1,y1),1,-1)
    yy=((np.arange(H)-t)/(d-t)).clip(0,1); xx=((np.arange(W)-a)/(c-a)*2-1).clip(-1,1); v=np.stack([np.interp(yy,np.linspace(0,1,len(tones)),[q[k] for q in tones]) for k in (2,1,0)],1); f=(v[:,None]*(1-dim*np.abs(xx)**2.5)[None,:,None]+np.random.default_rng(1).normal(0,.9,(H,W,1))).astype(np.float32); g=nd.binary_opening(like&R,iterations=2)|(m>0)
    g=nd.binary_closing(np.pad(g,20),iterations=6)[20:-20,20:-20]&(like|(m>0)|~R) if 0 else g
    l,n=nd.label(~g&R); z=nd.sum(~g&R,l,range(n+1)); g|=np.isin(l,np.where(z<900)[0])&R     # sparkles
    w=cv2.GaussianBlur(g.astype(np.float32),(0,0),soft/2)[...,None]; o=im.copy(); o[...,:3]=(im[...,:3]*(1-w)+f[...,:3]*w).clip(0,255); return o
if __name__=='__main__':
    C,G=L('C_nobadge'),L('G'); h=hsv(C); dk=(h[...,0]>112)&(h[...,0]<158)&(h[...,2]<135)&(h[...,1]>90)
    p=ground(C,(80,288,1050,1322),[(218,316,910,420),(90,412,1048,1100),(730,366,1050,440),(192,1088,942,1318)],dk,[(46,18,88),(64,30,118),(62,26,110),(52,16,86)]); p=field(p,(275,160,862,285),[(334,166,804,260)],(lambda h:(h[...,0]>138)&(h[...,0]<160)&(h[...,1]>120))(hsv(p)),3,7); save('PanelViolet',p,trim=False)
    h=hsv(G); cream=(h[...,0]<24)&(h[...,1]<112)&(h[...,2]>178); a=G[...,3].astype(np.float32)/255
    # the shine round the book was painted on black: turn it into light
    im=G[...,:3].astype(np.float32); v=im.max(2); box=np.zeros(v.shape,bool); box[:212*S,318*S:712*S]=1; out=nd.distance_transform_edt(a>.5); sh=box&(h[...,0]<36)&(v<235)&(out<34*S)&(h[...,1]>60); l,_=nd.label(sh|(a<.5)); e=np.unique(l[0]); sh&=np.isin(l,e[e>0]); q=cv2.GaussianBlur(sh.astype(np.float32),(0,0),1.5)
    lum=(v/225).clip(.001,1); un=(im/np.maximum(lum,.05)[...,None]).clip(0,255); im=im*(1-q[...,None])+un*q[...,None]; a=a*(1-q)+a*q*lum**1.15
    G[...,:3]=im; G[...,3]=a*255
    g=ground(G,(56,430,968,1330),[(64,462,962,900),(64,894,962,1302),(332,1296,690,1330),(98,1299,334,1317),(690,1299,926,1317)],cream,[(251,219,188),(253,226,197),(251,221,190),(247,209,175)],.03); g=field(g,(215,205,820,395),[(246,226,792,346)],(lambda h:(h[...,0]>138)&(h[...,0]<166)&(h[...,1]>120))(h),4,7); save('PanelCollections',g,trim=False)
    i=crop(G,(686,918,942,1136)); q=hsv(i); m=nd.binary_opening((q[...,1]>165)&(q[...,2]>70)|(q[...,0]>120),iterations=5); save('FamilyRelics',i,crisp(big(np.maximum(cv2.GaussianBlur(m.astype(np.float32),(0,0),1.6),matte(i[...,:3])))))
    for n,b in dict(FamilyBloom=(80,494,346,734)).items(): i=crop(G,b); q=hsv(i); m=nd.binary_opening(((q[...,1]>165)&(q[...,2]>70))|((q[...,0]>32)&(q[...,1]>70))|((q[...,1]>135)&(q[...,2]<150)),iterations=2); m=nd.binary_fill_holes(m); save(n,i,crisp(big(cv2.GaussianBlur(nd.binary_erosion(m,iterations=1).astype(np.float32),(0,0),1.4))))
    u=cols(C,305,832,1182,1263,300,838); u=u[1088*S:1316*S,190*S:944*S].clip(0,255).astype(np.uint8); save('PanelButton',u,crisp(big(matte(u[...,:3]))))
    u=cols(C,306,826,334,403,300,832); u=cols(u,480,660,316,334,470,672); u=u[322*S:420*S,214*S:914*S].clip(0,255).astype(np.uint8); m=crisp(big(matte(u[...,:3]))); save('PanelBanner',u,cv2.GaussianBlur(nd.binary_fill_holes(m>.5).astype(np.float32),(0,0),1))
    u=cols(C,482,670,704,768,474,678); u=u[705*S:780*S,424*S:726*S].clip(0,255).astype(np.uint8); m=crisp(big(matte(u[...,:3]))); save('PanelLabel',u,cv2.GaussianBlur(nd.binary_fill_holes(m>.5).astype(np.float32),(0,0),1))
    u=crop(C,(446,636,577,703)); u=np.hstack([u,u[:,::-1]]); H,W=u.shape[:2]
    def disc(c): c.save(); c.translate(W/2,32*S); c.scale(W/2-4,28*S); c.arc(0,0,1,0,math.tau); c.restore(); c.fill(); c.move_to(4,32*S); c.line_to(10,H); c.line_to(W-10,H); c.line_to(W-4,32*S); c.close_path()
    save('Pedestal',u,IMG((H,W),disc),trim=False)
