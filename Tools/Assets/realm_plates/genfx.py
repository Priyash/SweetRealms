"""Original light textures: energy arc, crystal bolt and pastel galaxy. High-resolution, soft alpha."""
import numpy as np, cv2, sys, json, os
A='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/FX/'; rng=np.random.default_rng(11)
def put(n,im):
    d=f'{A}{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',im,[cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({"images":[{"filename":n+'.png',"idiom":"universal"}],"info":{"author":"xcode","version":1}},open(d+'/Contents.json','w'),indent=2)
def polar(N): y,x=np.mgrid[0:N,0:N].astype(np.float32); x=(x-N/2)/(N/2); y=(y-N/2)/(N/2); return np.hypot(x,y),np.arctan2(y,x)
def noise(shape,cells,seed):
    r=np.random.default_rng(seed); return cv2.resize(r.normal(0,1,cells).astype(np.float32),shape[::-1],interpolation=cv2.INTER_CUBIC)
# energy arc: overlapping tapered crescents with a hot inner edge
N=1024; r,t=polar(N); L=np.zeros((N,N),np.float32)
for k,(a0,span,rad,w) in enumerate([(0,3.6,.74,.105),(2.5,3.0,.70,.085),(4.5,2.6,.78,.065),(1.2,2.0,.64,.035),(3.6,2.2,.86,.028),(5.6,1.6,.60,.022)]):
    u=((t-a0)%(2*np.pi))/span; m=(u<1); taper=np.where(m,np.sin(np.pi*np.clip(u,0,1))**.8*(.35+.65*u),0); jag=noise((N,N),(9,9),k)*.010
    d=(r-(rad+.05*u+jag))/(w*np.maximum(taper,1e-3)); L=np.maximum(L,np.where(m,np.where(d<0,np.exp(-(d*2.6)**2),np.exp(-(d*1.0)**2))*np.minimum(1,taper*2.2),0))
glow=cv2.GaussianBlur(L,(0,0),26)*.9; a=np.clip(L+glow,0,1)*np.clip((1-r)/.08,0,1); core=np.clip(L*1.25,0,1)
put('FXArc',np.dstack([(215+40*core)]*3+[a*255]).clip(0,255).astype(np.uint8))
# bolt: a sharp splinter with a jagged tail
H,W=768,256; y,x=np.mgrid[0:H,0:W].astype(np.float32); v=y/H; c=W/2+np.interp(v,[0,.15,.3,.42,.55,.7,.85,1],[0,4,-12,10,-9,12,-5,0]); w=np.interp(v,[0,.12,.34,.5,.74,1],[0,12,30,22,11,0]); w*=1+.25*noise((H,1),(14,1),5); d=np.abs(x-c)/np.maximum(w,.5)
L=np.clip(1.25-d,0,1)*(v>.004)*(v<.996); a=np.clip(L*1.6+cv2.GaussianBlur(L,(0,0),14)*.95,0,1); e=np.clip(np.minimum(np.minimum(x,W-x)/26,np.minimum(y,H-y)/26),0,1); im=np.dstack([190+65*L]*3+[a*e*255]); sq=np.zeros((H,H,4),np.float32); sq[...,:3]=255; sq[:,(H-W)//2:(H+W)//2]=im; put('FXBolt',cv2.resize(sq,(512,512),interpolation=cv2.INTER_AREA).clip(0,255).astype(np.uint8))
# pastel galaxy: six flowing ribbons over deep blue, dusted with stars
N=1280; r,t=polar(N); lr=np.log(np.maximum(r,.02)); pal=np.float32([[255,120,190],[255,205,110],[190,255,150],[110,240,225],[120,170,255],[205,130,255]])[:,::-1]/255
rgb=np.zeros((N,N,3),np.float32); al=np.zeros((N,N),np.float32); swirl=t+2.15*lr
base=np.exp(-((r-.42)/.36)**2)*.80; rgb+=np.float32([.42,.13,.17])*base[...,None]; al=np.maximum(al,base*.86)
for k in range(6):
    n1=noise((N,N),(7,7),30+k)*.10; ph=((swirl+n1-k*np.pi/3+np.pi)%(2*np.pi))-np.pi; wd=.30+.16*np.sin(k*2.1); env=np.clip((r-.13)/.14,0,1)*np.clip((.86+.05*np.sin(3*t+k)-r)/.30,0,1)
    f=np.exp(-np.where(ph<0,ph/(wd*.45),ph/(wd*1.5))**2)*env; hair=.80+.20*np.sin(ph*46+noise((N,N),(12,12),50+k)*2); f*=hair; edge=np.exp(-((ph+wd*.12)/.055)**2)*env
    grad=np.clip((r-.2)/.6,0,1)[...,None]; col=pal[k]*(1-grad)+pal[(k+1)%6]*grad; col=np.clip(col*1.18+.10,0,1); col=col*(1-.40*edge[...,None])+.40*edge[...,None]; f=np.clip(f+edge*.55,0,1)[...,None]*.94; rgb=rgb*(1-f)+col*f; al=np.maximum(al,f[...,0])
rgb=rgb*(1-(np.exp(-(r/.15)**2)*.75)[...,None])
S=np.zeros((N,N),np.float32)
for _ in range(420):
    q=np.sqrt(rng.uniform(.02,.78)); p=rng.uniform(0,2*np.pi); cv2.circle(S,(int(N/2+q*N/2*np.cos(p)),int(N/2+q*N/2*np.sin(p))),int(rng.integers(1,4)),float(rng.uniform(.4,1)),-1,cv2.LINE_AA)
for _ in range(16):
    q=rng.uniform(.3,.84); p=rng.uniform(0,2*np.pi); cx,cy=int(N/2+q*N/2*np.cos(p)),int(N/2+q*N/2*np.sin(p)); s=int(rng.integers(14,40)); st=np.float32([[0,-s],[s*.14,-s*.14],[s,0],[s*.14,s*.14],[0,s],[-s*.14,s*.14],[-s,0],[-s*.14,-s*.14]])+[cx,cy]; cv2.fillPoly(S,[st.astype(np.int32)],1,cv2.LINE_AA)
S=np.clip(S+cv2.GaussianBlur(S,(0,0),7)*1.6,0,1); rgb=rgb*(1-S[...,None])+np.float32([.80,.96,1])*S[...,None]; al=np.maximum(al,S)*np.clip((1-r)/.10,0,1)
put('SurgeVortex',np.dstack([rgb*255,al*255]).clip(0,255).astype(np.uint8))
# closed eyelid: soft fur-toned oval with a lash line (tinted in code; the lash stays dark through alpha-weighted value)
N=256; y,x=np.mgrid[0:N,0:N].astype(np.float32); u=(x-N/2)/(N*.44); v=(y-N/2)/(N*.44); rr=np.hypot(u,v); a=np.clip((1-rr)/.10,0,1); shade=1-.10*np.clip(v,0,1)-.06*np.clip(-v-.4,0,1); curve=.20+.42*(1-u*u); lash=np.exp(-((v-curve)/.085)**2)*(np.abs(u)<.93); shade=shade*(1-lash*.93)
for k in (-.62,-.36,0,.36,.62): s0=curve; d=np.abs(u-(k+(v-s0)*k*.5))/.045; tick=np.clip(1-d,0,1)*(v>s0-.02)*(v<s0+.26); shade*=1-tick*.9; a=np.maximum(a,tick)
A=A.replace('/FX/','/Companions/'); g=(shade*255).clip(0,255); put('CompanionLid',np.dstack([g,g,g,a*255]).astype(np.uint8))
# glowing runes
A=A.replace('/Companions/','/Atlas/'); N=256
for k in range(3):
    m=np.zeros((N,N),np.uint8); c=(N//2,N//2); T=9; L=lambda p,q:cv2.line(m,p,q,255,T,cv2.LINE_AA)
    cv2.circle(m,c,96,255,T-3,cv2.LINE_AA)
    if k==0: L((128,60),(128,196)); L((128,92),(168,128)); L((128,128),(88,164)); cv2.circle(m,(128,60),7,255,-1,cv2.LINE_AA)
    if k==1: [L((int(128+62*np.cos(t)),int(128+62*np.sin(t))),(int(128+62*np.cos(t+4*np.pi/3)),int(128+62*np.sin(t+4*np.pi/3)))) for t in (-np.pi/2,np.pi/6,5*np.pi/6)]; cv2.circle(m,c,12,255,-1,cv2.LINE_AA)
    if k==2: cv2.ellipse(m,(116,128),(46,58),0,40,320,255,T,cv2.LINE_AA); L((150,128),(182,128)); L((166,108),(166,148))
    f=m.astype(np.float32)/255; al=np.clip(f+cv2.GaussianBlur(f,(0,0),9)*1.1,0,1); put(f'AtlasRune{k+1}',np.dstack([np.full((N,N,3),255,np.float32),al*255]).astype(np.uint8))
