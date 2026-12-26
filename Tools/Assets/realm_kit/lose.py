"""The three losing panels as clean plates, each in its own places on the sheet."""
import sys
from win import *
def foxmask(p,n):
    a=cv2.imread(f'/tmp/m/pl/a_{n}.png',0)/255.; x,y=int((F[n][0]-p.b[0])*K),int((F[n][1]-p.b[1])*K); m=np.zeros((p.h,p.w)); m[y:y+a.shape[0],x:x+a.shape[1]]=a; return m
def arch(p,pts,src,span,t):
    """The gold arch, whole again: the painting's own tube, read where nothing covers it, laid along its curve."""
    L=np.array(pts,float); cx=L[:,0].mean(); c=np.polyfit(L[:,0]-cx,L[:,1],4 if len(L)>5 else 2); f=lambda x:np.polyval(c,x-cx); d=np.polyder(c); xs=np.arange(src[0],src[1],.25); r=np.arange(-3,t+4,.25)
    nx,ny=-np.polyval(d,xs-cx),np.ones_like(xs); q=np.hypot(nx,ny); nx,ny=nx/q,ny/q
    mx=((xs[:,None]+nx[:,None]*r)-p.b[0])*K; my=((f(xs)[:,None]+ny[:,None]*r)-p.b[1])*K; prof=np.median(cv2.remap(p.i.astype(np.float32),mx.astype(np.float32),my.astype(np.float32),cv2.INTER_LINEAR),0); prof=cv2.GaussianBlur(prof[:,None],(1,5),1)[:,0]
    s=np.polyval(d,p.X-cx); D=(p.Y-f(p.X))/np.sqrt(1+s*s); v=np.stack([np.interp(D,r,prof[:,k]) for k in range(3)],-1); w=1+.07*np.sin((p.X-span[0])*.11); v=np.clip(v*w[...,None],0,255)
    x0,x1=span; a=np.clip((p.X-x0)/4,0,1)*np.clip((x1-p.X)/4,0,1); m=a*np.clip((D+1.2)*1.2,0,1)*np.clip((t+1.6-D)*1.2,0,1); return v,m.astype(np.float32),D,a
def trim(p,f,src,spans,t=5.2):
    """The ribbon's upper gold edge where it was cracked: its own clean stretch, laid along the same curve."""
    d=np.polyder(f); s=np.polyval(d,p.X-p.cx); D=(p.Y-np.polyval(f,p.X-p.cx))/np.sqrt(1+s*s); r=np.arange(-t-3,2.6,.25); xs=np.arange(src[0],src[1],.25); sl=np.polyval(d,xs-p.cx); q=np.sqrt(1+sl*sl); nx,ny=-sl/q,1/q
    mx=((xs[:,None]+nx[:,None]*r)-p.b[0])*K; my=((np.polyval(f,xs-p.cx)[:,None]+ny[:,None]*r)-p.b[1])*K; prof=np.median(cv2.remap(p.i.astype(np.float32),mx.astype(np.float32),my.astype(np.float32),cv2.INTER_LINEAR),0); v=np.stack([np.interp(D,r,prof[:,k]) for k in range(3)],-1); print('trim depth',[tuple(int(c) for c in prof[j]) for j in range(0,len(r),6)])
    for a,b in spans: p.blend(v,(np.clip((p.X-a)/5,0,1)*np.clip((b-p.X)/5,0,1)*np.clip((D+t)*1.0,0,1)*np.clip((1.2-D)*1.2,0,1)).astype(np.float32),0)
