import sys; sys.path.insert(0,'/tmp/art'); from inp import *
from scipy.interpolate import splprep,splev
from scipy.spatial import cKDTree
S=1/1.4
def local(img,mask,margin,tag):
    """Inpaint every connected hole using only texture near that hole."""
    n,lab,st,_=cv2.connectedComponentsWithStats((mask>0).astype(np.uint8))
    out=img.copy()
    for i in range(1,n):
        x,y,w,h,_a=st[i]; x0,y0=max(0,x-margin),max(0,y-margin); x1,y1=min(img.shape[1],x+w+margin),min(img.shape[0],y+h+margin)
        sub=(mask[y0:y1,x0:x1]>0).astype(np.uint8)
        out[y0:y1,x0:x1]=inpaint(out[y0:y1,x0:x1],sub,tag)
    return out
def curve(pts,n=900):
    p=np.array(pts,float).T; t,_=splprep(p,s=0,k=3); return np.array(splev(np.linspace(0,1,n),t)).T
def slabs(n_u,n_v,seed):
    """Irregular flagstones in path space: tone, joint distance and bevel for an (along, across) tile sheet."""
    rng=np.random.default_rng(seed); PX=48; H,W=int(n_v*PX),int(n_u*PX); pts=[]
    for r in range(-1,int(n_v)+2):
        for k in range(-1,int(n_u)+2): pts.append(((k+.5+.5*(r%2)+rng.uniform(-.27,.27))*PX,(r+.5+rng.uniform(-.22,.22))*PX))
    pts=np.array(pts,np.float32); y,x=np.mgrid[0:H,0:W].astype(np.float32)
    wob=lambda s:cv2.resize(rng.normal(0,1,(H//14+2,W//14+2)).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC)*s
    d,q=cKDTree(pts).query(np.dstack([x+wob(2.2),y+wob(2.2)]).reshape(-1,2),k=2,workers=-1); a,b=pts[q[:,0]],pts[q[:,1]]
    gap=((d[:,1]**2-d[:,0]**2)/(2*np.hypot(*(a-b).T)+1e-6)).reshape(H,W); idx=q[:,0].reshape(H,W)
    lit=((x-pts[idx][...,0])*-.4+(y-pts[idx][...,1])*-.9)/PX
    return rng.normal(0,1,len(pts)).astype(np.float32)[idx],gap/PX,lit,PX
def ribbon(img,mask,pts,w0,w1,tone,edge,dens=1.,holes=None,soft=2.6):
    """Rebuild the walkway inside holes only: irregular flagstones laid along the
    curve, joints and bevels, toned by the painted path right beside each hole."""
    h,w=mask.shape; c=curve(pts,2600); ys=c[:,1]; lo,hi=ys.min(),ys.max(); wd=w1+(w0-w1)*(ys-lo)/(hi-lo+1e-6)
    seg=np.r_[0,np.hypot(*np.diff(c,axis=0).T)]; u=np.cumsum(seg/wd*2.6*dens); tn=np.gradient(c,axis=0); tn/=np.hypot(*tn.T)[:,None]
    big=cv2.dilate((mask>0).astype(np.uint8),np.ones((15,15),np.uint8)); yy,xx=np.nonzero(big); P2=np.c_[xx,yy].astype(np.float32)
    dist,k=cKDTree(c).query(P2,workers=-1); v=((P2-c[k])*np.c_[-tn[k,1],tn[k,0]]).sum(1)/(wd[k]*.5); inside=np.abs(v)
    T,G,L,PX=slabs(u[-1]+2,3.6*dens,7); mx=(u[k]*PX).astype(np.float32)[None]; my=((v*.5+.5).clip(0,1)*3.4*dens*PX).astype(np.float32)[None]
    smp=lambda z:cv2.remap(z.astype(np.float32),mx[:,:],my,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)[0] if mx.shape[1]<32000 else np.concatenate([cv2.remap(z.astype(np.float32),mx[:,o:o+30000],my[:,o:o+30000],cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)[0] for o in range(0,mx.shape[1],30000)])
    t,g,l=smp(T),smp(G),smp(L)
    # local palette: blurred painted path pixels near the curve but outside the holes
    near=np.zeros((h,w),np.uint8)
    for a,b,q in zip(c[:-1],c[1:],wd): cv2.line(near,tuple(a.astype(int)),tuple(b.astype(int)),1,max(2,int(q*.62)))
    hsv=cv2.cvtColor(img,cv2.COLOR_BGR2HSV); ref=np.float32(tone); dist_c=np.abs(img.astype(np.float32)-ref).sum(2)
    ok=((near>0)&((mask if holes is None else holes)==0)&(dist_c<150)).astype(np.float32); den=cv2.GaussianBlur(ok,(0,0),30); num=cv2.GaussianBlur(img.astype(np.float32)*ok[...,None],(0,0),30)
    pal=(num+ref*.02)/(den[...,None]+.02); base=pal[yy,xx]
    joint=np.clip(1-g/.085,0,1)**1.3; bev=np.clip(1-np.abs(g-.13)/.09,0,1)
    grain=cv2.GaussianBlur(np.random.default_rng(3).normal(0,1,(h,w)).astype(np.float32),(0,0),.8)[yy,xx]
    col=base*(1+.055*t+.13*l*1.2+.02*grain)[:,None]; col=col*(1-.25*joint)[:,None]+np.float32([18,34,70])*(.05*joint)[:,None]+np.float32(edge)*(.10*bev*(l>0))[:,None]
    kerb=np.clip((inside-.80)/.06,0,1); hl=np.clip(1-np.abs(inside-.83)/.05,0,1); col=col*(1-.24*kerb)[:,None]+np.float32(edge)*(.28*hl)[:,None]
    a=np.clip((1.0-inside)/(2.2/(wd[k]*.5)),0,1)*cv2.GaussianBlur((mask>0).astype(np.float32),(0,0),soft)[yy,xx]
    out=img.astype(np.float32); out[yy,xx]=out[yy,xx]*(1-a[:,None])+col*a[:,None]; return np.clip(out,0,255).astype(np.uint8)
def walkway(shape,pts,w0,w1,grow=1.18):
    c=curve(pts,900); ys=c[:,1]; lo,hi=ys.min(),ys.max(); m=np.zeros(shape,np.uint8)
    for a,b in zip(c[:-1],c[1:]): cv2.line(m,tuple(a.astype(int)),tuple(b.astype(int)),255,int(grow*(w1+(w0-w1)*(a[1]-lo)/(hi-lo))))
    return m
def scenery(img,hole,path,margin,tag):
    """Fill holes from cliffs, sky and plants only; the walkway is never a texture source."""
    n,lab,st,_=cv2.connectedComponentsWithStats((hole>0).astype(np.uint8)); out=img.copy()
    for i in range(1,n):
        x,y,w,h,_a=st[i]; x0,y0=max(0,x-margin),max(0,y-margin); x1,y1=min(img.shape[1],x+w+margin),min(img.shape[0],y+h+margin); s=np.s_[y0:y1,x0:x1]
        bad=((hole[s]>0)|(path[s]>0)).astype(np.uint8); f=inpaint(out[s],bad,tag); k=(lab[s]==i)[...,None]; out[s]=np.where(k,f,out[s])
    return out
# --- Crystal
c=cv2.imread('/tmp/art/p2.png')[:812]; m=np.zeros(c.shape[:2],np.uint8)
for x,y,rx,ry in [(515,565,54,46),(412,638,54,46),(320,757,58,48),(425,835,60,52),(350,953,66,58),(221,1078,76,62)]: ell(m,x*S,y*S,rx*S,ry*S)
cp=[(40+x/2.4,350+y/2.4) for x,y in [(420,1180),(330,1100),(255,1000),(262,920),(330,860),(430,800),(560,745),(680,702),(755,655),(778,600),(745,552),(680,515),(600,488),(520,455),(465,410),(455,360),(490,315),(560,272),(650,232),(745,196),(800,158),(790,118),(700,92),(570,88)]]
o=scenery(c,m,walkway(m.shape,cp,104,40),46,'c'); full=cv2.bitwise_or(m,walkway(m.shape,cp,104,40,1.02)); full[:418]=cv2.bitwise_and(full,m)[:418]; o=ribbon(o,full,cp,104,40,(206,184,232),(225,215,252),1.45,m,5); cv2.imwrite('/tmp/art/crystal1.png',o)
# --- Celestial
c=cv2.imread('/tmp/art/p3.png')[:812]; m=np.zeros(c.shape[:2],np.uint8)
for x,y,rx,ry in [(568,372,70,60),(508,452,48,42),(428,510,50,44),(340,572,50,44),(241,637,52,46),(308,710,54,46),(401,772,56,48),(515,836,62,54),(432,926,66,56),(282,1012,66,56),(167,1113,74,62)]: ell(m,x*S,y*S,rx*S,ry*S)
P=[(270,1190),(170,1130),(150,1085),(210,1030),(300,990),(430,950),(540,890),(570,850),(520,810),(420,775),(320,730),(245,690),(222,650),(265,612),(345,585),(430,530),(505,478),(545,430),(565,385),(560,345)]
kp=[(x*S,y*S) for x,y in P]; o=local(c,m,30,'k')
g=cv2.GaussianBlur(o,(0,0),2.4); q=cv2.GaussianBlur((cv2.dilate(m,np.ones((7,7),np.uint8))>0).astype(np.float32),(0,0),2)[...,None]; o=(o*(1-q)+g*q).astype(np.uint8)
kp=[(x*S,y*S) for x,y in P]; full=cv2.bitwise_or(m,walkway(m.shape,kp,62*S*1.3,24*S*1.2,1.02)); o=ribbon(o,full,kp,62*S*1.3,24*S*1.2,(200,205,238),(225,235,255),1.,m); cv2.imwrite('/tmp/art/celestial1.png',o)
# --- Emerald
c=cv2.imread('/tmp/art/em.png')[:1345]; H,W=c.shape[:2]; m=np.zeros((H,W),np.uint8); nodes=np.zeros((H,W),np.uint8)
for x,y,rx,ry in [(521,1132,82,64),(384,1026,72,54),(472,928,68,54),(547,834,64,50),(682,764,86,72),(711,662,52,36),(602,608,50,34),(694,556,48,34),(786,522,46,32),(859,472,46,32)]: ell(nodes,x,y,rx,ry)
cv2.rectangle(nodes,(523,650),(612,784),255,-1)
P=[(620,1290),(560,1215),(525,1150),(450,1090),(370,1040),(350,985),(420,950),(480,935),(520,890),(545,850),(610,800),(690,775),(770,735),(800,690),(720,650),(620,630),(545,600),(600,570),(690,555),(790,530),(880,505),(925,480),(870,458),(760,440),(700,430)]
o=local(c,nodes,46,'e1'); o=ribbon(o,nodes,P,80,34,(118,172,226),(150,200,244))
ui=np.zeros((H,W),np.uint8)
cv2.rectangle(ui,(0,0),(W,92),255,-1); cv2.rectangle(ui,(0,84),(142,540),255,-1); cv2.rectangle(ui,(286,66),(676,304),255,-1); cv2.rectangle(ui,(700,112),(W,242),255,-1)
o2=local(o,ui,150,'e2')
cv2.imwrite('/tmp/art/emerald1.png',o2)
cv2.imwrite('/tmp/art/s2.jpg',np.hstack([cv2.resize(cv2.imread(f'/tmp/art/{n}1.png'),(620,int(620*r))) if 0 else cv2.resize(cv2.imread(f'/tmp/art/{n}1.png'),(620,900)) for n in ('emerald','crystal','celestial')]))
