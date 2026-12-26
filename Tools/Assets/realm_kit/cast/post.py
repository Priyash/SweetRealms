import sys,cv2,numpy as np,os,json,shutil; exec(open('poses.py').read().split("if __name__")[0])
R='/home/claude/sweetrealms/'; D=R+'SweetRealms/Assets.xcassets/Cast'; CUT=dict(
 FrostMagic=[[(.70,1.02),(1.02,1.02),(1.02,.785),(.70,.785)],[(.785,.262),(.80,.225),(.87,.222),(1.02,.28),(1.02,.43),(.92,.43)]],
 SolMagic=[[(.83,.335),(.90,.322),(.965,.305),(1.02,.30),(1.02,.52),(.93,.52),(.88,.40)]],
 SparkCast=[[(.575,1.01),(.572,.885),(.605,.855),(.637,.80),(.662,.76),(.705,.735),(.712,.70),(.74,.718),(.765,.722),(.79,.715),(.803,.69),(.806,.65),(.793,.61),(.768,.585),(.752,.54),(.722,.46),(.69,.43),(.70,.418),(1.01,.418),(1.01,1.01)]],
 SparkLand=[[(.34,-.01),(.36,.02),(.55,.02),(.60,.045),(.76,.045),(.80,.08),(.80,.125),(.86,.14),(1.01,.20),(1.01,-.01)]],
 WizardCheer=[[(.13,.96),(.135,.862),(.178,.848),(.205,.885),(.20,.96)]],
 NovaCheer=[[(.660,.79),(.668,.735),(.69,.735),(.72,.755),(.80,.72),(.845,.60),(.862,.48),(.856,.40),(.848,.33),(1.01,.33),(1.01,1.01),(.66,1.01)]],
 SkyeCheer=[[(.672,.76),(.69,.70),(.725,.66),(.785,.705),(.835,.56),(.805,.47),(.83,.455),(.87,.44),(.905,.39),(1.01,.34),(1.01,.92),(.66,.92)]],
 PipFire=[[(.712,.76),(.712,.70),(.695,.665),(.70,.60),(.712,.56),(.72,.30),(1.01,.30),(1.01,.95),(.72,.95)]],
 PipFly=[[(.05,.45),(.15,.392),(.137,.312),(.05,.31)],[(.05,.312),(.137,.312),(.19,.283),(.28,.30),(.335,.27),(.33,.22),(.30,.12),(.62,.112),(.64,-.01),(.05,-.01)]])
CUTPX=dict(SparkLand=[(x,y+1042) for x,y in [(540,430),(540,300),(650,284),(676,292),(692,311),(722,325),(772,330),(832,329),(882,318),(906,300),(922,264),(925,240),(1008,248),(1034,262),(1064,290),(1100,303),(1160,309),(1216,306),(1260,297),(1287,268),(1293,235),(1284,206),(1262,181),(1226,168),(1300,151),(1385,108),(1445,55),(1640,20),(1648,430)]])
VEIL=dict(PipFire=(.16,.50,.10),WizardCast=(.20,.52,.35),FrostMagic=None)
HULL=dict(PipFire=[(1578,470),(1650,447),(1690,424),(1722,384),(1768,330),(1778,150),(2400,150),(2496,300),(2496,800),(1690,800),(1672,640),(1657,522),(1620,484)])
KEEP={'SolMagic'}; FRESH={'FrostMagic':.40,'PipFire':.34}; TALL=dict(spark=880,wizard=800,oak=880,frost=880,sol=880)
FLY={'SparkLeap','PetalIdle','PetalCheer','SkyeFly','PipFly','HootFly'}
def ink(d,n,q):
    o=f'{d}/{n}.imageset'; os.makedirs(o,exist_ok=True); cv2.imwrite(f'{o}/{n}.png',q); json.dump(dict(images=[dict(filename=n+'.png',idiom='universal')],info=dict(author='xcode',version=1)),open(o+'/Contents.json','w'),indent=2)
