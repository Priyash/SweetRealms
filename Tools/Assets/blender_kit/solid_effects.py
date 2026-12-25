"""Hard-edged effect sprites: beam, lightning, fire puff, shock ring, flame, spark needle."""
import numpy as np,cv2,json,os,sys,glob
sys.path[:0]=['/tmp/art','/home/claude/sweetrealms/Tools/Assets/blender_kit']; from finish import grade,fit
A='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'; os.makedirs(A+'Debris.spriteatlas',exist_ok=True); json.dump({"info":{"author":"xcode","version":1}},open(A+'Debris.spriteatlas/Contents.json','w'))
def put(n,im,g='Debris.spriteatlas'):
    d=f'{A}{g}/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',im.clip(0,255).astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({"images":[{"filename":n+'.png',"idiom":"universal"}],"info":{"author":"xcode","version":1}},open(d+'/Contents.json','w'),indent=2)
for f in glob.glob('/tmp/art/gen/debris/*.png'): put(os.path.basename(f)[:-4],fit(grade(cv2.imread(f,-1)),128))
def layer(rgb,a): return np.dstack([np.float32(rgb)[...,::-1]*255 if np.ndim(rgb)==3 else np.tile(np.float32(rgb)[::-1]*255,a.shape+(1,)),a*255])
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def bands(d,stops):  # d: 0 at the core, 1 at the edge; crisp steps between colours
    c=np.zeros(d.shape+(3,),np.float32)+np.float32(stops[0][1]); 
    for e,col in stops[1:]: c=c*(1-sm(e-.05,e+.05,d))[...,None]+np.float32(col)*sm(e-.05,e+.05,d)[...,None]
    return c
# beam: white-hot core, bright body, saturated rim (tinted in code through the rim)
H,W=128,768; y,x=np.mgrid[0:H,0:W].astype(np.float32); wob=1+.05*np.sin(x/19)+.04*np.sin(x/7.3+1); d=np.abs(y-H/2)/(H*.40*wob); cap=np.clip(np.minimum(x,W-x)/70,0,1)**.5; d=d/np.maximum(cap,.02)
put('SolidBeam',layer(bands(d,[(0,(1,1,1)),(.42,(1,1,.86)),(.68,(.86,.86,.86))]),1-sm(.88,1.0,d)),'FX')
# lightning: three jagged strokes with side branches
for k in range(3):
    r=np.random.default_rng(40+k); H,W=192,768; m=np.zeros((H,W),np.float32); n=15; px=np.linspace(8,W-8,n); py=H/2+r.normal(0,24,n); py[0]=py[-1]=H/2; P=np.int32(np.c_[px,py]); glow=np.zeros((H,W),np.uint8); core=glow.copy()
    cv2.polylines(glow,[P],False,255,26,cv2.LINE_AA); cv2.polylines(core,[P],False,255,11,cv2.LINE_AA)
    for j in (3,6,9,11): e=P[j]+np.int32([r.integers(36,80),r.choice([-1,1])*r.integers(26,54)]); cv2.line(glow,tuple(map(int,P[j])),tuple(map(int,e)),255,13,cv2.LINE_AA); cv2.line(core,tuple(map(int,P[j])),tuple(map(int,e)),255,5,cv2.LINE_AA)
    g=cv2.GaussianBlur(glow,(0,0),1.6).astype(np.float32)/255; c=cv2.GaussianBlur(core,(0,0),1.2).astype(np.float32)/255; hz=cv2.GaussianBlur(glow,(0,0),9).astype(np.float32)/255*.5; put(f'SolidBolt{k+1}',layer(np.zeros((H,W,3),np.float32)+.80+.20*c[...,None],np.maximum(g,hz)),'FX')
# volumetric flipbooks rendered by volumetric.c into /tmp/art/vol
V='Volumetric.spriteatlas'; os.makedirs(A+V,exist_ok=True); json.dump({"info":{"author":"xcode","version":1}},open(A+V+'/Contents.json','w'))
for f in sorted(glob.glob('/tmp/art/vol/*.rgba')):
    im=np.fromfile(f,np.uint8).reshape(192,192,4)[...,[2,1,0,3]].copy(); b=im[...,:3].astype(np.float32); m=im[...,3:]>8; w=cv2.GaussianBlur(m.astype(np.float32),(0,0),3)[...,None]; c=cv2.GaussianBlur(b*m,(0,0),3)/np.maximum(w,1e-3); im[...,:3]=np.where(m,b,c).clip(0,255); put(os.path.basename(f)[:-5],im,V)
# shock ring: crisp band
N=768; y,x=np.mgrid[0:N,0:N].astype(np.float32); r=np.hypot(x-N/2,y-N/2)/(N/2); a=sm(.895,.915,r)*(1-sm(.955,.985,r)); inner=sm(.55,.91,r)**2*(r<.915)*.34; put('SolidRing',layer(bands(np.abs(r-.935)/.045,[(0,(1,1,1)),(.60,(.86,.86,.86))]),np.maximum(a,inner)),'FX')
# spark needle
H,W=48,256; y,x=np.mgrid[0:H,0:W].astype(np.float32); w=(x/W)**.7*(1-sm(.93,1,x/W)); d=np.abs(y-H/2)/np.maximum(H*.42*w,.5); put('SolidSpark',layer(bands(d,[(0,(1,1,1)),(.55,(1,.97,.80))]),(1-sm(.75,1,d))*sm(0,.5,x/W)))
