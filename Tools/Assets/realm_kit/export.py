"""Puts the plates, foxes, stars and buttons into the game's catalogue, all measured in the panels' own places."""
import json,os,sys
from win import *; from lose import foxmask
CAT='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/Result'; MAS='/home/claude/sweetrealms/Art/Masters/Realm'; Z=.78
al=cv2.resize(cv2.imread('/tmp/m/R4.png',-1)[...,3].astype(np.float32)/255,None,fx=4,fy=4,interpolation=cv2.INTER_CUBIC).clip(0,1)
def out(n,i,a,z=Z):
    o=np.dstack([i.clip(0,255),a.clip(0,1)*255]).astype(np.float32); a3=o[...,3:]/255; pm=np.dstack([o[...,:3]*a3,o[...,3]]); w,h=round(o.shape[1]*z),round(o.shape[0]*z); pm=cv2.resize(pm,(w,h),interpolation=cv2.INTER_AREA); q=np.maximum(pm[...,3:]/255,1e-4)
    rgb=np.where(pm[...,3:]>1,pm[...,:3]/q,cv2.resize(o[...,:3],(w,h),interpolation=cv2.INTER_AREA)); r=np.dstack([rgb,pm[...,3]]).clip(0,255).round().astype(np.uint8); r[r[...,3]<3]=0
    d=f'{CAT}/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',r); json.dump({"images":[{"idiom":"universal","filename":n+".png"}],"info":{"version":1,"author":"xcode"}},open(d+'/Contents.json','w'),indent=2); cv2.imwrite(f'{MAS}/{n}.png',r); return r
def panel(n,b):
    p=P(b); p.i=cv2.imread(f'/tmp/m/pl/{n}.png').astype(np.float32); x0,y0=int(b[0]*K),int(b[1]*K); a=al[y0:y0+p.h,x0:x0+p.w].copy(); a=np.pad(a,((0,p.h-a.shape[0]),(0,p.w-a.shape[1]))); return p,np.clip((a-.04)/.94,0,1)
def feather(p,m,s): return cv2.GaussianBlur(m.astype(np.float32),(0,0),s*K)
def sprite(p,n,a,box):
    x0,y0,x1,y1=[int(round(v*K)) for v in (box[0]-p.b[0],box[1]-p.b[1],box[2]-p.b[0],box[3]-p.b[1])]; out(n,p.i[y0:y1,x0:x1],a[y0:y1,x0:x1]); print(f'{n}: x {(box[0]+box[2])/2-p.b[0]:g} y {(box[1]+box[3])/2-p.b[1]:g} w {box[2]-box[0]:g} h {box[3]-box[1]:g}')
def capsule(p,x0,y0,x1,y1):
    r=(y1-y0)/2; dx=np.maximum(np.maximum(x0+r-p.X,p.X-(x1-r)),0); return np.clip((r-np.hypot(dx,p.Y-(y0+y1)/2))*2+.5,0,1)
def even(p,x0,x1,y0,y1,w=46):
    """The right end of a button is its left end turned over: the crystals' glow had washed it out."""
    X=lambda v:int(round((v-p.b[0])*K)); Y=lambda v:int(round((v-p.b[1])*K)); l=p.i[Y(y0-1):Y(y1+1),X(x0-1):X(x0+w)][:,::-1]; v=p.i.copy(); v[Y(y0-1):Y(y1+1),X(x1+1)-l.shape[1]:X(x1+1)]=l; c=capsule(p,x0,y0,x1,y1)*np.clip((p.X-(x1-w+3))/8,0,1); p.blend(v,c.astype(np.float32),0)
def ring(p,cx,cy,src,sx,sy,r=46.3):
    M=np.float32([[1,0,((cx-p.b[0])-(sx-src.b[0]))*K],[0,1,((cy-p.b[1])-(sy-src.b[1]))*K]]); v=cv2.warpAffine(src.i,M,(p.w,p.h),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE); p.blend(v,np.clip((r-np.hypot(p.X-cx,p.Y-cy))*2,0,1).astype(np.float32),0)
