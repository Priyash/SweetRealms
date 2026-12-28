exec(open('cuts.py').read().split("if __name__")[0]); from pieces import trim
import json,os
i=src(('B',1230,533,1416,608)); f=i.astype(np.float32); v=f.max(2); g=np.percentile(np.concatenate([v[:14].ravel(),v[-14:].ravel()]),50); a=np.maximum(np.clip((v-g-24)/34,0,1),np.clip((matte(i)-.3)/.4,0,1)); a=cv2.morphologyEx(a.astype(np.float32),cv2.MORPH_CLOSE,np.ones((9,9))); a=cv2.GaussianBlur(a,(0,0),1.2); k,l,st,_=cv2.connectedComponentsWithStats((a>.1).astype(np.uint8)); a*=l==1+np.argmax(st[1:,4]); p=trim(clean_edge(i,a),a,420)
AS='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'
def put(folder,n,im):
    d=f'{AS}{folder}/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',im,[cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({'images':[{'filename':f'{n}.png','idiom':'universal'}],'info':{'author':'xcode','version':1}},open(d+'/Contents.json','w'),indent=2)
put('AtlasRoad','LifeDragon',p); y=np.linspace(0,1,768)[:,None]; S=np.float32([(78,20,30),(104,30,48),(132,46,72),(150,58,96),(120,44,78)]); c=np.stack([np.interp(y[:,0],np.linspace(0,1,5),S[:,j]) for j in range(3)],-1); put('AtlasRoad','SkyHidden',np.repeat(c[:,None],16,1).round().astype(np.uint8))
v=[]
for n in ('LifeDragon','PortalLocked','SignHidden','RoadTile','IsleFalls','BridgeIce'):
    q=cv2.imread(f'{AS}AtlasRoad/{n}.imageset/{n}.png',-1); q=np.hstack([q]*2) if n=='RoadTile' else q; s=min(400/q.shape[1],300/q.shape[0]); q=cv2.resize(q,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); g=np.full((310,410,3),90,np.uint8); h,w=q.shape[:2]; g[:h,:w]=(q[...,:3]*(q[...,3:]/255.)+90*(1-q[...,3:]/255.)).astype(np.uint8); v.append(g)
cv2.imwrite('/tmp/x.jpg',np.vstack([np.hstack(v[:3]),np.hstack(v[3:])]))
