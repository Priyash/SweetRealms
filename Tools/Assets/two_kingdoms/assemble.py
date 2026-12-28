import cv2,numpy as np,json,os,sys
exec(open('pieces.py').read().split("def alpha")[0].split("H=dict")[0].replace("from matte import matte,clean_edge","from matte import clean_edge"))
AS='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'; F=lambda n: cv2.imread(f'fin/{n}.png',-1)
def put(folder,n,im,ext='png'):
    d=f'{AS}{folder}/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.{ext}',im,[1,90] if ext=='jpg' else [cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({'images':[{'filename':f'{n}.{ext}','idiom':'universal'}],'info':{'author':'xcode','version':1}},open(d+'/Contents.json','w'),indent=2)
rng=np.random.default_rng(5); W=1320; K=W/470
def over(im,p,x,y,w,a=1,tint=None,haze=0,flip=False):
    """p with its foot middle at x,y (px of im), w wide"""
    if flip: p=p[:,::-1]
    q=cv2.resize(p,(int(w),int(w*p.shape[0]/p.shape[1])),interpolation=cv2.INTER_AREA if w<p.shape[1] else cv2.INTER_CUBIC).astype(np.float32); c=q[...,:3]; m=q[...,3:]/255*a
    if tint is not None: c=c*(1-haze)+np.float32(tint)*haze
    h,w=q.shape[:2]; x0,y0=int(x-w/2),int(y-h); X0,Y0,X1,Y1=max(0,x0),max(0,y0),min(im.shape[1],x0+w),min(im.shape[0],y0+h); s=np.s_[Y0-y0:Y1-y0,X0-x0:X1-x0]; im[Y0:Y1,X0:X1]=im[Y0:Y1,X0:X1]*(1-m[s])+c[s]*m[s]
def grad(stops,h):
    y=np.linspace(0,1,len(stops)); t=np.linspace(0,1,h); return np.stack([np.interp(t,y,[s[i] for s in stops]) for i in range(3)],-1).astype(np.float32)
SKY=dict(Sapphire=[(92,30,14),(122,44,14),(158,62,14),(184,84,16),(196,104,30),(176,82,40),(150,64,60)],Ember=[(62,14,30),(84,20,48),(108,32,78),(130,48,116),(136,60,150),(112,46,104),(84,32,66)])
def noise(h,w,s):
    n=np.zeros((h//8,w//8),np.float32)
    for k,a in ((s,1),(s/2,.5),(s/4,.25)): q=cv2.GaussianBlur(rng.normal(0,1,n.shape).astype(np.float32),(0,0),k/8*1.6,sigmaY=k/8); n+=a*q/q.std()
    return cv2.resize(n/1.15,(w,h),interpolation=cv2.INTER_CUBIC)
for n,k in (('Sapphire','S'),('Ember','E')):
    big=cv2.imread(k+'4.png'); m=np.load(k+'m.npy'); H=int(round(big.shape[0]*W/big.shape[1])); a=cv2.resize(m,(W,H),interpolation=cv2.INTER_AREA); c=cv2.resize(big,(W,H),interpolation=cv2.INTER_AREA)
    foot=np.clip((H-np.arange(H))/150,0,1)[:,None]; foot=foot*foot*(3-2*foot); head=np.ones((H,1)); 
    if k=='E': head[:26,0]=np.linspace(0,1,26)
    a=a*foot*head; c=clean_edge(c,a if False else np.where(foot*head>.98,a,1),7); land=np.dstack([c,a*255]).round().astype(np.uint8); put('World',f'World{n}Land',land)
    z=(440,H//3); lo=cv2.resize(c,z,interpolation=cv2.INTER_AREA); hv=cv2.cvtColor(lo,cv2.COLOR_BGR2HSV).astype(int); hue,sat,val=hv[...,0],hv[...,1],hv[...,2]; q=440/470; fall=np.zeros(z[::-1],np.uint8)
    for x0,y0,x1,y1 in (dict(S=[(117,160,164,240),(243,130,266,168),(314,203,336,300),(172,288,206,350),(74,388,160,462),(354,447,416,522)],E=[(186,162,206,226),(360,160,397,246),(418,152,436,214),(312,100,344,160),(358,100,390,156),(134,94,150,146),(282,204,308,262),(62,360,102,448),(440,390,470,525),(34,306,60,368),(170,150,182,200)])[k]): cv2.rectangle(fall,(int(x0*q),int(y0*q)),(int(x1*q),int(y1*q)),1,-1)
    if k=='S': col=(hue>84)&(hue<108)&(val>188)&(sat>30); lake=((hue>88)&(hue<118)&(sat>90)).astype(np.float32); L=np.zeros(z[::-1],np.float32); L[int(338*q):int(372*q),int(110*q):int(400*q)]=1; L[int(505*q):,int(200*q):]=1; lake*=cv2.GaussianBlur(L,(0,0),12)*.42; warm=((hue<26)|(hue>150))&(val>215)&(sat>70)
    else: col=((hue<32)|(hue>172))&(val>200)&(sat>90); lake=np.zeros(z[::-1],np.float32); warm=(hue<30)&(val>225)&(sat>110)
    r=np.maximum((fall*col).astype(np.float32),lake); r=cv2.GaussianBlur(cv2.morphologyEx(r,cv2.MORPH_CLOSE,np.ones((3,3))),(0,0),1.1); b=cv2.GaussianBlur(warm.astype(np.float32),(0,0),1.6)*(.85 if k=='S' else .75)*(r<.3); g=np.zeros_like(r)
    if k=='S': g=cv2.GaussianBlur((((hue>135)|(hue<16))&(sat>80)&(val>140)).astype(np.float32),(0,0),2.5)*.8; yy=np.arange(z[1])[:,None]; g*=((yy>205*q)&(yy<470*q)); g[r>.3]=0
    M=np.dstack([b,g,r]); put('World',f'World{n}LandMotion',(M*255).clip(0,255).round().astype(np.uint8))
    sky=grad(SKY[n],768); put('World','Sky'+n,np.repeat(sky[:,None],16,1).round().astype(np.uint8))
    # what lies behind: open water with shafts of light, or a burning evening; 440 x 470 points
    fh=1410; far=np.repeat(grad([(150,58,12),(178,80,14),(200,108,26),(196,104,34),(170,80,44)] if k=='S' else [(84,22,50),(124,40,96),(140,56,140),(128,54,126),(92,36,76)],fh)[:,None],W,1); yy,xx=np.mgrid[0:fh,0:W].astype(np.float32); cl=noise(fh,W,150)
    if k=='S':
        sh=sum(w*np.exp(-(((xx-x0)-(yy)*s)/wd)**2) for x0,s,wd,w in ((250,.20,60,.8),(470,.16,34,.6),(760,.05,80,1),(980,-.02,40,.7),(1180,-.12,64,.7)))*np.clip(1-yy/1150,0,1); far+=sh[...,None]*np.float32([86,70,30])+cl[...,None]*np.float32([9,7,2]); T=(196,104,28)
        for p,x,y,w,h in (('ReefIsle1',240,1010,400,.52),('ReefShip',250,802,330,.42),('ReefIsle2',1100,900,360,.56),('ReefTree',1105,716,230,.46),('ReefShellGate',1000,1190,250,.55),('ReefIsle1',690,640,210,.68)): over(far,F(p),x,y,w,1,T,h)
        for _ in range(46): x,y,r_=rng.integers(0,W),rng.integers(60,fh-150),rng.integers(3,13); o=far.copy(); cv2.circle(o,(int(x),int(y)),int(r_),(255,235,190),2,cv2.LINE_AA); far=cv2.addWeighted(far,.55,o,.45,0)
    else:
        far+=np.clip(cl,-1.5,2)[...,None]*np.float32([18,14,26]); far+=np.clip(noise(fh,W,60)-.6,0,2)[...,None]*np.float32([40,56,90])*np.clip(1-np.abs(yy-650)/500,0,1)[...,None]; T=(118,46,110)
        for p,x,y,w,h in (('EmberIsle2',230,760,330,.44),('EmberIsle2',1130,640,250,.55),('EmberIsle2',1080,1090,360,.40),('EmberTower',1085,966,150,.34),('EmberIsle2',300,1180,300,.5)): over(far,F(p),x,y,w,1,T,h,flip=x>1000)
        for _ in range(70): x,y=rng.integers(0,W),rng.integers(60,fh-60); o=far.copy(); cv2.circle(o,(int(x),int(y)),int(rng.integers(2,6)),(90,190,255),-1,cv2.LINE_AA); far=cv2.addWeighted(far,.45,o,.55,0)
    far=far.clip(0,255).astype(np.uint8); put('World',f'World{n}Far',far,'jpg'); put('World',f'World{n}FarMotion',np.zeros((fh//3,440,3),np.uint8))
    # preview, the calm picture behind a board, and the one behind a result
    ph=int(H*1.36); pre=np.repeat(grad(SKY[n][2:],ph)[:,None],W,1); y0=max(0,ph-H-450); fw=np.clip(np.arange(fh)/300,0,1)[:,None,None]; e=min(ph,y0+fh)-y0; pre[y0:y0+e]=pre[y0:y0+e]*(1-fw[:e])+far[:e]*fw[:e]; A=a[...,None]; pre[ph-H:]=pre[ph-H:]*(1-A)+c*A; pre=pre.clip(0,255).astype(np.uint8); put('World',f'WorldPreview{n}',pre,'jpg')
    def fit(im,w,h):
        s=max(w/im.shape[1],h/im.shape[0]); j=cv2.resize(im,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); x=(j.shape[1]-w)//2; return j[-h:,x:x+w] if j.shape[0]>=h else cv2.resize(j,(w,h))
    def bokeh(im,cnt,col,s):
        for _ in range(cnt): x,y,r_=int(rng.integers(0,im.shape[1])),int(rng.integers(0,im.shape[0])),int(rng.integers(5,34)*s); o=im.copy(); cv2.circle(o,(x,y),r_,col,-1,cv2.LINE_AA); q_=rng.uniform(.06,.18); im=cv2.addWeighted(im,1-q_,o,q_,0)
        return im
    j=cv2.GaussianBlur(fit(pre,660,1434),(0,0),9).astype(np.float32); yy=np.linspace(0,1,1434)[:,None,None]; dark=np.float32([92,30,14] if k=='S' else [62,18,44]); t=.52+.10*np.cos(yy*6); j=j*(1-t)+dark*t; put('Play','Dream'+n,bokeh(j.clip(0,255).astype(np.uint8),24,(255,220,190) if k=='S' else (150,190,255),1),'jpg')
    j=cv2.GaussianBlur(fit(pre,780,1690),(0,0),24).astype(np.float32); yy,xx=np.mgrid[-1:1:1690j,-1:1:780j]; v=np.clip(1.15-.72*np.hypot(xx*.85,yy*.95),.18,1)[...,None]; j=(j*.72+dark*.28)*v; put('Game','WinBackdrop'+n,bokeh(j.clip(0,255).astype(np.uint8),40,(255,220,190) if k=='S' else (150,190,255),.7),'jpg')
rd=lambda f,n,e='png':cv2.imread(f'{AS}{f}/{n}.imageset/{n}.{e}',-1); f=lambda i:cv2.resize(i[...,:3],(int(i.shape[1]*700/i.shape[0]),700),interpolation=cv2.INTER_AREA)
cv2.imwrite('/tmp/x.jpg',np.vstack([(lambda r:cv2.copyMakeBorder(r,0,0,0,2700-r.shape[1],0) if r.shape[1]<2700 else r[:,:2700])(np.hstack([f(rd('World',f'World{n}Far','jpg')),f(rd('World',f'WorldPreview{n}','jpg')),f(rd('World',f'World{n}LandMotion')),f(rd('Play','Dream'+n,'jpg')),f(rd('Game','WinBackdrop'+n,'jpg'))])) for n in('Sapphire','Ember')]))
