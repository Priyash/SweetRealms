import sys,os,cv2,glob; sys.path[:0]=['/tmp/art','/home/claude/sweetrealms/Tools/Assets/blender_kit']
from matte import put; from finish import grade,fit,sheen; import numpy as np
M='/tmp/art/gen/master/'
G=dict(MagicMallet=('PowerUps',512),SwirlOrb=('PowerUps',512),HeartlightOverdrive=('PowerUps',512),HeartlightWrappedJewel=('PowerUps',640),OverdriveEmblem=('FX',768),FXCrystalA=('FX',640),FXCrystalB=('FX',640),FXCrystalC=('FX',640),AtlasLantern=('Atlas',256),StoryHUD=('Storybook',1320),BoosterDock=('Storybook',1320),StoryDock=('Storybook',1320),StoryPanel=('Storybook',1290),StoryButtonGreen=('Storybook',1080),StoryButtonPurple=('Storybook',1080),DockMapMedallion=('Storybook',512),CurrencyCoin=('Storybook',256),CurrencyHeart=('Storybook',256),CurrencyGem=('Storybook',256),ButtonGear=('Storybook',256),StoryClose=('Storybook',256),ButtonPlus=('Storybook',192),IconHaptics=('Storybook',192),KitIconMusic=('StorybookKit',192),KitIconEffects=('StorybookKit',192),KitIconAmbience=('StorybookKit',192),KitIconHelp=('StorybookKit',192),KitMedallionSapphire=('StorybookKit',320),KitToggleOn=('StorybookKit',320),KitToggleOff=('StorybookKit',320),StoryButtonAmber=('Storybook',1080),StoryButtonTan=('Storybook',1080),StoryButtonRuby=('Storybook',1080),MenuPlay=('Storybook',256),MenuRestart=('Storybook',256),MenuGoals=('Storybook',256),MenuGear=('Storybook',256),MenuHome=('Storybook',256),MenuAccess=('Storybook',256),MenuProfile=('Storybook',320),GiftChest=('Blockers',320),NodeLock=('Atlas',192))
FULL={'StoryHUD','StoryPanel','BoosterDock','StoryDock'}   # layouts are measured on the whole canvas
for n,(g,px) in G.items():
    f=M+n+'.png'
    if not os.path.exists(f): f=f'/tmp/art/gen/rawi/{n}.png'
    if not os.path.exists(f): print('missing',n); continue
    im=grade(cv2.imread(f,-1),outline=not n.startswith('FX'),sat=1.5 if n.startswith('FXCrystal') else 1.22,contrast=.8 if n.startswith('FXCrystal') else .55)
    if n.startswith('StoryButton'): im=sheen(im)
    if n in FULL:
        p=im.astype(np.float32); p[...,:3]*=p[...,3:]/255; p=cv2.resize(p,(px,round(px*im.shape[0]/im.shape[1])),interpolation=cv2.INTER_AREA if px<im.shape[1] else cv2.INTER_CUBIC); p[...,:3]/=np.maximum(p[...,3:],1)/255; im=p.clip(0,255).astype(np.uint8)
    else: im=fit(im,px,square=n not in ('StoryButtonGreen','StoryButtonPurple','StoryButtonAmber','StoryButtonTan','StoryButtonRuby','KitToggleOn','KitToggleOff','DockMapMedallion','FXCrystalA','FXCrystalB','FXCrystalC','AtlasLantern'))
    put(g,n,im)
b=M+'BoardSurface.png'; b=b if os.path.exists(b) else '/tmp/art/gen/rawb/BoardSurface.png'; i=cv2.imread(b); i=cv2.resize(i,(1536,1536),interpolation=cv2.INTER_AREA if i.shape[0]>1536 else cv2.INTER_CUBIC).astype(np.float32)/255
i=i*.55+(i*i*(3-2*i))*.45; put('Board','BoardSurface',(i*255).clip(0,255).astype(np.uint8))
