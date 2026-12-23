import sys; sys.path.insert(0,'/tmp/art'); from inp import *
S=1/1.4
def land_alpha(img,poly,band,feather,iters=6):
    """Refine a hand-placed land outline to the painted edge with GrabCut."""
    h,w=img.shape[:2]; a=np.zeros((h,w),np.uint8); cv2.fillPoly(a,[np.array(poly,np.int32)],255)
    k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(band*2+1,band*2+1)); inn,out=cv2.erode(a,k,borderValue=255),cv2.dilate(a,k)
    gc=np.full((h,w),cv2.GC_BGD,np.uint8); gc[out>0]=cv2.GC_PR_BGD; gc[a>0]=cv2.GC_PR_FGD; gc[inn>0]=cv2.GC_FGD
    cv2.grabCut(img,gc,None,np.zeros((1,65)),np.zeros((1,65)),iters,cv2.GC_INIT_WITH_MASK)
    m=np.where((gc==1)|(gc==3),255,0).astype(np.uint8)
    n,lab,st,_=cv2.connectedComponentsWithStats(m); keep=np.zeros_like(m)
    for i in range(1,n):
        if st[i,4]>400: keep[lab==i]=255
    return cv2.GaussianBlur(keep,(0,0),feather)
def vfade(h,w,y0,y1):  # 1 above y0 -> 0 at y1, wavy like cloud tops
    x=np.arange(w); wob=14*np.sin(x*.021)+8*np.sin(x*.053+1)+5*np.sin(x*.11+2)
    y=np.arange(h)[:,None]+wob[None]; t=np.clip((y1-y)/(y1-y0),0,1); return t*t*(3-2*t)
def far_fill(img,alpha,tag,extra=70):
    """Continue the sky/clouds behind the land so parallax never reveals a hole."""
    h,w=alpha.shape; k=np.ones((9,9),np.uint8); m=cv2.dilate((alpha>8).astype(np.uint8)*255,k)
    ys=np.where((m==0).sum(1)>w*.25)[0]; low=min(h,ys.max()+extra) ; sub=img[:low].copy(); mm=m[:low]
    small=cv2.resize(sub,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA); ms=cv2.resize(mm,(small.shape[1],small.shape[0]),interpolation=cv2.INTER_NEAREST)
    f=inpaint(small,ms,tag); f=cv2.GaussianBlur(cv2.resize(f,(w,low),interpolation=cv2.INTER_CUBIC),(0,0),3.0)
    a=cv2.GaussianBlur(mm,(0,0),2)[...,None]/255.; return np.clip(sub*(1-a)+f*a,0,255).astype(np.uint8)
def sky_extend(img,n,horizon):
    """Extend sky upward from its own top rows, softening detail with height."""
    top=cv2.GaussianBlur(img[horizon:horizon+26],(0,0),20); row=top.mean(0,keepdims=True); up=np.repeat(row,n,0).astype(np.float32)
    ref=img[horizon:horizon+n][::-1].astype(np.float32) if n<img.shape[0]-horizon else None
    t=np.linspace(1,0,n)[:,None,None]
    ref=cv2.GaussianBlur(ref,(0,0),16); return np.clip(up*t+ref*(1-t),0,255).astype(np.uint8)
