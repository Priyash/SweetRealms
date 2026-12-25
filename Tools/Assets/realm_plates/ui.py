import sys; sys.path.insert(0,'/tmp/art'); from inp import *
exec(open('/tmp/art/cut.py').read().split("R={}")[0])
import cairocffi as cr, math, json, pickle
a=cv2.imread(U+'7f99a094-image.png'); em=cv2.imread('/tmp/art/em.png'); O={}
def rr(h,w,x0,y0,x1,y1,r):
    s=cr.ImageSurface(cr.FORMAT_A8,w,h);c=cr.Context(s);c.new_sub_path();c.arc(x1-r,y0+r,r,-math.pi/2,0);c.arc(x1-r,y1-r,r,0,math.pi/2);c.arc(x0+r,y1-r,r,math.pi/2,math.pi);c.arc(x0+r,y0+r,r,math.pi,1.5*math.pi);c.close_path();c.fill()
    return np.frombuffer(s.get_data(),np.uint8).reshape(h,s.get_stride())[:,:w].copy()
def colfill(im,x0,x1,y0,y1):  # replace columns x0..x1 by blending the clean columns either side
    l=im[y0:y1,x0-4:x0].astype(np.float32).mean(1); r=im[y0:y1,x1:x1+4].astype(np.float32).mean(1); t=np.linspace(0,1,x1-x0)[None,:,None]; im[y0:y1,x0:x1]=(l[:,None]*(1-t)+r[:,None]*t).astype(np.uint8)
def patch(im,x0,y0,x1,y1,r=6): # smooth fill for flat areas
    m=np.zeros(im.shape[:2],np.uint8); m[y0:y1,x0:x1]=255; z=cv2.inpaint(im[y0-20:y1+20,x0-20:x1+20],m[y0-20:y1+20,x0-20:x1+20],r,cv2.INPAINT_TELEA); z2=cv2.GaussianBlur(z,(0,0),5); mm=cv2.GaussianBlur(m[y0-20:y1+20,x0-20:x1+20],(0,0),2)[...,None]/255.; im[y0-20:y1+20,x0-20:x1+20]=(z*(1-mm)+z2*mm).astype(np.uint8)
# ---- settings/menu panel, mirrored from its untouched left half
X0,CX,Y0,Y1=1031,1297,38,922; half=a[Y0:Y1,X0:CX].copy()
poly=[(1297,38),(1283,62),(1240,85),(1232,118),(1180,120),(1160,140),(1150,105),(1125,125),(1050,130),(1045,185),(1070,225),(1045,240),(1040,300),(1058,340),(1066,420),(1066,700),(1050,725),(1032,755),(1036,780),(1062,790),(1064,830),(1080,880),(1160,905),(1205,890),(1290,920),(1297,920)]
p=np.zeros(a.shape[:2],np.uint8); cv2.fillPoly(p,[np.array(poly,np.int32)],255)
gc=np.full(half.shape[:2],cv2.GC_BGD,np.uint8); hp=p[Y0:Y1,X0:CX]; k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(25,25)); gc[cv2.dilate(hp,k)>0]=cv2.GC_PR_BGD; gc[hp>0]=cv2.GC_PR_FGD
gc[200:830,75:]=cv2.GC_FGD; gc[90:830,230:]=cv2.GC_FGD; cv2.grabCut(half,gc,None,np.zeros((1,65)),np.zeros((1,65)),8,cv2.GC_INIT_WITH_MASK)
m=np.where((gc==1)|(gc==3),255,0).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)); n,lab,st,_=cv2.connectedComponentsWithStats(m); m=np.where(lab==1+np.argmax(st[1:,4]),255,0).astype(np.uint8)
im=half.copy()
# plate text, then parchment content
colfill(im,1215-X0,1297-X0-4,118-Y0,192-Y0) if False else None
pl=im[118-Y0:195-Y0,1180-X0:1206-X0].astype(np.float32).mean(1,keepdims=True); im[118-Y0:195-Y0,1204-X0:]=pl.astype(np.uint8)
y0,y1=214-Y0,838-Y0; col=np.array([a[222:228,1240:1290].reshape(-1,3).mean(0),a[515:522,1200:1290].reshape(-1,3).mean(0),a[800:812,1180:1290].reshape(-1,3).mean(0)])
hh=y1-y0; t=np.linspace(0,1,hh)[:,None]; g=np.where(t<.5,col[0]*(1-2*t)+col[1]*2*t,col[1]*(2-2*t)+col[2]*(2*t-1)); fm=np.zeros(im.shape[:2],np.float32); fm[y0+6:792-Y0,1102-X0:]=1; fm[792-Y0:826-Y0,1206-X0:]=0; fm=cv2.GaussianBlur(fm,(0,0),5)[...,None]
G=np.zeros(im.shape,np.float32); G[y0:y1]=g[:,None]; G[:y0]=g[0]; G[y1:]=g[-1]; im=(im*(1-fm)+G*fm).astype(np.uint8)
al=cv2.GaussianBlur(cv2.erode(m,np.ones((2,2),np.uint8)),(0,0),.8); L=np.dstack([im,al]); O['StoryPanel']=np.hstack([L,L[:,::-1]])
# ---- buttons
def pill(im,x0,y0,x1,y1,fx0,fx1,r=None):
    s=im[y0:y1,x0:x1].copy(); colfill(s,fx0-x0,fx1-x0,0,y1-y0); h,w=s.shape[:2]; return np.dstack([s,rr(h,w,1,1,w-1,h-1,(h-2)/2 if r is None else r)])
