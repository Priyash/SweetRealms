import sys; sys.path.insert(0,'/tmp/cut')
import cv2,numpy as np,torch
from c3h import L,E_,one
from matte import clean_edge
torch.set_num_threads(2); net=torch.jit.load('/tmp/lama/big-lama.pt',map_location='cpu').eval()
def lama(i,k):
    h,w=k.shape; H,W=-(-h//8)*8,-(-w//8)*8; i=cv2.copyMakeBorder(i,0,H-h,0,W-w,cv2.BORDER_REFLECT); k=cv2.copyMakeBorder(k,0,H-h,0,W-w,cv2.BORDER_REFLECT)
    with torch.no_grad(): o=net(torch.from_numpy(i[...,::-1].copy()).permute(2,0,1)[None].float()/255,torch.from_numpy((k>0).astype(np.float32))[None,None])
    return (o[0].permute(1,2,0).numpy()[...,::-1]*255).clip(0,255).astype(np.uint8)[:h,:w]
t=[]
for n,o,box in (('signE','SignEmerald',(66,60,206,132)),('signA','SignCrystal',(58,68,194,136)),('signC','SignCelestial',(78,62,226,132))):
    i,m=L(n); np.save('/tmp/cut/tmp.npy',m); x0,y0,x1,y1=[4*q for q in box]; hv=cv2.cvtColor(i,cv2.COLOR_BGR2HSV); k=np.zeros(i.shape[:2],np.uint8); r=((hv[...,2]>150)&(hv[...,1]<150))[y0:y1,x0:x1]; k[y0:y1,x0:x1]=r*255; k=cv2.dilate(k,E_(13)); 
    s=.5; j=cv2.resize(i,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); f=lama(j,cv2.resize(k,(j.shape[1],j.shape[0]),interpolation=cv2.INTER_NEAREST)); f=cv2.resize(f,(i.shape[1],i.shape[0]),interpolation=cv2.INTER_CUBIC); b=cv2.GaussianBlur(f,(0,0),7); w=cv2.GaussianBlur(k,(0,0),3).astype(np.float32)[...,None]/255; c=(i*(1-w)+b*w).astype(np.uint8)
    a=one(np.clip((m-.3)/.45,0,1)); c=clean_edge(c,a); ys,xs=np.where(a>.05); c=c[ys.min():ys.max()+1,xs.min():xs.max()+1].astype(np.float32); a=a[ys.min():ys.max()+1,xs.min():xs.max()+1]; W=480; z=(W,int(round(c.shape[0]*W/c.shape[1]))); p=cv2.resize(c*a[...,None],z,interpolation=cv2.INTER_AREA); A=cv2.resize(a,z,interpolation=cv2.INTER_AREA); p=np.where(A[...,None]>.004,p/np.maximum(A,.004)[...,None],0).clip(0,255); cv2.imwrite(f'/tmp/cut/out/{o}.png',np.dstack([p,A*255]).astype(np.uint8)); v=(p*A[...,None]+np.float32([170,140,150])*(1-A[...,None])).astype(np.uint8); t.append(cv2.copyMakeBorder(v,0,420-v.shape[0],0,8,0)); print(o,v.shape)
cv2.imwrite('/tmp/y.jpg',np.hstack(t))
