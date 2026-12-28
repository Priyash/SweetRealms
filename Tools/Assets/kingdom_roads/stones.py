exec(open('cuts.py').read().split("if __name__")[0]); from pieces import trim
t=[]
Q=dict(BridgeStone1=('B',636,934,752,1003),BridgeStone2=('B',758,940,836,1003),BridgeStone3=('B',838,932,914,1003),BridgeStone4=('B',914,932,1036,1003))
for n,q in Q.items():
    i=src(q); m=matte(i); a=np.clip((m-.25)/.45,0,1); k,l,st,_=cv2.connectedComponentsWithStats((a>.1).astype(np.uint8)); a*=l==1+np.argmax(st[1:,4]); p=trim(clean_edge(i,a),a,330 if n[-1] in'14' else 220); cv2.imwrite(f'fin/{n}.png',p); t.append(p); cv2.imwrite(f'out/{n}_src.png',i)
import glob
for n in ('NodeLock','ChainLock','ChainBlocker','LockChain','NodeLocked'):
    f=[x for x in glob.glob(f'/home/claude/sweetrealms/SweetRealms/Assets.xcassets/**/{n}.imageset/*',recursive=True) if x.endswith('png')]
    if f: t.append(cv2.imread(f[0],-1)); print(n,t[-1].shape)
o=[]
for i in t:
    i=(i[...,:3]*(i[...,3:]/255.)+np.float32([110,70,60])*(1-i[...,3:]/255.)).astype(np.uint8); s=300/max(i.shape[:2]); i=cv2.resize(i,None,fx=s,fy=s); c=np.zeros((310,310,3),np.uint8); c[:i.shape[0],:i.shape[1]]=i; o.append(c)
s=[cv2.resize(cv2.imread(f'out/{n}_src.png'),(300,200)) for n in Q]
while len(o)<10:o.append(o[0]*0)
r=np.vstack([np.hstack(o[:5]),np.hstack(o[5:10])]); e=np.zeros((200,1550,3),np.uint8); e[:,:1200]=np.hstack(s); cv2.imwrite('/tmp/x.jpg',np.vstack([r,e]))
