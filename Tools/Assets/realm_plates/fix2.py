import cv2,numpy as np,pickle
U='/mnt/user-data/uploads/'; O=pickle.load(open('/tmp/art/ui2.pkl','rb')); C=pickle.load(open('/tmp/art/cut.pkl','rb'))
k=cv2.imread(U+'2f31e3ad-image.png',-1); X=[0,181,362,543,724]; Y=[0,113,217,320,425,543]
names=['PanelParchmentFloral','BannerPlumFloral','ButtonEmerald','ButtonSapphire','ButtonRuby','MedallionRuby','TabPlum','TabParchment','PanelParchment','ToggleOff','ToggleOn','ProgressSapphire','MedallionSapphire','IconMusic','IconEffects','IconAmbience','IconNotifications','IconHelp','ChestEmerald','MedallionAtlas']
for i,n in enumerate(names):
    r,c=divmod(i,4); z=k[Y[r]:Y[r+1],X[c]:X[c+1]].copy(); a=z[...,3]; m=(a>70).astype(np.uint8); nn,lab,st,_=cv2.connectedComponentsWithStats(m); keep=np.isin(lab,[j for j in range(1,nn) if st[j,4]>60 and st[j,2]>4 and st[j,3]>4]); keep=cv2.dilate(keep.astype(np.uint8),np.ones((3,3),np.uint8)); z[...,3]=a*keep; ys,xs=np.where(z[...,3]>20); O['Kit'+n]=z[ys.min():ys.max()+1,xs.min():xs.max()+1]
# whole green button from its clean left half
g=O['StoryButtonGreen']; h,w=g.shape[:2]; ax=218-3; L=g[:,:ax]; O['StoryButtonGreen']=np.hstack([L,L[:,::-1]])
# panel seam near the crystals
p=O['StoryPanel'].copy(); a=p[...,3]; H,W=a.shape
for y0,y1,x0,x1 in [(742,776,96,W-96)]:
    src0=p[y0-6:y0-2,x0:x1,:3].astype(float).mean(0); src1=p[y1+2:y1+6,x0:x1,:3].astype(float).mean(0); t=np.linspace(0,1,y1-y0)[:,None,None]; f=src0[None]*(1-t)+src1[None]*t; xs=np.arange(x0,x1); cr=(np.abs(xs-W/2)<66)&True; keep=np.zeros((y1-y0,x1-x0),bool); 
    band=p[y0:y1,x0:x1,:3].astype(float); par=np.abs(band-f).max(2)<40; mm=cv2.GaussianBlur((par|~cr[None]).astype(np.float32),(0,0),1.5)[...,None]; p[y0:y1,x0:x1,:3]=(band*(1-mm)+f*mm).astype(np.uint8)
O['StoryPanel']=p
def big(v):
    m=(v[...,3]>30).astype(np.uint8); n,lab,st,_=cv2.connectedComponentsWithStats(m); q=cv2.dilate((lab==1+np.argmax(st[1:,4])).astype(np.uint8),np.ones((3,3),np.uint8)); v=v.copy(); v[...,3]*=q; ys,xs=np.where(v[...,3]>10); return v[ys.min():ys.max()+1,xs.min():xs.max()+1]
O['LensFlowersLeft']=big(C['flowerBL'])[90:]; O['LensMushroomsRight']=big(C['mush']); O['LensBlossomRight']=big(C['blossomR']); O['LensBlossomLeft']=big(C['blossomL']); O['Spark']=C['spark']; O['Luma']=C['mothR']
exec(open('/tmp/art/cut.py').read().split("R={}")[0]); p2=cv2.imread('/tmp/art/p2.png'); S=1/1.4
O['LensCrystals']=big(gcut(p2,(0,590,140,742),[(0,650),(18,640),(38,628),(48,600),(62,612),(74,640),(92,655),(112,668),(136,690),(120,722),(60,738),(0,735)],pad=4)[0])
b=cv2.imread(U+'7f99a094-image.png'); 
def sq(im,x0,y0,x1,y1): return np.dstack([im[y0:y1,x0:x1],np.full((y1-y0,x1-x0),255,np.uint8)])
O['IceBlocker']=sq(b,540,479,599,538); O['CrateBlocker']=sq(b,540,607,600,667)
pickle.dump(O,open('/tmp/art/ui3.pkl','wb'))
use=dict(StoryPanel=3,StoryHUD=3,StoryButtonGreen=3,StoryButtonPurple=3,StoryClose=3,DockMapMedallion=2,StoryLogo=3,ButtonGear=2,ButtonPlus=3,CurrencyCoin=3,CurrencyGem=2,CurrencyHeart=2,IconHaptics=3,PrismaticSurge=3,HeartlightWrappedJewel=3,BoosterBomb=2,BoosterRocket=2,LensBlossomRight=2,LensBlossomLeft=2,LensCrystals=3,IceBlocker=3,CrateBlocker=3,Spark=2,**{'Kit'+n:2 for n in names})
J=[]
for n,q in use.items():
    v=O[n]; a=v[...,3:]; core=(a[...,0]>200).astype(np.uint8); rgb=v[...,:3].copy(); hole=(core==0).astype(np.uint8)
    if hole.any() and core.any(): rgb=cv2.inpaint(rgb,(hole&cv2.dilate(core,np.ones((9,9),np.uint8))),3,cv2.INPAINT_TELEA)
    rgb[...,::-1].tofile(f'/tmp/art/up/{n}.in'); open(f'/tmp/art/up/{n}.k','w').write(str(q)); J.append(f'{n} {q} {v.shape[1]} {v.shape[0]}')
open('/tmp/art/up/jobs2.txt','w').write('\n'.join(J)+'\n'); print(sum(O[n].shape[0]*O[n].shape[1] for n in use)/18000*12.9/60,'min')
v=[O[n] for n in O if n.startswith(('Kit','Lens','Ice','Crate'))]; r=[]
for z in v: s=120/z.shape[0]; z=cv2.resize(z,(int(z.shape[1]*s),120)); a=z[...,3:]/255.; r.append((z[...,:3]*a+np.array([120,70,60])*(1-a)).astype(np.uint8))
rows=[np.hstack(r[i:i+9]) for i in range(0,len(r),9)]; W=max(x.shape[1] for x in rows); cv2.imwrite('/tmp/art/s8.jpg',np.vstack([np.pad(x,((0,2),(0,W-x.shape[1]),(0,0))) for x in rows]))
