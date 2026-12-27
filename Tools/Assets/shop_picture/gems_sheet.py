"""The eight power gems from the owner's second effects sheet and his animated rainbow gem (27 December 2026): enlarged
four times, cut along outlines drawn by eye that snap to the painted edge, soft at the rim. The Color Bomb's ball is
turned from brown to midnight violet, and six cut jewels are made for the bursts.
python3 gems_sheet.py RealESRGAN_x4plus.pth"""
import cv2,numpy as np,sys,os,glob,json
from scipy import ndimage as nd
from PIL import Image
H_=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H_); from restore import restore
ROOT=os.path.abspath(H_+'/../../..'); X=ROOT+'/SweetRealms/Assets.xcassets/'; REF=ROOT+'/Art/References/'
def put(n,i,side=620):
    ys,xs=np.where(i[...,3]>6); i=i[ys.min():ys.max()+1,xs.min():xs.max()+1].astype(np.float32); k=min(1,side/max(i.shape[:2])); i[...,:3]*=i[...,3:]/255; i=cv2.resize(i,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); i=cv2.copyMakeBorder(i,3,3,3,3,cv2.BORDER_CONSTANT); i[...,:3]/=np.maximum(i[...,3:],1)/255; i=i.round().clip(0,255).astype(np.uint8)
    f=glob.glob(X+f'*/{n}.imageset'); d=f[0] if f else X+f'PowerUps/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',i,[cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({'images':[{'idiom':'universal','filename':n+'.png'}],'info':{'author':'xcode','version':1}},open(d+'/Contents.json','w')); print(n,i.shape); return i
B=cv2.imread(REF+'effects-sheet-2.png',-1)
P=lambda s:np.float32([float(v) for v in s.split()]).reshape(-1,2)
CUT=dict(
 LightningRow=((40,55,156,100),'28 205 45 175 85 110 200 70 290 32 340 40 455 112 430 160 370 235 300 262 150 275 85 268 50 235'),
 LightningColumn=((268,40,92,118),'132 25 165 60 232 110 232 145 215 165 212 290 190 312 132 355 85 312 60 290 58 165 38 145 38 110 100 60'),
 BoosterBomb=((425,55,150,102),'28 145 95 95 125 38 325 34 375 95 445 130 380 205 340 292 135 294 85 215'),
 StarCrystal=((628,48,124,112),'195 13 240 80 370 95 375 125 310 190 328 300 310 327 195 280 85 327 70 305 88 195 28 125 35 95 150 82'),
 PrismaticSurge=((806,50,124,112),' '.join(f'{202+168*np.cos(t):.0f} {182+160*np.sin(t):.0f}' for t in np.linspace(0,2*np.pi,28)[:-1])),
 ButterflyJewel=((1165,50,158,112),'32 60 60 46 120 53 200 128 235 122 252 128 290 68 380 18 400 40 396 130 357 205 380 285 350 302 270 264 240 266 215 260 145 320 112 302 108 240 128 205 73 160 52 110'),
 HeartlightWrappedJewel=((1358,50,144,118),'220 58 290 22 370 32 418 100 408 190 343 272 220 348 98 268 36 190 25 100 73 32 150 25'))
def cut(big,poly,k=9):
    H,W=big.shape[:2]; m=np.zeros((H,W),np.uint8); cv2.fillPoly(m,[np.int32(poly)],1); mark=np.zeros((H,W),np.int32); mark[nd.binary_erosion(m>0,iterations=k)]=1; mark[~nd.binary_dilation(m>0,iterations=max(2,k-3))]=2
    ws=cv2.watershed(cv2.bilateralFilter(big,9,40,7),mark.copy()); a=nd.binary_fill_holes(ws==1); a=cv2.GaussianBlur(a.astype(np.float32),(0,0),5)>.5; a=nd.binary_erosion(a,iterations=2); return np.clip(cv2.GaussianBlur(a.astype(np.float32),(0,0),1.6)*1.15-.05,0,1)
def violet(i):
    f=i[...,:3].astype(np.float32); h=cv2.cvtColor(i[...,:3],cv2.COLOR_BGR2HSV).astype(np.float32); hue=np.minimum(np.abs(h[...,0]-6),180-np.abs(h[...,0]-6)); w=np.clip(1-(hue-9)/5,0,1)*np.maximum(np.clip((190-h[...,2])/30,0,1),np.clip((150-h[...,1])/30,0,1)*np.clip((235-h[...,2])/20,0,1)); w=cv2.GaussianBlur(w,(0,0),2)[...,None]; L=f.max(2,keepdims=True)/255; v=np.concatenate([L*265+14,L*62+4,L*150+10],2); return np.dstack([(f*(1-w)+np.clip(v,0,255)*w).astype(np.uint8),i[...,3]])
for n,((x,y,w,h),s) in CUT.items():
    i=B[y:y+h,x:x+w].astype(np.float32); a=i[...,3:]/255; rgb=(i[...,:3]*a+np.float32([74,34,46])*(1-a)).astype(np.uint8); big=restore(rgb,sys.argv[1]); al=cut(big,P(s)/min(480/w,360/h)*4,4 if n in('StarCrystal','ButterflyJewel','BoosterBomb') else 9)
    ind=nd.distance_transform_edt(al<.98,return_distances=False,return_indices=True); col=big[tuple(ind)]; o=np.dstack([col,(al*255).astype(np.uint8)])
    put(n,violet(o) if n=='PrismaticSurge' else o)
g=Image.open(REF+'rainbow-gem.gif'); g.seek(0); g=np.array(g.convert('RGBA'))[34:210,270:456]; a=nd.binary_fill_holes(g[...,3]>0); ind=nd.distance_transform_edt(~nd.binary_erosion(a,iterations=1),return_distances=False,return_indices=True); big=restore(cv2.medianBlur(g[...,2::-1][tuple(ind)].copy(),3),sys.argv[1])
al=cv2.resize(cv2.GaussianBlur(a.astype(np.float32),(0,0),1.1),(big.shape[1],big.shape[0]),interpolation=cv2.INTER_CUBIC); al=np.clip((al-.5)*3+.35,0,1); put('SwirlOrb',np.dstack([big,(al*255).astype(np.uint8)]))
v=cv2.imread(glob.glob(X+'*/LightningColumn.imageset/*.png')[0],-1); s=int(np.hypot(*v.shape[:2])); M=cv2.getRotationMatrix2D((v.shape[1]/2,v.shape[0]/2),-45,1); M[:,2]+=[(s-v.shape[1])/2,(s-v.shape[0])/2]; p=v.astype(np.float32); p[...,:3]*=p[...,3:]/255; p=cv2.warpAffine(p,M,(s,s),flags=cv2.INTER_CUBIC); p[...,:3]/=np.maximum(p[...,3:],1)/255; put('LightningGem',p.clip(0,255).astype(np.uint8))
put('RocketVertical',v)
# the row's own rocket, standing up as the effects fly it
v=cv2.imread(glob.glob(X+'*/LightningRow.imageset/*.png')[0],-1); s=int(np.hypot(*v.shape[:2])); M=cv2.getRotationMatrix2D((v.shape[1]/2,v.shape[0]/2),75,1); M[:,2]+=[(s-v.shape[1])/2,(s-v.shape[0])/2]; p=v.astype(np.float32); p[...,:3]*=p[...,3:]/255; p=cv2.warpAffine(p,M,(s,s),flags=cv2.INTER_CUBIC); p[...,:3]/=np.maximum(p[...,3:],1)/255; put('RocketRow',p.clip(0,255).astype(np.uint8))
