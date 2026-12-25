from m1 import *
S=4
R=cv2.imread('RFx4.png').astype(np.float32); O=cv2.imread('R4x4.png',-1); W3=1024; o=O[0:545*4,W3*4:1536*4]
H,W=R.shape[:2]; al=o[...,3].astype(np.float32)/255; Y,X=np.mgrid[0:H,0:W]/4.
q=lambda x:x-1024
# light behind the fox: a smooth glow on violet instead of filled-in streaks
cx,cy=q(1267),252; d=np.hypot((X-cx)/150,(Y-cy)/92); g=np.exp(-d**2*1.5)[...,None]; field=np.float32([112,36,70])*(1-g)+np.float32([240,170,226])*g
hs=cv2.cvtColor(R.astype(np.uint8),cv2.COLOR_BGR2HSV); m=np.zeros((H,W),np.uint8); cv2.fillPoly(m,[np.int32(np.array([(1085,150),(1092,128),(1112,116),(1424,116),(1444,128),(1452,150),(1452,330),(1440,326),(1392,318),(1356,298),(1330,291),(1205,291),(1180,298),(1146,318),(1096,326),(1085,330)])*4-np.array([4096,0]))],255)
gem=((hs[...,0]>138)&(hs[...,0]<166)&(hs[...,1]>120)&(hs[...,2]>120))&((np.abs(X-q(1157))<30)|(np.abs(X-q(1383))<30))&(Y>264); leaf=(hs[...,0]<90)&(hs[...,1]>90)&(hs[...,2]>60)&(np.abs(X-cx)>84)&(np.abs(X-cx)<160)&(Y>288)
keep=nd.binary_opening(gem,iterations=5)|nd.binary_opening(leaf,iterations=3); l,n=nd.label(keep); zz=nd.sum(keep,l,range(n+1)); keep=np.isin(l,np.where(zz>9000)[0][1:] if zz[0]>9000 and False else [k for k in range(1,n+1) if zz[k]>9000]); keep=nd.binary_closing(keep,iterations=8)
w=(m>0)&~nd.binary_dilation(keep,iterations=2); w=cv2.GaussianBlur(w.astype(np.float32),(0,0),3)[...,None]; edge=np.clip(np.minimum(X-q(1085),q(1452)-X)/16,0,1)[...,None]; f=field*(.62+.38*edge); R=R*(1-w)+f*w
# nothing of the stars, and no ribbon in the frame itself
ho=cv2.cvtColor(o[...,:3],cv2.COLOR_BGR2HSV); fl=((ho[...,0]>28)&(ho[...,0]<88)&(ho[...,1]>90))|((ho[...,0]>150)&(ho[...,0]<178)&(ho[...,1]>45)&(ho[...,2]>170)); fl=nd.binary_closing(nd.binary_opening(fl,iterations=3),iterations=8)&((X<q(1146))|(X>q(1392))); a=al.copy(); z=(Y<118)&(X>q(1112))&(X<q(1430))&~fl; a[z]=0; R[fl&(Y<118)]=o[...,:3][fl&(Y<118)]
rib=np.zeros((H,W),np.uint8)
hh=cv2.cvtColor(o[...,:3],cv2.COLOR_BGR2HSV)
sub=(slice(100*4,222*4),slice(q(1076)*4,q(1462)*4)); c=o[sub][...,:3]; mk=matte(c); mk=crisp(big(mk)); 
yy,xx=np.mgrid[0:c.shape[0],0:c.shape[1]]/4.; yy+=100; xx+=q(1076)
top=106+((xx-q(1269))/150.)**2*22; mk=mk*np.clip((yy-top)*2,0,1)

