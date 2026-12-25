"""Soft cut-outs from the painted sheets: upscale first, then solve transparency against the known pale backdrop."""
import cv2,numpy as np,json,os,sys
from scipy import ndimage as nd
A='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'
def load(key,w,h,k):
    p='/tmp/art/up/'+key; z=np.fromfile(p+'.out',np.uint8).reshape(h*k,w*k,3)[...,::-1].copy(); b=np.fromfile(p+'.in',np.uint8).reshape(h,w,3)[...,::-1]
    lo=cv2.resize(b,(w*k,h*k),interpolation=cv2.INTER_CUBIC); d=cv2.subtract(lo.astype(np.int16),z.astype(np.int16)).astype(np.float32); s=cv2.GaussianBlur(cv2.resize(d,(w,h),interpolation=cv2.INTER_AREA),(0,0),4)   # keep the original colour, take only the detail
    return np.clip(z+cv2.resize(s,(w*k,h*k),interpolation=cv2.INTER_LINEAR),0,255).astype(np.uint8),b
def silhouette(b,shadow=False):
    hsv=cv2.cvtColor(b,cv2.COLOR_BGR2HSV).astype(int); S,V=hsv[...,1],hsv[...,2]; bg=(S<18)&(V>226)
    if shadow: bg|=(S<44)&(V>132)&(cv2.blur(cv2.Canny(b,60,140),(3,3))<60)
    lab,n=nd.label(bg); edge=np.unique(np.r_[lab[0],lab[-1],lab[:,0],lab[:,-1]]); out=np.isin(lab,edge[edge>0]); return ~out,bg,lab
def cut(z,fg,k,box,B=250.,px=512,spark=None):
    x0,y0,x1,y1=box; m=cv2.resize(fg[y0:y1,x0:x1].astype(np.uint8)*255,((x1-x0)*k,(y1-y0)*k),interpolation=cv2.INTER_CUBIC)>127; C=z[y0*k:y1*k,x0*k:x1*k].astype(np.float32)
    n,l,st,_=cv2.connectedComponentsWithStats(m.astype(np.uint8)); big=[i for i in range(1,n) if st[i,4]>k*k*40]; m=np.isin(l,big)
    el=lambda r:cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*r+1,2*r+1)); u=m.astype(np.uint8); core=cv2.erode(u,el(int(2.2*k)))>0
    if spark: yy,xx=np.mgrid[0:m.shape[0],0:m.shape[1]]; near=np.hypot(xx-spark[0]*k,yy-spark[1]*k)<spark[2]*k; mn=C.min(2); core&=~(near&(mn>38)); u=np.where(near,1,u).astype(np.uint8)
    far=cv2.dilate(u,el(int(1.2*k)))>0
    ix=nd.distance_transform_edt(~core,return_distances=False,return_indices=True); F=cv2.blur(C,(3,3))[ix[0],ix[1]]; d=F-B; a=((C-B)*d).sum(2)/np.maximum((d*d).sum(2),400); a=np.where(core,1,np.where(far,a,0)); a=np.clip((cv2.GaussianBlur(a.astype(np.float32),(0,0),.7)-.14)/.72,0,1); a=np.where(core,1,a)
    if spark:
        lit=np.clip((236-mn)/150,0,1); g=near&~core; a=np.where(g,lit,a); warm=np.dstack([np.full_like(lit,40),150+95*(1-lit),np.full_like(lit,255)]); F=np.where(g[...,None],warm,F); hot=np.exp(-(np.hypot(xx-spark[0]*k,yy-spark[1]*k)/(spark[2]*k*.26))**2); a=np.maximum(a,np.where(near,hot,0)); C=np.where(g[...,None],warm*(1-hot[...,None])+np.float32([215,250,255])*hot[...,None],C)
    G=np.clip((C-(1-a[...,None])*B)/np.maximum(a[...,None],.25),0,255); w=np.clip(a[...,None]*1.6-.6,0,1); G=G*w+F*(1-w)
    if spark: G=np.where((near&~core)[...,None],C,G)
    ys,xs=np.where(a>.03); s=np.s_[ys.min():ys.max()+1,xs.min():xs.max()+1]; G,a=G[s],a[s]; f=px/max(a.shape)
    pre=np.dstack([G*a[...,None],a*255]).astype(np.float32); sz=(max(1,round(a.shape[1]*f)),max(1,round(a.shape[0]*f)))
    if f!=1: pre=cv2.resize(pre,sz,interpolation=cv2.INTER_AREA if f<1 else cv2.INTER_CUBIC)
    al=pre[...,3:].clip(0,255); rgb=pre[...,:3]/np.maximum(al/255,1/255); bl=cv2.GaussianBlur(rgb,(0,0),1.1); rgb=np.where(al>250,rgb*1.35-bl*.35,rgb); return np.dstack([rgb,al]).clip(0,255).astype(np.uint8)
