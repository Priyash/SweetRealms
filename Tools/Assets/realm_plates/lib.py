import sys; sys.path.insert(0,'/tmp/art'); from inp import *
exec(open('/tmp/art/cut.py').read().split("R={}")[0]); import pickle,subprocess,os
s=cv2.imread(U+'57d1c727-image.png'); H,W=s.shape[:2]; print(s.shape); O=pickle.load(open('/tmp/art/ui3.pkl','rb'))
N=['Ruby','Sapphire','Emerald','Citrine','Amethyst','Pearl','PrismaticSurge','StarCrystal','RocketHorizontal','RocketVertical','BoosterBomb','IceBlocker','ChainBlocker','MossBlocker','HoneyBlocker','ThornBlocker']
X=[0,317,633,950,W]; Y=[0,319,624,912,H]
hsv=cv2.cvtColor(s,cv2.COLOR_BGR2HSV); bg=((hsv[...,1]<16)&(hsv[...,2]>228)).astype(np.uint8)*255
p=cv2.copyMakeBorder(bg,1,1,1,1,cv2.BORDER_CONSTANT,value=255); q=np.zeros((H+4,W+4),np.uint8); cv2.floodFill(p,q,(0,0),128); fg=np.where(p[1:-1,1:-1]==128,0,255).astype(np.uint8)
# enclosed background (inside the thorn ring)
holes=((bg>0)&(fg>0)).astype(np.uint8); n,lab,st,_=cv2.connectedComponentsWithStats(holes)
for i in range(1,n):
    cx,cy=st[i,0]+st[i,2]/2,st[i,1]+st[i,3]/2
    if st[i,4]>140 and cx>950 and cy>912: fg[lab==i]=0
fg=cv2.morphologyEx(fg,cv2.MORPH_OPEN,np.ones((3,3),np.uint8)); n,lab,st,cen=cv2.connectedComponentsWithStats(fg)
prev=[]
for i,name in enumerate(N):
    r,c=divmod(i,4); m=np.zeros((H,W),np.uint8)
    for j in range(1,n):
        if st[j,4]>60 and X[c]<=cen[j][0]<X[c+1] and Y[r]<=cen[j][1]<Y[r+1]: m[lab==j]=255
    ys,xs=np.where(m>0); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1; a=cv2.GaussianBlur(cv2.erode(m,np.ones((3,3),np.uint8)),(0,0),.8)[y0:y1,x0:x1]; rgb=s[y0:y1,x0:x1]; core=(a>235).astype(np.uint8); rgb=cv2.inpaint(rgb,((core==0)&(a>0)).astype(np.uint8),2,cv2.INPAINT_TELEA); O[name]=np.dstack([rgb,a])
    z=cv2.resize(O[name],(150,150)); k=z[...,3:]/255.; prev.append((z[...,:3]*k+np.array([90,40,60])*(1-k)).astype(np.uint8))
L=cv2.imread(U+'27212d64-image.png')
def key(x0,y0,x1,y1,floor=None):
    """Turn a painted effect on dark glass into light that can be added over the board."""
    t=L[y0:y1,x0:x1].astype(np.float32); h,w=t.shape[:2]; edge=np.concatenate([t[3:9].reshape(-1,3),t[-9:-3].reshape(-1,3),t[:,3:9].reshape(-1,3),t[:,-9:-3].reshape(-1,3)]); b=np.percentile(edge,60,axis=0); y,x=np.mgrid[0:h,0:w].astype(np.float32); u,v=np.abs(x/(w-1)*2-1),np.abs(y/(h-1)*2-1); vig=np.clip((1-u)*5,0,1)*np.clip((1-v)*5,0,1)
    k=np.clip(((t-b*1.15)/(255-b)).max(2),0,1)*vig; return np.clip(t*k[...,None]**.85,0,255).astype(np.uint8)
E={'VFXBurst':(832,570,942,692),'VFXPillar':(957,570,1049,692),'VFXRibbon':(1064,570,1158,692),'VFXVortex':(1173,570,1273,692),'VFXBloom':(1290,570,1392,692),'VFXButterfly':(1408,570,1508,692)}
os.makedirs('/tmp/art/up',exist_ok=True)
for n_,bx in E.items():
    d=key(*bx); h,w=d.shape[:2]; pth=f'/tmp/art/up/{n_}'; d[...,::-1].tofile(pth+'.in')
    if True: subprocess.check_call(['node','/opt/up/up.js','esrgan-thick','4',pth+'.in',str(w),str(h),pth+'.out'],stdout=subprocess.DEVNULL)
    z=np.fromfile(pth+'.out',np.uint8).reshape(h*4,w*4,3)[...,::-1].astype(np.float32); z=np.maximum(z-10,0)*1.05; al=np.clip(z.max(2),0,255); rgb=np.where(al[...,None]>2,z/np.maximum(al[...,None],1)*255,255); O[n_]=np.dstack([np.clip(rgb,0,255),al]).astype(np.uint8); prev.append(cv2.resize(np.clip(z,0,255).astype(np.uint8),(150,150)))
for n_,r,pl in (('MagicMallet',(832,406,928,508),None),('SwirlOrb',(1374,226,1500,348),None),('LightButterfly',(1278,398,1408,502),None)):
    O[n_]=gcut(L,r,pl,pad=3,minA=60)[0]; z=cv2.resize(O[n_],(150,150)); k=z[...,3:]/255.; prev.append((z[...,:3]*k+np.array([60,130,70])*(1-k)).astype(np.uint8))
pickle.dump(O,open('/tmp/art/ui4.pkl','wb')); prev+= [np.zeros((150,150,3),np.uint8)]*((9-len(prev)%9)%9); cv2.imwrite('/tmp/art/s9.jpg',np.vstack([np.hstack(prev[i:i+9]) for i in range(0,len(prev),9)]))