def tray(R):
    v=cv2.cvtColor(R,cv2.COLOR_BGR2HSV); fl_=((v[...,0]>28)&(v[...,0]<92)&(v[...,1]>110)&((X<q(1128))|(X>q(1398))))|((v[...,0]>128)&(v[...,0]<176)&(v[...,1]>60)&((X<q(1128))|(X>q(1398))))|((v[...,0]<90)&(v[...,2]<150)&((X<q(1128))|(X>q(1404)))); fl_=nd.binary_closing(nd.binary_opening(fl_,iterations=3),iterations=9)
    M=IMG((H,W),lambda c:[c.scale(4,4),c.move_to(q(1101),392),c.curve_to(q(1101),350,q(1110),346,q(1140),344),c.line_to(q(1172),344),c.curve_to(q(1186),366,q(1210),373,q(1268),373),c.curve_to(q(1326),373,q(1350),366,q(1366),344),c.line_to(q(1396),344),c.curve_to(q(1428),346,q(1434),352,q(1434),392),c.line_to(q(1434),486),c.curve_to(q(1434),512,q(1420),520,q(1396),520),c.line_to(q(1140),520),c.curve_to(q(1112),520,q(1101),510,q(1101),486),c.close_path()])
    M=M*(~nd.binary_dilation(fl_,iterations=2)); w=cv2.GaussianBlur(M,(0,0),2.5)[...,None]; t=((Y-344)/176).clip(0,1)[...,None]; col=np.float32([206,226,252])*(1-t)+np.float32([164,200,244])*t; R=R.astype(np.float32)*(1-w)+col*w
    s_=C.ImageSurface(C.FORMAT_ARGB32,W,H); c=C.Context(s_); c.scale(4,4)
    def edge_(wd,co,dy=0): c.move_to(q(1097),452+dy); c.line_to(q(1097),486+dy); c.curve_to(q(1097),514+dy,q(1112),524+dy,q(1140),524+dy); c.line_to(q(1396),524+dy); c.curve_to(q(1424),524+dy,q(1438),514+dy,q(1438),486+dy); c.line_to(q(1438),452+dy); c.set_line_width(wd); c.set_source_rgb(*co); c.stroke()
    edge_(11,(.55,.22,.02)); edge_(9,(.96,.60,.10)); edge_(5,(1,.78,.24),-.8); edge_(1.6,(1,.96,.66),-2); s_.flush(); g=np.frombuffer(bytes(s_.get_data()),np.uint8).reshape(H,W,4).astype(np.float32); ga=(g[...,3:]/255)*(~nd.binary_dilation(fl_,iterations=2))[...,None]
    global a; a=np.maximum(a,ga[...,0]); return (R*(1-ga)+g[...,:3]*(~nd.binary_dilation(fl_,iterations=2))[...,None]).clip(0,255).astype(np.uint8)
