"""Lifts the Settings and Game Menu artwork out of the owner's six-screen board.
Input: 4x ESRGAN crops SetFrame.png / MenuFrame.png. Output: transparent frames without
baked words, plus the painted toggles, icons, cards, tiles and buttons as separate pieces."""
import cv2,numpy as np,sys,os
U,O=sys.argv[1],sys.argv[2]; S=cv2.imread(U+'/SetFrame.png'); M=cv2.imread(U+'/MenuFrame.png'); q=1.4518; qm=1.4518/1.0231
R=lambda *v:[int(round(a*q)) for a in v]                       # Settings: coordinates measured on the review sheet
Q=lambda x0,y0,x1,y1:[int(round((x0-1080)*qm)),int(round(y0*qm)),int(round((x1-1080)*qm)),int(round(y1*qm))]
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def save(n,im): cv2.imwrite(f'{O}/{n}.png',np.clip(im,0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9])
def bleed(rgb,a,r=7):
    """Replaces colour under soft edges with nearby solid colour, so no dark backdrop shows as a fringe."""
    m=(a>.92).astype(np.float32); c=rgb.astype(np.float32); acc=np.zeros_like(c); w=np.zeros(m.shape,np.float32)
    for s in (2,r,r*3): g=cv2.GaussianBlur(m,(0,0),s); k=cv2.GaussianBlur(c*m[...,None],(0,0),s); t=(w<.05); acc[t]=(k/np.maximum(g,1e-4)[...,None])[t]; w[t]=g[t]
    return np.where((a>.92)[...,None],c,acc)
def cut(im,seed_fg,seed_bg,it=5,scale=.5,soft=1.6):
    s=cv2.resize(im,None,fx=scale,fy=scale,interpolation=3); h,w=s.shape[:2]; m=np.full((h,w),cv2.GC_PR_BGD,np.uint8); f=cv2.resize(seed_fg.astype(np.uint8),(w,h),interpolation=0)>0; b=cv2.resize(seed_bg.astype(np.uint8),(w,h),interpolation=0)>0
    return s,m,f,b
