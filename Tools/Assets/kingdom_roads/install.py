import cv2,numpy as np,json,os,shutil,sys
sys.path.insert(0,'/tmp/new'); exec(open('/tmp/new/paint.py').read().split("A=cv2.imread")[0])
AS='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'
def put(folder,n,im):
    d=f'{AS}{folder}/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',im,[cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({'images':[{'filename':f'{n}.png','idiom':'universal'}],'info':{'author':'xcode','version':1}},open(d+'/Contents.json','w'),indent=2)
os.makedirs(AS+'AtlasRoad',exist_ok=True); open(AS+'AtlasRoad/Contents.json','w').write('{\n  "info": {\n    "author": "xcode",\n    "version": 1\n  }\n}\n')
R=lambda n:cv2.imread(f'/tmp/new/fin/{n}.png',-1)
for n in ('CloudBank1','CloudBank2','CloudBank3','CloudBank4','CloudBank5','CloudPuff1','CloudPuff2','CloudCurl1','CloudCurl2','CloudWisp1','CloudWisp2','CloudVortex','CloudCastle','CloudIsle','MistCrystal','BridgeFlower','BridgeIce','BridgeCoral','BridgeLava','PortalIce','PortalCloud','PortalShell','PortalLava','RoadLantern','RoadPost','RoadLamp','RoadCrystalBlue','RoadBush','RoadFlag','RoadBanner','IsleCloud','IsleFalls','IsleCrystal','RoadArrow','RoadLight','RingHalo','RingGalaxy','CloudStream','RingStars'): put('AtlasRoad',n,R(n))
# the road repeats without a seam: both ends melt into each other
t=R('RoadTile').astype(np.float32); al=t[...,3:]/255; pm=np.dstack([t[...,:3]*al,t[...,3:]]); k=34; w=pm.shape[1]; u=np.linspace(0,1,k)[None,:,None]; body=pm[:,:w-k].copy(); body[:,:k]=pm[:,w-k:]*(1-u)+pm[:,:k]*u; al=body[...,3:]/255; t=np.dstack([np.where(al>.004,body[...,:3]/np.maximum(al,.004),0),body[...,3:]]).clip(0,255).round().astype(np.uint8); put('AtlasRoad','RoadTile',t); print('tile',t.shape)
# the locked portal without its painted lock: the real one hangs there
p=R('PortalLocked'); h,w=p.shape[:2]; m=np.zeros((h,w),np.uint8); cv2.rectangle(m,(int(w*.385),int(h*.37)),(int(w*.655),int(h*.73)),255,-1); q=lama(p[...,:3].copy(),m); b=cv2.GaussianBlur(m,(0,0),3).astype(np.float32)[...,None]/255; p[...,:3]=(p[...,:3]*(1-b)+q*b).astype(np.uint8); p[...,3]=np.maximum(p[...,3],(cv2.erode(m,np.ones((9,9)))>0)*255); put('AtlasRoad','PortalLocked',p)
# the board of the hidden kingdoms, without its words
i=cv2.imread('/tmp/new/out/MistSign_src.png'); H,W=i.shape[:2]; S=1; pts=[(28,402),(60,418),(128,440),(126,345),(150,300),(200,262),(260,230),(320,208),(284,178),(320,160),(400,165),(440,110),(488,85),(495,50),(530,28),(580,28),(612,50),(620,85),(668,110),(700,150),(760,165),(824,172),(800,204),(850,220),(900,245),(950,290),(978,345),(972,440),(1040,425),(1076,406),(1060,470),(1048,510),(1040,520),(1010,560),(980,590),(965,625),(900,660),(850,680),(780,700),(690,712),(640,730),(556,806),(470,730),(420,712),(330,690),(250,665),(190,640),(125,600),(140,580),(100,560),(60,510),(72,500),(40,450)]
a=np.zeros((H,W),np.uint8); cv2.fillPoly(a,[np.int32(pts)*16],255,cv2.LINE_AA,4); hole=np.zeros_like(a); cv2.fillPoly(hole,[np.int32([(526,112),(526,85),(540,68),(556,62),(574,68),(586,85),(586,112)])*16],255,cv2.LINE_AA,4); a=cv2.subtract(a,hole)
k=np.zeros((H,W),np.uint8); hv=cv2.cvtColor(i,cv2.COLOR_BGR2HSV); box=np.zeros_like(k); cv2.rectangle(box,(285,255),(835,655),255,-1); k[(box>0)&(hv[...,2]>110)&((hv[...,1]<150)|(hv[...,0]<40))]=255; k=cv2.dilate(k,np.ones((33,33)))&box; j=cv2.resize(i,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA); f=cv2.resize(lama(j,cv2.resize(k,(j.shape[1],j.shape[0]),interpolation=cv2.INTER_NEAREST)),(W,H),interpolation=cv2.INTER_CUBIC); f=cv2.GaussianBlur(f,(0,0),16); b=cv2.GaussianBlur(k,(0,0),7).astype(np.float32)[...,None]/255; c=(i*(1-b)+f*b).astype(np.uint8)
ys,xs=np.where(a>10); o=np.dstack([c,cv2.GaussianBlur(a,(0,0),1.1)])[ys.min():ys.max()+1,xs.min():xs.max()+1]; al=o[...,3:]/255.; z=(520,int(o.shape[0]*520/o.shape[1])); pm=cv2.resize(o[...,:3]*al,z,interpolation=cv2.INTER_AREA); A=cv2.resize(al,z,interpolation=cv2.INTER_AREA); o=np.dstack([np.where(A[...,None]>.004,pm/np.maximum(A,.004)[...,None],0).clip(0,255),A*255]).round().astype(np.uint8); put('AtlasRoad','SignHidden',o); print('sign',o.shape)
# what pours: masks for the water and the lava
def mask(n,lava,box):
    q=R(n); h,w=q.shape[:2]; hv=cv2.cvtColor(q[...,:3],cv2.COLOR_BGR2HSV).astype(int); r=((hv[...,0]<30)&(hv[...,2]>200)&(hv[...,1]>120)) if lava else ((hv[...,0]>82)&(hv[...,0]<112)&(hv[...,2]>150)); b=np.zeros((h,w),bool); 
    for x0,y0,x1,y1 in box: b[int(y0*h):int(y1*h),int(x0*w):int(x1*w)]=True
    r=cv2.GaussianBlur(cv2.morphologyEx((r&b&(q[...,3]>120)).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((7,7))).astype(np.float32),(0,0),1.4); put('AtlasRoad',n+'Motion',np.dstack([np.zeros_like(r),np.zeros_like(r),r*255]).round().astype(np.uint8))
mask('IsleFalls',False,[(.33,.36,.66,1)]); mask('BridgeLava',True,[(.28,.64,.44,1),(.62,.64,.78,1)])
v=[]
for n in ('PortalLocked','SignHidden','RoadTile'):
    q=cv2.imread(f'{AS}AtlasRoad/{n}.imageset/{n}.png',-1); q=np.hstack([q]*2) if n=='RoadTile' else q; g=np.full((440,700,3),90,np.uint8); h,w=q.shape[:2]; g[:h,:w]=(q[...,:3]*(q[...,3:]/255.)+90*(1-q[...,3:]/255.)).astype(np.uint8); v.append(g)
cv2.imwrite('/tmp/x.jpg',np.hstack(v))
