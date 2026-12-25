from res2 import *; from scipy import ndimage as nd
def P(shape,pts): m=np.zeros(shape,np.uint8); cv2.fillPoly(m,[np.int32(np.array(pts)*16)],255,cv2.LINE_AA,4); return m.astype(np.float32)/255
def fin(n,i,m,q=1.3):
    m=cv2.GaussianBlur(m.astype(np.float32),(0,0),1.6); m=np.clip((m-.5)*q*1.6+.38,0,1); l,k=nd.label(m>.3); z=nd.sum(m>.3,l,range(k+1)); m=m*np.isin(l,[j for j in range(1,k+1) if z[j]>9000]); m=cv2.GaussianBlur(m.astype(np.float32),(0,0),.9)
    # the colour of the edge comes from inside, so no light of the old wall stays round him
    core=m>.97; idx=nd.distance_transform_edt(~nd.binary_erosion(core,iterations=3),return_distances=False,return_indices=True); c=i.astype(np.float32); e=c[idx[0],idx[1]]; w=np.clip((m[...,None]-.6)/.4,0,1); c=c*w+e*(1-w)
    o=np.dstack([c,m*255]).clip(0,255).astype(np.uint8); cv2.imwrite(f'out/{n}.png',o); print(n,o.shape); return o
v=[]
B['ResultFoxTwo']=(636,152,856,302)
for n,b in B.items():
    i=g4(b); m=matte(i); h,w=m.shape; y,x=np.mgrid[0:h,0:w]; hs=cv2.cvtColor(i,cv2.COLOR_BGR2HSV); s=(h,w); fill=lambda m,a:np.maximum(m,nd.binary_fill_holes(nd.binary_closing(m>.45,iterations=8))*a)
    if n=='ResultFoxTwo':
        X=104; T=lambda L:[(px/.889+X,py/.889) for px,py in L]
        m=fill(m,P(s,T([(560,260),(660,260),(680,430),(620,480),(540,470)]))); m=np.maximum(m,P(s,T([(585,290),(603,277),(625,282),(635,300),(632,345),(655,352),(664,380),(655,430),(620,446),(575,430),(565,390),(572,350),(588,335)])))
        m=m*(1-P(s,T([(-60,400),(46,420),(60,470),(110,512),(100,545),(-110,545)]))); q=1.054; m=m*(1-P(s,[(a*q,b*q) for a,b in [(-9,270),(50,280),(112,330),(120,356),(160,384),(205,398),(222,424),(170,436),(150,444),(-9,470)]])); arch=(486+((x-X-360/.889)/(270/.889))**2*46)/.889; m=m*np.clip(arch-y,0,1)
    if n=='ResultFoxCall':
        pur=(hs[...,0]>136)&(hs[...,0]<168)&(hs[...,1]>70); r1=(x<470)&(y<135)&nd.binary_dilation(pur,iterations=4)&~((hs[...,0]<18)&(hs[...,1]>60)); r2=P(s,[(60,540),(215,590),(330,690),(210,700),(150,726),(112,760),(60,790)]); m=m*(1-r2)*(1-r1)*(1-P(s,[(60,800),(130,806),(150,864),(40,864)])); m[y>826]=0; m=m*(1-P(s,[(446,30),(490,30),(486,62),(470,76),(446,76)]))*(1-P(s,[(-5,440),(30,440),(34,500),(-5,520)]))
    if n=='ResultFoxTip':
        m=fill(m,P(s,[(500,600),(740,600),(740,856),(420,856)])); m=m*(1-P(s,[(60,600),(170,560),(230,600),(300,672),(330,716),(338,760),(360,800),(360,856),(60,856)]))*(1-P(s,[(726,340),(760,340),(760,440),(735,430)]))*(1-P(s,[(0,120),(50,170),(30,200),(0,190)])); m=m*(1-P(s,[(150,520),(200,560),(262,632),(296,668),(296,690),(240,664),(150,590)])); r=np.hypot(x-504,y-924); k=(r<242)&(y<856); tf=cv2.imread('/tmp/m/tipfill.png'); q=np.clip((242-r)/6,0,1)[...,None]; i[:]=(i*(1-q)+tf*q).astype(np.uint8); m[k]=P(s,[(345,700),(560,640),(700,640),(718,760),(716,870),(368,870)])[k]
    if n=='ResultSeal': m=nd.binary_fill_holes(m>.4).astype(np.float32); m=nd.binary_erosion(m,iterations=5).astype(np.float32)
    o=fin(n,i,m); a=o[...,3:]/255.; z=np.uint8(o[...,:3]*a+np.array((120,60,90))*(1-a)); v.append(cv2.resize(z,None,fx=600/h,fy=600/h,interpolation=3))
cv2.imwrite('/tmp/x.jpg',np.hstack(v))

import os
R='/home/claude/sweetrealms/'
for n,w in (('ResultFoxTwo',880),('ResultFoxCall',968),('ResultFoxTip',760),('ResultSeal',420)):
    o=cv2.imread(f'out/{n}.png',-1); cv2.imwrite(R+f'Art/Masters/Realm/{n}.png',o); d=R+f'SweetRealms/Assets.xcassets/Result/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',cv2.resize(o,(w,round(w*o.shape[0]/o.shape[1])),interpolation=cv2.INTER_AREA) if w!=o.shape[1] else o); open(d+'/Contents.json','w').write(open(R+'SweetRealms/Assets.xcassets/Result/ResultFrame.imageset/Contents.json').read().replace('ResultFrame',n))
