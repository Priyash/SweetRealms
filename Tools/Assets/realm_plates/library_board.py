"""Second pass over the owner's boards: Shop, Power-Ups and Collection panels, home buttons,
boosters, and see-through locks. Input: 4x ESRGAN crops. python library_board.py UP_DIR OUT_DIR"""
import ast,cv2,numpy as np,os,sys
U,O=sys.argv[1:3]
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'menu_board.py')).read(); tree=ast.parse(src)
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
exec(compile(ast.Module([n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name in('save','bleed','stadium','crop','shape')],[]),'menu_board','exec'))
rd=lambda n:cv2.imread(f'{U}/{n}.png')
hsv=lambda i:cv2.cvtColor(i,cv2.COLOR_BGR2HSV).astype(int)
def biggest(a): n,l,st,_=cv2.connectedComponentsWithStats(a.astype(np.uint8)); return (l==1+np.argmax(st[1:,4])).astype(np.uint8)
def fill(a): c,_=cv2.findContours(a.astype(np.uint8),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); z=np.zeros(a.shape,np.uint8); cv2.drawContours(z,c,-1,1,-1); return z
def trim(o,p=2): ys,xs=np.where(o[...,3]>6); return o[max(0,ys.min()-p):ys.max()+p+1,max(0,xs.min()-p):xs.max()+p+1]
def spread(c,good,sig):
    """Rebuilds a surface from its own clean pixels, coarse to fine."""
    f=None
    for s in sig: g=cv2.GaussianBlur(good,(0,0),s); v=cv2.GaussianBlur(c*good[...,None],(0,0),s)/np.maximum(g,1e-5)[...,None]; w=sm(.02,.2,g)[...,None]; f=v if f is None else f*(1-w)+v*w
    return f
