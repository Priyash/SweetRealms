import cv2,numpy as np
R='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'; import glob
def P(n): return [q for q in glob.glob(R+f'*/{n}.imageset/*') if not q.endswith('json')][0]
import subprocess,os
def orig(n):
    p=P(n); r=os.path.relpath(p,'/home/claude/sweetrealms'); b=subprocess.run(['git','-C','/home/claude/sweetrealms','show','b9d51b4:'+r],capture_output=True).stdout; return cv2.imdecode(np.frombuffer(b,np.uint8),-1)
def frost(i,far=False):
    b=i[...,:3]; h=cv2.cvtColor(b,cv2.COLOR_BGR2HSV).astype(np.float32); H,S,V=h[...,0],h[...,1]/255,h[...,2]/255
    ss=lambda a,c,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(c-a),0,1)); f=b.astype(np.float32)/255
    # greens become snow, lit from above
    green=ss(17,25,H)*(1-ss(86,97,H))*ss(.14,.30,S)*ss(.07,.20,V); green=cv2.GaussianBlur(green,(0,0),1.1)
    L=np.clip((V-.16)/.66,0,1)**.62; snow=np.stack([.62+.38*L,.40+.58*L,.30+.66*L],-1); f=f*(1-green[...,None])+snow*green[...,None]
    # violets and pinks of stone and sky move towards ice blue; the strong magenta crystals keep some of their fire
    h=cv2.cvtColor((f*255).clip(0,255).astype(np.uint8),cv2.COLOR_BGR2HSV).astype(np.float32); H,S,V=h[...,0],h[...,1]/255,h[...,2]/255
    vio=ss(112,122,H)*(1-ss(172,178,H)); fire=ss(.30,.55,S)*ss(.40,.62,V)*ss(134,144,H); w=vio*(1-fire); T=np.where(far,108,107); H2=H+(T-H)*w*(.35 if far else .72); S2=np.clip(S*(1+.18*w),0,1); V2=np.clip(V*(1+.05*w),0,1)
    o=cv2.cvtColor(np.dstack([H2.clip(0,179),(S2*255).clip(0,255),V2*255]).astype(np.uint8),cv2.COLOR_HSV2BGR)
    return o if i.shape[2]==3 else np.dstack([o,i[...,3]])
import sys
A=orig('WorldCrystalLand'); B=orig('WorldCrystalFar'); a=frost(A); b=frost(B,True)
# a deep night over the castle instead of the flat, cut-off sky
seam=int(275*1320/600); H,W=b.shape[:2]; yy=np.arange(H)[:,None,None].astype(np.float32); base=cv2.GaussianBlur(b[seam+14:seam+60].astype(np.float32).mean(0)[None],(0,0),220)[0][None]
u=np.clip((seam-yy)/seam,0,1); sky=base*(1-u)**.8+np.float32([92,22,20])*(1-(1-u)**.8); rng=np.random.default_rng(5); st=np.zeros((H,W),np.float32)
for _ in range(230): x,y,q=rng.integers(4,W-4),rng.integers(4,seam+30),rng.random(); cv2.circle(st,(int(x),int(y)),1 if q<.8 else 2,float(.35+.65*q),-1,cv2.LINE_AA)
st=cv2.GaussianBlur(st,(0,0),.8)+cv2.GaussianBlur(st,(0,0),4)*1.2; neb=sum(cv2.resize(rng.normal(0,1,(H//g+1,W//g+1)).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC)*a for g,a in ((260,.5),(120,.3)))
sky=sky+np.clip(neb,0,2)[...,None]*np.float32([34,8,26])*(.4+u); sky=sky+st[...,None]*np.float32([255,240,235])*.8; t=np.clip((yy-seam-4)/70,0,1); t=t*t*(3-2*t); b=(sky*(1-t)+b*t).clip(0,255).astype(np.uint8)
cv2.imwrite('out/WorldCrystalLand.png',a); cv2.imwrite('out/WorldCrystalFar.jpg',b,[cv2.IMWRITE_JPEG_QUALITY,94])
def on(o,bg): 
    if o.shape[2]==3: return o
    A=o[...,3:]/255.; return (o[...,:3]*A+np.float32(bg)*(1-A)).astype(np.uint8)
cv2.imwrite('/tmp/x.jpg',np.hstack([cv2.resize(on(q,(200,150,120)),(600,int(q.shape[0]*600/1320)))[:639] if q.shape[0]*600/1320>=639 else cv2.copyMakeBorder(cv2.resize(on(q,(200,150,120)),(600,int(q.shape[0]*600/1320))),0,639-int(q.shape[0]*600/1320),0,0,0) for q in (A,a,B,b)]))
