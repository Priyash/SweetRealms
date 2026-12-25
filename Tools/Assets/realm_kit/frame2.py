# The result frame, second pass: broken corners are drawn again and every plant is a whole one.
import cv2,numpy as np,cairocffi as C,math,os,shutil
K=2180/1300; R='/home/claude/sweetrealms/'; src=R+'Art/Masters/Realm/ResultFrame.png'; base='/tmp/m/ResultFrame_first.png'
if not os.path.exists(base): shutil.copy(src,base)
f=cv2.imread(base,-1).astype(np.float32); H,W=f.shape[:2]; f[...,:3]*=f[...,3:]/255 # premultiplied
hsv=cv2.cvtColor(cv2.imread(base),cv2.COLOR_BGR2HSV); h,s,v=[hsv[...,i].astype(int) for i in range(3)]
green=(h>=28)&(h<=85)&(s>95); pink=((h>=160)|(h<=6))&(s>55)&(v>130); purple=(h>=125)&(h<165)&(s>50)
def poly(P,soft=0):
    m=np.zeros((H,W),np.uint8); cv2.fillPoly(m,[np.int32(np.array(P)*K*16)],255,cv2.LINE_AA,4); return cv2.GaussianBlur(m,(0,0),soft) if soft else m
def key(P,*cols,close=9):
    m=np.zeros((H,W),np.uint8); q=np.zeros((H,W),bool)
    for c in cols: q|=c
    m[q]=255; m=cv2.bitwise_and(m,poly(P)); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((close,close),np.uint8)); n,l,st,_=cv2.connectedComponentsWithStats(m); m[~np.isin(l,[i for i in range(1,n) if st[i,4]>1500])]=0
    inv=255-m; n,l,st,_=cv2.connectedComponentsWithStats(inv); 
    for i in range(1,n):
        if st[i,4]<2600: m[l==i]=255
    m=cv2.erode(m,np.ones((3,3),np.uint8)); return cv2.GaussianBlur(m,(0,0),1.0)
def cut(m): ys,xs=np.where(m>8); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1; a=m[y0:y1,x0:x1,None]/255.; return f0[y0:y1,x0:x1]*a
f0=f.copy()
def lay(p,cx,cy,z=1,rot=0,flip=False,dim=1.):
    """Centre in view units."""
    global f
    if flip: p=p[:,::-1]
    ph,pw=p.shape[:2]; M=cv2.getRotationMatrix2D((pw/2,ph/2),rot,z); M[0,2]+=cx*K-pw/2; M[1,2]+=cy*K-ph/2
    q=cv2.warpAffine(p.copy(),M,(W,H),flags=cv2.INTER_CUBIC if z>=.9 else cv2.INTER_AREA).clip(0,255); q[...,:3]*=dim
    sh=cv2.GaussianBlur(q[...,3],(0,0),5*K)*.35; sh=np.roll(sh,int(4*K),0)*(f[...,3]/255); f[...,:3]*=1-sh[...,None]/255*.9
    a=q[...,3:]/255; f=q+f*(1-a)
def rub(m): # to nothing
    global f; f=f*(1-m[...,None]/255.)
# --- whole pieces
C5=lambda x,y,r,n=40:[(x+r*math.cos(2*math.pi*i/n),y+r*math.sin(2*math.pi*i/n)) for i in range(n)]
Z=lambda P:[(930+x/3.354,885+(y-302)/3.354) for x,y in P]
flower=cut(poly(Z([(150,398),(144,375),(156,353),(180,344),(210,348),(237,358),(246,376),(245,400),(259,381),(276,364),(300,355),(335,356),(354,371),(365,395),(364,420),(354,440),(327,462),(350,468),(374,481),(386,500),(387,525),(377,546),(360,555),(308,546),(321,566),(324,590),(311,611),(285,626),(262,621),(235,604),(219,585),(205,596),(175,605),(146,602),(126,589),(122,565),(127,541),(136,519),(118,514),(96,497),(83,480),(76,465),(96,441),(120,429),(150,427),(166,427)]),.8))
leafUp=cut(key([(1010,905),(1000,890),(1035,835),(1098,810),(1096,850),(1062,915),(1030,925)],green))
leafSide=cut(poly(Z([(636,428),(600,409),(540,403),(480,408),(430,419),(396,441),(379,470),(388,505),(387,530),(374,560),(340,592),(322,640),(308,676),(410,661),(426,712),(456,716),(481,680),(529,610),(569,540),(609,470)]),.8))
crystal=cut(poly([(1051,991),(1064,1078),(1030,1128),(1000,1150),(958,1148),(940,1100),(968,1050),(978,1020)],.7))
low=cut(key([(1042,1005),(1112,1010),(1116,1060),(1112,1155),(1096,1212),(1040,1190),(1025,1150),(1066,1080)],green))
foot=cut(key([(948,1168),(1000,1165),(1030,1195),(1026,1256),(1005,1256),(955,1215)],green))
topLeaf=cut(key([(66,180),(150,180),(192,198),(188,240),(130,250),(66,278)],green))
np.save('/tmp/m/pc.npy',0)
for n,p in dict(flower=flower,leafUp=leafUp,leafSide=leafSide,crystal=crystal,low=low,foot=foot,topLeaf=topLeaf).items():
    q=p.copy(); a=q[...,3:]; q[...,:3]=np.where(a>0,q[...,:3]/np.maximum(a,1)*255,0); cv2.imwrite(f'/tmp/m/p_{n}.png',q.clip(0,255).astype('uint8'))