def small(c,a,k):
    p=np.dstack([c*a[...,None],a]); h,w=max(2,round(a.shape[0]*k)),max(2,round(a.shape[1]*k)); q=cv2.resize(p,(w,h),interpolation=cv2.INTER_AREA); b=cv2.resize(c,(w,h),interpolation=cv2.INTER_AREA); al=q[...,3:]; o=np.where(al>.01,q[...,:3]/np.maximum(al,1e-4),b); return (np.dstack([o,al])*[255]*1+.5).clip(0,255).astype(np.uint8) if False else np.dstack([(o).clip(0,255),(al*255)]).round().clip(0,255).astype(np.uint8)
def soft(a,f):
    s,e,w=dict(s0=(1.6,.0,.5),s1=(2.6,.07,.30),s2=(1.8,.02,.45),s3=(3.0,.06,.28),s4=(4.2,.13,.24),s6=(5.0,.10,.24))[f]; b=cv2.GaussianBlur(a,(0,0),s); return np.minimum(ss(.5+e-w/2,.5+e+w/2,b),1)
def clean(k,ga,G):
    # paper that shone through round the magic is grey; magic is coloured, or white and dense. What is left gets one even glow
    if k in HULL: w=np.zeros(ga.shape,np.uint8); cv2.fillPoly(w,[np.int32(HULL[k])],1); ga=ga*cv2.GaussianBlur(w.astype(np.float32),(0,0),6)
    if VEIL.get(k) is None:
        if k!='FrostMagic': return ga*ss(.12,.42,ga),G
        chroma=(G.max(2)-G.min(2))/255; core=nd.binary_opening((ga>.80)&((chroma>.22)|(ga>.97)),iterations=5); l,n=nd.label(core); z=np.bincount(l.ravel()); z[0]=0; core=nd.binary_fill_holes(nd.binary_closing(l==z.argmax(),iterations=6)); a=ga*ss(.25,.75,cv2.GaussianBlur(nd.binary_dilation(core,iterations=2).astype(np.float32),(0,0),3)); glow=.55
    else:
        lo,hi,glow=VEIL[k]; chroma=(G.max(2)-G.min(2))/255; a=ga*np.maximum(ss(lo,hi,chroma)*ss(.10,.55,ga),ss(.90,.99,ga)*ss(200,245,G.max(2))); a=cv2.GaussianBlur(a.astype(np.float32),(0,0),1)
    if k in VEIL and VEIL[k]: near=cv2.morphologyEx((a>.35).astype(np.uint8),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(37,37))); a=np.maximum(a,ss(.30,.80,ga)*ss(170,225,G.max(2))*cv2.GaussianBlur(near.astype(np.float32),(0,0),2))
    l,n=nd.label(a>.3); z=np.bincount(l.ravel()); a=a*nd.binary_dilation((z>260)[l]&(l>0),iterations=8)
    G=np.where(a[...,None]>.35,G,fill(G,a>.35)); G=np.where(a[...,None]>.35,G,cv2.GaussianBlur(G.astype(np.float32),(0,0),14)); halo=cv2.resize(cv2.GaussianBlur(cv2.resize(a.astype(np.float32),None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA),(0,0),7),(a.shape[1],a.shape[0])); return np.maximum(a,halo*glow),G
shutil.rmtree(D,ignore_errors=True); os.makedirs(D); json.dump(dict(info=dict(author='xcode',version=1)),open(D+'/Contents.json','w')); table=[]; unit={}
for k,(f,*_) in C.items():                                         # idle height of every member, in points of its sheet
    if k.endswith('Idle'): a=cv2.imread(f'big/{k}.png',-1)[...,3]>127; y=np.where(a.any(1))[0]; unit[k[:-4]]=y.max()+1-y.min()