def band(p,n,f,cx,xs,ys):
    """The upper part of the ribbon once more, to lie over what stands behind it."""
    d=np.polyder(f); s=np.polyval(d,p.X-cx); D=(p.Y-np.polyval(f,p.X-cx))/np.sqrt(1+s*s); m=np.clip((D+5.6)*1.5,0,1)*np.clip((p.X-xs[0]-1)/6,0,1)*np.clip((xs[1]-1-p.X)/6,0,1); sprite(p,n,m,(xs[0],ys[0],xs[1],ys[1]))
def main():
    # ---- winning
    p,a=panel('win',(1030,0,1504,545)); a[:int(30*K)]*=(1-np.clip(1-np.abs(p.X[:int(30*K)]-1363)/3,0,1))*(1-np.clip(1-np.abs(p.X[:int(30*K)]-1268)/3,0,1)*(p.Y[:int(30*K)]<9)); even(p,1184.3,1433.7,446.3,523.3); a*=np.clip((540.5-p.Y)*2,0,1); w_=np.clip((66-p.Y)/8,0,1)*np.clip((p.X-1122)/8,0,1)*np.clip((1412-p.X)/8,0,1)*(1-np.clip((a-.90)/.08,0,1)); so=cv2.GaussianBlur(a.astype(np.float32),(0,0),3.2*K)*.62; a=a*(1-w_)+so*w_; w3=(w_*.8)[...,None].astype(np.float32); p.i=p.i*(1-w3)+np.float32([120,215,255])*w3; out('ResultFrame',p.i,a)
    cap=capsule(p,1184.3,446.3,1433.7,523.3); sprite(p,'ResultPill',cap,(1182,444,1436,526)); c=np.hypot(p.X-1132,p.Y-487.6); sprite(p,'ResultReplay',np.clip((46.3-c)*2,0,1),(1084,440,1180,536))
    ov=np.clip(p.poly([(1163,322),(1172,309),(1185,302.5),(1200,298),(1218,293.6),(1240,291),(1270,289.8),(1300,290.8),(1322,293.4),(1340,297.5),(1356,303),(1368,310),(1376,322),(1376,372),(1163,372)],.15),0,1); sprite(p,'ResultPlate',ov,(1160,286,1380,376))
    for n,dx,dy in (('three',1010,0.3),('two',510.0,0.3),('one',0,0)):
        b=F[n]; q=P(b); m=cv2.imread(f'/tmp/m/pl/a_{n}.png',0)/255.; name='ResultFox'+n.capitalize(); out(name,q.i,m,1.0); print(f'{name}: x {(b[0]+b[2])/2+dx-1030:g} y {(b[1]+b[3])/2+dy:g} w {b[2]-b[0]} h {b[3]-b[1]}')
    s=np.load('/tmp/m/pl/s1.npy'); sq=lambda v,cx,cy,h:v[int((cy-h)*K):int((cy+h)*K),int((cx-h)*K):int((cx+h)*K)]; t=sq(s,169.9-85,79.3-20,50); out('ResultStarSide',t[...,:3],t[...,3]/255); s2=np.load('/tmp/m/pl/s2.npy'); A=s2[...,3]; c=int(round((258.7-195)*2*K)); f=np.zeros_like(A)
    for x in range(A.shape[1]):
        if 0<=c-x<A.shape[1]: f[:,x]=A[:,c-x]
    s2=np.dstack([s2[...,:3],np.minimum(A,f)]); t=sq(s2,258.7-195,56.4,53); out('ResultStarTop',t[...,:3],t[...,3]/255)
    # ---- losing
    p,a=panel('fail',(16,545,508,1018)); even(p,196.5,436.5,924.3,1000.5); FA=p
    # the tray is made taller for the goals: everything under a seam moves down whole, and only bare gold, wall and cream are drawn out
    E=46; sy=np.interp(p.X[0],[16,56,70,84,90,432,442,452,466,508],[848,850,868,886,896,896,886,868,850,848])-545; H=p.h+E*K; yy=np.arange(H,dtype=np.float32)[:,None]/K; b0=sy[None]-10; m_=np.where(yy<b0,yy,np.where(yy>b0+20+E,yy-E,b0+(yy-b0)*20/(20+E))); mp=(m_*K).astype(np.float32); mx=np.repeat(np.arange(p.w,dtype=np.float32)[None],H,0)
    ti=cv2.remap(p.i.astype(np.float32),mx,mp,cv2.INTER_LINEAR); ta=cv2.remap(a.astype(np.float32),mx,mp,cv2.INTER_LINEAR); out('ResultFrameTray',ti,ta)
    sprite(p,'ResultPillTray',capsule(p,196.5,924.3,436.5,1000.5),(194,922,439,1003)); sprite(p,'ResultHomeTray',np.clip((46.5-np.hypot(p.X-136.4,p.Y-961.5))*2,0,1),(88,913,184,1010))
    X=np.clip((30.6-np.hypot(p.X-450.2,p.Y-629.8))*2,0,1); sprite(p,'ResultClose',X,(418,598,483,662))
    b=F['sad']; q=P(b); m=cv2.imread('/tmp/m/pl/a_sad.png',0)/255.; out('ResultFoxSad',q.i,m,1.0); print(f'ResultFoxSad: x {(b[0]+b[2])/2-16:g} y {(b[1]+b[3])/2-545:g} w {b[2]-b[0]} h {b[3]-b[1]}')
    hq=P((190,550,340,642)); h=cv2.cvtColor(hq.i.astype(np.uint8),cv2.COLOR_BGR2HSV); k=(((h[...,0]>168)|(h[...,0]<6))&(h[...,1]>120)&(hq.Y<637.5)).astype(np.uint8); k=cv2.morphologyEx(k,cv2.MORPH_CLOSE,el(26)); k=cv2.morphologyEx(k,cv2.MORPH_OPEN,el(24)); N,L,S_,_=cv2.connectedComponentsWithStats(k); k=np.isin(L,[j for j in range(1,N) if S_[j,4]>40000]).astype(np.float32); k=cv2.GaussianBlur(k,(0,0),2.5); out('ResultHeart',hq.i,np.clip((k-.5)*3+.5,0,1)*(hq.Y<637.8)); print('ResultHeart: x',265-16,'y',596-545,'w 150 h 92')
    # ---- out of moves
    p,a=panel('call',(523,545,1004,1018)); o=np.load('/tmp/m/pl/call_open.npy'); a[o]=0; a[(p.X<536.5)&(p.Y>790)&(p.Y<868)]=0; even(p,645.5,897.5,914.2,996.3); out('ResultFrameOpen',p.i,a)
    sprite(p,'ResultPillOpen',capsule(p,645.5,914.2,897.5,996.3),(643,912,900,999)); band(p,'ResultBandOpen',np.load('/tmp/m/pl/call_f.npy'),770,(612,924),(630,685)); b=F['call']; q=P(b); m=cv2.imread('/tmp/m/pl/a_call.png',0)/255.; out('ResultFoxCall',q.i,m,1.0); print(f'ResultFoxCall: x {(b[0]+b[2])/2-523:g} y {(b[1]+b[3])/2-545:g} w {b[2]-b[0]} h {b[3]-b[1]}')
    # ---- try again
    p,a=panel('tip',(1014,545,1522,1018)); o=np.load('/tmp/m/pl/tip_open.npy'); a[o]=0; a[(p.X<1039.3)&(p.Y>744)&(p.Y<862)]=0; even(p,1197.3,1441.5,913,994); ring(p,1147.5,958.7,FA,136.4,961.5); out('ResultFrameRows',p.i,a)
    sprite(p,'ResultPillRows',capsule(p,1197.3,913,1441.5,994),(1195,911,1444,997)); sprite(p,'ResultHomeRows',np.clip((46.5-np.hypot(p.X-1147.5,p.Y-958.7))*2,0,1),(1099,910,1196,1007))
    band(p,'ResultBandRows',np.load('/tmp/m/pl/tip_f.npy'),1272,(1128,1420),(622,672)); b=F['tip']; q=P(b); m=cv2.imread('/tmp/m/pl/a_tip.png',0)/255.; out('ResultFoxTip',q.i,m,1.0); print(f'ResultFoxTip: x {(b[0]+b[2])/2-1014:g} y {(b[1]+b[3])/2-545:g} w {b[2]-b[0]} h {b[3]-b[1]}')
    T=[]
    for n in ('ResultFrameTray','ResultFrameOpen','ResultFrameRows'):
        i=cv2.imread(f'{MAS}/{n}.png',-1).astype(np.float32); z=.5; i=cv2.resize(i,None,fx=z,fy=z,interpolation=cv2.INTER_AREA); c=np.full((820,860,3),(90,60,50),np.float32); h,w=i.shape[:2]; al_=i[...,3:]/255; c[:h,:w]=i[...,:3]*al_+c[:h,:w]*(1-al_); T.append(c)
    cv2.imwrite('/tmp/x.jpg',np.hstack(T))