out={}
# Crystal ---------------------------------------------------------------
c=cv2.imread('/tmp/art/crystal1.png'); h,w=c.shape[:2]
poly=[(x*S,y*S) for x,y in [(-20,412),(12,415),(35,425),(40,470),(75,466),(215,470),(236,450),(248,410),(262,392),(278,410),(290,460),(320,468),(352,500),(390,508),(455,530),(500,512),(545,480),(578,470),(582,430),(610,396),(660,386),(740,390),(740,1300),(-20,1300)]]
a=land_alpha(c,poly,11,.9)
far=far_fill(c,a,'cf',150); hz=66
far=np.vstack([sky_extend(far,110,hz),far[hz:]]); out['Crystal']=(far,c,a,hz-110)
# Celestial -------------------------------------------------------------
c=cv2.imread('/tmp/art/celestial1.png'); h,w=c.shape[:2]
poly=[(-20,205),(18,200),(30,208),(52,240),(60,282),(110,302),(124,318),(118,372),(150,366),(172,392),(215,330),(260,296),(300,320),(360,330),(395,262),(430,262),(450,310),(470,300),(484,290),(530,300),(530,900),(-20,900)]
a0=np.zeros((h,w),np.uint8); cv2.fillPoly(a0,[np.array(poly,np.int32)],255)
hard=land_alpha(c,poly,9,.9); soft=cv2.GaussianBlur(a0,(0,0),13)
sel=np.zeros((h,w),np.float32); sel[:,:122]=1; sel[:, 448:]=1; sel=cv2.GaussianBlur(sel,(0,0),6)
a=(hard*sel+soft*(1-sel)).astype(np.uint8)
far=far_fill(c,a,'kf',150); hz=52
far=np.vstack([sky_extend(far,110,hz),far[hz:]]); out['Celestial']=(far,c,a,hz-110)
# Emerald ---------------------------------------------------------------
c=cv2.imread('/tmp/art/emerald1.png')[:, 190:950]; h,w=c.shape[:2]
poly=[(x-190,y) for x,y in [(150,560),(190,505),(230,500),(300,520),(330,600),(372,640),(410,560),(400,500),(420,420),(372,392),(362,350),(420,305),(490,318),(540,345),(570,262),(600,262),(640,240),(660,236),(690,250),(720,268),(745,330),(765,340),(770,262),(850,232),(950,262),(1000,330),(1000,1400),(150,1400)]]
a=land_alpha(c,poly,14,1.0)
# hand-painted sky: smooth gradient sampled from the untouched sky, plus the original distant cliffs
sky=cv2.imread('/tmp/art/em.png')[:, 190:950].copy(); m=(a>6).astype(np.uint8)*255; cv2.rectangle(m,(0,0),(w,306),255,-1); m=cv2.dilate(m,np.ones((11,11),np.uint8))
hs=560; g=cv2.inpaint(cv2.resize(sky[:hs],(w//4,hs//4),interpolation=cv2.INTER_AREA),cv2.resize(m[:hs],(w//4,hs//4),interpolation=cv2.INTER_NEAREST),9,cv2.INPAINT_TELEA)
g=cv2.GaussianBlur(cv2.resize(g,(w,hs),interpolation=cv2.INTER_CUBIC),(0,0),30).astype(np.float32)
mm=cv2.GaussianBlur(m[:hs],(0,0),9)[...,None]/255.; far=np.clip(sky[:hs]*(1-mm)+g*mm,0,255)
far=np.vstack([np.repeat(cv2.GaussianBlur(far[:4].astype(np.float32),(0,0),30).mean(0,keepdims=True),60,0),far]).astype(np.uint8)
out['Emerald']=(far,c,a,-60)
import pickle; pickle.dump(out,open('/tmp/art/layers.pkl','wb'))
V=[]
for n in ('Emerald','Crystal','Celestial'):
    f,c,a,oy=out[n]; ck=np.zeros_like(c); ck[:]=(60,60,60); ck[::1]=60; L=(c*(a[...,None]/255.)+ck*(1-a[...,None]/255.)).astype(np.uint8)
    H=880; V+= [cv2.resize(f,(int(f.shape[1]*H/ c.shape[0]*.8),int(f.shape[0]*H/c.shape[0]*.8))), cv2.resize(L,(int(c.shape[1]*H/c.shape[0]*.8),int(H*.8)))]
    print(n,f.shape,c.shape,oy)
H=max(v.shape[0] for v in V); cv2.imwrite('/tmp/art/s3.jpg',np.hstack([np.vstack([v,np.zeros((H-v.shape[0],v.shape[1],3),np.uint8)]) for v in V]))