def save(p,n): cv2.imwrite(f'/tmp/m/pl/{n}.png',p.i.clip(0,255).astype(np.uint8))
def fail():
    p=P((16,545,508,1018)); p.cx=264; f,_=ribbon(p,None,(632,676),(690,724),(124,408),[(148,650),(230,642),(310,642),(392,660),(392,700),(310,686),(220,686),(150,698)])
    # words off the tray
    trim(p,f[0],(230,300),((136,206),(330,392))); m=p.poly([(162,855),(374,855),(374,917),(162,917)])>.5; lm(p,m,(100,850,428,922),1,.5)
    rows(p,(238,931,388,981))
    fm=foxmask(p,'sad'); m=grow(fm,6); m=np.where(p.Y<np.polyval(f[1],p.X-p.cx)+1,grow(fm,1.6),m)
    # the tray's edge first: level between its corners, and the left corner is the right one turned over
    X=lambda v:int((v-16)*K); Y=lambda v:int((v-545)*K); v=p.i.copy(); a_,b_=Y(826),Y(880); col=np.median(p.i[a_:b_,X(386):X(394)],1); v[a_:b_,X(134):X(386)]=col[:,None]
    ax=2*(263.2-16)*K; M=np.float32([[-1,0,ax],[0,1,0]]); fl=cv2.warpAffine(p.i,M,(p.w,p.h)); v[a_:b_,X(90):X(136)]=fl[a_:b_,X(90):X(136)]; q=(grow(fm,6)&(p.Y>827)&(p.Y<879)&(p.X>100)&(p.X<384)).astype(np.float32); keepwall=p.i.copy(); p.blend(v,q,.8)
    lm(p,m&(p.Y<830.5),(95,670,430,830.5),1,1.2)
    save(p,'fail'); return p
def call():
    p=P((523,545,1004,1018)); p.cx=770; f,_=ribbon(p,None,(636,672),(688,718),(622,914),[(640,655),(720,646),(820,646),(906,664),(906,700),(820,690),(720,690),(645,700)])
    trim(p,f[0],(700,790),((634,702),(850,902)))
    m=p.poly([(727,753),(962,753),(962,778),(727,778)])>.5; lm(p,m,(690,735,975,800),1,.8)
    seal=p.poly([(787,820),(800,798),(825,786),(850,784),(880,792),(900,812),(906,836),(902,866),(885,888),(855,897),(825,893),(800,875),(786,850)])>.5; seal=grow(seal,2)
    rows(p,(722,930,832,978))
    fm=foxmask(p,'call'); low=p.poly([(520,960),(575,960),(640,990),(650,935),(668,916),(1000,916),(1000,1020),(520,1020)])>.5; cry=p.poly([(546,985),(544,935),(556,906),(570,908),(590,934),(622,950),(640,985)])>.5
    m=(grow(fm,4))&~low&~cry; m&=~(p.poly([(530,800),(545,800),(545,860),(530,860)])>.5)
    ear=p.X<548; m&=~ear; lm(p,m|seal,(548,712,975,985),1,2)
    # the pointed ear crosses the left post: the post runs on from above
    y0,y1=int((808-545)*K),int((852-545)*K); c=slice(0,int((551-523)*K)); top=p.i[y0-60:y0-10,c].mean(0); bot=p.i[y1+10:y1+60,c].mean(0); t=np.linspace(0,1,y1-y0)[:,None,None]; v=p.i.copy(); v[y0:y1,c]=top*(1-t)+bot*t; q=np.zeros((p.h,p.w),np.float32); q[y0:y1,c]=1; p.blend(v,q,1)
    # jewels off the arch
    v,am,D,a=arch(p,[(655,597),(675,586),(695,577),(776,572),(840,580),(862,590),(885,606)],(676,694),(655,868),18)
    g=(p.poly([(660,612),(668,594),(690,592),(696,570),(712,554),(760,553),(772,566),(784,560),(800,546),(815,546),(845,560),(842,590),(838,612),(812,612),(806,640),(735,640),(735,626),(700,620),(692,634),(675,636),(662,622)])>.5)|((D>18)&(p.Y<641)&(p.X>655)&(p.X<890)&(p.poly([(655,596),(885,600),(885,640),(655,640)])>.5)); g&=D>16; p.blend(v,am,0); g&=(p.Y<np.polyval(f[0],p.X-p.cx)-4.6); q=cv2.cvtColor(p.i.clip(0,255).astype(np.uint8),cv2.COLOR_BGR2HSV); bx=(p.X>632)&(p.X<905)&(p.Y>586)&(p.Y<650); kn=bx&(q[...,0]>132)&(q[...,0]<150)&(q[...,2]<150)&(q[...,1]>120)&(D>20)&(p.Y<np.polyval(f[0],p.X-p.cx)-7)
    kn=cv2.erode(kn.astype(np.uint8),el(4))>0; print('wall',int(kn.sum()),p.fit(p.X,p.Y,(kn|g).astype(np.float32),~kn&g,deg=1,step=3)); o=(D<18)&(am>.02); p.i[o]=(v*am[...,None]+p.i*(1-am[...,None]))[o]
    np.save('/tmp/m/pl/call_f.npy',f[0]); np.save('/tmp/m/pl/call_open.npy',((D<-1.0)&(p.X>663)&(p.X<858)&(p.Y<610))); save(p,'call'); return p