for k,(f,*_) in C.items():
    who=next(w for w in unit if k.startswith(w)); q=cv2.imread(f'big/{k}.png',-1); c=q[...,:3].astype(np.float32); a=q[...,3].astype(np.float32)/255; yy,xx=np.where(a>.5); X0,X1,Y0,Y1=xx.min(),xx.max()+1,yy.min(),yy.max()+1; w=np.zeros(a.shape,np.uint8)
    for p in CUT.get(k,[]): cv2.fillPoly(w,[np.int32([(X0+u*(X1-X0),Y1-v*(Y1-Y0)) for u,v in p])],1)
    if k in CUTPX: cv2.fillPoly(w,[np.int32(CUTPX[k])],1)
    cutaway=cv2.GaussianBlur(w.astype(np.float32),(0,0),1.6); b=soft(a*(1-cutaway),f)
    lab,n=nd.label(b>.5); z=np.bincount(lab.ravel()); z[0]=0; b=b*nd.binary_dilation(lab==z.argmax(),iterations=4)
    if f in ('s4','s3','s6','s1'):                                 # the rim takes its colour from inside, so no paper or red pixel is left
        d=cv2.distanceTransform((b>.5).astype(np.uint8),cv2.DIST_L2,5); r=dict(s4=9,s3=5,s6=7,s1=5)[f]; g=cv2.GaussianBlur(fill(c,d>r),(0,0),2); t=ss(r*1.6,r*.6,d)[...,None]; c=c*(1-t)+g*t
    else: c=fill(c,b>.9)
    m=14; x0,x1,y0,y1=max(0,X0-m),min(a.shape[1],X1+m),max(0,Y0-m),min(a.shape[0],Y1+m); s=TALL.get(who.lower(),720)/unit[who]; ink(D,k,small(c[y0:y1,x0:x1],b[y0:y1,x0:x1],s))
    H=unit[who]; pw,ph=(x1-x0)/H,(y1-y0)/H; cx=(np.arange(a.shape[1])*b.sum(0)).sum()/b.sum(); ground=np.where((b>.5).any(1))[0].max()+1; low=(Y1-ground) if False else 0
    foot=((cx-x0)/(x1-x0),(y1-ground)/(y1-y0)); aura='nil'
    if k in KEEP or k in FRESH or k in ('OakMagic','WizardCast'):
        if k in FRESH and not os.path.exists(f'big/{k}Magic.png'):
            i=cv2.imread(U+S[f]+'-image.png',-1)[C[k][2]:C[k][4],C[k][1]:C[k][3]]; a0=i[...,3].astype(np.float32)/255; cv2.imwrite(f'big/{k}Magic.png',np.dstack([restore(fill(i[...,:3],a0>.5),M),(np.clip((up(a0)-FRESH[k])/(.93-FRESH[k]),0,1)*255).astype(np.uint8)]))
        if k in FRESH: cutaway=cutaway*0
        g=cv2.imread(f'big/{k}Magic.png' if k in FRESH else f'big/{k}Glow.png',-1).astype(np.float32); ga=g[...,3]/255; piece=a*cutaway; ga=ga*(1 if k=='PipFire' else 1-np.clip(cv2.GaussianBlur((b>.4).astype(np.float32),(0,0),5)*1.5,0,1)); G=np.where(piece[...,None]>ga[...,None],q[...,:3],g[...,:3]); ga=np.maximum(ga,piece)
        ga,G=clean(k,ga,G)
        # only what is near the hand: loose pieces fly by themselves
        box=dict(OakMagic=(.68,.70,1.02,1.12),FrostMagic=(.66,.765,1.02,1.06),SolMagic=(.62,.66,1.3,1.2),WizardCast=(.68,.35,1.3,1.2),PipFire=(.645,.28,1.2,.97))[k]; bx0,bx1=int(X0+box[0]*(X1-X0)),int(min(a.shape[1],X0+box[2]*(X1-X0))); by0,by1=int(max(0,Y1-box[3]*(Y1-Y0))),int(Y1-box[1]*(Y1-Y0)); ga=ga[by0:by1,bx0:bx1].copy(); G=G[by0:by1,bx0:bx1]; ga[ga<.05]=0
        e=50; fy,fx=np.mgrid[0:ga.shape[0],0:ga.shape[1]]; ga*=np.clip(np.minimum(np.minimum(fx,ga.shape[1]-1-fx),np.minimum(fy,ga.shape[0]-1-fy))/e,0,1)
        ink(D,k+'Glow',small(G,ga,s)); aura=f'CGRect(x: {(bx0-x0)/(x1-x0):.4f}, y: {(y1-by1)/(y1-y0):.4f}, width: {(bx1-bx0)/(x1-x0):.4f}, height: {(by1-by0)/(y1-y0):.4f})'
    if k=='SparkCast':                                             # his star, from the wizard's sheet, hangs above the paw as a thing of its own
        i=cv2.imread(U+S['s2']+'-image.png',-1)[322:424,1352:1462]; ga=i[...,3].astype(np.float32)/255; ga[:, :]*=np.clip(np.minimum.outer(np.minimum(np.arange(102),101-np.arange(102)),np.minimum(np.arange(110),109-np.arange(110)))/9,0,1); p_='big/L_BigStar.png'
        if not os.path.exists(p_): cv2.imwrite(p_,restore(fill(i[...,:3],ga>.5),M))
        G_,A_=cv2.imread(p_).astype(np.float32),np.clip(up(ga),0,1); l_,_n=nd.label(A_>.6); z_=np.bincount(l_.ravel()); z_[0]=0; q_=nd.distance_transform_edt(l_!=z_.argmax()); A_=A_*ss(40,6,q_); ink(D,'SparkCastGlow',small(G_,A_,s)); h_=.30*H/(y1-y0); aura=f'CGRect(x: {.80-.155*H/(x1-x0):.4f}, y: {.86-h_/2:.4f}, width: {.31*H/(x1-x0):.4f}, height: {h_:.4f})'
    table.append(f'        "{k}": Place(size: CGSize(width: {pw:.4f}, height: {ph:.4f}), foot: CGPoint(x: {foot[0]:.4f}, y: {foot[1]:.4f}), aura: {aura}),'); json.dump(dict(x0=int(x0),x1=int(x1),y0=int(y0),y1=int(y1),X0=int(X0),X1=int(X1),Y0=int(Y0),Y1=int(Y1)),open(f'big/{k}.json','w')); print(k,round(pw,2),round(ph,2),end='  ')