def paper(c,k,good,seed=9,amp=3.0):
    d=8; H,W=k.shape; small=lambda a:cv2.resize(a,(W//d,H//d),interpolation=cv2.INTER_AREA); g=small(good.astype(np.float32)); q=small(c*good[...,None].astype(np.float32)); f=None
    for s in (70,34,16,7): a=cv2.GaussianBlur(g,(0,0),s); v=cv2.GaussianBlur(q,(0,0),s)/np.maximum(a,1e-5)[...,None]; w=sm(.02,.2,a)[...,None]; f=v if f is None else f*(1-w)+v*w
    f=cv2.resize(f,(W,H),interpolation=cv2.INTER_CUBIC); r=np.random.default_rng(seed); f+=(cv2.GaussianBlur(r.normal(0,1,(H,W)),(0,0),1.6)*amp)[...,None]; near=cv2.GaussianBlur(cv2.dilate(k,np.ones((141,141),np.uint8)).astype(np.float32),(0,0),34)*cv2.GaussianBlur(good.astype(np.float32),(0,0),8); w=np.clip(np.maximum(cv2.GaussianBlur(cv2.dilate(k,np.ones((9,9),np.uint8)).astype(np.float32),(0,0),4),near),0,1)[...,None]; return c*(1-w)+f*w
def words(c,b):
    """White lettering on cloth or enamel."""
    x0,y0,x1,y1=b; r=c[y0:y1,x0:x1].astype(np.uint8); h=hsv(r); ink=((h[...,1]<125)&(h[...,2]>150)).astype(np.uint8); ink=cv2.morphologyEx(ink,cv2.MORPH_OPEN,np.ones((5,5),np.uint8)); n,l,st,_=cv2.connectedComponentsWithStats(ink); keep=np.isin(l,[i for i in range(1,n) if st[i,4]>120 and st[i,1]>2 and st[i,2]<st[i,3]*6]).astype(np.uint8)
    k=cv2.dilate(keep,cv2.getStructuringElement(2,(27,27))); k[12:]|=k[:-12].copy(); good=((k==0)&(h[...,1]>110)).astype(np.float32); f=spread(r.astype(np.float32),good,(90,45,24,12)); w=np.clip(cv2.GaussianBlur(k.astype(np.float32),(0,0),4)[...,None]*1.5,0,1); c[y0:y1,x0:x1]=r*(1-w)+f*w
def rects(shape,q,rs): k=np.zeros(shape,np.uint8); [cv2.rectangle(k,(int(a*q),int(b*q)),(int(c*q),int(d*q)),1,-1) for a,b,c,d in rs]; return k
# ---- panels. Coordinates were read from a sheet scaled so that full = sheet * q
def panel(n,im,q,x0,text,content,surface,extra=(),drop=()):
    c=im.astype(np.float32).copy(); H,W=c.shape[:2]; h=hsv(im); gold=((h[...,0]>8)&(h[...,0]<34)&(h[...,1]>105)&(h[...,2]>120)).astype(np.uint8); s=cv2.resize(gold,None,fx=.5,fy=.5,interpolation=0); s=cv2.morphologyEx(s,cv2.MORPH_CLOSE,cv2.getStructuringElement(2,(25,25))); a=fill(biggest(s))
    for e in extra: cv2.circle(a,(int((e[0]-x0)*q/2),int(e[1]*q/2)),int(e[2]*q/2),1,-1)
    # the closing step rounds hollows in; take them back wherever the backdrop shows
    v=cv2.resize(h[...,2].astype(np.uint8),(a.shape[1],a.shape[0]),interpolation=cv2.INTER_AREA); hue=cv2.resize(h[...,0].astype(np.uint8),(a.shape[1],a.shape[0]),interpolation=0); inner=cv2.erode(a,cv2.getStructuringElement(2,(61,61))); goldish=cv2.dilate(cv2.resize(gold,(a.shape[1],a.shape[0]),interpolation=0),np.ones((3,3),np.uint8)); red=((hue<8)|(hue>168))&(v>110); a=((a>0)&((inner>0)|(goldish>0)|red|(v>150))).astype(np.uint8); a=biggest(cv2.morphologyEx(a,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))); a=fill(a) if not drop else a
    A=sm(.38,.84,cv2.resize(cv2.GaussianBlur(a.astype(np.float32),(0,0),1.2),(W,H),interpolation=cv2.INTER_CUBIC)); words(c,[int((text[0]-x0)*q),int(text[1]*q),int((text[2]-x0)*q),int(text[3]*q)])
    k=rects((H,W),q,[(a_-x0,b,c_-x0,d) for a_,b,c_,d in content]); hh=hsv(c.clip(0,255).astype(np.uint8)); good=surface(hh)&(A>.95)&(k==0); good=cv2.erode(cv2.morphologyEx(good.astype(np.uint8),cv2.MORPH_OPEN,np.ones((7,7),np.uint8)),np.ones((9,9),np.uint8)); c=paper(c,k,good)
    o=np.dstack([bleed(c,A),A*255]); save(n,o); print(n,o.shape,float(good.mean())); return o
z=1500/1249; pq=z/.8446; P=rd('PowFrame'); C=rd('ColFrame'); S=rd('ShopFrame'); dark=lambda h:(h[...,0]>118)&(h[...,0]<158)&(h[...,2]>38)&(h[...,2]<112)&(h[...,1]>60)
panel('PanelPowers',P,pq,852,(1085,85,1460,165),[(925,232,1622,1046)],dark)
brown=lambda h:((h[...,0]<16)|(h[...,0]>172))&(h[...,1]>40)&(h[...,1]<150)&(h[...,2]>70)&(h[...,2]<175)
panel('PanelCollection',C,pq,1708,(1955,85,2310,165),[(1785,222,2492,328),(1780,372,2500,968)],brown,extra=((2490,112,51),))
if os.path.exists(U+'/ShopFoot.png'):
    F=rd('ShopFoot'); top=(1200-646)*4; full=np.zeros((top+F.shape[0],1664,3),np.uint8); full[:S.shape[0]]=S; t=np.clip((np.arange(top,S.shape[0])-top-60)/60,0,1)[:,None,None]; full[top:S.shape[0]]=S[top:]*(1-t)+F[:S.shape[0]-top]*t; full[S.shape[0]:]=F[S.shape[0]-top:]; cv2.imwrite(U+'/ShopFull.png',full); print('shop',full.shape)
# ---- see-through locks and boosters
L=rd('LockRow'); B=rd('BoostRow'); lq,bq=1.790,1.641
def cell(im,q,b,t): return im[int((b[1]-t)*q):int((b[3]-t)*q),int(b[0]*q):int(b[2]*q)].copy()
def solid(n,im,sat=90,val=118,close=9,it=5):
    lab=cv2.cvtColor(im,cv2.COLOR_BGR2LAB).astype(np.float32); e=np.concatenate([lab[:6].reshape(-1,3),lab[-6:].reshape(-1,3)]); d=np.linalg.norm(lab-np.median(e,0),axis=2); h=hsv(im); m=np.full(d.shape,cv2.GC_PR_BGD,np.uint8); m[d>38]=cv2.GC_PR_FGD; m[(d>75)&(h[...,2]>val)]=cv2.GC_FGD; m[(d<18)|((h[...,2]<112)&(d<52))|(((h[...,0]<13)|(h[...,0]>163))&(h[...,2]<172)&(d<92))]=cv2.GC_BGD; cv2.grabCut(im,m,None,np.zeros((1,65)),np.zeros((1,65)),it,cv2.GC_INIT_WITH_MASK); a=((m==1)|(m==3)).astype(np.uint8); a=cv2.morphologyEx(a,cv2.MORPH_OPEN,cv2.getStructuringElement(2,(7,7))); a=cv2.morphologyEx(a,cv2.MORPH_CLOSE,cv2.getStructuringElement(2,(close,close))); return a
for n,b in dict(BoosterMallet=(18,1262,285,1530),BoosterRockets=(312,1276,545,1530),BoosterGift=(570,1284,825,1530),BoosterBlast=(840,1263,1090,1530),ButterflyJewel=(1104,1254,1440,1516),BoosterCrate=(1432,1254,1692,1530)).items():
    im=cell(B,bq,b,1250); a=biggest(solid(n,im)); h=hsv(im); a=biggest(cv2.morphologyEx((a&~((h[...,2]<168)&(h[...,1]<195)).astype(np.uint8)).astype(np.uint8),cv2.MORPH_OPEN,np.ones((5,5),np.uint8))) if n=='ButterflyJewel' else fill(a); shape(n,im,a)
def held(n,b): im=cell(L,lq,b,985); return im,hsv(im)
im,h=held('ice',(24,1012,268,1232)); a=fill(biggest(solid('',im))).astype(np.float32); a=sm(.4,.84,cv2.GaussianBlur(a,(0,0),1.4)); y,x=np.mgrid[0:a.shape[0],0:a.shape[1]]; ys,xs=np.where(a>.5); r=np.maximum(np.abs((x-xs.mean())/(np.ptp(xs)/2)),np.abs((y-ys.mean())/(np.ptp(ys)/2))); light=h[...,2]/255.*(1-h[...,1]/255.*.8); see=np.clip(.20+.75*sm(.62,.98,r)+.85*sm(.42,.85,light),0,.96); save('LockIce',trim(np.dstack([bleed(im,a,4),a*see*255])))
im,h=held('honey',(768,1013,988,1232)); im[((h[...,0]>165)|(h[...,0]<9))&(h[...,2]<190)]=im[-4,-4]; h=hsv(im); a=fill(biggest(solid('',im))).astype(np.float32); a=sm(.4,.84,cv2.GaussianBlur(a,(0,0),1.4)); y,x=np.mgrid[0:a.shape[0],0:a.shape[1]]; ys,xs=np.where(a>.5); u=(y-ys.min())/np.ptp(ys); r=np.maximum(np.abs((x-xs.mean())/(np.ptp(xs)/2)),np.abs((y-ys.mean())/(np.ptp(ys)/2))); light=sm(.80,1.0,h[...,2]/255.)*sm(.75,.45,h[...,1]/255.); see=np.clip(.26+.72*sm(.66,.98,r)+.70*(1-sm(.18,.36,u))+.6*light,0,.95); save('LockHoney',trim(np.dstack([bleed(im,a,4),a*see*255])))
im,h=held('chain',(292,1006,534,1232)); g=((h[...,0]>7)&(h[...,0]<34)&(h[...,1]>96)&(h[...,2]>66)).astype(np.uint8); g=cv2.morphologyEx(cv2.morphologyEx(g,cv2.MORPH_OPEN,np.ones((3,3),np.uint8)),cv2.MORPH_CLOSE,np.ones((7,7),np.uint8)); body=np.zeros_like(g); hh,ww=g.shape; ly0,ly1,lx0,lx1=int(.45*hh),int(.86*hh),int(.28*ww),int(.76*ww); body[ly0:ly1,lx0:lx1]=1; f_=fill(cv2.morphologyEx(g*body,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8))); lock=np.zeros_like(g); lock[int(.57*hh):ly1]=f_[int(.57*hh):ly1]; g=cv2.dilate(g|lock,cv2.getStructuringElement(2,(5,5))); n_,l_,st,_=cv2.connectedComponentsWithStats(g); g=np.isin(l_,[i for i in range(1,n_) if st[i,4]>260]).astype(np.uint8); shape('LockChain',im,g)
im,h=held('vine',(990,1000,1214,1234)); g=((h[...,0]>17)&(h[...,0]<62)&(h[...,1]>105)&(h[...,2]>52)).astype(np.uint8); g=cv2.morphologyEx(cv2.morphologyEx(g,cv2.MORPH_OPEN,np.ones((3,3),np.uint8)),cv2.MORPH_CLOSE,np.ones((7,7),np.uint8)); shape('LockVine',im,biggest(cv2.dilate(g,cv2.getStructuringElement(2,(5,5)))))