if 'stars' not in sys.argv: main()
def one_star():
    """The game has one level star: the golden one of the winning panel, and its grey socket. Every place shows them."""
    p,a=panel('win',(1030,0,1504,545)); s2=np.load('/tmp/m/pl/s2.npy'); A=s2[...,3].copy(); c=int(round((258.7-195)*2*K)); f=np.zeros_like(A)
    for x in range(A.shape[1]):
        if 0<=c-x<A.shape[1]: f[:,x]=A[:,c-x]
    g=np.dstack([s2[...,:3],np.minimum(A,f)])
    # the socket is the same star without its gold: the same shape, in the light and shade of the painting's grey ones
    L=cv2.GaussianBlur(g[...,1]*.62+g[...,2]*.30+g[...,0]*.08,(0,0),.8); k=g[...,3]>200; ref=p.i[((np.abs(p.X-1268)<30)&(np.abs(p.Y-55)<26))].mean(-1); qn=np.linspace(0,1,48); lo=np.quantile(L[k],qn); v=np.interp(L,lo,np.interp(qn,[0,.10,.25,1],[52,84,np.quantile(ref,.08),np.quantile(ref,.99)])); e=np.dstack([v*1.03,v*.985,v*.995,g[...,3]])
    def fit(i,n,CATS):
        ys,xs=np.where(i[...,3]>20); i=i[ys.min():ys.max()+1,xs.min():xs.max()+1]; s=max(i.shape[:2])+16; o=np.zeros((s,s,4),np.float32); y,x=(s-i.shape[0])//2,(s-i.shape[1])//2; o[y:y+i.shape[0],x:x+i.shape[1]]=i
        import glob
        d=glob.glob(f'{CATS}/**/{n}.imageset/*.png',recursive=True); assert len(d)==1,(n,d); old=cv2.imread(d[0],-1); w=min(s,max(old.shape[:2])); print(n,old.shape,'->',w,d[0].split('/')[-3]); a3=o[...,3:]/255; pm=np.dstack([o[...,:3]*a3,o[...,3]]); pm=cv2.resize(pm,(w,w),interpolation=cv2.INTER_AREA); r=np.dstack([pm[...,:3]/np.maximum(pm[...,3:]/255,1e-4),pm[...,3]]).clip(0,255).round().astype(np.uint8); r[r[...,3]<3]=0; cv2.imwrite(d[0],r)
        for q_ in glob.glob(f'/home/claude/sweetrealms/Art/**/{n}.png',recursive=True): cv2.imwrite(q_,r); print('  master',q_)
    C='/home/claude/sweetrealms/SweetRealms/Assets.xcassets'
    for n in ('NodeStar','HomeStar','WinStar'): fit(g,n,C)
    for n in ('NodeStarEmpty','WinStarEmpty'): fit(e,n,C)
if 'stars' in sys.argv: one_star()
