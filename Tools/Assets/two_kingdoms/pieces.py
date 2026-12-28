exec(open('cuts.py').read().split("if __name__")[0])
import json
def P(s): v=[float(x) for x in s.replace(',',' ').split()]; return np.array(list(zip(v[::2],v[1::2])))
H=dict(
 Dragon=(1.3,P("22,285 25,255 45,245 60,215 65,165 85,195 120,165 150,120 158,130 200,78 208,85 190,145 235,128 250,115 255,125 310,62 314,70 298,130 350,118 346,135 410,130 372,155 378,170 440,165 418,195 430,210 490,238 465,250 480,280 500,275 530,235 522,150 500,110 462,82 455,65 425,75 408,106 398,85 405,55 440,32 498,25 500,42 540,45 640,28 760,18 900,24 1020,45 1120,90 1200,145 1279,215 1230,185 1150,165 1060,172 985,195 945,235 925,300 942,420 925,405 900,365 860,340 810,333 780,355 766,440 750,420 700,397 640,395 600,405 610,430 650,440 670,425 680,440 730,460 725,468 760,478 755,490 820,515 818,528 850,548 880,580 905,625 912,680 900,735 870,775 820,800 770,815 720,825 690,810 640,810 600,840 560,874 575,840 610,810 650,792 700,795 740,808 790,790 830,755 850,715 850,670 830,630 790,590 760,580 700,580 705,610 700,625 715,640 700,655 640,655 600,640 560,650 500,650 440,660 445,680 425,695 410,680 400,690 385,680 350,700 325,690 290,690 300,665 335,650 360,590 365,545 340,525 320,480 318,430 340,380 355,345 345,310 310,285 270,283 255,290 260,310 240,295 200,285 165,270 130,280 90,295 62,325 35,320")),
 SeaHorse=(1.5,P("45,300 55,282 78,285 85,292 130,262 140,240 133,215 150,182 170,180 170,165 205,155 192,125 212,100 222,110 236,55 250,52 262,90 290,85 330,42 342,90 412,88 408,148 470,145 455,195 450,215 505,245 462,265 455,290 482,345 432,345 430,355 452,390 420,400 438,420 390,430 370,420 388,480 362,480 350,495 420,480 470,480 475,520 492,560 475,590 482,610 455,662 410,640 395,650 410,660 418,690 442,725 410,728 412,745 418,790 415,840 390,872 330,882 280,876 230,850 180,805 170,770 185,730 225,715 270,725 300,740 322,745 300,700 250,685 205,640 170,625 130,590 127,565 115,530 120,490 125,470 150,420 190,385 240,360 260,332 225,330 190,315 110,330 85,355 62,340")),
 ReefManta=(1,P("15,80 60,92 110,130 160,170 205,195 260,185 320,160 355,120 365,75 350,45 318,20 360,20 420,45 460,85 510,130 570,170 630,182 680,172 730,145 775,130 775,138 730,170 685,200 620,210 570,215 520,250 480,275 445,272 380,290 310,305 240,335 182,350 220,325 260,295 268,265 250,240 205,228 160,238 112,258 128,220 115,190 80,140 50,105")),
 ReefPearl=(1.4,P('160,100 185,55 230,30 280,28 330,60 345,62 370,35 420,28 470,50 500,80 520,105 560,105 610,140 630,180 670,205 695,255 690,285 710,340 700,390 668,430 668,470 620,520 570,535 530,555 480,565 430,585 370,600 310,605 250,595 180,565 130,530 95,480 45,450 25,405 45,370 100,345 170,330 238,330 240,300 190,260 160,210 155,150')),
 ReefShip=(1,P("85,160 155,120 175,95 260,65 272,30 280,60 390,18 365,60 360,120 405,200 385,205 390,230 420,225 495,160 510,175 445,245 430,300 505,330 515,305 538,340 540,385 500,405 400,415 260,422 140,405 30,385 5,375 20,340 0,295 60,305 85,290 60,270 110,280 125,260 100,170")))
