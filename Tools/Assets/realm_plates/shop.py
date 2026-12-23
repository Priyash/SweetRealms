"""Shop treasures separated from the player's own shop board, enlarged with ESRGAN."""
import cv2,numpy as np,subprocess,json,os
im=cv2.imread('/mnt/user-data/uploads/8760366f-image.png')[...,:3]
K=4; boxes={'ShopCoinPile':(56,510,168,594),'ShopGemChest':(204,508,308,594),'ShopRoyalChest':(346,500,448,594),'ShopHeroChest':(48,256,250,446)}
A='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/Storybook/'; tiles=[]
for n,(x0,y0,x1,y1) in boxes.items():
    c=im[y0:y1,x0:x1]; h,w=c.shape[:2]; p='/tmp/art/up/'+n
    if not os.path.exists(p+'.done'):
        c[...,::-1].tofile(p+'.in'); subprocess.check_call(['node','/opt/up/up.js','esrgan-thick',str(K),p+'.in',str(w),str(h),p+'.out'],stdout=subprocess.DEVNULL); open(p+'.done','w')
    z=np.fromfile(p+'.out',np.uint8).reshape(h*K,w*K,3)[...,::-1].copy(); b=cv2.resize(c,(w*K,h*K),interpolation=cv2.INTER_CUBIC).astype(np.float32)
    z=np.clip(z+cv2.GaussianBlur(b-z,(0,0),8),0,255).astype(np.uint8)
    g=np.full((h,w),cv2.GC_PR_FGD,np.uint8)
    if n!='ShopHeroChest':
        lab=cv2.cvtColor(c,cv2.COLOR_BGR2LAB).astype(int); hsv=cv2.cvtColor(c,cv2.COLOR_BGR2HSV); bg=(hsv[...,1]<88)&(hsv[...,2]>205)
        nl,lb,st,_=cv2.connectedComponentsWithStats(bg.astype(np.uint8),connectivity=4); edge=set(np.r_[lb[0],lb[-1],lb[:,0],lb[:,-1]])-{0}
        out=np.isin(lb,list(edge)); g[out]=cv2.GC_PR_BGD; g[cv2.erode(out.astype(np.uint8),np.ones((3,3)))>0]=cv2.GC_BGD
        g[:2]=g[-2:]=0; g[:,:2]=g[:,-2:]=0
        if n=='ShopGemChest': cv2.fillPoly(g,[np.array([(29,24),(32,15),(41,14),(45,6),(51,3),(61,3),(66,7),(68,15),(71,17),(76,15),(80,18),(82,24),(88,26),(90,34),(24,36)])],1)
        if n=='ShopRoyalChest': g[:9,:42]=0; g[:9,60:]=0
    else:
        g[:]=cv2.GC_PR_BGD; g[:3]=g[-3:]=0; g[:,:2]=g[:,-2:]=0
        cv2.fillPoly(g,[np.array([(40,10),(130,6),(158,14),(150,60),(176,92),(180,160),(120,172),(85,182),(15,180),(12,140),(36,120),(32,60)])],cv2.GC_PR_FGD)
        cv2.fillPoly(g,[np.array([(55,18),(120,18),(128,90),(165,102),(168,148),(100,158),(30,170),(28,150),(60,115),(45,50)])],cv2.GC_FGD)
    G=cv2.resize(g,(w*K,h*K),interpolation=cv2.INTER_NEAREST)
    cv2.grabCut(z,G,None,np.zeros((1,65)),np.zeros((1,65)),5,cv2.GC_INIT_WITH_MASK)
    a=((G==1)|(G==3)).astype(np.uint8); a=cv2.morphologyEx(a,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8)); a=cv2.morphologyEx(a,cv2.MORPH_OPEN,np.ones((7,7),np.uint8))
    nl,lb,st,_=cv2.connectedComponentsWithStats(a); a=(lb==1+np.argmax(st[1:,4])).astype(np.uint8)
    inv=1-a; nl,lb,st,_=cv2.connectedComponentsWithStats(inv); [a.__setitem__(lb==i,1) for i in range(1,nl) if st[i,4]<900]
    a=cv2.erode(a,np.ones((3,3),np.uint8)); al=cv2.GaussianBlur(a.astype(np.float32),(0,0),1.6)
    inner=cv2.erode(a,np.ones((7,7),np.uint8)); fill=cv2.inpaint(z,((1-inner)*(cv2.dilate(a,np.ones((9,9),np.uint8)))).astype(np.uint8),5,cv2.INPAINT_TELEA); z=np.where(inner[...,None]>0,z,fill)
    ys,xs=np.where(al>.02); s=(slice(ys.min(),ys.max()+1),slice(xs.min(),xs.max()+1)); o=np.dstack([z,(al*255).astype(np.uint8)])[s]; o[o[...,3]==0]=0
    d=A+n+'.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',o,[cv2.IMWRITE_PNG_COMPRESSION,9])
    json.dump({"images":[{"filename":n+'.png',"idiom":"universal"}],"info":{"author":"xcode","version":1}},open(d+'/Contents.json','w'),indent=2)
    H=420; q=cv2.resize(o,(int(o.shape[1]*H/o.shape[0]),H),interpolation=cv2.INTER_AREA).astype(np.float32); m=q[...,3:]/255; tiles.append((q[...,:3]*m+np.float32([110,40,70])*(1-m)).astype(np.uint8)); print(n,o.shape)
cv2.imwrite('/tmp/art/shop.jpg',np.hstack(tiles))