# --- rub out what was broken
rub(poly([(60,60),(300,60),(300,281),(262,281),(140,281),(140,262),(108,258),(66,285),(60,285)],1)) # old top bushes, left
rub(poly([(870,60),(1090,60),(1090,285),(1070,275),(1040,258),(1000,262),(1000,281),(870,281)],1))
rub(poly([(118,1080),(330,1080),(330,1236),(860,1236),(860,1085),(890,1000),(975,1000),(1000,1000),(1060,995),(1100,1000),(1121,1000),(1121,1300),(110,1300)],1)); rub(poly([(0,1286),(1121,1286),(1121,1300),(0,1300)]))
# --- the wall behind the small crystals: one smooth light, fitted to the clean part of the painting
ys,xs=np.mgrid[int(300*K):int(700*K):5,int(150*K):int(985*K):5]; ok=~(((xs/K<440)|(xs/K>700))&(ys/K>605))&(ys/K<676)|((ys/K<700)&((xs/K<195)|(xs/K>950))); X_,Y_=(xs/W*2-1),(ys/H*2-1); pw=[(i,j) for i in range(7) for j in range(7-i)]
B=lambda x,y:np.stack([x**i*y**j for i,j in pw],-1); q=[np.linalg.lstsq(B(X_[ok],Y_[ok]),f[ys[ok],xs[ok],k],rcond=None)[0] for k in range(3)]
rim=[(354,748),(369,733),(387,718),(411,708),(441,703),(488,701),(578,701.5),(673,702),(715,706),(745,718),(769,736),(784,751)]
wall=poly([(222,612),(420,612),(440,680),(700,680),(725,612),(895,612),(895,705),(860,735),(820,760)]+rim[::-1]+[(320,760),(270,735),(222,705)],14)[...,None]/255.
above=poly([(180,590),(940,590),(940,751)]+rim[::-1]+[(180,748)],1.2)[...,None]/255.; core=poly([(255,632),(410,632),(440,690),(700,690),(735,632),(865,632),(880,705),(860,735),(784,751)]+rim[::-1]+[(320,760),(270,735),(250,705)],5)[...,None]/255.; wall=np.maximum(wall,core)*above
y0,y1=int(600*K),int(770*K); yy,xx=np.mgrid[y0:y1,0:W]; bg=np.stack([B(xx/W*2-1,np.minimum(yy,705*K)/H*2-1)@k for k in q]+[np.full(xx.shape,255.)],-1).clip(0,255); f[y0:y1]=bg*wall[y0:y1]+f[y0:y1]*(1-wall[y0:y1])
ln=np.zeros((H,W),np.uint8); cv2.polylines(ln,[np.int32(np.array(rim)*K*16)],False,255,3,cv2.LINE_AA,4); ln=cv2.GaussianBlur(ln,(0,0),.8)[...,None]/255*.8; f[...,:3]=f[...,:3]*(1-ln)+np.array((14,44,110.))*ln
lay(leafSide,120,1092,1.0,10,True); lay(low,100,1130,1.25,0,True); lay(low,1062,1118,1.12); lay(foot,978,1206,1.2)
# --- the tray again: floor and rail
surf=C.ImageSurface(C.FORMAT_ARGB32,W,H); c=C.Context(surf); c.scale(K,K)
def tray(): # inside of the rail
    c.new_path(); r=62; x0,x1,y1=160,988,1250; c.move_to(x0,900); c.line_to(x0,y1-r); c.arc_negative(x0+r,y1-r,r,math.pi,math.pi/2); c.line_to(x1-r,y1); c.arc_negative(x1-r,y1-r,r,math.pi/2,0); c.line_to(x1,900)
def G(*st):
    g=C.LinearGradient(0,880,0,1260)
    for o,r,gg,b in st: g.add_color_stop_rgb(o,r/255,gg/255,b/255)
    return g
tray(); c.close_path(); c.set_source(G((0,250,222,200),(1,244,200,164))); c.fill()
c.set_line_cap(C.LINE_CAP_BUTT)
for w,g in ((25,G((0,120,50,10),(1,120,50,10))),(22,G((0,255,160,20),(1,240,140,20))),(13,G((0,255,190,50),(1,255,185,45))),(5,G((0,255,232,130),(1,255,238,150)))): tray(); c.set_source(g); c.set_line_width(w); c.stroke()
t=np.ndarray((H,W,4),np.uint8,surf.get_data()).astype(np.float32)
# only where the old one was broken: from the middle of both sides down
col=f[:,int(480*K):int(660*K)].mean(1); 
for y in range(H): 
    if y>1225*K or y<900*K: col[y]=col[int(np.clip(y,900*K,1225*K))]