def frame(im,x_rect,name,text,content,extra_bg=()):
    H,W=im.shape[:2]; hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV).astype(np.float32); V,Sa=hsv[...,2],hsv[...,1]
    f=.5; s=cv2.resize(im,None,fx=f,fy=f,interpolation=3); h,w=s.shape[:2]; hs=cv2.cvtColor(s,cv2.COLOR_BGR2HSV); v=hs[...,2].astype(int); sa=hs[...,1].astype(int)
    m=np.full((h,w),cv2.GC_PR_BGD,np.uint8); m[(v>112)]=cv2.GC_PR_FGD; m[(v>165)]=cv2.GC_FGD; m[v<58]=cv2.GC_BGD
    for (a,b,c,d) in extra_bg: m[b//2:d//2,a//2:c//2]=np.where(v[b//2:d//2,a//2:c//2]>190,m[b//2:d//2,a//2:c//2],cv2.GC_BGD)
    cv2.grabCut(s,m,None,np.zeros((1,65)),np.zeros((1,65)),4,cv2.GC_INIT_WITH_MASK); a=((m==1)|(m==3)).astype(np.uint8)
    n,lab,st,_=cv2.connectedComponentsWithStats(a); a=(lab==1+np.argmax(st[1:,4])).astype(np.uint8)
    inv=1-a; n,lab,st,_=cv2.connectedComponentsWithStats(inv)
    for i in range(1,n):
        x,y,ww,hh,ar=st[i]
        if x>0 and y>0 and x+ww<w and y+hh<h and ar<2500: a[lab==i]=1   # pinholes only: real gaps between leaves stay open
    A=cv2.resize(cv2.GaussianBlur(a.astype(np.float32),(0,0),1.1),(W,H),interpolation=cv2.INTER_CUBIC); A=sm(.40,.86,A)
    c=im.astype(np.float32).copy()
    # Ribbon: remove the words. Work small, where paint is smooth, then restore the cloth's fine grain.
    for (x0,y0,x1,y1) in text:
        r=c[y0:y1,x0:x1].astype(np.uint8); hh=cv2.cvtColor(r,cv2.COLOR_BGR2HSV).astype(int); ink=((hh[...,1]<120)&(hh[...,2]>165)).astype(np.uint8)
        ink=cv2.morphologyEx(ink,cv2.MORPH_OPEN,np.ones((5,5),np.uint8)); n,lab,st,_=cv2.connectedComponentsWithStats(ink); keep=np.isin(lab,[i for i in range(1,n) if st[i,4]>150 and st[i,1]>2 and st[i,2]<st[i,3]*6]).astype(np.uint8)
        k=cv2.dilate(keep,cv2.getStructuringElement(2,(29,29))); k[8:]|=cv2.dilate(keep,cv2.getStructuringElement(2,(25,25)))[:-8]; k[18:]|=cv2.dilate(keep,cv2.getStructuringElement(2,(21,21)))[:-18]
        cloth=((hh[...,0]>132)&(hh[...,0]<160)&(hh[...,1]>140)&(hh[...,2]>90)&(k==0)).astype(np.float32); fill=None
        for sg in (90,45,24,12):
            g=cv2.GaussianBlur(cloth,(0,0),sg); v_=cv2.GaussianBlur(r.astype(np.float32)*cloth[...,None],(0,0),sg)/np.maximum(g,1e-4)[...,None]; w_=sm(.02,.16,g)[...,None]; fill=v_ if fill is None else fill*(1-w_)+v_*w_
        grain=cv2.GaussianBlur(np.random.default_rng(3).normal(0,1.6,r.shape[:2]),(0,0),1.2)[...,None]*2; w_=np.clip(cv2.GaussianBlur(k.astype(np.float32),(0,0),4)[...,None]*1.5,0,1); c[y0:y1,x0:x1]=r*(1-w_)+(fill+grain)*w_
    # Parchment: everything that sat on it is replaced by the parchment's own light and grain.
    k=np.zeros((H,W),np.uint8)
    for (x0,y0,x1,y1) in content: cv2.rectangle(k,(x0,y0),(x1,y1),1,-1)
    hh=cv2.cvtColor(c.astype(np.uint8),cv2.COLOR_BGR2HSV).astype(int); paper=((hh[...,0]>6)&(hh[...,0]<21)&(hh[...,1]>28)&(hh[...,1]<105)&(hh[...,2]>205)&(A>.95)).astype(np.uint8); paper=cv2.erode(cv2.morphologyEx(paper,cv2.MORPH_OPEN,np.ones((9,9),np.uint8)),np.ones((13,13),np.uint8)); paper[k>0]=0
    d=8; pw=cv2.resize(paper.astype(np.float32),(W//d,H//d),interpolation=cv2.INTER_AREA); ps=cv2.resize(c*paper[...,None],(W//d,H//d),interpolation=cv2.INTER_AREA); fill=None
    for sg in (70,34,16,7):
        g=cv2.GaussianBlur(pw,(0,0),sg); v_=cv2.GaussianBlur(ps,(0,0),sg)/np.maximum(g,1e-5)[...,None]; w2=sm(.02,.20,g)[...,None]; fill=v_ if fill is None else fill*(1-w2)+v_*w2
    # The painting is brightest in the middle of the page; keep that.
    yy,xx=np.mgrid[0:H//d,0:W//d].astype(np.float32); cx,cy=(content[0][0]+content[0][2])/2/d,(content[0][1]+content[0][3])/2/d; rr=np.hypot((xx-cx)/(W/d*.46),(yy-cy)/(H/d*.40)); fill+= (np.array([14,8,3],np.float32)*sm(1.1,.1,rr)[...,None])
    fill=cv2.resize(fill,(W,H),interpolation=cv2.INTER_CUBIC); g=np.random.default_rng(9); grain=cv2.GaussianBlur(g.normal(0,1,(H,W)),(0,0),1.6)*4.2+cv2.resize(cv2.GaussianBlur(g.normal(0,1,(H//12,W//12)),(0,0),2),(W,H),interpolation=cv2.INTER_CUBIC)*7
    solid=cv2.erode(k,np.ones((3,3),np.uint8)); near=cv2.GaussianBlur(cv2.dilate(k,np.ones((61,61),np.uint8)).astype(np.float32),(0,0),14)*cv2.GaussianBlur(paper.astype(np.float32),(0,0),6); w_=np.clip(np.maximum(cv2.GaussianBlur(solid.astype(np.float32),(0,0),2),near),0,1)[...,None]; c=c*(1-w_)+(fill+grain[...,None])*w_
    out=np.dstack([bleed(c,A),A*255]); save(name,out); return out
sf=frame(S,None,'PanelSettings',[R(352,186,735,304)],[R(88,406,980,1440),R(130,392,945,420),R(94,1430,972,1466)],[R(860,0,1080,175),R(0,0,330,130),R(1045,480,1080,1300),R(0,470,34,1370)])
mf=frame(M,None,'PanelMenu',[Q(1372,196,1880,320)],[Q(1276,452,1968,1446),Q(1350,1440,1962,1482),Q(1312,437,1934,460),Q(1340,1440,1364,1470)],[Q(1790,0,2160,150),Q(1080,0,1440,140),Q(2085,480,2160,1290),Q(1080,440,1150,1190)])
for r_ in (Q(1080,1190,1158,1292),Q(1080,480,1160,560)): mf[r_[1]:r_[3],max(0,r_[0]):r_[2],3]*=(np.arange(max(0,r_[0]),r_[2])>Q(1158,0,0,0)[0])   # twigs whose stems were outside the crop
save('PanelMenu',mf); print(sf.shape,mf.shape)
for n,im in(('PanelSettings',sf),('PanelMenu',mf)):
    a=im[...,3:]/255; print(n,float(a.mean()))

# ---------------------------------------------------------------- separate pieces
def crop(im,b): return im[b[1]:b[3],b[0]:b[2]].copy()
def shape(n,im,mask,pad=0):
    a=cv2.GaussianBlur(mask.astype(np.float32),(0,0),1.3); a=sm(.42,.84,a); out=np.dstack([bleed(im,a,5),a*255]); ys,xs=np.where(a>.02); out=out[max(0,ys.min()-2):ys.max()+3,max(0,xs.min()-2):xs.max()+3]; save(n,out); return out
def grab(n,im,b,inner,it=6,tight=None):
    """Object on parchment: GrabCut from a rough shape, largest piece kept, edges cleaned."""
    c=crop(im,b); h,w=c.shape[:2]; m=np.full((h,w),cv2.GC_PR_FGD,np.uint8); m[:4]=m[-4:]=0; m[:,:4]=m[:,-4:]=0
    for (x0,y0,x1,y1) in inner: m[int(y0*h):int(y1*h),int(x0*w):int(x1*w)]=cv2.GC_FGD
    lab=cv2.cvtColor(c,cv2.COLOR_BGR2LAB).astype(np.float32); edge=np.concatenate([lab[:5].reshape(-1,3),lab[-5:].reshape(-1,3),lab[:,:5].reshape(-1,3),lab[:,-5:].reshape(-1,3)]); dist=np.linalg.norm(lab-np.median(edge,0),axis=2); m[(dist<9)&(m==cv2.GC_PR_FGD)]=cv2.GC_PR_BGD
    cv2.grabCut(c,m,None,np.zeros((1,65)),np.zeros((1,65)),it,cv2.GC_INIT_WITH_MASK); a=((m==1)|(m==3)).astype(np.uint8); a=cv2.morphologyEx(a,cv2.MORPH_OPEN,cv2.getStructuringElement(2,(5,5))); n_,lb,st,_=cv2.connectedComponentsWithStats(a); a=(lb==1+np.argmax(st[1:,4])).astype(np.uint8)
    cn,_=cv2.findContours(a,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); z=np.zeros_like(a); cv2.drawContours(z,cn,-1,1,-1); return shape(n,c,z)
def ink(n,im,b,lo=16,hi=46):
    """Flat icon on parchment: opacity from colour distance, so fine strokes and holes survive."""
    c=crop(im,b); lab=cv2.cvtColor(c,cv2.COLOR_BGR2LAB).astype(np.float32); edge=np.concatenate([lab[:6].reshape(-1,3),lab[-6:].reshape(-1,3),lab[:,:6].reshape(-1,3),lab[:,-6:].reshape(-1,3)]); base=np.median(edge,0); d=lab-base; d[...,0]=np.where(d[...,0]>0,0,d[...,0]); a=sm(lo,hi,np.linalg.norm(d,axis=2)); out=np.dstack([bleed(c,a,3),a*255]); ys,xs=np.where(a>.3); out=out[max(0,ys.min()-4):ys.max()+5,max(0,xs.min()-4):xs.max()+5]; save(n,out); return out
def stadium(h,w,box,r=None):
    z=np.zeros((h*2,w*2),np.uint8); x0,y0,x1,y1=[int(v*2) for v in box]; r=int((y1-y0)/2 if r is None else r*2); cv2.rectangle(z,(x0+r,y0),(x1-r,y1),1,-1); cv2.rectangle(z,(x0,y0+r),(x1,y1-r),1,-1)
    for cx,cy in((x0+r,y0+r),(x1-r,y0+r),(x0+r,y1-r),(x1-r,y1-r)): cv2.circle(z,(cx,cy),r,1,-1)
    return cv2.resize(z.astype(np.float32),(w,h),interpolation=cv2.INTER_AREA)
def geometric(n,im,b,parts):
    """Man-made shapes keep perfect edges: opacity comes from geometry, colour from the painting."""
    c=crop(im,b); h,w=c.shape[:2]; a=np.zeros((h,w),np.float32); k=q
    for part in parts:
        if len(part)==3: z=np.zeros((h*4,w*4),np.uint8); cv2.circle(z,(int((part[0]*k-b[0])*4),int((part[1]*k-b[1])*4)),int(part[2]*k*4),1,-1); a=np.maximum(a,cv2.resize(z.astype(np.float32),(w,h),interpolation=cv2.INTER_AREA))
        else: a=np.maximum(a,stadium(h,w,(part[0]*k-b[0],part[1]*k-b[1],part[2]*k-b[0],part[3]*k-b[1])))
    out=np.dstack([bleed(c,a,4),a*255]); ys,xs=np.where(a>.02); save(n,out[max(0,ys.min()-2):ys.max()+3,max(0,xs.min()-2):xs.max()+3])
geometric('ToggleOn',S,R(702,404,934,532),[(711,424.5,921,516.5),(866,468.5,55)]); geometric('ToggleOff',S,R(702,1010,934,1140),[(715,1030.5,923,1121),(768.5,1074.5,55)])
for n,b in {'Music':(142,412,248,524),'Sound':(132,566,252,672)}.items(): ink('Row'+n,S,R(*b))
grab('RowAmbience',S,R(134,704,256,824),[(.30,.35,.70,.65)])
for n,c_ in {'Language':(227.5,1283.5,54),'Access':(532,1282.5,54.5),'Help':(840,1282.5,54.5)}.items(): geometric('Tile'+n,S,R(c_[0]-64,c_[1]-64,c_[0]+64,c_[1]+64),[c_])
# The board's phone and battery glyphs are too small to survive enlargement; both are redrawn in its colours.
import cairocffi as cairo,math
def glyph(n,w,h,draw):
    sf_=cairo.ImageSurface(cairo.FORMAT_ARGB32,w,h); cx=cairo.Context(sf_); draw(cx); a=np.frombuffer(sf_.get_data(),np.uint8).reshape(h,sf_.get_stride()//4,4)[:,:w].astype(np.float32); al=a[...,3:]; save(n,np.dstack([np.where(al>0,a[...,:3]*255/np.maximum(al,1),0),al]))
def plum(cx,h): g_=cairo.LinearGradient(0,0,0,h); g_.add_color_stop_rgb(0,.64,.13,.56); g_.add_color_stop_rgb(1,.44,.03,.30); cx.set_source(g_)
def rr(cx,x,y,w,h,r):
    cx.new_sub_path(); [cx.arc(a,b,r,t,t+math.pi/2) for a,b,t in((x+w-r,y+r,-math.pi/2),(x+w-r,y+h-r,0),(x+r,y+h-r,math.pi/2),(x+r,y+r,math.pi))]; cx.close_path()
def phone(cx):
    cx.translate(110,105); cx.save(); cx.rotate(-.24); cx.translate(-110,-105); plum(cx,210); rr(cx,66,14,88,182,18); cx.fill(); cx.set_source_rgb(1,.95,.90); rr(cx,77,34,66,128,5); cx.fill(); cx.arc(110,179,8,0,7); cx.fill(); cx.set_line_width(5); cx.set_line_cap(1); cx.move_to(100,24); cx.line_to(120,24); cx.stroke(); cx.restore(); cx.translate(-110,-105); plum(cx,210); cx.set_line_width(9); cx.set_line_cap(1)
    for sg in(-1,1):
        for k,(r,t) in enumerate(((84,.24),(102,.15))): cx.new_sub_path(); m_=-.24+(0 if sg>0 else math.pi); cx.arc(110,105,r,m_-t,m_+t); cx.stroke()
def battery(cx):
    plum(cx,140); rr(cx,6,14,184,112,24); cx.fill(); rr(cx,184,46,24,48,9); cx.fill(); cx.set_source_rgb(1,.95,.90); rr(cx,19,27,158,86,12); cx.fill(); g_=cairo.LinearGradient(0,30,0,110); g_.add_color_stop_rgb(0,.42,.90,.22); g_.add_color_stop_rgb(1,.08,.62,.10); cx.set_source(g_); rr(cx,27,35,142,70,7); cx.fill(); cx.set_source_rgba(1,1,1,.32); rr(cx,33,39,130,20,6); cx.fill(); cx.set_source_rgb(1,1,1); [cx.line_to(*p_) for p_ in((104,38),(76,74),(95,74),(88,102),(120,63),(100,63))]; cx.close_path(); cx.fill()
glyph('RowVibration',220,210,phone); glyph('RowBattery',214,140,battery)
def plate(n,im,b,clean,box,r=None):
    """A blank card, tile or button: each row between the caps is rebuilt from clean columns."""
    c=crop(im,b).astype(np.float32); h,w=c.shape[:2]; cols=[int(v*w) for v in clean]; k=max(4,int(w*.008)); samp=[np.median(c[:,x-k:x+k+1],1) for x in cols]; xs=np.arange(w,dtype=np.float32); L,Rr=cols[0],cols[-1]
    t=np.zeros_like(c)
    for ch in range(3):
        arr=np.stack([q_[:,ch] for q_ in samp],1); arr=cv2.GaussianBlur(arr,(0,0),sigmaX=.01,sigmaY=1.0) if arr.shape[1]>1 else arr
        for y in range(h): t[y,:,ch]=np.interp(xs,cols,arr[y])
    w_=(sm(L-3*k,L+3*k,xs)*(1-sm(Rr-3*k,Rr+3*k,xs)))[None,:,None]; g=cv2.GaussianBlur(np.random.default_rng(5).normal(0,1.0,(h,w)),(0,0),1.1)[...,None]*2.4; c=c*(1-w_)+(t+g)*w_
    x0,y0,x1,y1=[v*q for v in box] if im is S else [v*qm for v in box]; a=stadium(h,w,(x0,y0,x1,y1),None if r is None else r*q); a=np.clip(cv2.GaussianBlur(a,(0,0),.8),0,1); out=np.dstack([bleed(c,a,4),a*255]); save(n,out[int(y0)-2:int(y1)+4,int(x0)-2:int(x1)+4]); return c
plate('RowCard',S,R(108,390,960,546),[.030,.62,.68,.978],(6,7,846,150),34)
plate('Tile',S,R(88,1190,367,1444),[.086,.13,.86,.91],(5,6,275,248),36)
import inspect
def button(n,box,blank,icon,after,source=None):
    """`blank`: two clean columns right of the words. The words vanish; the painted icon stays."""
    x0,y0,x1,y1=box; b=Q(x0-6,y0-6,x1+6,y1+6); c=crop(M,b).astype(np.float32); h,w=c.shape[:2]; X=lambda v:int(round((v-(x0-6))*qm)); med=lambda v:np.median(c[:,X(v)-3:X(v)+4],1); mid=.5*(med(blank[0])+med(blank[1])); mid=cv2.GaussianBlur(mid[:,None,:],(1,0),sigmaX=.01,sigmaY=.8).reshape(h,3)
    xs=np.arange(w,dtype=np.float32); a=stadium(h,w,(6*qm,6*qm,w-6*qm,h-6*qm)); g=cv2.GaussianBlur(np.random.default_rng(5).normal(0,1.0,(h,w)),(0,0),1.1)[...,None]*2.0; field=np.repeat(mid[:,None,:],w,1)+g
    clean=lambda im,l,r:im*(1-(sm(X(l)-4,X(l)+46,xs)*(1-sm(X(r)-10,X(r)+6,xs)))[None,:,None])+field*(sm(X(l)-4,X(l)+46,xs)*(1-sm(X(r)-10,X(r)+6,xs)))[None,:,None]
    right=clean(c,x0+40,blank[1]); plain=right.copy(); half=w//2; plain[:,:half]=right[:,::-1][:,:half]; words=clean(c,after,blank[1])
    e=int(6*qm); fin=lambda im:np.dstack([bleed(im,a,4),a*255])[e-2:h-e+2,e-2:w-e+2]
    save('Pill'+n,fin(plain)); return c,plain,words,fin,X,a
for n,name,box,blank,after in (('Green','MenuResume',(1290,456,1948,634),(1810,1850),1492),('Amber','MenuRestartLevel',(1288,671,1948,838),(1874,1888),1480),('Tan','MenuLevelGoals',(1288,878,1950,1040),(1858,1882),1500),('Ruby','MenuQuit',(1292,1283,1957,1446),(1870,1888),1488)):
    c,plain,words,fin,X,a=button(n,box,blank,None,after); save(name,fin(words))
    if n=='Tan':
        gb=Q(1336,1080,1478,1220); grab('MenuGearArt',M,gb,[(.3,.15,.7,.35),(.12,.35,.3,.65)]); g_=cv2.imread(O+'/MenuGearArt.png',-1).astype(np.float32); y=(plain.shape[0]-g_.shape[0])//2-2; x=X(1409)-g_.shape[1]//2; al=g_[...,3:]/255; sh=cv2.GaussianBlur(np.pad(g_[...,3]/255,22),(0,0),5)[...,None]*.35; P=plain.copy(); P[y-22+4:y+22+4+g_.shape[0],x-22:x+22+g_.shape[1]]*=1-sh; P[y:y+g_.shape[0],x:x+g_.shape[1]]=P[y:y+g_.shape[0],x:x+g_.shape[1]]*(1-al)+g_[...,:3]*al; save('MenuSoundSettings',fin(P))
print({f[:-4]:cv2.imread(f'{O}/{f}',-1).shape[1::-1] for f in sorted(os.listdir(O)) if f.endswith('png')})
# The same frame without the close jewel: the right shoulder is rebuilt from the left one.
P=sf.copy(); H,W=P.shape[:2]; ax=R(1076)[0]; x0,y0,x1,y1=R(884,168,1062,318); m=np.zeros((H,W),np.float32); cv2.rectangle(m,(x0,y0),(x1,y1),1,-1); m=cv2.GaussianBlur(m,(0,0),7)[...,None]
mir=np.zeros_like(P); xs=np.arange(W); src=ax-xs; ok=(src>=0)&(src<W); mir[:,ok]=P[:,src[ok]]; pre=lambda i:np.dstack([i[...,:3]*i[...,3:]/255,i[...,3:]]); z=pre(P)*(1-m)+pre(mir)*m; z[...,:3]=z[...,:3]*255/np.maximum(z[...,3:],1); z[...,:3]=bleed(z[...,:3],z[...,3]/255); save('PanelPlain',z)