def alpha(n,i):
    if n in H:
        s,p=H[n]; a=np.zeros(i.shape[:2],np.uint8); cv2.fillPoly(a,[np.int32(p/s*16)],255,cv2.LINE_AA,4); a=cv2.GaussianBlur(a,(0,0),1.6).astype(np.float32)/255; return np.clip((a-.32)/.5,0,1)
    m=np.load(f'out/{n}.npy'); a=np.clip((m-.3)/.45,0,1); k,l,st,_=cv2.connectedComponentsWithStats((a>.1).astype(np.uint8)); b=1+np.argmax(st[1:,4])
    keep=np.isin(l,[j for j in range(1,k) if st[j,4]>st[b,4]*(.004 if 'Jelly' in n else .05)]); return a*keep
def trim(c,a,W=None):
    ys,xs=np.where(a>.05); c=c[ys.min():ys.max()+1,xs.min():xs.max()+1].astype(np.float32); a=a[ys.min():ys.max()+1,xs.min():xs.max()+1]
    if W and W<c.shape[1]:
        z=(W,int(round(c.shape[0]*W/c.shape[1]))); p=cv2.resize(c*a[...,None],z,interpolation=cv2.INTER_AREA); a=cv2.resize(a,z,interpolation=cv2.INTER_AREA); c=np.where(a[...,None]>.004,p/np.maximum(a,.004)[...,None],0)
    return np.dstack([c.clip(0,255),a*255]).round().astype(np.uint8)
R=dict(ReefShellGate=300,ReefLighthouse=None,ReefShip=None,ReefPearl=330,ReefJelly=300,ReefJellySmall=180,ReefManta=460,ReefCoral2=220,ReefCoral3=240,ReefTree=260,ReefShroom=220,ReefIsle1=360,ReefIsle2=330,EmberForge=420,EmberTower=None,EmberGate=300,EmberCrane=300,EmberLantern=110,EmberCart=220,EmberBloom=180,EmberIsle1=360,EmberIsle2=330,Dragon=None,SeaHorse=None)
if __name__=='__main__':
    os.makedirs('fin',exist_ok=True); t=[]
    for n,W in R.items():
        i=cv2.imread(f'out/{n}_src.png'); a=alpha(n,i); 
        if n=='ReefPearl': pass; 
        if n=='ReefPearl':
            # the lower shell melts into mist: take its outline by hand
            pass
        if n=='EmberForge': h_,w_=a.shape; a[int(h_*.60):int(h_*.93),int(w_*.07):int(w_*.47)]=1
        if n=='EmberIsle1': k_=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(91,91)); a=cv2.morphologyEx(a.astype(np.float32),cv2.MORPH_CLOSE,k_)
        if n in('ReefCoral2','EmberTower'): a=cv2.morphologyEx(a.astype(np.float32),cv2.MORPH_CLOSE,np.ones((25,25)))
        q=trim(clean_edge(i,a),a,W); cv2.imwrite(f'fin/{n}.png',q); s=min(230/max(q.shape[:2]),1); v=q[...,:3]*(q[...,3:]/255.)+np.float32([90,170,90])*(1-q[...,3:]/255.); v=cv2.resize(v.astype(np.uint8),None,fx=s,fy=s,interpolation=cv2.INTER_AREA); c=np.full((250,240,3),110,np.uint8); c[:v.shape[0],:v.shape[1]]=v; t.append(c)
    while len(t)%8: t.append(t[0]*0)
    cv2.imwrite('/tmp/y.jpg',np.vstack([np.hstack(t[i:i+8]) for i in range(0,len(t),8)]),[1,92])
    # the pearl for a look
    q=L['ReefPearl']; i=cv2.resize(src(q),None,fx=1.4,fy=1.4)
    for v in range((q[1]+9)//10*10,q[3],10): cv2.line(i,(int((v-q[1])*5.6),0),(int((v-q[1])*5.6),i.shape[0]),(255,255,255),1)
    for v in range((q[2]+9)//10*10,q[4],10): cv2.line(i,(0,int((v-q[2])*5.6)),(i.shape[1],int((v-q[2])*5.6)),(255,255,255),1)
    cv2.imwrite('/tmp/x.jpg',i)