def tip():
    p=P((1014,545,1522,1018)); p.cx=1272; f,_=ribbon(p,None,(626,664),(684,712),(1135,1412),[(1165,640),(1240,634),(1320,638),(1390,642),(1396,694),(1300,687),(1235,687),(1168,694)])
    for y in ((727,771),(787,829),(845,888)): m=p.poly([(1219,y[0]),(1457,y[0]),(1457,y[1]),(1219,y[1])])>.5; lm(p,m,(1206,y[0]-3,1472,y[1]+3),1,.6)
    rows(p,(1246,932,1394,976))
    fm=foxmask(p,'tip'); keep=(p.poly([(1040,1000),(1050,905),(1068,879),(1084,900),(1100,931),(1118,928),(1140,918),(1160,920),(1180,935),(1200,975),(1200,1000)])>.5)|(p.X>1203); m=grow(fm,4)&~keep; m&=p.X>1045.5; yy=int(58.2*K); v=np.roll(p.i,yy,0); q=((p.X>1196)&(p.X<1222)&(p.Y>800)&(p.Y<848)).astype(np.float32); p.blend(v,q,.8); q=((p.X>1196)&(p.X<1222)&(p.Y>=838)&(p.Y<848)).astype(np.float32); lm(p,m,(1046,712,1206,985),2)
    y0,y1=int((764-545)*K),int((842-545)*K); c=slice(0,int((1060-1014)*K)); top=p.i[y0-60:y0-10,c].mean(0); bot=p.i[y1+10:y1+50,c].mean(0); t=np.linspace(0,1,y1-y0)[:,None,None]; v=p.i.copy(); v[y0:y1,c]=top*(1-t)+bot*t; q=np.zeros((p.h,p.w),np.float32); q[y0:y1,c]=1; p.blend(v,q,1)
    v,am,D,a=arch(p,[(1165,592),(1195,588),(1270,584),(1320,587.5),(1350,594)],(1322,1342),(1176,1336),18)
    g=(D>16)&(p.Y<630)&(p.X>1190)&(p.X<1322); p.blend(v,am,0); keep=p.i.copy(); p.i[D<4]=np.median(p.i[(p.X>1172)&(p.X<1185)&(p.Y>612)&(p.Y<622)],0); lm(p,g&(p.Y<np.polyval(f[0],p.X-p.cx)-4.5),(1170,588,1345,629),1,.8); o=(D<9); p.i[o]=keep[o]
    np.save('/tmp/m/pl/tip_f.npy',f[0]); np.save('/tmp/m/pl/tip_open.npy',((D<-1.0)&(p.X>1183)&(p.X<1328)&(p.Y<610))); save(p,'tip'); return p
if __name__=='__main__':
    T=[]
    for n in (sys.argv[1].split(',') if len(sys.argv)>1 else ('fail','call','tip')): p=globals()[n](); T.append(cv2.resize(p.i,None,fx=.52,fy=.52,interpolation=cv2.INTER_AREA)); print(n)
    h=max(t.shape[0] for t in T); cv2.imwrite('/tmp/x.jpg',np.hstack([cv2.copyMakeBorder(t,0,h-t.shape[0],0,0,cv2.BORDER_CONSTANT) for t in T]).clip(0,255).astype(np.uint8))
