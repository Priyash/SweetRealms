"""Cuts the four combo pictures and five boosters out of the owner's effects sheet of 27 December 2026, enlarges them
four times and gives them soft edges. Also lays the board's rockets into the Lightning names.
python3 effects_sheet.py RealESRGAN_x4plus.pth rocket_horizontal.png rocket_vertical.png"""
import cv2,numpy as np,sys,glob,os,json
from scipy import ndimage as nd
H_=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H_); from restore import restore
ROOT=os.path.abspath(H_+'/../../..'); X=ROOT+'/SweetRealms/Assets.xcassets/'
def put(n,i):
    f=glob.glob(X+f'*/{n}.imageset'); d=f[0] if f else X+f'PowerUps/{n}.imageset'; os.makedirs(d,exist_ok=True)
    cv2.imwrite(f'{d}/{n}.png',i,[cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({'images':[{'idiom':'universal','filename':n+'.png'}],'info':{'author':'xcode','version':1}},open(d+'/Contents.json','w')); print(n,i.shape)
h=cv2.imread(sys.argv[2],-1); v=cv2.imread(sys.argv[3],-1); put('LightningRow',h); put('LightningColumn',v)
s=int(np.hypot(*v.shape[:2])); M=cv2.getRotationMatrix2D((v.shape[1]/2,v.shape[0]/2),-45,1); M[:,2]+=[(s-v.shape[1])/2,(s-v.shape[0])/2]; p=v.astype(np.float32); p[...,:3]*=p[...,3:]/255; g=cv2.warpAffine(p,M,(s,s),flags=cv2.INTER_CUBIC); g[...,:3]/=np.maximum(g[...,3:],1)/255; g=np.clip(g,0,255).astype(np.uint8); ys,xs=np.where(g[...,3]>8); put('LightningGem',g[ys.min():ys.max()+1,xs.min():xs.max()+1])
A=cv2.imread(ROOT+'/Art/References/effects-sheet-1.png',-1)
BOX=dict(ComboCrossBlast=(62,438,274,194),ComboColorStorm=(428,456,282,178),ComboSurge=(818,456,272,178),ComboOverdrive=(1188,438,298,194),BoosterCrate=(1165,798,122,112),BoosterShuffle=(1048,798,118,112),BoosterMeteor=(536,793,126,122),BoosterKey=(1296,788,102,126),BoosterPotion=(1406,790,120,122))
CUT=dict(ComboCrossBlast=(0,8),ComboColorStorm=(10,16),ComboSurge=(0,16),ComboOverdrive=(0,14))
for n,(x,y,w,q) in BOX.items():
    i=A[y:y+q,x:x+w].astype(np.float32); al=np.clip((i[...,3]/255-.03)/.94,0,1)
    # under clear pixels the colour of the nearest solid one, so the enlarger sees no white
    ind=nd.distance_transform_edt(al<.25,return_distances=False,return_indices=True); rgb=i[...,:3][tuple(ind)]; rgb=np.where((al>=.25)[...,None],i[...,:3],cv2.GaussianBlur(rgb,(0,0),2))
    big=restore(np.clip(rgb,0,255).astype(np.uint8),sys.argv[1]); H,W=big.shape[:2]; a=np.clip((np.clip(cv2.resize(al.astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC),0,1)-.04)/.90,0,1)
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32); e=W*(.10 if n in CUT else .035); m=np.clip(xx/e,0,1)*np.clip((W-1-xx)/e,0,1)
    if n in CUT:
        t,b=CUT[n]; m*=np.clip((yy-t*4)/(W*.025),0,1)*np.clip((H-1-b*4-yy)/(H*.10),0,1); m=m*m*(3-2*m)
        # the frame of the title above them
        if n=='ComboColorStorm': z=(yy<11*4)&(np.abs(xx-W/2)<W*.46)
        elif n=='ComboSurge': z=(yy<9*4)&(xx<W*.40)
        else: z=None
        if z is not None: m*=1-cv2.GaussianBlur(z.astype(np.float32),(0,0),5)
    elif n=='BoosterMeteor': m*=(1-cv2.GaussianBlur(((yy<8*4)&(np.abs(xx-W*.45)<W*.15)).astype(np.float32),(0,0),4))*np.clip(yy/e,0,1)
    else: m*=np.clip(yy/e,0,1)*np.clip((H-1-yy)/e,0,1)
    o=np.dstack([big[...,:3],(a*m*255).round().astype(np.uint8)]); ys,xs=np.where(o[...,3]>6); put(n,o[ys.min():ys.max()+1,xs.min():xs.max()+1])
