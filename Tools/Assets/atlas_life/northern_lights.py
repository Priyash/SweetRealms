import cv2,numpy as np
W,H=900,420; rng=np.random.default_rng(11); xx,yy=np.meshgrid(np.arange(W,dtype=np.float32),np.arange(H,dtype=np.float32)); ss=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
def noise(n,k): v=rng.random(k+3); x=np.linspace(0,k,n); i=x.astype(int); f=x-i; f=f*f*(3-2*f); return v[i]*(1-f)+v[i+1]*f
for q in (1,2):
    out=np.zeros((H,W,3),np.float32)
    for layer in range(3):
        base=H*(.80-.10*layer)+np.sin(np.arange(W)/W*np.pi*(1.5+.5*layer)+q*1.7+layer)*H*.13+noise(W,5)*30; ray=.35+.65*noise(W,70)**1.4*(.5+.5*noise(W,14)); high=H*(.40+.22*noise(W,24)+.12*noise(W,90)); 
        u=(base[None]-yy)/high[None]; a=ss(-.05,.035,u)*np.clip(1-u,0,1)**1.5*ray[None]*np.sin(np.pi*np.clip(xx/W,0,1))**.8
        c=np.stack([np.interp(u,[0,.25,.6,1],z) for z in ([150,215,250,225],[255,235,120,40],[70,60,120,230])],-1); out+=a[...,None]*c*(.95-.22*layer)
        out+=(np.exp(-((u-.02)/.025)**2)*ray[None]*np.sin(np.pi*xx/W))[...,None]*np.float32([150,220,140])*.5
    out=cv2.GaussianBlur(out.clip(0,255),(0,0),1.6); A=out.max(-1); rgb=np.where(A[...,None]>1,out/np.maximum(A,1)[...,None]*255,0); cv2.imwrite(f'/tmp/cut/out/AuroraVeil{q}.png',np.dstack([rgb,A]).clip(0,255).astype(np.uint8))
import glob
p=glob.glob('/home/claude/sweetrealms/SweetRealms/Assets.xcassets/World/Sky*.imageset/*.*'); 
for f in p:
    if not f.endswith('json'): i=cv2.imread(f,-1); print(f.split('/')[-1],i.shape)
a=cv2.imread('/tmp/cut/out/AuroraVeil1.png',-1); b=cv2.imread('/tmp/cut/out/AuroraVeil2.png',-1); g=np.float32([90,30,24]); f=lambda o:(g+o[...,:3].astype(np.float32)*(o[...,3:]/255.)).clip(0,255).astype(np.uint8)
S=[cv2.resize(cv2.imread(f)[...,:3],(300,420)) for f in sorted(p) if not f.endswith('json')]
cv2.imwrite('/tmp/x.jpg',np.hstack([f(a),f(b)]+S))
