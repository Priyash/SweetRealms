"""The white light the characters' magic is drawn with; the game gives it its colour. 512 px, made by formula."""
import numpy as np,cv2,os,json,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../../SweetRealms/Assets.xcassets/CastLight')); os.makedirs(R,exist_ok=True); open(R+'/Contents.json','w').write('{"info":{"author":"xcode","version":1}}')
def put(n,a,rgb=None,side=None):
    if side: a=cv2.resize(a.astype(np.float32),(side,side),interpolation=cv2.INTER_AREA); rgb=None if rgb is None else cv2.resize(rgb,(side,side),interpolation=cv2.INTER_AREA)
    d=f'{R}/{n}.imageset'; os.makedirs(d,exist_ok=True); a=np.clip(a,0,1); c=np.full(a.shape+(3,),255,np.uint8) if rgb is None else rgb
    cv2.imwrite(f'{d}/{n}.png',np.dstack([c,(a*255).round().astype(np.uint8)]),[cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({'images':[{'idiom':'universal','filename':n+'.png'}],'info':{'author':'xcode','version':1}},open(d+'/Contents.json','w'))
N=512; y,x=np.mgrid[0:N,0:N]; x=(x+.5-N/2)/(N/2); y=(y+.5-N/2)/(N/2); r=np.hypot(x,y); t=np.arctan2(y,x); rng=np.random.default_rng(7)
edge=np.clip((1-r)/.10,0,1)
put('MagicGlow',np.clip(np.exp(-(r/.38)**2)*.75+np.exp(-(r/.16)**2)*.35,0,1)*edge)
# a shockwave: a sharp bright front, a soft wake inside it, and a little unevenness as in real air
wob=sum(np.sin(k*t+p)*a for k,p,a in [(5,.4,.35),(9,1.9,.25),(17,3.1,.2),(29,.9,.12)]); R0=.86
put('MagicRing',(np.exp(-((r-R0)/.022)**2)*(.85+.25*wob)+np.exp(-((r-R0+.035)/.060)**2)*.55+np.where(r<R0,np.exp(-((R0-r)/.22))*.26,0))*np.clip((1-r)/.06,0,1))
a=np.zeros_like(r)
for k in range(34):
    w=rng.uniform(.010,.050); c=rng.uniform(-np.pi,np.pi); L=rng.uniform(.55,1.0); d=np.angle(np.exp(1j*(t-c))); a+=np.exp(-(d/w)**2)*np.clip(1-r/L,0,1)**1.3*rng.uniform(.5,1.2)
put('MagicRays',a*np.clip((r-.05)/.16,0,1)*edge)
f=lambda u,v,w,l: np.exp(-(np.abs(v)/(w*np.clip(1-np.abs(u)/l,1e-4,1)))**1.5)*(np.abs(u)<l)
q=np.sqrt(.5); put('MagicFlare',np.clip(f(x,y,.050,.98)+f(y,x,.050,.98)+.55*f((x+y)*q,(x-y)*q,.032,.55)+.55*f((x-y)*q,(x+y)*q,.032,.55)+np.exp(-(r/.13)**2)*1.1+np.exp(-(r/.33)**2)*.28,0,1)*edge)
# a cloud of dust from many soft balls
a=np.zeros_like(r)
for _ in range(26): cx,cy=rng.normal(0,.27,2); s=rng.uniform(.16,.34); a=1-(1-a)*(1-np.clip(1-((x-cx)**2+(y-cy)**2)/s**2,0,1)**1.2*.55)
a=cv2.GaussianBlur(a.astype(np.float32),(0,0),9); sh=np.clip(.90+.16*(-y),.7,1); put('MagicPuff',a*np.clip((1-r)/.25,0,1),(np.dstack([sh*250,sh*240,sh*246])).clip(0,255).astype(np.uint8),160)
# the ribbon: a white core, coloured flanks, fine threads that run along it
H,W=96,768; yy,xx=np.mgrid[0:H,0:W]; v=(yy+.5-H/2)/(H/2); u=(xx+.5)/W; a=np.exp(-(v/.12)**2)*.90+np.exp(-(v/.34)**2)*.50+np.exp(-(v/.62)**2)*.16
for k in range(5): c=.42*np.sin(u*rng.uniform(5,11)+rng.uniform(0,6))*(1-.3*k/5); a+=np.exp(-((v-c)/.045)**2)*.20
put('MagicRibbon',a*np.clip((1-np.abs(v))/.18,0,1)*np.clip(u/.10,0,1)*np.clip((1-u)/.02,0,1)**.5)
