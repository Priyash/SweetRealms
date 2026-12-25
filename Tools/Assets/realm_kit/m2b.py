from m1 import *
C,D=L('C_nobadge'),L('D_nobadge'); B=cv2.imread('B2.png'); Bs=0
J=dict(ItemWand=(C,(126,432,372,690)),ItemHammer=(C,(442,430,682,672)),ItemBomb=(C,(768,382,1028,676)),ItemShuffle=(C,(126,794,366,990)),ItemHourglass=(C,(464,776,674,1000)),ItemRocket=(C,(738,776,1012,980)),
 ItemRainbow=(D,(130,440,366,650)),ItemStar=(D,(436,428,694,650)),ItemLightning=(D,(764,436,998,650)),ItemBlast=(D,(124,766,360,970)),ItemWrapped=(D,(448,772,690,970)),ItemColorBomb=(D,(772,764,1000,970)))
for n,(im,b) in (): i=crop(im,b); cv2.imwrite(f'out/_{n}.png',i); save(n,i,crisp(big(matte(i[...,:3]))))

def vkey(i,lo,hi,it=2): q=hsv(i); a=((q[...,2].astype(np.float32)-lo)/(hi-lo)).clip(0,1); m=nd.binary_fill_holes(nd.binary_closing(a>.5,iterations=it)); m=nd.binary_opening(m,iterations=4); return big(cv2.GaussianBlur(m.astype(np.float32),(0,0),1.3),.1)
im,b=J['ItemShuffle']; i=crop(im,b); q=hsv(i); m=((q[...,2]>172)&(q[...,1]>70))&~((q[...,0]>118)&(q[...,0]<146)); m=nd.binary_fill_holes(nd.binary_closing(m,iterations=2)); m=nd.binary_opening(m,iterations=6); save('ItemShuffle',i,crisp(big(cv2.GaussianBlur(m.astype(np.float32),(0,0),1.3),.1),.3,.7))
im,b=J['ItemWrapped']; i=crop(im,b); save('ItemWrapped',i,crisp(vkey(i,196,226,7),.3,.7))
im,b=J['ItemColorBomb']; i=crop(im,b); a=(matte(i[...,:3])>.6).astype(np.uint8); a=(big(a.astype(np.float32),.05)>.5).astype(np.uint8); h=cv2.convexHull(np.column_stack(np.where(a)[::-1]).astype(np.int32)); e=cv2.fitEllipse(h); z=np.zeros(a.shape,np.uint8); cv2.fillConvexPoly(z,h,255,cv2.LINE_AA); y=np.zeros_like(z); cv2.ellipse(y,e,255,-1,cv2.LINE_AA); save('ItemColorBomb',i,cv2.GaussianBlur(np.maximum(z,y),(0,0),1.2)/255.)
im,b=J['ItemStar']; i=crop(im,b); m=crisp(big(matte(i[...,:3]))); ys,xs=np.where(m[:120]>.5); c=int(round((xs[ys<ys.min()+14]).mean())); w=min(c,i.shape[1]-c); i=np.hstack([i[:,c-w:c],i[:,c-w:c][:,::-1]]); m=np.hstack([m[:,c-w:c],m[:,c-w:c][:,::-1]]); save('ItemStar',i,m)
i=crop(B,(908,416,1056,512)); m=crisp(big(matte(i))); Y,X=np.mgrid[0:m.shape[0],0:m.shape[1]]; m[(X>258)&(Y>136)]=0; m[Y>176]=0; save('HomeCrown',i,m)
i=field(B,(148,158,204,208),[(153,166,197,201)],hsv(B)[...,2]<125,2,5); i=crop(i,(12,16,222,230)); m=crisp(big(matte(i))); Y,X=np.mgrid[0:m.shape[0],0:m.shape[1]]; ring=IMG(m.shape,lambda c:c.arc((112.5-12)*S,(132-16)*S,93*S,0,math.tau)); badge=IMG(m.shape,lambda c:c.arc((175.5-12)*S,(183-16)*S,37.5*S,0,math.tau)); cv2.imwrite('out/_av.png',i); save('HomeAvatar',i,np.maximum(np.maximum(m,ring),badge))
# the booster rocket, upright for the flying craft, and the lightning gem with the way it strikes
r=cv2.imread('out/ItemRocket.png',-1); q=np.zeros((640,640,4),np.uint8); y,x=(640-r.shape[0])//2,(640-r.shape[1])//2; q[y:y+r.shape[0],x:x+r.shape[1]]=r; q=q.astype(np.float32); q[...,:3]*=q[...,3:]/255; q=cv2.warpAffine(q,cv2.getRotationMatrix2D((320,320),50,1),(640,640),flags=cv2.INTER_CUBIC).clip(0,255); q[...,:3]=(q[...,:3]/np.maximum(q[...,3:]/255,1e-3)).clip(0,255); q=q.astype(np.uint8); y,x=np.where(q[...,3]>8); q=q[y.min():y.max()+1,x.min():x.max()+1]; cv2.imwrite('out/RocketVertical.png',q)
import sys; sys.path.insert(0,'/tmp/k'); os.environ['OUT']='/tmp/m/out'
src=open('/tmp/k/kit.py').read(); exec(src[:src.index('# pedestal with')])
def arrows(c,d,k):
    for s in (-1,1):
        P=[(s*(118+k),0),(s*(84-k*.2),-34-k),(s*(84-k*.2),-13-k*.55),(s*(66),-13-k*.55),(s*(66),13+k*.55),(s*(84-k*.2),13+k*.55),(s*(84-k*.2),34+k)]; c.new_sub_path(); [c.line_to(*((130+a,130+b) if d else (130+b,130+a))) for a,b in P]; c.close_path()
g=cv2.imread('out/ItemLightning.png',-1).astype(np.float32)/255
for n,d in (('LightningRow',True),('LightningColumn',False)):
    p=Pic(260,260,2.4); p.layer(F(lambda c:arrows(c,d,8),'3a0f05','3a0f05'),3,.6); p.layer(F(lambda c:arrows(c,d,7),'9a4a0a','7a3006',y=(90,170))); p.layer(F(lambda c:arrows(c,d,2),(0,'fff6b0'),(.5,'ffc832'),(1,'f08a10'),y=(80,180))); 
    k=168*2.4/max(g.shape[:2]); q=cv2.resize(g,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); q[...,:3]*=q[...,3:]; H=p.a.shape[0]; y,x=(H-q.shape[0])//2,(H-q.shape[1])//2; r=p.a[y:y+q.shape[0],x:x+q.shape[1]]; r[:]=q+r*(1-q[...,3:]); p.save(n)
