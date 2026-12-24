import cv2,numpy as np,glob,os
A='/home/claude/sweetrealms/ui-kit/public/art/'; X='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'
def w(n,i,mx=None,q=90):
    if mx and max(i.shape[:2])>mx:
        k=mx/max(i.shape[:2])
        if i.shape[2]==4: f=i.astype(np.float32); f[...,:3]*=f[...,3:]/255; f=cv2.resize(f,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); f[...,:3]/=np.maximum(f[...,3:]/255,1e-3); i=f.clip(0,255).astype(np.uint8)
        else: i=cv2.resize(i,None,fx=k,fy=k,interpolation=cv2.INTER_AREA)
    cv2.imwrite(A+n+'.webp',i,[cv2.IMWRITE_WEBP_QUALITY,q])
for f in glob.glob(A+'*.png')+glob.glob(A+'*.jpg'): w(os.path.basename(f)[:-4],cv2.imread(f,-1)); os.remove(f)
for f in glob.glob(A+'t_g*')+glob.glob(A+'s_coin.webp'): os.remove(f)
for f in glob.glob('/tmp/art/gel/*.png'): w('g_'+os.path.basename(f)[:-4],cv2.imread(f,-1))
def cat(n): return cv2.imread(sorted(glob.glob(X+f'*/{n}.imageset/{n}*.*g'))[-1],-1)
for n,o,m in (('CurrencyHeart','c_heart',220),('CurrencyCoin','c_coin',220),('CurrencyGem','c_gem',220),('NodeDone','n_done',360),('NodeCurrent','n_current',400),('NodeStar','n_star',120),('GiftChest','x',10),('BoosterBomb','bomb',360),('BoosterRockets','rockets',360),('SwirlOrb','swirl',360),('MagicMallet','mallet',360),('ShopGemChest','x',10),('AtlasLantern','lantern',420),('WinCrystals','crystals',520),('EventCalendar','calendar',420),('CompanionDragon','dragon',620),('CompanionPair','pair',560),('NavRewards','rewards',360),('NavQuests','quests',360),('PageGift','gift',360),('NavInbox','inbox',300)):
    if o!='x': w(o,cat(n),m)
for r in ('Emerald','Crystal','Celestial'): w('w_'+r.lower(),cv2.imread(f'/tmp/art/out/WorldPreview{r}.jpg'),None,84); w('f_'+r.lower(),cat(f'World{r}Far'),1320,82)
for i in (1,2,3): w(f'cloud{i}',cat(f'WorldCloud{i}'),700,80)
for n,s in (('KBloomL','LensBlossomLeft'),('KBloomR','LensBlossomRight')):
    a=cat(s); h,W=a.shape[:2]; c=np.fromfile(f'/tmp/art/up/{n}.out',np.uint8).reshape(h*4,W*4,3)[...,::-1]; al=cv2.GaussianBlur(cv2.resize(a[...,3],(W*4,h*4),interpolation=cv2.INTER_CUBIC),(0,0),1.5).astype(np.float32); al=np.clip((al-128)*1.9+128,0,255).astype(np.uint8); w('bloom'+n[-1].lower(),np.dstack([c,al]))
os.system(f'du -sh {A}; ls -S {A} | head -8; ls {A} | wc -l; ls /tmp/art/out | head -30')