# the loose pieces
L=dict(Leaf1=('s0',300,413,370,458),Leaf2=('s0',378,604,426,644),Crystal1=('s0',780,543,828,615),Spark=('s0',1164,801,1214,850),Petal=('s1',1027,360,1075,412),Blossom=('s1',1054,415,1118,472),Butterfly=('s1',1384,350,1456,420),Gem=('s1',1395,755,1440,816),Star=('s2',1368,334,1450,412))
T_=np.linspace(0,2*np.pi,60); SHAPE=dict(Crystal1=[(820.5,548),(824,570),(822,589),(789.5,612),(786,588),(785,572)],Gem=[(1434,760),(1435,792),(1399,811),(1405,772)],Blossom=[(1085+31*np.cos(t),438+27*np.sin(t)) for t in T_])
A=R+'SweetRealms/Assets.xcassets/CastMagic.spriteatlas'; shutil.rmtree(A,ignore_errors=True); os.makedirs(A); json.dump(dict(info=dict(author='xcode',version=1)),open(A+'/Contents.json','w')); O=[]
for n,(f,x0,y0,x1,y1) in L.items():
    p=f'big/L_{n}.png'; i=cv2.imread(U+S[f]+'-image.png',-1)[y0:y1,x0:x1]; a=i[...,3].astype(np.float32); hard=dict(s0=150,s1=205,s2=130)[f] if n not in ('Flake1','Flake2','Butterfly','Blossom') else (205 if n!='Flake1' else 215)
    m=a>hard; l,_=nd.label(m); z=np.bincount(l.ravel()); z[0]=0; near=nd.binary_dilation(l==z.argmax(),iterations=2)
    if not os.path.exists(p): cv2.imwrite(p,restore(fill(i[...,:3],(a>hard+15)&near),M))
    if n in SHAPE: w=np.zeros((a.shape[0]*8,a.shape[1]*8),np.uint8); cv2.fillPoly(w,[np.int32([((x-x0)*8,(y-y0)*8) for x,y in SHAPE[n]])],255); v_=cv2.resize(w,(a.shape[1],a.shape[0]),interpolation=cv2.INTER_AREA).astype(np.float32); a=np.minimum(a,v_) if n=='Blossom' else v_; near=near&(v_>0) if n=='Blossom' else v_>0
    s=ss(hard-55,min(250,hard+35),a)*near; b=np.clip(up(s.astype(np.float32)),0,1); b=ss(.30,.72,cv2.GaussianBlur(b,(0,0),2)); c=cv2.imread(p).astype(np.float32); yy,xx=np.where(b>.02); Y0,Y1,X0,X1=yy.min(),yy.max()+1,xx.min(),xx.max()+1; r=small(c[Y0:Y1,X0:X1],b[Y0:Y1,X0:X1],min(1,240/max(Y1-Y0,X1-X0))); ink(A,'Magic'+n,r); al=r[...,3:]/255.; t=np.zeros((250,250,3)); t[:]=(110,40,60); t[:r.shape[0],:r.shape[1]]=r[...,:3]*al+t[:r.shape[0],:r.shape[1]]*(1-al); O.append(t)
