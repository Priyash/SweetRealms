exec(open('/tmp/cut/s1.py').read().split("t=[]")[0].replace("from c3h import L,E_,one\n","E_=lambda n:cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(n,n))\n"))
AS='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'
src=open('assemble.py').read(); exec("import json,os\n"+src[src.index("def put("):src.index("rng=")])
exec(open('pieces.py').read().split("H=dict")[0].split("L=dict")[0]) if False else None
import sys; sys.argv=['x']; ns={}; exec(open('pieces.py').read().split("if __name__=='__main__':\n    os.makedirs('fin'")[0],ns); trim=ns['trim']
t=[]
for n,o,(x0,y0,x1,y1) in (('SignSapphire','SignSapphire',(46,92,240,164)),('SignEmber','SignEmber',(34,72,194,142))):
    i=cv2.imread(f'out/{n}_src.png'); m=np.load(f'out/{n}.npy'); x0,y0,x1,y1=[4*q for q in (x0,y0,x1,y1)]; hv=cv2.cvtColor(i,cv2.COLOR_BGR2HSV); k=np.zeros(i.shape[:2],np.uint8); k[y0:y1,x0:x1]=((hv[...,2]>150)&(hv[...,1]<170))[y0:y1,x0:x1]*255; k=cv2.dilate(k,E_(25))
    # the dark shade round the letters goes too
    j=cv2.resize(i,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA); f=lama(j,cv2.resize(k,(j.shape[1],j.shape[0]),interpolation=cv2.INTER_NEAREST)); f=cv2.resize(f,(i.shape[1],i.shape[0]),interpolation=cv2.INTER_CUBIC); b=cv2.GaussianBlur(f,(0,0),9); w=cv2.GaussianBlur(k,(0,0),4).astype(np.float32)[...,None]/255; c=(i*(1-w)+b*w).astype(np.uint8)
    a=np.clip((m-.3)/.45,0,1); q,l,st,_=cv2.connectedComponentsWithStats((a>.1).astype(np.uint8)); a*=l==1+np.argmax(st[1:,4]); p=trim(clean_edge(c,a),a,510); put('AtlasLife',o,p); print(o,p.shape); v=(p[...,:3]*(p[...,3:]/255.)+140*(1-p[...,3:]/255.)).astype(np.uint8); t.append(cv2.copyMakeBorder(v,0,420-v.shape[0],0,8,0))
cv2.imwrite('/tmp/y.jpg',np.hstack(t))
for a,b in dict(LifeJelly='ReefJelly',LifeJellySmall='ReefJellySmall',LifeManta='ReefManta',LifePearl='ReefPearl',LifeShellGate='ReefShellGate',LifeCoral1='ReefCoral2',LifeCoral2='ReefCoral3',LifeShroom='ReefShroom',LifeGlowTree='ReefTree',LifeForge='EmberForge',LifeLavaGate='EmberGate',LifeCrane='EmberCrane',LifeCart='EmberCart',LifeBloom='EmberBloom').items(): p=cv2.imread(f'fin/{b}.png',-1); put('AtlasLife',a,p); print(a,p.shape,end=' ')
# whole characters look to the right, 880 tall
for a,b in (('ReefIdle','SeaHorse'),('EmberIdle','Dragon')):
    p=cv2.imread(f'fin/{b}.png',-1)[:,::-1].astype(np.float32); al=p[...,3:]/255; s=880/p.shape[0]; z=(int(p.shape[1]*s),880); q=cv2.resize(p[...,:3]*al,z,interpolation=cv2.INTER_CUBIC); A=cv2.resize(al,z,interpolation=cv2.INTER_CUBIC).clip(0,1); q=np.where(A[...,None]>.01,q/np.maximum(A,.01)[...,None],0).clip(0,255); o=np.dstack([q,A*255]).round().astype(np.uint8); cv2.imwrite(f'/home/claude/sweetrealms/Art/Cast/Whole/{a}.png',o); print(a,o.shape)
    v=(o[...,:3]*(o[...,3:]/255.)+140*(1-o[...,3:]/255.)).astype(np.uint8).copy(); h,w=v.shape[:2]
    for g in range(1,20): cv2.line(v,(int(w*g/20),0),(int(w*g/20),h),(255,255,255) if g%2 else (0,200,0),1); cv2.line(v,(0,int(h*g/20)),(w,int(h*g/20)),(255,255,255) if g%2 else (0,200,0),1)
    cv2.imwrite(f'/tmp/{a}.jpg',v)
