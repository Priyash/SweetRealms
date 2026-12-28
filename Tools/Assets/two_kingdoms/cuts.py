import sys,cv2,numpy as np; sys.path.insert(0,'/tmp/cut'); from matte import matte,clean_edge
import os; os.makedirs('out',exist_ok=True)
B0=cv2.imread('B0.png'); B1=cv2.imread('B1.png'); A4=cv2.imread('A4.png')
L=dict(ReefShellGate=('B',207,414,308,502),ReefLighthouse=('B',320,390,414,503),ReefShip=('B',424,398,562,504),ReefRuin=('B',658,402,756,502),ReefPearl=('A',802,478,934,588),
 ReefJelly=('A',126,316,234,446),ReefJellySmall=('A',280,388,334,444),ReefManta=('A',690,384,884,474),ReefCoral1=('B',28,664,128,727),ReefCoral2=('B',140,672,220,727),ReefCoral3=('B',226,668,312,727),ReefTree=('B',320,652,414,727),ReefShroom=('B',494,654,574,727),ReefIsle1=('B',30,762,150,834),ReefIsle2=('B',438,758,548,828),
 EmberForge=('B',960,408,1110,504),EmberTower=('B',1112,396,1188,503),EmberGate=('B',1190,408,1304,503),EmberCrane=('B',1304,412,1402,503),EmberCrystal=('B',1408,402,1522,503),EmberLantern=('B',1230,650,1276,712),EmberCart=('B',1332,664,1402,727),EmberBloom=('B',878,672,942,727),EmberIsle1=('B',782,760,912,836),EmberIsle2=('B',1188,756,1284,834),
 SeaHorse=('B',672,206,762,374),Dragon=('A',704,72,950,240),SignSapphire=('B',12,140,278,338),SignEmber=('B',788,4,1014,170))
def src(q,p=0):
    k,x0,y0,x1,y1=q
    if k=='A': I=A4; y0-=64; y1-=64
    elif y0<384: I=B0
    else: I=B1; y0-=384; y1-=384
    return I[max(0,(y0-p)*4):(y1+p)*4,max(0,(x0-p)*4):(x1+p)*4]
if __name__=='__main__':
    t=[]
    for n,q in L.items():
        i=src(q); m=matte(i); np.save(f'out/{n}.npy',m); cv2.imwrite(f'out/{n}_src.png',i); a=np.clip((m-.25)/.5,0,1)[...,None]; v=(i*a+np.float32([150,160,150])*(1-a)).astype(np.uint8); s=230/max(v.shape[:2]); v=cv2.resize(v,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); c=np.full((250,240,3),150,np.uint8); c[:v.shape[0],:v.shape[1]]=v; cv2.putText(c,n,(4,244),0,.5,(0,0,0),1); t.append(c)
    while len(t)%8: t.append(t[0]*0)
    cv2.imwrite('/tmp/y.jpg',np.vstack([np.hstack(t[i:i+8]) for i in range(0,len(t),8)]),[1,92])
