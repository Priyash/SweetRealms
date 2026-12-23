import sys; sys.path.insert(0,'/tmp/art'); from inp import *
import pickle, math, os
src=open('/tmp/art/layers.py').read(); exec(src.split("out={}")[0]); exec(open('/tmp/art/run2.py').read().split("# --- Crystal")[0]); S=1/1.4
UP='/mnt/user-data/uploads/'; W=1320
def sky_top(img,n,hz,clean=30):
    """Extend sky by n rows above hz with progressive softening and no seam."""
    base=img[hz:].astype(np.float32); row=cv2.GaussianBlur(base[4:clean],(0,0),90,borderType=cv2.BORDER_REPLICATE).mean(0,keepdims=True); up=np.repeat(row,n,0)
    f=np.vstack([up,base]); soft=cv2.GaussianBlur(f,(0,0),22); t=np.clip((np.arange(len(f))-n+6)/60.,0,1)[:,None,None]; f=soft*(1-t)+f*t
    dark=np.array([150,60,40],np.float32)*.55; k=np.clip(1-np.arange(len(f))/float(n),0,1)[:,None,None]*.45; f=f*(1-k)+dark*k; return np.clip(f,0,255).astype(np.uint8)
def cloud_floor(img,alpha,extra):
    h,w=alpha.shape; m=cv2.dilate((alpha>6).astype(np.uint8)*255,np.ones((9,9),np.uint8)); low=h if extra<0 else min(h,np.where((m==0).sum(1)>w*.2)[0].max()+extra); s=img[:low]; q=4
    f=cv2.inpaint(cv2.resize(s,(w//q,low//q),interpolation=cv2.INTER_AREA),cv2.resize(m[:low],(w//q,low//q),interpolation=cv2.INTER_NEAREST),7,cv2.INPAINT_TELEA); f=cv2.GaussianBlur(cv2.resize(f,(w,low),interpolation=cv2.INTER_CUBIC),(0,0),9)
    a=cv2.GaussianBlur(m[:low],(0,0),3)[...,None]/255.; return np.clip(s*(1-a)+f*a,0,255).astype(np.uint8)
L=pickle.load(open('/tmp/art/layers.pkl','rb')); FAR={};LAND={}
_,c,a,_=L['Crystal']; FAR['Crystal']=(sky_top(cloud_floor(c,a,130),230,68),68-230); LAND['Crystal']=(c,a)
_,c,a,_=L['Celestial']; cc=c.copy(); cc[:74,:84]=cv2.GaussianBlur(cc[74:76,:84],(0,0),12).mean(0,keepdims=True).astype(np.uint8); FAR['Celestial']=(sky_top(cloud_floor(cc,a,130),170,54),54-170); LAND['Celestial']=(c,a)
# Emerald: remove Spark from the rock, new far plane from the clean waterfall painting
_,c,a,_=L['Emerald']; full=cv2.imread('/tmp/art/emerald1.png'); hole=np.zeros(full.shape[:2],np.uint8); sp=pickle.load(open('/tmp/art/cut.pkl','rb'))['spark']; hole[865:865+sp.shape[0],0:sp.shape[1]]=cv2.dilate((sp[...,3]>5).astype(np.uint8)*255,np.ones((13,13),np.uint8)); hole[830:875,170:240]=255
full=local(full,hole,90,'sp')
# grow the neighbouring flower bush over the rock where Spark used to sit
bush=full[925:1135,575:712][:,::-1].copy(); bush=cv2.resize(bush,(172,264),interpolation=cv2.INTER_LANCZOS4); bh,bw=bush.shape[:2]; yy,xx=np.mgrid[0:bh,0:bw].astype(np.float32); em_=np.clip((1-np.hypot((xx-bw*.45)/(bw*.52),(yy-bh*.5)/(bh*.52)))*5,0,1); em_=cv2.GaussianBlur(em_,(0,0),4)[...,None]
for by,bx in ((905,128),(800,96)):
    r=full[by:by+bh,bx:bx+bw]; full[by:by+bh,bx:bx+bw]=(r*(1-em_[:r.shape[0]])+bush[:r.shape[0]]*em_[:r.shape[0]]).astype(np.uint8)
c=full[:,190:950]; pole=[(130,560),(190,500),(236,500),(300,520),(330,600),(372,640)]
a[:]=np.where(np.arange(1345)[:,None]>860,255,a); LAND['Emerald']=(c,a)
wf=cv2.imread(UP+'98db3a70-image.png'); f=wf[150:560,150:760].copy(); m=np.zeros(f.shape[:2],np.uint8); cv2.fillPoly(m,[np.array([(395,0),(610,0),(610,140),(560,120),(470,100),(430,60)],np.int32)],255); cv2.fillPoly(m,[np.array([(0,0),(0,90),(60,60),(110,0)],np.int32)],255); cv2.rectangle(m,(95,85),(175,150),255,-1)
g=cv2.inpaint(cv2.resize(f,None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA),cv2.resize(m,None,fx=.25,fy=.25,interpolation=cv2.INTER_NEAREST),7,cv2.INPAINT_TELEA); g=cv2.GaussianBlur(cv2.resize(g,(f.shape[1],f.shape[0])),(0,0),14); mm=cv2.GaussianBlur(m,(0,0),7)[...,None]/255.
f=np.clip(f*(1-mm)+g*mm,0,255).astype(np.uint8); f=cv2.resize(f,(760,int(410*760/610)),interpolation=cv2.INTER_CUBIC); FAR['Emerald']=(sky_top(f,330,6),-190)
# --- exports ------------------------------------------------------------
def sharp(im): b=cv2.GaussianBlur(im,(0,0),1.6); return cv2.addWeighted(im,1.55,b,-.55,0)
PATHS={'Emerald':[(x-190,y) for x,y in [(620,1290),(560,1215),(525,1150),(450,1090),(370,1040),(350,985),(420,950),(480,935),(520,890),(545,850),(610,800),(690,775),(770,735),(800,690),(720,650),(620,630),(545,600),(600,570),(690,555),(790,530),(880,505),(925,480),(870,458),(760,440),(700,430)]],
'Crystal':[(x*S,y*S) for x,y in [(330,1180),(215,1095),(190,1020),(262,960),(360,940),(470,905),(535,850),(500,800),(415,775),(335,745),(318,700),(360,655),(430,632),(510,598),(535,568),(480,545),(385,532)]],
'Celestial':[(x*S,y*S) for x,y in [(270,1190),(170,1130),(150,1085),(210,1030),(300,990),(430,950),(540,890),(570,850),(520,810),(420,775),(320,730),(245,690),(222,650),(265,612),(345,585),(430,530),(505,478),(545,430),(565,385),(560,345)]]}
def hires(im,key,size):
    """ESRGAN result when available, resampled once to the device-native size."""
    p=f'/tmp/art/up/{key}'
    if os.environ.get('DUMP') and key.endswith('Land'):
        im[...,::-1].tofile(p+'.new'); open('/tmp/art/up/jobs3.txt','a').write(f'{key} {open(p+".k").read()} {im.shape[1]} {im.shape[0]}\n')
    if os.path.exists(p+'.done'):
        k=int(open(p+'.k').read()); z=np.fromfile(p+'.out',np.uint8).reshape(im.shape[0]*k,im.shape[1]*k,3)[...,::-1]; b=cv2.resize(im,(z.shape[1],z.shape[0]),interpolation=cv2.INTER_CUBIC).astype(np.float32)
        old=np.fromfile(p+'.in',np.uint8).reshape(im.shape[0],im.shape[1],3)[...,::-1]; ch=(np.abs(old.astype(int)-im).max(2)>5).astype(np.uint8); ch=cv2.GaussianBlur(cv2.resize(cv2.dilate(ch,np.ones((5,5),np.uint8)).astype(np.float32),(z.shape[1],z.shape[0])),(0,0),4)[...,None]
        ob=cv2.resize(old,(z.shape[1],z.shape[0]),interpolation=cv2.INTER_CUBIC).astype(np.float32); z=np.clip(z+cv2.GaussianBlur(ob-z,(0,0),8),0,255); z=(z*(1-ch)+cv2.resize(im,(z.shape[1],z.shape[0]),interpolation=cv2.INTER_LANCZOS4)*ch).astype(np.uint8)
        return sharp(cv2.resize(z,size,interpolation=cv2.INTER_AREA if z.shape[1]>size[0] else cv2.INTER_CUBIC))
    return sharp(cv2.resize(im,size,interpolation=cv2.INTER_LANCZOS4))
OUT='/tmp/art/out'; os.makedirs(OUT,exist_ok=True); meta={}
def motion_mask(c,a,realm):
    hsv=cv2.cvtColor(c,cv2.COLOR_BGR2HSV); H,Sx,V=[hsv[...,i].astype(int) for i in range(3)]; h,w=H.shape; on=a>200
    def zone(rs): z=np.zeros((h,w),bool); [z.__setitem__((slice(int(y0),int(y1)),slice(int(x0),int(x1))),True) for x0,y0,x1,y1 in rs]; return z
    path=np.zeros((h,w),np.uint8); [cv2.line(path,tuple(map(int,p)),tuple(map(int,r)),1,int(56 if realm!='Emerald' else 96)) for p,r in zip(PATHS[realm][:-1],PATHS[realm][1:])]; path=path>0
    cy=(H>82)&(H<108)&(Sx>70)&(V>120); q=S
    if realm=='Emerald': fall=zone([(45,640,190,840),(165,440,330,580),(560,800,650,1040),(660,730,760,1045)]); lake=zone([(520,1035,760,1345)])
    elif realm=='Crystal': fall=zone([(95*q,558*q,170*q,745*q),(540*q,625*q,580*q,735*q),(215*q,830*q,260*q,940*q)]); lake=zone([])
    else: fall=zone([]); lake=zone([])
    r=np.where(cy&fall&on,255,0)+np.where(cy&lake&on,96,0)
    leaf=(((H>30)&(H<82)&(Sx>90))|((H>140)&(H<172)&(Sx>70)&(V>110)&((realm!='Crystal')|zone([(575*q,385*q,706*q,480*q),(200*q,665*q,285*q,730*q)]))))&on
    if realm=='Celestial': leaf=(((H>140)|(H<22))&(Sx>95)&(V>110)&zone([(205,295,300,360),(98,365,178,425),(330,395,505,500),(180,575,265,640)]))&on
    glow=((V>232)&(Sx>70)&~path&(((H>12)&(H<36))|((H>135)&(H<168)&(realm=='Crystal'))))&on
    f=lambda z,s:cv2.GaussianBlur(cv2.morphologyEx(z.astype(np.uint8)*(1 if z.dtype!=bool else 255),cv2.MORPH_OPEN,np.ones((3,3),np.uint8)),(0,0),s)
    return np.dstack([f(glow,2.5),f(leaf,5),f(r.astype(np.uint8),1.6)])  # BGR = glow, foliage, water
def far_mask(f,realm,oy):
    hsv=cv2.cvtColor(f,cv2.COLOR_BGR2HSV); H,Sx,V=[hsv[...,i].astype(int) for i in range(3)]; h,w=H.shape; z=np.zeros((h,w),bool)
    rs={'Crystal':[(340,325,385,495),(510,275,572,425),(630,312,662,350)],'Celestial':[(893,318,938,492),(1055,300,1085,345),(1228,285,1260,310)],'Emerald':[]}[realm]
    for x0,y0,x1,y1 in rs:
        if realm=='Celestial': x0-=707;x1-=707
        z[int(y0*S-oy):int(y1*S-oy),int(x0*S):int(x1*S)]=True
    if realm=='Emerald': z[int(330+110):int(330+330),int(110*1.25):int(420*1.25)]=True
    wat=((H>80)&(H<112)&(V>140)&(Sx>40 if realm=='Emerald' else Sx>70))&z
    if realm=='Emerald': wat&=(V>205)
    glow=(V>228)&(((H>10)&(H<36)&(Sx>40))|((H>140)&(H<170)&(Sx>50)&(realm=='Crystal')))
    aur=((H>62)&(H<92)&(V>90)&(np.arange(h)[:,None]<(250*S-oy))) if realm=='Crystal' else np.zeros((h,w),bool)
    f1=lambda z,s:cv2.GaussianBlur(z.astype(np.uint8)*255,(0,0),s); return np.dstack([f1(glow,3),f1(aur,14),f1(wat,1.6)])  # green = aurora
for n in FAR:
    f,oy=FAR[n]; h,w=f.shape[:2]; F=hires(f,n+'Far',(W,round(h*W/w)))
    cv2.imwrite(f'{OUT}/World{n}Far.jpg',F,[1,88]); cv2.imwrite(f'{OUT}/World{n}FarMotion.png',cv2.resize(far_mask(f,n,oy),(W//3,round(h*W/w/3)),interpolation=cv2.INTER_AREA))
    c,a=LAND[n]; h2,w2=a.shape; y=np.arange(h2)[:,None]; x=np.arange(w2)[None]
    if n!='Emerald':
        wob=(12*np.sin(x*.03)+7*np.sin(x*.07+1)+5*np.sin(x*.13)); t=np.clip((h2-4-(y+wob))/74.,0,1); a=(a*(t*t*(3-2*t))).astype(np.uint8)
    top=max(0,np.where(a.max(1)>8)[0].min()-4); c,a2=c[top:],a[top:]; sz=(W,round((h2-top)*W/w2))
    core=(a2>250).astype(np.uint8); bleed=cv2.inpaint(cv2.resize(c,None,fx=.5,fy=.5),cv2.resize(((core==0)&(a2>0)).astype(np.uint8),(c.shape[1]//2,c.shape[0]//2),interpolation=cv2.INTER_NEAREST),2,cv2.INPAINT_TELEA) if 0 else None
    C=hires(LAND[n][0],n+'Land',(W,round(h2*W/w2)))[round(top*W/w2):][:sz[1]]; C=cv2.resize(C,sz) if C.shape[:2]!=sz[::-1] else C; A=cv2.resize(a2,sz,interpolation=cv2.INTER_CUBIC); cv2.imwrite(f'{OUT}/World{n}Land.png',np.dstack([C,A]))
    mk=motion_mask(c,a2,n) if False else motion_mask(LAND[n][0],a,n)[top:]; cv2.imwrite(f'{OUT}/World{n}LandMotion.png',cv2.resize(mk,(W//3,round(sz[1]/3)),interpolation=cv2.INTER_AREA))
    k=440/w2; meta[n]=dict(scale=k,landH=h2*k,landTop=top*k,farTop=oy*k,farH=h*440/w); print(n,meta[n],C.shape,F.shape)
pickle.dump((meta,FAR,LAND),open('/tmp/art/meta.pkl','wb'))
import runpy; runpy.run_path('/tmp/art/clouds.py')
