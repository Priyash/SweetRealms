import sys; sys.path.insert(0,'/tmp/art'); from inp import *
exec(open('/tmp/art/cut.py').read().split("R={}")[0]); import subprocess,os
em=cv2.imread('/tmp/art/em.png'); f9=cv2.imread(U+'f12fac78-image.png')
def ups(n,rgb,k):
    p=f'/tmp/art/up/{n}'; h,w=rgb.shape[:2]; rgb[...,::-1].tofile(p+'.in'); subprocess.check_call(['node','/opt/up/up.js','esrgan-thick',str(k),p+'.in',str(w),str(h),p+'.out'],stdout=subprocess.DEVNULL)
    z=np.fromfile(p+'.out',np.uint8).reshape(h*k,w*k,3)[...,::-1].astype(np.float32); b=cv2.resize(rgb,(w*k,h*k),interpolation=cv2.INTER_CUBIC).astype(np.float32); z=np.clip(z+cv2.GaussianBlur(b-z,(0,0),6),0,255).astype(np.uint8); g=cv2.GaussianBlur(z,(0,0),1.5); return cv2.addWeighted(z,1.5,g,-.5,0)
def polyface(im,cx,cy,rx,ry,dig,deg=3):
    """Replace the painted digit with a smooth fit of the surrounding enamel."""
    h,w=im.shape[:2]; y,x=np.mgrid[0:h,0:w].astype(np.float32); u,v=(x-cx)/rx,(y-cy)/ry; ins=(u*u+v*v)<.93; x0,y0,x1,y1=dig; d=(x>=x0)&(x<=x1)&(y>=y0)&(y<=y1)
    B=np.stack([u**i*v**j for i in range(deg+1) for j in range(deg+1-i)],-1); fit=ins&~d; out=im.astype(np.float32).copy(); dm=cv2.GaussianBlur((d&ins).astype(np.float32),(0,0),1.6)[...,None]
    for c in range(3): co,*_=np.linalg.lstsq(B[fit],im[...,c][fit].astype(np.float32),rcond=None); out[...,c]=out[...,c]*(1-dm[...,0])+(B@co)*dm[...,0]
    return np.clip(out,0,255).astype(np.uint8)
def node(name,cx,cy,rx,ry,box,dig,poly,k):
    x0,y0,x1,y1=box; im=polyface(em[y0:y1,x0:x1],cx-x0,cy-y0,rx,ry,[dig[0]-x0,dig[1]-y0,dig[2]-x0,dig[3]-y0]); full=em.copy(); full[y0:y1,x0:x1]=im
    cut,p=gcut(em,(x0+3,y0+3,x1-3,y1-3),poly,pad=3); a=np.zeros((y1-y0,x1-x0),np.uint8); py,px=p[1]-y0,p[0]-x0; h=min(cut.shape[0],a.shape[0]-py); w=min(cut.shape[1],a.shape[1]-px); a[py:py+h,px:px+w]=cut[:h,:w,3]
    core=(a>210).astype(np.uint8); rgb=cv2.inpaint(im,((core==0)&(cv2.dilate(core,np.ones((9,9),np.uint8))>0)).astype(np.uint8),3,cv2.INPAINT_TELEA)
    z=ups(name,rgb,k); A=cv2.resize(a,(z.shape[1],z.shape[0]),interpolation=cv2.INTER_CUBIC); A=np.clip((A.astype(np.float32)-40)*1.35,0,255).astype(np.uint8); o=np.dstack([z,A]); cv2.imwrite(f'/tmp/art/out/{name}.png',o); print(name,o.shape,'centre',(cx-x0)/(x1-x0),(cy-y0)/(y1-y0)); return o