O['StoryButtonPurple']=pill(a,1129,524,1461,583,1159,1424)
O['StoryToggleOn']=np.dstack([a[244:289,1397:1476],rr(45,79,1,1,78,44,21)])
t=O['StoryToggleOn'].copy(); gg=cv2.cvtColor(t[...,:3],cv2.COLOR_BGR2GRAY); d=np.dstack([np.clip(gg*1.02+22,0,255),np.clip(gg*.98+16,0,255),np.clip(gg*1.0+20,0,255)]).astype(np.uint8); t[...,:3]=np.where(gg[...,None]<175,d,t[...,:3]); O['StoryToggleOff']=t[:,::-1]
yy,xx=np.mgrid[0:1024,0:1536]
def circ(im,cx,cy,r): s=im[cy-r-1:cy+r+2,cx-r-1:cx+r+2]; y,x=np.mgrid[-r-1:r+2,-r-1:r+2]; return np.dstack([s,(np.clip(r+.5-np.hypot(x,y),0,1)*255).astype(np.uint8)])
O['StoryClose']=circ(a,1501,175,33)
gb=a[592:742,38:474].copy(); colfill(gb,175-38,416-38,30,122); poly=[(38,665),(55,640),(75,602),(120,594),(250,590),(390,594),(440,604),(458,640),(473,665),(458,692),(440,726),(390,736),(256,741),(120,736),(72,726),(54,692)]
O['StoryButtonGreen']=gcut(a,(38,590,474,742),poly,pad=0)[0]; s,pp=gcut(a,(38,590,474,742),poly,pad=0); ox,oy=pp[0]-38,pp[1]-592; s[...,:3]=gb[max(0,oy):max(0,oy)+s.shape[0],ox:ox+s.shape[1]][:s.shape[0]] if oy>=0 else s[...,:3]; O['StoryButtonGreen']=s
# ---- gameplay HUD plaque with Spark
hud=a.copy(); colfill(hud,720,820,80,108); 
cv2.rectangle
patch(hud,549,103,615,171); patch(hud,652,117,868,181); colfill(hud,905,990,142,168)
poly=[(526,138),(532,100),(560,86),(580,72),(602,86),(630,96),(690,84),(692,75),(740,70),(688,45),(690,30),(705,25),(708,0),(745,0),(760,8),(800,0),(806,20),(830,55),(832,72),(850,78),(842,90),(880,96),(892,120),(900,100),(1000,100),(1012,140),(1010,172),(990,178),(888,178),(870,196),(640,198),(610,186),(580,202),(552,188),(530,172)]
s,pp=gcut(a,(520,0,1018,206),poly,pad=0); s[...,:3]=np.where(s[...,3:]>250,hud[pp[1]:pp[1]+s.shape[0],pp[0]:pp[0]+s.shape[1]],s[...,:3]); O['StoryHUD']=s; print('hud origin',pp,s.shape)
# ---- icons on parchment
for n,r in {'IconMusic':(1124,240,1176,290),'IconEffects':(1122,308,1178,356),'IconAmbience':(1118,374,1180,424),'IconHaptics':(1120,440,1180,492),'IconInfo':(1158,742,1212,792),'IconGift':(1158,664,1210,722)}.items():
    O[n]=gcut(a,r,pad=6,minA=12)[0] if n not in('IconInfo',) else circ(a,1184,764,24)
