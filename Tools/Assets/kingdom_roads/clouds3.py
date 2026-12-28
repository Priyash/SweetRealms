src=open('clouds2.py').read(); exec(src.split("t=[]\nfor")[0])
t=[]
def view(p): 
    v=(p[...,:3]*(p[...,3:]/255.)+np.float32([70,26,40])*(1-p[...,3:]/255.)).astype(np.uint8); s=min(300/v.shape[1],190/v.shape[0]); v=cv2.resize(v,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); k=np.full((200,310,3),(70,26,40),np.uint8); k[:v.shape[0],:v.shape[1]]=v; return k
def fill(a,k):
    q=(a>.35).astype(np.uint8); q=cv2.morphologyEx(np.pad(q,80),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(k,k)))[80:-80,80:-80]; g=np.pad(q,2); ff=g.copy(); cv2.floodFill(ff,None,(0,0),2); inn=cv2.erode(((ff!=2)[2:-2,2:-2]).astype(np.uint8),np.ones((7,7))); return np.maximum(a,cv2.GaussianBlur(inn.astype(np.float32),(0,0),2.5))
H=dict(CloudCastle=[(838,318),(850,300),(868,288),(880,268),(890,240),(915,222),(940,213),(962,204),(985,199),(1015,195),(1050,203),(1085,214),(1110,232),(1125,260),(1150,262),(1175,280),(1190,300),(1197,318),(1180,331),(1100,337),(1000,339),(900,335),(852,330)],
 CloudVortex=[(1200,262),(1212,240),(1238,216),(1272,198),(1320,190),(1380,192),(1430,202),(1462,216),(1488,240),(1512,265),(1520,290),(1522,315),(1500,331),(1420,338),(1330,337),(1252,333),(1206,310),(1202,285)])
for n in ('CloudBank1','CloudBank2','CloudBank3','CloudBank4','CloudBank5','CloudPuff1','CloudPuff2','CloudCurl1','CloudCurl2','CloudWisp1','CloudWisp2','CloudVortex','CloudCastle','CloudIsle','MistCrystal'):
    x0,y0,x1,y1,W=Q[n]; y0=946 if n=='CloudBank1' else y0; i=C[y0*4:y1*4,x0*4:x1*4].copy(); h,w=i.shape[:2]
    if n=='CloudPuff1': k=np.zeros((h,w),np.uint8); cv2.fillPoly(k,[np.int32([(0,0),(150,0),(150,60),(0,130)])],255); i[k>0]=bgplane(i)
    if n in H: a=np.zeros((h,w),np.uint8); cv2.fillPoly(a,[np.int32([((x-x0)*4,(y-y0)*4) for x,y in H[n]])],255); a=cv2.GaussianBlur(a,(0,0),11).astype(np.float32)/255; a=np.clip((a-.25)/.7,0,1); m=fill(np.clip((matte(i)-.1)/.5,0,1),31); a=np.maximum(a,0)*1.; 
    else: m=matte(i); a=fill(np.clip((m-.15)/.5,0,1),61 if 'Bank' in n else 13)
    r=16; e=np.minimum(np.minimum(np.arange(w),np.arange(w)[::-1])[None],np.minimum(np.arange(h),np.arange(h)[::-1])[:,None]); a=one(cv2.GaussianBlur(a.astype(np.float32),(0,0),1.6)*np.clip(e/r,0,1),.03)
    p=trim(clean_edge(i,a),a,W); cv2.imwrite(f'fin/{n}.png',p); t.append(view(p))
D=cv2.imread('D4.png')
P=dict(RoadTile=(636,60,727,131,0),BridgeFlower=(637,184,871,275,640),BridgeIce=(879,178,1085,279,620),BridgeCoral=(1094,176,1308,278,640),BridgeLava=(1316,180,1522,283,620),
 PortalVine=(634,318,783,442,420),PortalIce=(789,320,924,442,400),PortalCloud=(925,318,1085,442,440),PortalShell=(1086,315,1223,442,400),PortalLava=(1228,307,1365,442,400),PortalLocked=(1368,303,1525,444,480),
 RoadLantern=(631,489,677,578,110),RoadPost=(782,488,819,579,90),RoadLamp=(826,492,869,579,100),RoadCrystalBlue=(912,484,972,542,170),RoadCrystalPink=(974,480,1024,540,150),RoadBush=(632,581,721,626,260),RoadFlag=(632,673,685,731,150),RoadBanner=(681,482,734,579,130),
 IsleCloud=(1092,674,1165,746,240),IsleFalls=(1170,675,1248,754,260),IsleCrystal=(1257,674,1333,747,240))
G=dict(RoadArrow=(1268,492,1311,520,120),RoadLight=(1104,578,1347,609,900),RingHalo=(1419,665,1521,705,380),RingGalaxy=(871,911,1003,985,480),CloudStream=(1404,782,1524,848,420),GoldButterfly=(1453,905,1516,960,130),RingStars=(792,918,860,986,220))
for n,(x0,y0,x1,y1,W) in P.items():
    i=D[y0*4:y1*4,(x0-616)*4:(x1-616)*4]; m=matte(i); np.save(f'out/{n}.npy',m); a=np.clip((m-.25)/.5,0,1)
    if n!='RoadTile': a=fill(a,9 if not n.startswith('Bridge') else 5)
    a=one(cv2.GaussianBlur(a.astype(np.float32),(0,0),1.1),.02); p=trim(clean_edge(i,a),a,W or None); cv2.imwrite(f'fin/{n}.png',p); t.append(view(p))
for n,(x0,y0,x1,y1,W) in G.items():
    i=D[y0*4:y1*4,(x0-616)*4:(x1-616)*4].astype(np.float32); b=np.median(np.concatenate([i[:12].reshape(-1,3),i[-12:].reshape(-1,3)]),0); q=np.clip(i-b-10,0,255)*(255/(255-b-10)); a=q.max(2)/255; h,w=a.shape; e=np.minimum(np.minimum(np.arange(w),np.arange(w)[::-1])[None],np.minimum(np.arange(h),np.arange(h)[::-1])[:,None]); a=a*np.clip(e/12,0,1); c=np.where(a[...,None]>.004,q/np.maximum(q.max(2),1)[...,None]*255,0); p=trim(c.astype(np.uint8),a,W); cv2.imwrite(f'fin/{n}.png',p); t.append(view(p))
while len(t)%7: t.append(t[0]*0)
cv2.imwrite('/tmp/x.jpg',np.vstack([np.hstack(t[i:i+7]) for i in range(0,len(t),7)]),[1,92])