def E(cx,cy,rx,ry,a0=0,a1=360,n=40): t=np.radians(np.linspace(a0,a1,n)); return [(cx+rx*np.cos(q),cy+ry*np.sin(q)) for q in t]
# outline = rim ellipse on top, carved base + stars below
done=E(521,1116,67,40,180,360)+[(590,1130),(590,1150),(574,1170),(562,1182),(545,1180),(533,1184),(509,1184),(498,1180),(480,1184),(468,1170),(452,1150),(452,1130)]
o1=node('NodeDone',521,1112,52,27,(446,1070,597,1190),(500,1092,542,1134),done,3)
lock=E(711,652,42,22,180,360)+[(754,662),(752,674),(735,686),(711,690),(687,686),(670,674),(668,662)]
o3=node('NodeLocked',711,651,31,14,(664,626,759,694),(698,638,725,666),lock,3)
cur=E(681,752,64,42,180,360)+[(746,768),(744,784),(726,798),(714,803),(681,806),(648,803),(636,798),(618,784),(616,768)]
o2=node('NodeCurrent',682,744,46,28,(608,700,755,812),(664,722,701,766),cur,3)
star=[(521,1142),(528,1155),(543,1157),(533,1168),(536,1183),(521,1177),(506,1183),(509,1168),(499,1157),(514,1155)]
s,_=gcut(em,(497,1140,545,1186),star,pad=2); z=ups('NodeStar',s[...,:3].copy(),4); A=cv2.resize(s[...,3],(z.shape[1],z.shape[0]),interpolation=cv2.INTER_CUBIC); st=np.dstack([z,A]); cv2.imwrite('/tmp/art/out/NodeStar.png',st)
g=cv2.cvtColor(st[...,:3],cv2.COLOR_BGR2GRAY).astype(np.float32); e=st.copy(); e[...,0]=np.clip(g*.52+34,0,255); e[...,1]=np.clip(g*.42+16,0,255); e[...,2]=np.clip(g*.46+22,0,255); cv2.imwrite('/tmp/art/out/NodeStarEmpty.png',e)
v=[o1,o2,o3,st,e]; r=[]
for q in v: q=cv2.resize(q,(int(q.shape[1]*300/q.shape[0]),300)); a=q[...,3:]/255.; r.append((q[...,:3]*a+np.array([110,120,60])*(1-a)).astype(np.uint8))
cv2.imwrite('/tmp/art/nd.jpg',np.hstack(r))
def clean(o,cxf,side,sig=7,gain=1.0):
    h,w=o.shape[:2]; c=int(round(w*cxf)); half=o[:,:c] if side=='L' else o[:,c:][:,::-1]; q=np.hstack([half,half[:,::-1]]); a=q[...,3].astype(np.float32)
    a=cv2.morphologyEx(a.astype(np.uint8),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(15,15))).astype(np.float32); s=cv2.GaussianBlur(a,(0,0),sig); m=np.clip((s-128)/26+.5,0,1)
    rgb=q[...,:3].copy(); core=(q[...,3]>200).astype(np.uint8); core=cv2.erode(core,np.ones((7,7),np.uint8)); miss=((core==0)&(m>0)).astype(np.uint8); sm=cv2.inpaint(rgb,miss,5,cv2.INPAINT_TELEA); k=cv2.GaussianBlur(miss.astype(np.float32),(0,0),2)[...,None]; rgb=(rgb*(1-k)+sm*k).astype(np.uint8)
    # painted contour, like the source: warm dark outline hugging the silhouette
    M=(m*255).astype(np.uint8); inner=cv2.erode(M,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(9,9))); rim=cv2.GaussianBlur(cv2.subtract(M,inner),(0,0),1.6).astype(np.float32)[...,None]/255*.62; rgb=(rgb*(1-rim)+np.array([26,38,92],np.float32)*rim).astype(np.uint8)
    out=np.dstack([rgb,M]); out=cv2.copyMakeBorder(out,6,14,6,6,cv2.BORDER_CONSTANT,value=(0,0,0,0)); return out
def gloss(o,cy,rx,ry,face=None):
    h,w=o.shape[:2]; y,x=np.mgrid[0:h,0:w].astype(np.float32); u=(x-w/2)/rx; v=(y-cy)/ry; ins=np.clip((.86-(u*u+v*v))*9,0,1); top=ins*np.clip((-.10-v)*2.2,0,1)*np.clip(1-(u*1.05)**2,0,1)*.42; spot=np.exp(-(((u+.45)/.16)**2+((v+.48)/.13)**2))*.75; glow=ins*np.exp(-((u/.62)**2+((v-.62)/.40)**2))*.34
    g=np.clip(top+spot*ins+glow,0,.9)[...,None]; f=o[...,:3].astype(np.float32); o=o.copy(); o[...,:3]=np.clip(f*(1-g)+255*g,0,255).astype(np.uint8); return o
D=gloss(clean(o1,.4967,'L'),.35*360+6,156,81); C=gloss(clean(o2,.5034,'R'),.393*336+6,138,84); K=gloss(clean(o3,.4947,'R',5),.3676*204+6,96,44)
def tidy(st):
    a=cv2.GaussianBlur(st[...,3].astype(np.float32),(0,0),4); m=np.clip((a-120)/30+.5,0,1); M=(m*255).astype(np.uint8); p=16; rgb=cv2.copyMakeBorder(st[...,:3],p,p,p,p,cv2.BORDER_REPLICATE); M=cv2.copyMakeBorder(M,p,p,p,p,cv2.BORDER_CONSTANT); O=cv2.GaussianBlur(cv2.dilate(M,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(17,17))),(0,0),1.2); k=M[...,None]/255.; return np.dstack([(rgb*k+np.array([14,32,104])*(1-k)).astype(np.uint8),O])
S1=tidy(st); S0=tidy(e); S0[...,:3]=np.where(S0[...,:3]>0,S0[...,:3],0)
for n,q in (('NodeDone',D),('NodeCurrent',C),('NodeLocked',K),('NodeStar',S1),('NodeStarEmpty',S0)): cv2.imwrite(f'/tmp/art/out/{n}.png',q); print(n,q.shape)
r=[]
for q in (D,C,K,S1,S0): q=cv2.resize(q,(int(q.shape[1]*300/q.shape[0]),300)); a=q[...,3:]/255.; r.append((q[...,:3]*a+np.array([110,120,60])*(1-a)).astype(np.uint8))
cv2.imwrite('/tmp/art/nd.jpg',np.hstack(r))