# ---- currency
O['CurrencyCoin']=circ(em,520,40,26); O['CurrencyGem']=gcut(em,(710,12,770,68),pad=4)[0]; O['ButtonPlus']=circ(em,453,40,23); O['ButtonGear']=gcut(em,(934,6,1014,84),pad=8)[0]
h=em.copy(); patch(h,298,26,321,54,3); O['CurrencyHeart']=gcut(h,(278,12,340,68),[(309,66),(284,42),(281,24),(294,15),(309,22),(324,15),(337,24),(333,43)],pad=4)[0]
# ---- dock
lc=em[1366:1520,0:62]; mid=cv2.resize(em[1366:1520,192:210].astype(np.float32).mean(1,keepdims=True).astype(np.uint8),(60,154)); wood=em[1366:1520,190:214]; mid=np.hstack([wood,wood[:,::-1]]*3)
dk=np.hstack([lc,mid,lc[:,::-1]]); w=dk.shape[1]; O['StoryDock']=np.dstack([dk,rr(154,w,1,7,w-1,150,58)])
mm=[(388,1424),(396,1384),(430,1352),(505,1338),(580,1352),(614,1384),(622,1424),(612,1470),(560,1500),(505,1508),(450,1500),(398,1470)]
md=em.copy(); O['DockMapMedallion']=gcut(md,(384,1334,626,1512),mm,pad=4)[0]
# ---- icon sheet
sh=cv2.imread(U+'9f611569-image.png'); g=sh.astype(int); 
for i,n in enumerate(['Shop','PowerUps','Map','Quests','Collection','Home','Friends','Inbox','Rewards']):
    r,c=divmod(i,3); cell=sh[r*418:(r+1)*418,c*418:(c+1)*418]; hsv=cv2.cvtColor(cell,cv2.COLOR_BGR2HSV); bg=((hsv[...,1]<14)&(hsv[...,2]>232)).astype(np.uint8)
    ff=np.zeros((420,420),np.uint8); f=(bg*255).copy(); pad=cv2.copyMakeBorder(f,1,1,1,1,cv2.BORDER_CONSTANT,value=255); q=np.zeros((422,422),np.uint8); cv2.floodFill(pad,q,(0,0),128); a0=np.where(pad[1:-1,1:-1]==128,0,255).astype(np.uint8); a0=cv2.morphologyEx(a0,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
    nn,lab,st,_=cv2.connectedComponentsWithStats(a0); a0=np.where(lab==1+np.argmax(st[1:,4]),255,0).astype(np.uint8); a0=cv2.GaussianBlur(cv2.erode(a0,np.ones((3,3),np.uint8)),(0,0),.9); ys,xs=np.where(a0>5); O['Nav'+n]=np.dstack([cell,a0])[ys.min():ys.max()+1,xs.min():xs.max()+1]
# ---- gems (approved sheets, straight alpha crops)
s1=cv2.imread(U+'11a67519-image.png',-1); s2=cv2.imread(U+'1c45cc96-image.png',-1); print('alpha',s1[...,3].min(),s1[5,5],s2[5,5])
def crop(s,x0,x1,y0,y1): z=s[y0:y1,x0:x1]; m=(z[...,3]>40).astype(np.uint8); n,lab,st,_=cv2.connectedComponentsWithStats(m); k=lab==1+np.argmax(st[1:,4]); k=cv2.dilate(k.astype(np.uint8),np.ones((5,5),np.uint8)); z=z.copy(); z[...,3]=z[...,3]*k; ys,xs=np.where(z[...,3]>12); return z[ys.min():ys.max()+1,xs.min():xs.max()+1]
O['Ruby']=crop(s1,0,512,0,512); O['Sapphire']=crop(s1,512,1024,0,500); O['Emerald']=crop(s1,1024,1536,0,512); O['Citrine']=crop(s2,0,690,0,682); O['Amethyst']=crop(s2,690,1370,0,682); O['Pearl']=crop(s2,1370,2048,0,682)
# ---- hero power-ups
b=cv2.imread(U+'e32656ed-image.png'); O['PrismaticSurge']=gcut(b,(938,254,1048,368),[(993,256),(1010,276),(1034,276),(1036,300),(1047,312),(1036,326),(1034,346),(1010,348),(993,367),(976,348),(952,346),(950,326),(939,312),(950,300),(952,276),(976,276)],pad=2)[0]
b=cv2.imread(U+'bfc59ce7-image.png'); O['HeartlightWrappedJewel']=gcut(b,(555,262,646,362),[(600,264),(628,274),(626,288),(640,305),(642,325),(630,346),(600,358),(572,346),(558,325),(560,305),(574,288),(572,274)],pad=2)[0]
b=cv2.imread(U+'f9a6a48e-image.png')
for n,r in {'BoosterRainbow':(638,678,716,758),'BoosterWand':(766,672,846,764),'BoosterBomb':(636,812,712,892),'BoosterRocket':(774,816,846,892)}.items(): O[n]=gcut(b,r,pad=5,minA=60)[0]
O['StoryLogo']=gcut(a,(82,78,422,276),[(258,80),(210,112),(205,135),(150,125),(140,160),(84,205),(95,240),(148,255),(180,272),(340,274),(418,268),(412,225),(385,215),(375,150),(310,130),(306,108)],pad=2)[0]
pickle.dump(O,open('/tmp/art/ui.pkl','wb'))
cells=[]
for n,v in O.items():
    h=190; sc=min(h/v.shape[0],300/v.shape[1]); z=cv2.resize(v,(max(1,int(v.shape[1]*sc)),max(1,int(v.shape[0]*sc))),interpolation=cv2.INTER_AREA); A=z[...,3:]/255.; bg=np.full(z.shape[:2]+(3,),(110,150,70) ,np.uint8); o=(z[...,:3]*A+bg*(1-A)).astype(np.uint8); o=np.pad(o,((0,210-o.shape[0]),(0,6),(0,0))); cv2.putText(o,n[:16],(2,205),0,.4,(255,255,255),1); cells.append(o)
rows=[];cur=[];W=0
for c in cells:
    if W+c.shape[1]>1900: rows.append(np.hstack(cur));cur=[];W=0
    cur.append(c);W+=c.shape[1]
rows.append(np.hstack(cur)); cv2.imwrite('/tmp/art/s5.jpg',np.vstack([np.pad(r,((0,0),(0,1900-r.shape[1]),(0,0))) for r in rows]))
