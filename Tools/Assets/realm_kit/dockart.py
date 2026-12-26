from common import *
i=cv2.imread('A.png',-1); im=i[...,:3].astype(np.float32); a=i[...,3].astype(np.float32)/255; H,W=a.shape; r=np.random.default_rng(4)
src=i[...,:3]; hs=cv2.cvtColor(src,cv2.COLOR_BGR2HSV)
def span(x0,x1,ya,yb,ca,cb):   # columns between two clean ones, blended across
    A=im[ya:yb,ca-3:ca+4].mean(1); B=im[ya:yb,cb-3:cb+4].mean(1); t=np.linspace(0,1,x1-x0)[None,:,None]; im[ya:yb,x0:x1]=A[:,None]*(1-t)+B[:,None]*t
# top rail where icons stood on it
span(470,800,194,232,500,790) if 0 else None
for x0,x1,ca,cb in ((610,760,560,800),(1400,1680,1375,1690)): span(x0,x1,193,234,ca,cb)
# the whole board in one piece of wood
inner=IMG((H,W),lambda c:rr(c,80,228,2010,316,158)); y0,y1=222,550
ref=np.median(src[y0:y1,468:488].astype(np.float32),1); k=np.arange(y1-y0); ref=np.stack([np.polyval(np.polyfit(k[12:-12],ref[12:-12,c],4),k) for c in range(3)],1).clip(0,255)
def noise(sx,sy): n=cv2.GaussianBlur(r.normal(0,1,(y1-y0,W+400)).astype(np.float32),(0,0),sigmaX=sx,sigmaY=sy)[:,200:-200]; return n/n.std()
g=noise(46,1.1)*.05+noise(120,3.2)*.055+noise(300,14)*.05; lines=np.minimum(0,noise(90,.9)+1.1)*.10
wood=ref[:,None]*(1+g+lines)[...,None]*.96; d=nd.distance_transform_edt(inner[y0:y1]>.5); wood*=(1-.55*np.exp(-d/9))[...,None]
keep=np.zeros((H,W),bool); gold=(hs[...,2]>150)&(hs[...,0]>9)&(hs[...,0]<34)
for bx in ((70,392,146,548),(2026,392,2100,548)): keep[bx[1]:bx[3],bx[0]:bx[2]]=gold[bx[1]:bx[3],bx[0]:bx[2]]
mid=np.zeros((H,W),bool); mid[:,806:1366]=1; wd=(hs[...,0]<13)&(hs[...,2]<172)|(hs[...,2]<60); solid=nd.binary_fill_holes(nd.binary_opening(mid&~wd,iterations=3)); l_,_n=nd.label(solid); solid=l_==l_[300,850+0] if l_[300,850] else l_==np.bincount(l_[l_>0]).argmax(); keep|=solid&mid
fl=np.zeros((H,W),bool); leafy=((hs[...,0]>24)&(hs[...,0]<90)|(hs[...,0]>140))&(hs[...,1]>40)
for bx in ((60,130,300,300),(1870,130,2110,310)): fl[bx[1]:bx[3],bx[0]:bx[2]]=leafy[bx[1]:bx[3],bx[0]:bx[2]]
c1=np.hypot(np.mgrid[0:H,0:W][1]-228,np.mgrid[0:H,0:W][0]-188)<60; c2=np.hypot(np.mgrid[0:H,0:W][1]-1945,np.mgrid[0:H,0:W][0]-190)<60
Y0=np.mgrid[0:H,0:W][0]<233; c1&=Y0; c2&=Y0; keep|=c1|c2; w=inner*(1-cv2.GaussianBlur(nd.binary_dilation(keep,iterations=1).astype(np.float32),(0,0),1.0)); 
sh=cv2.GaussianBlur((keep&~(c1|c2)).astype(np.float32),(0,0),9)[y0:y1]; wood*=(1-.55*np.roll(sh,4,0))[...,None]
im[y0:y1]=im[y0:y1]*(1-w[y0:y1,:,None])+wood*w[y0:y1,:,None]
# heart field
hm=np.zeros((H,W),np.uint8); cv2.fillPoly(hm,[np.int32([(884,300),(894,240),(930,190),(985,163),(1035,166),(1086,194),(1138,166),(1190,163),(1242,190),(1278,240),(1288,300),(1286,350),(1268,388),(1220,392),(1150,386),(1086,398),(1020,386),(950,392),(904,388),(886,350)])],255)
Y,X=np.mgrid[0:H,0:W]; t=np.hypot((X-1086)/215,(Y-262)/165).clip(0,1)[...,None]; f=np.float32([170,30,190])*(1-t)+np.float32([74,6,88])*t; w=cv2.GaussianBlur(cv2.erode(hm,np.ones((3,3))).astype(np.float32)/255,(0,0),2.2)[...,None]; im=im*(1-w)+f*w
span(985,1185,414,524,972,1198)
bar=np.dstack([im.clip(0,255),a*255]).astype(np.uint8)[118:606,28:2146]; cv2.imwrite('out/MenuBar.png',bar)
p=src[410:528,146:464].astype(np.float32); A=p[:,72:78].mean(1); B=p[:,246:252].mean(1); t=np.linspace(0,1,172)[None,:,None]; p[:,76:248]=A[:,None]*(1-t)+B[:,None]*t
cv2.imwrite('out/MenuPlate.png',np.dstack([p,IMG(p.shape[:2],lambda c:rr(c,6,8,305,104,52))*255]).clip(0,255).astype(np.uint8))