# the ribbon by itself, its words replaced by smooth satin
P=o[sub][...,:3].copy(); hp=cv2.cvtColor(P,cv2.COLOR_BGR2HSV); body=np.zeros(P.shape[:2],np.uint8)
pts=np.array([(1118,140),(1180,119),(1269,111),(1358,119),(1421,140),(1404,181),(1340,163),(1269,157),(1198,163),(1134,181)]); cv2.fillPoly(body,[np.int32((pts-np.array([1076,100]))*4)],255)
good=(hp[...,0]>140)&(hp[...,0]<166)&(hp[...,1]>150)&(body>0); good=nd.binary_erosion(good,iterations=3); ys,xs=np.where(good); s_=np.random.default_rng(0).choice(len(ys),40000,False); hh_,ww=P.shape[:2]
T=lambda y,x:np.stack([((x/ww-.5)*2)**i*((y/hh_-.5)*2)**j for i in range(5) for j in range(4) if i+j<5],-1); A=T(ys[s_].astype(float),xs[s_].astype(float)); yv=P[ys[s_],xs[s_]].astype(float); w_=np.ones(len(s_))
for _ in range(8): co=np.linalg.lstsq(A*w_[:,None],yv*w_[:,None],rcond=None)[0]; e=np.abs(A@co-yv).sum(1); w_=1/(1+(e/12)**2)
gy,gx=np.mgrid[0:hh_,0:ww].astype(float); fit=(T(gy,gx)@co).clip(0,255); t=cv2.GaussianBlur(cv2.erode(body,np.ones((5,5))).astype(np.float32)/255,(0,0),6)[...,None]; P=(P*(1-t)+fit*t).astype(np.uint8)
low=170+((xx-q(1269))/150.)**2*24; mk=mk*((np.abs(xx-q(1269))>128)|(yy<low)); mk=np.maximum(mk,cv2.GaussianBlur(body.astype(np.float32)/255,(0,0),1)); mk=mk*(cv2.GaussianBlur(big((mk>.5).astype(np.float32),.05),(0,0),1))
surf=C.ImageSurface(C.FORMAT_ARGB32,ww,hh_); c_=C.Context(surf); c_.scale(4,4); c_.translate(-q(1076),-100)
def rim(w,col): c_.move_to(q(1113),141.5); c_.curve_to(q(1150),121,q(1205),109.5,q(1269),109.5); c_.curve_to(q(1333),109.5,q(1388),121,q(1426),141.5); c_.set_line_width(w); c_.set_line_cap(C.LINE_CAP_ROUND); c_.set_source_rgb(*col); c_.stroke()
rim(6,(.62,.27,.03)); rim(4.6,(1,.70,.14)); c_.translate(0,-.9); rim(1.5,(1,.95,.62)); surf.flush(); rm=np.frombuffer(bytes(surf.get_data()),np.uint8).reshape(hh_,ww,4).astype(np.float32); ra=rm[...,3:]/255; P=(P*(1-ra)+rm[...,:3]).clip(0,255).astype(np.uint8); mk=np.maximum(mk,ra[...,0])
vv=cv2.cvtColor(P,cv2.COLOR_BGR2HSV); mk=mk*(1-((vv[...,2]<112)&(yy>196)&(np.abs(xx-q(1269))>100)).astype(np.float32)); curve=np.interp(xx[0],[q(1113)+j*(313/40) for j in range(41)],[141.5*(1-u)**3+3*121*u*(1-u)**2*0+0 if False else 0 for u in np.linspace(0,1,41)])
t_=np.linspace(0,1,200); half=lambda p:((1-t_)**3*p[0]+3*(1-t_)**2*t_*p[1]+3*(1-t_)*t_**2*p[2]+t_**3*p[3]); hx_,hy_=half((q(1113),q(1150),q(1205),q(1269))),half((141.5,121,109.5,109.5)); cur=np.interp(-np.abs(xx-q(1269))+q(1269),hx_,hy_); mk=mk*((yy>cur-3.2)|(np.abs(xx-q(1269))>157))
mid_=int((q(1269)-q(1076))*4); P=np.hstack([P[:,:mid_],P[:,:mid_][:,::-1]]); mk=np.hstack([mk[:,:mid_],mk[:,:mid_][:,::-1]]); mk=crisp(big((mk).astype(np.float32),.08),.3,.7)
c0=lambda v:int((q(v)-q(1076))*4); A_=P[:,c0(1236)-3:c0(1236)+3].astype(np.float32).mean(1); t0=int((152-100)*4); P[t0:,c0(1240):c0(1298)]=A_[t0:,None]; sh_=mk[:,c0(1236)]; mk[t0:,c0(1240):c0(1298)]=sh_[t0:,None]; save('ResultRibbon',P,mk); y0,x0=np.where(mk>.02); print('ribbon at',(x0.min()/4+q(1076)),(y0.min()/4+100),(x0.max()/4+q(1076)),(y0.max()/4+100))
R=R.clip(0,255).astype(np.uint8); R=tray(R); fr=np.dstack([R,(cv2.GaussianBlur(a,(0,0),1)*255)]).astype(np.uint8); fr=fr[0:545*4,q(1030)*4:q(1500)*4]; cv2.imwrite('out/ResultFrame.png',fr); print('frame',fr.shape)
g4=lambda b:O[b[1]*4:b[3]*4,b[0]*4:b[2]*4,:3].copy()
def union(i,m,extra,it=6): k=nd.binary_closing((m>.5)|extra,iterations=it); return crisp(big(cv2.GaussianBlur(nd.binary_fill_holes(k).astype(np.float32),(0,0),1.6),.2),.35,.7)
for n,b in dict(ResultFoxThree=(150,150,346,302),ResultFoxOne=(1156,164,1346,300),ResultFoxSad=(150,686,352,862),ResultHeart=(194,548,334,646),ResultReplay=(74,438,176,538),ResultHome=(82,908,188,1012)).items():
    i=g4(b); m=matte(i); v=cv2.cvtColor(i,cv2.COLOR_BGR2HSV); yy,xx=np.mgrid[0:i.shape[0],0:i.shape[1]]/4.
    if 'Fox' in n:
        if n!='ResultFoxOne': m=union(i,m,nd.binary_opening((v[...,0]>2)&(v[...,0]<20)&(v[...,1]>95)&(v[...,2]>105)&(xx<92),iterations=4))
        else: m=crisp(big(m))
        cut={'ResultFoxThree':136,'ResultFoxTwo':134,'ResultFoxOne':124}.get(n)
        if cut: m=m*np.clip((cut+((xx-i.shape[1]/8)/90)**2*14-yy)*2,0,1)
        if n=='ResultFoxSad': m=m*((yy>27)|((xx>88)&(xx<160)&(yy>27-(xx-88)*.35)))*(1-((v[...,0]>136)&(v[...,0]<172)&(yy<52)&(xx<84)&(v[...,1]>70)))
        if n=='ResultFoxThree': m=m*((xx>80)|(yy>35-xx*.09))
    elif n=='ResultHeart': m=union(i,m,((v[...,0]<7)|(v[...,0]>170))&(v[...,1]>120),3)
    else: m=crisp(big(m))
    save(n,i,m,trim=False)

f=cv2.imread('out/HomeFox.png',-1); k=1000/f.shape[1]; f=cv2.resize(f,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); h,w=f.shape[:2]; yy,xx=np.mgrid[0:h,0:w]/4.
xx+=119; yy+=146; cut=np.where(np.abs(xx-244)<101,334-38*np.sqrt(np.clip(1-((xx-244)/101)**2,0,1)),326); f=f.astype(np.float32); f[...,3]*=np.clip((cut+3-yy)*2,0,1); y1=int((330-146)*4); cv2.imwrite('out/ResultFoxCheer.png',f[:y1].astype(np.uint8)); print('cheer',f[:y1].shape)