# ---- shop. Sheet coordinates; the painting continues below the first crop.
if os.path.exists(U+'/ShopFull.png'):
    X=rd('ShopFull'); q=2464/1249; c=X.astype(np.float32).copy(); H,W=c.shape[:2]; h=hsv(X); s2=lambda a,m=cv2.INTER_AREA:cv2.resize(a,(W//2,H//2),interpolation=m); hh=hsv(s2(X)); m=np.full((H//2,W//2),cv2.GC_PR_BGD,np.uint8); v,sa,hu=hh[...,2],hh[...,1],hh[...,0]; m[v>120]=cv2.GC_PR_FGD; m[(v>168)&(sa>60)]=cv2.GC_FGD; m[v<70]=cv2.GC_BGD
    R2=lambda a,b,e,d:(int(b*q/2),int(d*q/2),int(a*q/2),int(e*q/2)); y0,y1,x0,x1=R2(62,230,804,1260); m[y0:y1,x0:x1]=cv2.GC_FGD
    for b in ((0,0,14,1340),(0,0,340,86),(545,0,843,92),(846,0,860,1340)): y0,y1,x0,x1=R2(b[0],b[1],b[2],b[3]); m[y0:y1,x0:x1]=cv2.GC_BGD
    cv2.grabCut(s2(X),m,None,np.zeros((1,65)),np.zeros((1,65)),4,cv2.GC_INIT_WITH_MASK); a=biggest(((m==1)|(m==3)).astype(np.uint8)); u=np.arange(H//2)[:,None]; dusk=(v<150)&(hu>104)&(hu<160); a[(u<int(88*q/2))&dusk]=0; low=(u>int(1165*q/2)); g_=(hu>7)&(hu<32)&(sa>120)&(v>130); lf=(hu>32)&(hu<90)&(sa>70)&(v>70); cr=(v>150)&(sa>70); col=np.arange(W//2)[None]; mid=(col>int(150*q/2))&(col<int(690*q/2)); a[low&mid&~(g_|lf|(cr&((col<int(215*q/2))|(col>int(630*q/2)))))]=0
    # under the gold rim there is only open air
    a=fill(biggest(cv2.morphologyEx(a,cv2.MORPH_OPEN,cv2.getStructuringElement(2,(7,7))))); inv=1-a; n_,l_,st,_=cv2.connectedComponentsWithStats(inv); [a.__setitem__(l_==i,1) for i in range(1,n_) if st[i,4]<1600]; A=sm(.38,.84,cv2.resize(cv2.GaussianBlur(a.astype(np.float32),(0,0),1.2),(W,H),interpolation=cv2.INTER_CUBIC))
    words(c,[int(335*q),int(112*q),int(530*q),int(196*q)]); k=rects((H,W),q,[(64,300,798,1158)]); h2=hsv(c.clip(0,255).astype(np.uint8)); good=(h2[...,0]>128)&(h2[...,0]<156)&(h2[...,1]>105)&(h2[...,2]>50)&(h2[...,2]<150)&(k==0)&(A>.9); good=cv2.erode(good.astype(np.uint8),np.ones((9,9),np.uint8)); c=paper(c,k,good); r_=np.clip(np.minimum(np.arange(W),np.arange(W)[::-1])/34,0,1); A=A*(r_*r_*(3-2*r_))[None]; save('PanelShop',np.dstack([bleed(c,A),A*255])); print('shop',H,W,float(good.mean()))
    def plate(n,im,q_,b,r,rows,inner=9,keep=None):
        """Rounded card rebuilt line by line from clean columns, `rows` = [(from, to, [x...])]."""
        x0,y0,x1,y1=[int(v_*q_) for v_ in b]; p=6; t=im[y0-p:y1+p,x0-p:x1+p].astype(np.float32).copy(); hh_,ww=t.shape[:2]; xs=np.arange(ww,dtype=np.float32)
        for (ya,yb,cols) in rows:
            ya,yb=[int(v_*q_)-y0+p for v_ in (ya,yb)]; y_=ya; ya=max(0,ya); yb=min(yb,hh_); cx=[int(v_*q_)-x0+p for v_ in cols]; L_,R_=cx[0],cx[-1]; w=(sm(L_-4,L_+10,xs)*(1-sm(R_-10,R_+4,xs)))[:,None]; band=np.stack([np.median(t[ya:yb,e-3:e+4],1) for e in cx],1)
            for y in range(ya,yb):
                f=np.stack([np.interp(xs,cx,band[y-ya,:,ch]) for ch in range(3)],1); e=min(1,(y-y_)/10 if y_>=0 else 1,(yb-y)/10); t[y]=t[y]*(1-w*e)+f*w*e
        a_=stadium(hh_,ww,(p,p,ww-p,hh_-p),r*q_); a_=np.clip(cv2.GaussianBlur(a_,(0,0),.8),0,1); o=np.dstack([bleed(t,a_,4),a_*255]); o=trim(o); save(n,o); return o
    plate('ShopTabOn',X,1,(145,691,511,877),72,[(680,876,[224,434]),(748,838,[197,463])]); plate('ShopTabOff',X,1,(527,711,871,877),70,[(698,876,[602,798])])
    plate('ShopCardCoins',X,q,(68,798,404,1146),36,[(930,1130,[82,390])]); plate('ShopCardChest',X,q,(422,798,788,1146),36,[(930,1130,[436,775])]); plate('ShopCardBlank',X,q,(68,798,404,1146),36,[(806,1130,[82,390])])
    # hero card: the painted gift stays, everything right of it becomes open sky again
    f=X.astype(np.float32).copy(); b=[int(v_*q) for v_ in (72,477,790,773)]; t=f[b[1]:b[3],b[0]:b[2]]; hh_,ww=t.shape[:2]; k=rects((hh_,ww),q,[(318,12,716,287),(256,12,330,92)]); badge=rects((hh_,ww),q,[(545,0,718,104)]); mir=t[:,::-1].copy(); Lc=np.median(t[:,int(309*q):int(315*q)],1); Rc=np.median(t[:,int(692*q):int(703*q)],1); L2=np.median(t[:,int(247*q):int(253*q)],1); wl=np.clip((np.arange(hh_)[:,None]-84*q)/(14*q),0,1); Lc=L2*(1-wl)+Lc*wl; up=np.median(t[:,int(15*q):int(24*q)],1); yy=np.arange(hh_)[:,None]; bl=np.clip((yy-108*q)/(30*q),0,1); Rc=up*(1-bl)+Rc*bl; Lc,Rc=[cv2.GaussianBlur(v_[:,None],(1,0),sigmaX=.1,sigmaY=16).reshape(-1,3) if 0 else np.stack([np.convolve(np.pad(v_[:,ch],40,'edge'),np.hanning(81)/np.hanning(81).sum(),'valid') for ch in range(3)],1) for v_ in (Lc,Rc)]; ux=sm(310*q,700*q,np.arange(ww))[None,:,None]; F=Lc[:,None]*(1-ux)+Rc[:,None]*ux; w=np.clip(cv2.GaussianBlur(cv2.dilate(k|badge,np.ones((15,15),np.uint8)).astype(np.float32),(0,0),6),0,1)[...,None]; o=t*(1-w)+F*w; e=np.ones((hh_,ww),np.uint8); e[int(13*q):-int(13*q),int(13*q):-int(13*q)]=0; e=(e*badge).astype(np.float32); e=cv2.GaussianBlur(e,(0,0),1.5)[...,None]; n1=int(12*q); ring=np.clip(cv2.GaussianBlur(1-stadium(hh_,ww,(n1,n1,ww-n1,hh_-n1),27*q),(0,0),1.5),0,1); ring[:,:int(312*q)]=0; o=o*(1-ring[...,None])+mir*ring[...,None]; a_=np.clip(cv2.GaussianBlur(stadium(hh_,ww,(3,3,ww-3,hh_-3),36*q),(0,0),.8),0,1); save('ShopHero',np.dstack([bleed(o,a_,4),a_*255]))
    plate('CollectTabOn',C,1,(147,323,451,459),44,[(340,440,[214,386])]); plate('CollectTabOff',C,1,(475,323,777,456),42,[(340,440,[514,742])])
    C2=C.copy(); C2[530:796,502:622]=C[530:796,382:502][:,::-1]
    plate('CollectTile',C2,1,(387,537,617,791),50,[(556,774,[409,595])]); plate('CollectEmpty',C,1,(643,821,871,1067),50,[(850,1036,[668,846])])
    im=C[726:802,295:371]; z4=np.zeros((304,304),np.uint8); cv2.circle(z4,(152,152),33*4,1,-1); a_=cv2.resize(z4.astype(np.float32),(76,76),interpolation=cv2.INTER_AREA); save('CollectCheck',trim(np.dstack([bleed(im,a_,3),a_*255])))
# ---- home buttons
G=rd('HomeBtn'); gq=1/(.8*.9749)
def ornate(n,b,text,gold_lo=100):
    x0,y0,x1,y1=[int(v_*gq) for v_ in b]; im=G[y0:y1,x0:x1].copy(); h=hsv(im); g=((h[...,0]>9)&(h[...,0]<33)&(h[...,1]>120)&(h[...,2]>gold_lo)).astype(np.uint8); g=cv2.morphologyEx(g,cv2.MORPH_CLOSE,cv2.getStructuringElement(2,(17,17))); a=fill(biggest(g)); a=cv2.morphologyEx(a,cv2.MORPH_OPEN,cv2.getStructuringElement(2,(15,15))); a=biggest(a); c=im.astype(np.float32).copy(); hh_,ww=a.shape
    tx0,ty0,tx1,ty1=[int(v_*gq) for v_ in text]; tx0-=x0; tx1-=x0; ty0-=y0; ty1-=y0; xs=np.arange(ww,dtype=np.float32); L_=np.median(c[ty0:ty1,tx0-5:tx0+4],1); Rr=np.median(c[ty0:ty1,tx1-4:tx1+5],1); w=(sm(tx0-6,tx0+8,xs)*(1-sm(tx1-8,tx1+6,xs)))[:,None]
    for y in range(ty0,ty1): u=((xs-tx0)/(tx1-tx0)).clip(0,1)[:,None]; e=min(1,(y-ty0)/6,(ty1-y)/6); c[y]=c[y]*(1-w*e)+(L_[y-ty0]*(1-u)+Rr[y-ty0]*u)*w*e
    A_=sm(.40,.84,cv2.GaussianBlur(a.astype(np.float32),(0,0),1.3)); save(n,trim(np.dstack([bleed(c,A_,5),A_*255])))
ornate('HomePlay',(4,26,568,212),(140,60,440,178)); ornate('HomeButton',(78,224,494,354),(150,246,428,330))
im=P[352:740,672:1072].copy(); h=hsv(im); g=((h[...,0]>5)&(h[...,0]<36)&(h[...,1]>95)&(h[...,2]>60)).astype(np.uint8); g=cv2.morphologyEx(cv2.morphologyEx(g,cv2.MORPH_OPEN,np.ones((5,5),np.uint8)),cv2.MORPH_CLOSE,cv2.getStructuringElement(2,(21,21))); shape('BoosterStarWand',im,cv2.morphologyEx(fill(biggest(g)),cv2.MORPH_OPEN,cv2.getStructuringElement(2,(13,13))))
# A long card: the short one with its middle stretched, so corners stay round
if os.path.exists(O+'/ShopCardBlank.png'):
    c=cv2.imread(O+'/ShopCardBlank.png',-1); H_,W_=440,1402; t=70; n_=c.shape[0]; edge=c[t:-t].copy(); lit=cv2.resize(c[int(n_*.42):-t],(c.shape[1],edge.shape[0]),interpolation=cv2.INTER_AREA); e_=np.clip((np.minimum(np.arange(c.shape[1]),np.arange(c.shape[1])[::-1])-22)/8,0,1)[None,:,None]; edge=(edge*(1-e_)+lit*e_).astype(np.uint8); top,bot=c[:t].copy(),c[-t:]; w_=(e_[0,:,0][None]*np.clip((np.arange(t)-20)/10,0,1)[:,None])[...,None]; top=(top*(1-w_)+lit[:1]*w_).astype(np.uint8) ; mid=cv2.resize(edge,(c.shape[1],H_-2*t),interpolation=cv2.INTER_AREA); c=np.vstack([top,mid,bot]); l_,r_=c[:,:t],c[:,-t:]; save('ShopCardWide',np.hstack([l_,cv2.resize(c[:,t:-t],(W_-2*t,H_),interpolation=cv2.INTER_LINEAR),r_]))
D_=rd('HomeDock'); r_=126; cx_,cy_=702,176; im=D_[cy_-r_-2:cy_+r_+2,cx_-r_-2:cx_+r_+2]; z4=np.zeros(((r_*2+4)*4,)*2,np.uint8); cv2.circle(z4,(z4.shape[1]//2,)*2,r_*4-14,1,-1); a_=cv2.GaussianBlur(cv2.resize(z4.astype(np.float32),im.shape[1::-1],interpolation=cv2.INTER_AREA),(0,0),3); save('HomeCastle',np.dstack([im,a_*255]))
print(sorted(os.listdir(O)))
