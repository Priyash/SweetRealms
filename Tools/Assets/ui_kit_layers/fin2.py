import cv2,numpy as np,glob,json
A='/home/claude/sweetrealms/ui-kit/public/art/'; X='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'
rows=[]
for n in ('Ruby','Sapphire','Emerald','Citrine','Amethyst','Pearl','Coin'):
    r=[]
    for i in range(20):
        f=glob.glob(X+f'Treasure.spriteatlas/Turn{n}{i:02d}.imageset/*.png')[0]; im=cv2.imread(f,-1).astype(np.float32); im[...,:3]*=im[...,3:]/255; im=cv2.resize(im,(104,104),interpolation=cv2.INTER_AREA); im[...,:3]/=np.maximum(im[...,3:]/255,1e-3); r.append(im.clip(0,255).astype(np.uint8))
    rows.append(np.hstack(r))
cv2.imwrite(A+'turn.webp',np.vstack(rows),[cv2.IMWRITE_WEBP_QUALITY,90])
for r in ('Emerald','Crystal','Celestial'): i=cv2.imread(glob.glob(X+f'World/World{r}Land.imageset/*.png')[-1],-1); print(r,i.shape); cv2.imwrite(A+f'l_{r.lower()}.webp',i,[cv2.IMWRITE_WEBP_QUALITY,84])
for r in ('Emerald','Crystal','Celestial'): i=cv2.imread(A+f'f_{r.lower()}.webp',-1); print('far',i.shape)
f=np.load('/tmp/art/kit/foxa.npy'); ys,xs=np.where(f>.02); print('foxwiz box',xs.min()-3 if xs.min()>3 else 0,ys.min()-3,xs.max()+4,ys.max()+4)
for n in ('foxwiz','foxwin','hud','logo','playplate','nextbar','plaque','ribbon','star','p_coll_top','p_ev_top','p_shop_top','p_bot','p_shop_bot','n_done','n_current','n_lock','homebg','winbg','n_shop'): print(n,cv2.imread(A+n+'.webp',-1).shape[1::-1],end=' ')
