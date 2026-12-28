import sys; sys.path.insert(0,'/tmp/cut')
from matte import *
X='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'
import glob
f=cv2.imread('/tmp/cut/frame_a.png').astype(np.float32); H,W=f.shape[:2]; yy,xx=np.mgrid[:H,:W].astype(np.float32)
mir=cv2.resize(cv2.imread('/tmp/cut/mir.png'),(W,H),interpolation=cv2.INTER_AREA).astype(np.float32)
ss=lambda e0,e1,v:(lambda t:t*t*(3-2*t))(np.clip((v-e0)/(e1-e0),0,1))
def mix(a,b,m): m=m[...,None] if m.ndim==2 else m; return a*(1-m)+b*m
gem=np.zeros((H,W),np.uint8); cv2.fillPoly(gem,[np.int32([(450,8),(296,166),(330,208),(356,236),(450,330),(544,236),(570,208),(604,166)])],255); gem=cv2.GaussianBlur(gem.astype(np.float32)/255,(0,0),1.6)
# ring behind the gem: carried on from its two sides
cx,cy,rx,ry=450,446,292,196
r=np.sqrt(((xx-cx)/rx)**2+((yy-cy)/ry)**2); t=np.clip((r-1)/.235,0,1)
g=np.stack([np.interp(t,[0,.10,.28,.55,.8,1],c) for c in ([0,10,20,60,30,0],[70,130,185,235,175,90],[170,235,255,255,250,190])],-1).astype(np.float32)
g+= (np.exp(-((xx-cx)/60)**2)*np.exp(-((t-.5)/.18)**2)*60)[...,None]
band=ss(0.985,1.0,r)*(1-ss(1.225,1.24,r)); f=mix(f,np.full_like(f,238),gem*(1-band)*(r>1.1)); f=mix(f,g,gem*band)
# the enamel, made anew so that nothing of the old number stays
inside=(1-ss(.985,1.0,r)); v=np.clip((yy-(cy-ry))/(2*ry),0,1)
e=np.stack([np.interp(v,[0,.12,.35,.7,1],c) for c in ([110,170,140,92,70],[8,26,14,6,4],[120,190,150,98,72])],-1).astype(np.float32)
e*=(1-.55*ss(.80,1,r))[...,None]; hl=np.exp(-((r-.80)/.055)**2)*ss(.10,.75,(cy-yy)/ry)*np.exp(-((np.abs(xx-cx)-120)/95)**2); e+=hl[...,None]*np.float32([110,150,90])
low=np.exp(-((r-.90)/.05)**2)*ss(.2,.8,(yy-cy)/ry); e+=low[...,None]*np.float32([70,20,80])
shelf=((xx-450)/297)**2+((yy-690)/ (118))**2; vis=inside*(1-ss(596,600,yy))
f=mix(f,e,vis)
# a plain gold knot where the crest may stand
kn=np.sqrt(((xx-450)/40)**2+((yy-213)/30)**2); kg=np.stack([np.interp(np.clip((yy-183)/60,0,1),[0,.35,.75,1],c) for c in ([90,40,5,0],[245,205,150,80],[255,255,245,170])],-1).astype(np.float32); kg+= (np.exp(-(((xx-440)/12)**2+((yy-200)/6)**2))*110)[...,None]
f=mix(f,np.float32([0,50,120])*np.ones_like(f),(1-ss(1.08,1.16,kn))*.9); f=mix(f,kg,1-ss(.97,1.03,kn))
# the shelf's face, even
sh=((xx-450)/262)**2+((yy-668)/84)**2; face=np.stack([np.interp(np.clip((yy-590)/160,0,1),[0,.5,1],c) for c in ([0,2,8],[118,140,165],[232,240,250])],-1).astype(np.float32); face*=(1-.18*np.exp(-((yy-598)/12)**2))[...,None]
f=mix(f,face,(1-ss(.90,1.02,sh))*ss(597,601,yy))
lip=np.exp(-((yy-602)/4.5)**2)*(1-ss(235,262,np.abs(xx-450))); f=mix(f,np.float32([120,240,255])*np.ones_like(f),lip*.9)
# three empty sockets
st=cv2.imread(glob.glob(X+'*/NodeStar.imageset/*.png')[0],-1); sa=st[...,3]; ys,xs=np.where(sa>128); sa=sa[ys.min():ys.max()+1,xs.min():xs.max()+1]; D=138
for x,y in ((282,656),(450,662),(618,656)):
    m=cv2.resize(sa,(D,int(D*sa.shape[0]/sa.shape[1])),interpolation=cv2.INTER_AREA).astype(np.float32)/255; hh,ww=m.shape; p=np.zeros((H,W),np.float32); p[y-hh//2:y-hh//2+hh,x-ww//2:x-ww//2+ww]=m
    rim=cv2.GaussianBlur(cv2.dilate(p,np.ones((9,9))),(0,0),1.2); f=mix(f,np.float32([70,225,255])*np.ones_like(f),rim*.85); f=mix(f,np.float32([0,70,140])*np.ones_like(f),cv2.GaussianBlur(cv2.dilate(p,np.ones((3,3))),(0,0),1))
    deep=np.stack([np.interp(np.clip((yy-(y-70))/140,0,1),[0,1],c) for c in ([44,74],[10,22],[40,66])],-1).astype(np.float32); f=mix(f,deep,p)
f=f.clip(0,255).astype(np.uint8); f=f[120:] ; f[:60,:110]=238; f[:60,-110:]=238
a=matte(f); a=np.clip((a-.35)/.5,0,1)
# solid inside; glow never counts
n,lab,sta,_=cv2.connectedComponentsWithStats((a>.5).astype(np.uint8)); big=1+np.argmax(sta[1:,4]); a*=cv2.dilate((lab==big).astype(np.uint8),np.ones((5,5)))
c=clean_edge(f,a); o=np.dstack([c,(a*255).astype(np.uint8)]); cv2.imwrite('/tmp/cut/NodeFrame.png',o)
def show(o,bg): 
    A=o[...,3:]/255.; return (o[...,:3]*A+np.float32(bg)*(1-A)).astype(np.uint8)
cv2.imwrite('/tmp/x.jpg',np.hstack([show(o,(60,120,40)),show(o,(235,225,235))])); print(o.shape)
