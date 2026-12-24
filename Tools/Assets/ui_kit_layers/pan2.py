from pan import *
CREAM=lambda c:np.median(np.vstack([c[:6].reshape(-1,3),c[-6:].reshape(-1,3),c[:,:6].reshape(-1,3),c[:,-6:].reshape(-1,3)]),0)
def key(name,img,box,t0=26,t1=58,only=1):
    x0,y0,x1,y1=box; c=img[y0:y1,x0:x1]; m=np.clip((alpha(c).clip(0,1)-.1)/.6,0,1); lab=cv2.cvtColor(cv2.GaussianBlur(c,(0,0),1.2),cv2.COLOR_BGR2LAB).astype(np.float32); bg=cv2.cvtColor(CREAM(c)[None,None].astype(np.uint8),cv2.COLOR_BGR2LAB)[0,0].astype(np.float32)
    d=np.sqrt((((lab-bg)*[.55,1.5,1.5])**2).sum(-1)); q=np.clip((d-t0)/(t1-t0),0,1); r=np.maximum(q,m); s=(r>.45).astype(np.uint8); inv=1-s; n,l,st,_=cv2.connectedComponentsWithStats(inv)
    for i in range(1,n):
        if st[i,4]<700: r[l==i]=1
    r=cv2.GaussianBlur(r.astype(np.float32),(0,0),1.1); save(name,c,big(np.clip(r*1.25-.12,0,1),only)); 
def lpr(img,rects,s=.4,polys=()):
    z=np.zeros(img.shape[:2],np.uint8)
    for r in rects: cv2.rectangle(z,r[:2],r[2:],1,-1)
    for p in polys: cv2.fillPoly(z,[np.array(p,np.int32)],1)
    return lp(img,z,s)
def opaque(name,img,k=1,q=92): cv2.imwrite(OUT+name+'.jpg',cv2.resize(img,None,fx=k,fy=k,interpolation=cv2.INTER_AREA) if k!=1 else img,[cv2.IMWRITE_JPEG_QUALITY,q]); print(name,img.shape)
if __name__=='__main__':
    for n,b in dict(i_bloom=(82,398,292,598),i_crystals=(330,398,516,592),i_elixir=(568,390,736,592),i_artifact=(84,762,292,948),i_butterfly=(320,762,522,944),i_crown=(556,760,756,934)).items(): key(n,C,b)
    for n,b in dict(s_coins=(34,932,238,1074),s_tray=(280,930,490,1074),s_royal=(538,932,732,1074)).items(): key(n,S,b)
    for n,cx in dict(n_shop=182,n_atlas=472,n_events=752,n_coll=1030).items(): disc(n,K,cx,1522,122,120)
    # painted Play plate without its lettering
    p=lpr(K,[(548,1160,840,1342)]); c=p[1096:1420,196:1016]; a=np.clip((alpha(c).clip(0,1)-.05)/.45,0,1); z=np.zeros(a.shape,np.uint8); z=cv2.morphologyEx((a>.5).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((31,31))); n,l,st,_=cv2.connectedComponentsWithStats(1-z)
    for i in range(1,n):
        if st[i,4]<4000: z[l==i]=1
    a=np.maximum(a,cv2.GaussianBlur(cv2.erode(z,np.ones((5,5))).astype(np.float32),(0,0),2)); save('playplate',c,big(a))
    # level bar
    q=1.509; P=lambda *r:tuple(int(v*q) for v in r); h=lpr(HU,[P(595,18,935,88),P(470,150,1095,372),P(1245,105,1425,310)]); a=np.load('kit/huda.npy'); z=np.zeros(a.shape,np.uint8)
    for r in (P(430,120,1170,385),P(1225,120,1440,330),P(520,15,1010,100)): cv2.rectangle(z,r[:2],r[2:],1,-1)
    cv2.circle(z,P(213,250),int(180*q),1,-1); a=np.maximum(a,cv2.GaussianBlur(z.astype(np.float32),(0,0),2)); kl=np.zeros(a.shape,np.uint8); cv2.fillPoly(kl,[np.array([P(*v) for v in ((0,0),(272,0),(262,45),(235,62),(150,72),(105,98),(62,88),(40,92),(20,120),(0,200))],np.int32)],1); a*=1-cv2.GaussianBlur(kl.astype(np.float32),(0,0),3); save('hud',h,big(a),.75)
    # event scenes without lettering, gift lifted off
    for n,(y0,y1) in dict(ev_blossom=(396,616),ev_crystal=(666,882),ev_treasure=(926,1152)).items():
        c=E[y0:y1,78:756]; H0=y1-y0; c=lpr(c,[(175,20,560,H0-14),(545,24,674,H0-8)],.5); opaque(n,c)
    Bd=f('PBoard',566); disc('prism',Bd,1078,1090,318,322,.75); cv2.imwrite('kit/PBoard.png',Bd)
    # panels
    def pal(img,top,wall):
        g=cv2.GaussianBlur(img,(0,0),1).max(-1).astype(np.float32); a=np.clip((g-92)/60,0,1); a[:, :8]=0; a[:8]=0; a[:, -14:]=0; x0,x1,yb=wall; a[top:,x0:x1]=1; a[top:,x1+9:]=0; a[top:,:max(x0-9,0)]=0; return a
    def parch(img,box):
        x0,y0,x1,y1=box; o=img.astype(np.float32); L=cv2.blur(o[y0:y1,x0-5:x0],(1,31)).mean(1); R=cv2.blur(o[y0:y1,x1:x1+5],(1,31)).mean(1); t=np.linspace(0,1,x1-x0)[None,:,None]; n=np.random.default_rng(1).normal(0,2.2,(y1-y0,x1-x0,1)); f0=L[:,None]*(1-t)+R[:,None]*t+n+7*np.sin(np.pi*t); z=np.zeros(img.shape[:2],np.float32); z[y0:y1,x0:x1]=1; z=cv2.GaussianBlur(z,(0,0),4)[...,None]; o2=o.copy(); o2[y0:y1,x0:x1]=f0; return (o*(1-z)+o2*z).clip(0,255).astype(np.uint8)
    import pickle; pickle.dump((C,E,S),open('kit/panels.pkl','wb'))
    At=f('PAtlas',150); cv2.imwrite('kit/PAtlas.png',At)
    t=[]
    for n in 'i_bloom i_crystals i_elixir i_artifact i_butterfly i_crown s_coins s_tray s_royal n_shop n_atlas n_events n_coll playplate hud prism ev_blossom ev_crystal ev_treasure'.split():
        i=cv2.imread(OUT+n+'.png',-1); i=np.dstack([cv2.imread(OUT+n+'.jpg'),]) if i is None else i; i=np.dstack([i,np.full(i.shape[:2],255,np.uint8)]) if i.shape[2]==3 else i
        a=i[...,3:]/255.; v=(i[...,:3]*a+np.array((90,200,110))*(1-a)).astype(np.uint8); s=min(330/v.shape[1],220/v.shape[0]); v=cv2.resize(v,None,fx=s,fy=s,interpolation=3); w0=np.zeros((225,336,3),np.uint8); w0[:v.shape[0],:v.shape[1]]=v; t.append(w0)
    while len(t)%5: t.append(t[0]*0)
    A=np.vstack([np.hstack(t[i:i+5]) for i in range(0,len(t),5)]); at=cv2.resize(At,(int(At.shape[1]*900/At.shape[0]),900)); cv2.imwrite('c.jpg',np.hstack([A,at]))