def respark(im,z,k,box,c,r):
    """The fuse spark is light, not an object: rebuild it as colour over transparency."""
    return im
def put(group,n,im):
    import glob,shutil
    for o in glob.glob(A+f'*/{n}.imageset'):
        if os.path.basename(os.path.dirname(o))!=group: group=os.path.basename(os.path.dirname(o))
        shutil.rmtree(o)
    d=f'{A}{group}/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',im,[cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({"images":[{"filename":n+'.png',"idiom":"universal"}],"info":{"author":"xcode","version":1}},open(d+'/Contents.json','w'),indent=2); return f'{d}/{n}.png'
if __name__=='__main__':
    out=[]
    if 'pieces' in sys.argv:
        W,H,k=1269,1240,3; z,b=load('Sheet57',W,H,k); fg,bg,lab=silhouette(b)
        N=['Ruby','Sapphire','Emerald','Citrine','Amethyst','Pearl','PrismaticSurge','StarCrystal','RocketHorizontal','RocketVertical','BoosterBomb','IceBlocker','ChainBlocker','MossBlocker','HoneyBlocker','ThornBlocker']; G=['Gems']*6+['PowerUps','Specials','Specials','Specials','PowerUps']+['Blockers']*5
        X=[0,317,633,950,W]; Y=[0,322,624,912,H]; hs=nd.find_objects(lab); fg=cv2.morphologyEx(fg.astype(np.uint8),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(9,9)))>0
        for i,s in enumerate(hs):    # daylight inside the thorn ring
            if s and s[1].start>950 and s[0].start>912 and (lab[s]==i+1).sum()>30:
                t=np.s_[max(0,s[0].start-4):s[0].stop+4,max(0,s[1].start-4):s[1].stop+4]; hole=lab[t]==i+1; rim=cv2.dilate(hole.astype(np.uint8),np.ones((7,7),np.uint8))>0; hq=cv2.cvtColor(b[t],cv2.COLOR_BGR2HSV)[rim&~hole]; hue=np.median(hq[:,0])
                if 20<hue<130: fg[s]&=~(lab[s]==i+1)   # framed by vine, not by a petal
        for i,n in enumerate(N): r,c=divmod(i,4); out.append(put(G[i],n,cut(z,fg,k,(X[c],Y[r],X[c+1],Y[r+1]),spark=(882-X[2],672-Y[2],62) if n=='BoosterBomb' else None)))
    if 'icons' in sys.argv:
        W=H=1254; k=3; z,b=load('Sheet9f',W,H,k); fg,bg,lab=silhouette(b); q=1254/1092
        N=['NavShop','NavPowerUps','NavMap','NavQuests','NavCollection','NavHome','CompanionPair','NavInbox','NavRewards']; X=[0,int(385*q),int(722*q),W]; Y=[0,int(358*q),int(725*q),H]
        hsv=cv2.cvtColor(b,cv2.COLOR_BGR2HSV).astype(int); S_,V_,H_=hsv[...,1],hsv[...,2],hsv[...,0]; el=lambda r:cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*r+1,2*r+1))
        for i,n in enumerate(N):
            r,c=divmod(i,3); t=np.s_[Y[r]:Y[r+1],X[c]:X[c+1]]; f=fg[t].copy(); ys=np.where(f.any(1))[0]
            if n in ('NavPowerUps','NavMap','NavQuests','NavCollection','NavInbox','NavRewards'):
                yy=np.mgrid[0:f.shape[0],0:f.shape[1]][0]; low=yy>ys[0]+(ys[-1]-ys[0])*(.62 if n!='NavPowerUps' else .80)
                soft=((S_[t]<78)&(V_[t]>84)&low&~((H_[t]>8)&(H_[t]<30)&(S_[t]>34)))|((S_[t]<62)&(V_[t]>205)&(H_[t]>130)&(yy<ys[0]+(ys[-1]-ys[0])*.72)&(n!='NavPowerUps')); l,m=nd.label(~f|soft); edge=np.unique(np.r_[l[0],l[-1],l[:,0],l[:,-1]]); f&=~np.isin(l,edge[edge>0])
                f=cv2.morphologyEx(f.astype(np.uint8),cv2.MORPH_OPEN,el(3))>0; l,m=nd.label(f); a=np.bincount(l.ravel()); a[0]=0; f=l==a.argmax()
            else: l,m=nd.label(f); a=np.bincount(l.ravel()); a[0]=0; f=np.isin(l,np.where(a>400)[0])
            g=np.zeros_like(fg); g[t]=f; out.append(put('Companions' if n=='CompanionPair' else 'Storybook',n,cut(z,g,k,(X[c],Y[r],X[c+1],Y[r+1]),px=700 if n=='CompanionPair' else 512)))
    print(' '.join(out))