import cairocffi as cairo
for n,arms in (('Flake1',((.42,.30),(.66,.24),(.86,.13))),('Flake2',((.55,.34),(.84,.16)))):         # drawn, so every arm is clean
    z=240; sf=cairo.ImageSurface(cairo.FORMAT_ARGB32,z,z); g=cairo.Context(sf); g.translate(z/2,z/2); g.scale(z*.45,z*.45); g.set_line_cap(cairo.LINE_CAP_ROUND)
    for wide,col in ((.20,(.20,.42,.98,.9)),(.115,(.55,.86,1,1)),(.048,(1,1,1,1))):
        for q_ in range(6):
            g.save(); g.rotate(q_*np.pi/3); g.set_source_rgba(*col); g.set_line_width(wide); g.move_to(0,0); g.line_to(0,-.94); g.stroke()
            for y_,l_ in arms: g.move_to(-l_*.86,-y_-l_*.55); g.line_to(0,-y_); g.line_to(l_*.86,-y_-l_*.55); g.stroke()
            g.restore()
    b_=np.frombuffer(sf.get_data(),np.uint8).reshape(z,z,4).astype(np.float32); al=b_[...,3:]; o_=np.where(al>0,b_[...,:3]*255/np.maximum(al,1),(255,220,140)); r=np.dstack([o_,al]).round().clip(0,255).astype(np.uint8); ink(A,'Magic'+n,r); t=np.zeros((250,250,3)); t[:]=(110,40,60); q_=al/255; t[:z,:z]=o_*q_+t[:z,:z]*(1-q_); O.append(t)
cv2.imwrite('/tmp/x3.jpg',np.hstack(O).astype(np.uint8))
open(R+'SweetRealms/CastPlaces.swift','w').write('import CoreGraphics\n\n/// How large every pose is next to the idle pose of the same character (1 is its height), where its feet stand in the\n/// picture, and where its painted magic hangs. Written by Tools/Assets/realm_kit/cast; do not edit by hand.\nenum CastPlaces {\n    struct Place { let size: CGSize, foot: CGPoint, aura: CGRect? }\n    static let poses: [String: Place] = [\n'+'\n'.join(table)+'\n    ]\n}\n'); print('\nok',len(table))