col=cv2.GaussianBlur(col[:,None].astype(np.float32),(1,0+41),0,sigmaY=9).reshape(H,4); ins=poly([(172,905),(945,905),(952,985),(976,1000),(976,1190),(970,1215),(955,1232),(930,1238),(218,1238),(193,1232),(178,1215),(172,1190)],1.5)[...,None]/255.
t[...]=col[:,None]*ins+t*(1-ins); f=np.where((ins>0)&(np.arange(H)[:,None,None]>905*K),col[:,None]*ins+f*(1-ins),f).astype(np.float32)
where=poly([(100,1015),(215,1015),(240,1080),(890,1080),(890,1000),(925,985),(1050,985),(1050,1290),(100,1290)],3)[...,None]/255.
f=t*where+f*(1-t[...,3:]/255*where)
# --- plants
for flip in (False,True):
    X=lambda x:1121-x+19 if flip else x  # the frame's middle is at 570
    S=lambda r:-r if flip else r
    lay(leafUp,X(204),188,1.0,S(24),not flip); lay(leafSide,X(150),268,.95,S(38),not flip); lay(topLeaf,X(128),228,1.06,S(0),flip); lay(leafSide,X(232),245,.72,S(150),not flip); lay(flower,X(205),236,1.04,S(10),flip)
    # by the score plate
    lay(crystal,X(292),688,.92,S(14),not flip); lay(leafSide,X(236),742,.78,S(-12),not flip); lay(leafSide,X(246),768,.66,S(18),not flip); lay(flower,X(303),765,.62,S(20),flip)
# lower left
lay(leafSide,170,1062,.8,205,True,.86); lay(leafSide,84,1000,1.02,8,True); lay(flower,137,1028,1.3,14)
lay(leafSide,1078,955,1,0); lay(leafSide,968,978,.72,190,False,.9); lay(flower,999,939,1.0)
# lower right
lay(leafSide,925,1085,.85,195,False,.86); lay(crystal,946,1095,.86,24,True); lay(crystal,1006,1078,1.08); lay(leafSide,1032,1160,.72,-30); lay(flower,978,1172,.55,20)
f=f.clip(0,255); f[f[...,3]>244,3]=255; a=f[...,3:]; out=np.where(a>0,f[...,:3]/np.maximum(a,1)*255,0).clip(0,255); o=np.dstack([out,a]).round().astype('uint8')
cv2.imwrite(src,o); z=cv2.resize(o,(1294,1500),interpolation=cv2.INTER_AREA); cv2.imwrite(R+'SweetRealms/Assets.xcassets/Result/ResultFrame.imageset/'+[x for x in os.listdir(R+'SweetRealms/Assets.xcassets/Result/ResultFrame.imageset') if x.endswith('png')][0],z)
# --- the front of it: the score plate with its plants, laid over the fox so that he sits behind it
pl=np.maximum(poly(rim+[(800,760),(806,800),(790,840),(740,868),(660,888),(480,888),(400,868),(350,840),(333,800),(340,760)],.8),0)
fr=o.copy()
fr[...,3]=(fr[...,3].astype(float)*pl/255).astype('uint8'); X0,X1,Y0,Y1=int(310*K),int(830*K),int(690*K),int(895*K); fr=fr[Y0:Y1,X0:X1]; print('plate units',(X0+X1)/2/4,(Y0+Y1)/2/4,(X1-X0)/4,(Y1-Y0)/4)
cv2.imwrite(R+'Art/Masters/Realm/ResultPlate.png',fr)
d=R+'SweetRealms/Assets.xcassets/Result/ResultPlate.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(d+'/ResultPlate.png',cv2.resize(fr,None,fx=1294/W,fy=1500/H,interpolation=cv2.INTER_AREA))
A=o[...,3:]/255.; b=(o[...,:3]*A+200*(1-A)).astype('uint8'); b=cv2.resize(b,(1121,1300),interpolation=cv2.INTER_AREA)
ps=[]
for n in ('flower','leafUp','leafSide','crystal','low','foot','topLeaf'):
    q=cv2.imread(f'/tmp/m/p_{n}.png',-1); A=q[...,3:]/255.; q=(q[...,:3]*A+200*(1-A)).astype('uint8'); q=q[:320,:320]; ps.append(np.pad(q,((0,325-q.shape[0]),(0,325-q.shape[1]),(0,0))))
cv2.imwrite('/tmp/x.jpg',np.hstack([b,np.vstack(ps[:4]),np.vstack(ps[4:]+[ps[0]*0])]))
