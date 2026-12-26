from cut import *
O=[]
im=crop('gems_t4',(50,40,362,150)); O.append(save('TitleGems',field(im,(56,46,250,88),skip=(130,80,178,110)),crisp(biggest(matte(im)))))
im=crop('collection_t4',(62,38,330,140)); a=crisp(biggest(matte(im))); a[300:,:26]=0; a[300:,-26:]=0; O.append(save('TitleCollection',field(im,(60,40,210,80)),a))
b=(56,36,350,142); im=crop('powers_t4',b); bg=crop('powers_bg4',b); d=np.abs(cv2.GaussianBlur(im,(0,0),1.5).astype(int)-cv2.GaussianBlur(bg,(0,0),1.5)).max(2)
hs=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); gold=((hs[...,0]<30)|(hs[...,0]>172))&(hs[...,1]>60)&(hs[...,2]>90); m=nd.binary_opening((d>52)&(gold|(hs[...,0]>135)),iterations=2); m=nd.binary_closing(m,iterations=6); m=nd.binary_fill_holes(m); m[:,274*4:][:50*4]&=gold[:,274*4:][:50*4]
m[:200,:36*4]&=False; m[402:,:]&=(np.abs(np.arange(m.shape[1])-147*4)<np.maximum(6,44-(np.arange(m.shape[0]-402))))[:,None].T if 0 else (np.abs(np.arange(m.shape[1])[None]-147*4)<np.clip(52-(np.arange(m.shape[0])[402:,None]-394),3,80)); m[:290,272*4:]=0
z=np.zeros_like(m); z[230:,240*4:]=1; m&=~z|((hs[...,0]>8)&(hs[...,0]<30))
a=cv2.GaussianBlur(biggest(m.astype(np.float32)),(0,0),2.2); a=crisp(a,.42,.72); im=field(im,(62,42,236,80)); c=147*4+2; im=np.hstack([im[:,:c],im[:,:c][:,::-1]]); a=np.hstack([a[:,:c],a[:,:c][:,::-1]]); a[403:,:]*=(np.abs(np.arange(a.shape[1])-c)<14)[None]; O.append(save('TitlePowers',im,a))
im=crop('gems_t4',(66,494,352,584)); O.append(save('ButtonPlay',field(im,(56,26,238,62),hue=(40,75),only=True,feather=16),crisp(biggest(matte(im)))))
im=crop('events_t4',(80,34,322,198)); O.append(save('LogoRibbon',field(im,(66,104,178,136),only=True,feather=14),crisp(biggest(matte(im)))))
im=crop('collection_t4',(242,490,332,566)); O.append(save('Chest',im,crisp(biggest(matte(im)),.55,.95)))
v=[]
for o in O:
    a=o[...,3:]/255.; g=np.uint8([170,80,60]); q=(o[...,:3]*a+g*(1-a)).astype(np.uint8); v.append(cv2.resize(q,(620,int(620*q.shape[0]/q.shape[1])),interpolation=cv2.INTER_AREA))
r=[]
for i in (0,3): H=max(x.shape[0] for x in v[i:i+3]); r.append(np.hstack([cv2.copyMakeBorder(x,0,H-x.shape[0],0,10,cv2.BORDER_CONSTANT) for x in v[i:i+3]]))
cv2.imwrite('/tmp/art/p.png',np.vstack(r))
