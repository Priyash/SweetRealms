import sys; sys.path[:0]=['/tmp/k','/tmp/m']; import cv2,numpy as np,cairocffi as C,math; from scipy import ndimage as nd
def rr(c,x,y,w,h,r): c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,math.pi*1.5); c.close_path()
def IMG(shape,path):
    s=C.ImageSurface(C.FORMAT_A8,shape[1],shape[0]); c=C.Context(s); path(c); c.set_source_rgba(1,1,1,1); c.fill(); s.flush(); return np.frombuffer(bytes(s.get_data()),np.uint8).reshape(shape[0],s.get_stride())[:,:shape[1]].astype(np.float32)/255
def poly(im,box,order=3,ring=18,feather=4,ok=None):
    """Replaces a box by a smooth field fitted to a ring of pixels around it."""
    H,W=im.shape[:2]; x0,y0,x1,y1=box; m=np.zeros((H,W),bool); m[y0:y1,x0:x1]=1; R=nd.binary_dilation(m,iterations=ring)&~m
    if ok is not None: R&=ok
    ys,xs=np.mgrid[0:H,0:W]; X=(xs-(x0+x1)/2)/(x1-x0)*2; Y=(ys-(y0+y1)/2)/(y1-y0)*2; A=np.stack([X**i*Y**j for i in range(order+1) for j in range(order+1) if i+j<=order],-1); s=np.where(R)
    P=A[s]; y=im[s].astype(float); w=np.ones(len(P))
    for _ in range(8): q=np.linalg.lstsq(P*w[:,None],y*w[:,None],rcond=None)[0]; e=np.abs(P@q-y).sum(1); w=1/(1+(e/14)**2)
    f=(A@q).clip(0,255); t=cv2.GaussianBlur(nd.binary_dilation(m,iterations=feather//2).astype(np.float32),(0,0),feather/2)[...,None]; return (im*(1-t)+f*t).astype(np.uint8)
def show(names,path,h=420,bg=(150,70,60),d='/tmp/m/out/'):
    v=[]
    for n in names:
        o=cv2.imread(d+n+'.png',-1); a=o[...,3:]/255. if o.shape[2]==4 else 1; q=(o[...,:3]*a+np.uint8(bg)*(1-a)).astype(np.uint8); v.append(cv2.copyMakeBorder(cv2.resize(q,(int(h*q.shape[1]/q.shape[0]),h),interpolation=cv2.INTER_AREA),0,8,0,8,0))
    rows=[]; cur=[]; 
    for x in v:
        if cur and sum(c.shape[1] for c in cur)+x.shape[1]>2000: rows.append(np.hstack(cur)); cur=[]
        cur.append(x)
    rows.append(np.hstack(cur)); w=max(r.shape[1] for r in rows); cv2.imwrite(path,np.vstack([cv2.copyMakeBorder(r,0,0,0,w-r.shape[1],0) for r in rows]))
