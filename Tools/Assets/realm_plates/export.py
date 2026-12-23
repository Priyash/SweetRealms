"""Write every runtime image set from the extracted artwork. Uses ESRGAN results when present."""
import cv2,numpy as np,pickle,os,json,glob,shutil
A='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'; O=pickle.load(open('/tmp/art/ui4.pkl','rb')); rows=[]
SKIP=set(open('/tmp/art/skip.txt').read().split())
def put(group,name,img=None,src=None,ext='png'):
    if name in SKIP: return
    for old in glob.glob(A+f'*/{name}.imageset'): 
        if os.path.basename(os.path.dirname(old))!=group: shutil.rmtree(old)
    d=A+f'{group}/{name}.imageset'; shutil.rmtree(d,ignore_errors=True); os.makedirs(d); f=f'{name}.{ext}'
    if src: shutil.copy(src,f'{d}/{f}'); img=cv2.imread(src,-1)
    else: cv2.imwrite(f'{d}/{f}',img,[cv2.IMWRITE_PNG_COMPRESSION,9])
    json.dump({"images":[{"filename":f,"idiom":"universal"}],"info":{"author":"xcode","version":1}},open(d+'/Contents.json','w'),indent=2); rows.append((group,name,img.shape[1],img.shape[0],os.path.getsize(f'{d}/{f}')))
def up(n,limit=1400):
    v=O[n]; p=f'/tmp/art/up/{n}'
    if os.path.exists(p+'.done'):
        k=int(open(p+'.k').read()); h,w=v.shape[:2]; z=np.fromfile(p+'.out',np.uint8).reshape(h*k,w*k,3)[...,::-1].astype(np.float32); base=cv2.resize(np.fromfile(p+'.in',np.uint8).reshape(h,w,3)[...,::-1],(w*k,h*k),interpolation=cv2.INTER_CUBIC).astype(np.float32)
        z=np.clip(z+cv2.GaussianBlur(base-z,(0,0),6),0,255).astype(np.uint8); b=cv2.GaussianBlur(z,(0,0),1.4); z=cv2.addWeighted(z,1.45,b,-.45,0); a=cv2.resize(v[...,3],(w*k,h*k),interpolation=cv2.INTER_CUBIC); v=np.dstack([z,a])
    return v
W='/tmp/art/out/'
for n in ('Emerald','Crystal','Celestial'):
    put('World',f'World{n}Far',src=W+f'World{n}Far.jpg',ext='jpg'); put('World',f'World{n}Land',src=W+f'World{n}Land.png')
    for k in ('Far','Land'): put('World',f'World{n}{k}Motion',src=W+f'World{n}{k}Motion.png')
put('Board','BoardSurface',src=W+'BoardSurface.png')
for i in (1,2,3): put('World',f'WorldCloud{i}',src=W+f'WorldCloud{i}.png')
for n in ('NodeDone','NodeCurrent','NodeLocked','NodeStar','NodeStarEmpty','NodeLock'): put('Atlas',n,src=W+n+'.png')
for n in ('FXGlow','FXSpark','FXRing','FXRays','FXSwirl','FXBeam','FXPetal','FXShard','FXWing'): put('FX',n,src=W+n+'.png')
for n in O:
    if n.startswith('Kit'): put('StorybookKit',n,up(n))
    elif n.startswith('Lens'):
        v=up(n).copy()
        if n=='LensFlowersLeft': h,w=v.shape[:2]; y,x=np.mgrid[0:h,0:w].astype(np.float32); edge=h*.10+h*.07*np.sin(x/w*7)+h*.10*(x/w); v[...,3]=(v[...,3]*np.clip((y-edge)/(h*.16),0,1)).astype(np.uint8)
        put('World',n,v)
    elif n.startswith('Nav') or n.startswith('Story') or n in('DockMapMedallion','ButtonGear','ButtonPlus','CurrencyCoin','CurrencyGem','CurrencyHeart','IconHaptics'):
        if n not in('StoryToggleOn','StoryToggleOff'): put('Storybook',n,up(n))
    elif n in('Ruby','Sapphire','Emerald','Citrine','Amethyst','Pearl'):
        v=O[n]; s=min(1,320/max(v.shape[:2])); put('Gems',n,cv2.resize(v,(round(v.shape[1]*s),round(v.shape[0]*s)),interpolation=cv2.INTER_AREA))
    elif n in('PrismaticSurge','BoosterBomb'): put('PowerUps',n,O[n])
    elif n in('HeartlightWrappedJewel','BoosterWand'): put('PowerUps',n,up(n))
    elif n in('IceBlocker','ChainBlocker','MossBlocker','HoneyBlocker','ThornBlocker'): put('Blockers',n,O[n])
    elif n in('StarCrystal','RocketHorizontal','RocketVertical'): put('Specials',n,O[n])
    elif n in('MagicMallet','SwirlOrb'): put('PowerUps',n,up(n))
    elif n.startswith('VFX'): put('FX',n,O[n])
    elif n in('CrateBlocker_',): 
        v=up(n); h,w=v.shape[:2]; m=np.zeros((h,w),np.uint8); r=int(w*.10); cv2.rectangle(m,(r,1),(w-r,h-2),255,-1); cv2.rectangle(m,(1,r),(w-2,h-r),255,-1); [cv2.circle(m,c,r-1,255,-1) for c in ((r,r),(w-r-1,r),(r,h-r-1),(w-r-1,h-r-1))]; v[...,3]=cv2.GaussianBlur(m,(0,0),.8); put('Blockers',n,v)
    elif n=='Spark': put('Companions','Spark',up(n))
for n in ('Emerald','Crystal','Celestial'):
    f=cv2.imread(W+f'World{n}Far.jpg'); l=cv2.imread(W+f'World{n}Land.png',-1); meta=pickle.load(open('/tmp/art/meta.pkl','rb'))[0][n]; k=3; top=int((meta['landTop']-meta['farTop'])*k); H=max(top+l.shape[0],f.shape[0]); c=np.zeros((H,1320,3),np.uint8); c[:f.shape[0]]=f; c[f.shape[0]:]=f[-1:].repeat(H-f.shape[0],0) if H>f.shape[0] else c[f.shape[0]:]
    a=l[...,3:]/255.; c[top:top+l.shape[0]]=(c[top:top+l.shape[0]]*(1-a)+l[...,:3]*a).astype(np.uint8); y=int(abs(meta['farTop'])*k*.75); c=c[y:c.shape[0]-(120 if n!='Emerald' else 0)]; p=f'/tmp/art/out/WorldPreview{n}.jpg'; cv2.imwrite(p,c,[1,86]); put('World',f'WorldPreview{n}',src=p,ext='jpg')
print(len(rows),sum(r[4] for r in rows)/1e6,'MB'); pickle.dump(rows,open('/tmp/art/rows.pkl','wb'))
sizes={}
for d in glob.glob(A+'*/*.imageset'):
    n=os.path.basename(d)[:-9]; f=[x for x in os.listdir(d) if not x.endswith('json')][0]; p=d+'/'+f
    if f.endswith('.svg'): sizes[n]=(256,256)
    else: im=cv2.imread(p,-1); sizes[n]=(im.shape[1],im.shape[0]) if im is not None else (64,64)
open('/opt/swiftroot/lin/sizes.txt','w').write('\n'.join(f'{k} {v[0]} {v[1]}' for k,v in sizes.items()))
