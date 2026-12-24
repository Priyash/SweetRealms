import sys; sys.argv=['x']
from w4 import *
f=lambda n,h:np.fromfile(f'up/{n}.out',np.uint8).reshape(-1,h*4,3)[...,::-1].copy()
C,E,S,HU,BO,K=f('PColl',210),f('PEvent',212),f('PShop',206),f('PHud',566),f('PBoost',566),cv2.imread('kit/KHome.png')
def ic(name,img,box,only=1,k=1.0,poly=None,grow=0,lo=.10,hi=.84):
    x0,y0,x1,y1=box; c=img[max(y0,0):y1,max(x0,0):x1]; m=np.clip((alpha(c).clip(0,1)-lo)/(hi-lo),0,1)
    if poly is not None: z=np.zeros(m.shape,np.uint8); cv2.fillPoly(z,[np.array(poly,np.int32)],255); m=np.maximum(m,cv2.GaussianBlur(z.astype(np.float32)/255,(0,0),2))
    save(name,c,big(m,only),k); return m
def disc(name,img,cx,cy,rx,ry=None,k=1.0):
    ry=ry or rx; z=np.zeros(img.shape[:2],np.uint8); cv2.ellipse(z,((cx,cy),(2*rx,2*ry),0),255,-1,cv2.LINE_AA); save(name,img,cv2.GaussianBlur(z.astype(np.float32)/255,(0,0),1.5),k)
if __name__=='__main__':
    for n,b in dict(i_bloom=(72,392,296,602),i_crystals=(326,392,520,600),i_elixir=(560,388,744,596),i_artifact=(78,758,298,952),i_butterfly=(316,752,526,950),i_crown=(552,756,758,942)).items(): ic(n,C,b)
    disc('close',C,739,239,58)
    ic('i_gift',E,(618,440,768,606)); 
    for n,b in dict(s_chest=(24,548,346,884),s_coins=(30,930,240,1078),s_tray=(276,926,492,1080),s_royal=(536,930,736,1076),t_gift=(48,344,168,436),t_coins=(218,340,346,430),t_gem=(408,336,534,430),t_heart=(600,336,722,430),s_coin=(368,682,454,764)).items(): ic(n,S,b)
    ic('playplate',K,(196,1096,1016,1420)); 
    for n,b in dict(n_shop=(40,1400,320,1570),n_atlas=(330,1400,620,1570),n_events=(620,1395,880,1570),n_coll=(890,1395,1170,1570)).items(): ic(n,K,b)
    for n,c in dict(b_gear=(178,278,186),b_hammer=(638,270,230),b_hand=(1078,276,224),b_prism=(1508,276,212),b_rocket=(1950,276,224)).items(): disc(n,BO,*c)
    m=np.clip((alpha(HU).clip(0,1)-.1)/.7,0,1); np.save('kit/huda.npy',m)
    for n,i in (('coll',C),('event',E),('shop',S)): np.save(f'kit/p_{n}.npy',alpha(i).clip(0,1))
    t=[]
    for n in sorted(os.listdir(OUT)):
        i=cv2.imread(OUT+n,-1)
        if i is None or i.ndim<3 or i.shape[2]<4: continue
        a=i[...,3:]/255.; v=(i[...,:3]*a+np.array((90,200,110))*(1-a)).astype(np.uint8); s=min(220/v.shape[1],200/v.shape[0]); v=cv2.resize(v,None,fx=s,fy=s,interpolation=3); q=np.zeros((225,226,3),np.uint8); q[:v.shape[0],:v.shape[1]]=v; cv2.putText(q,n[:-4],(4,220),0,.5,(255,255,255),1); t.append(q)
    while len(t)%8: t.append(t[0]*0)
    A=np.vstack([np.hstack(t[i:i+8]) for i in range(0,len(t),8)]); 
    def v3(i,m,h=600): a=np.clip(m,0,1)[...,None]; o=(i*a+np.array((90,200,110))*(1-a)).astype(np.uint8); return cv2.resize(o,(int(o.shape[1]*h/o.shape[0]),h))
    B=np.hstack([v3(C,np.load('kit/p_coll.npy')),v3(E,np.load('kit/p_event.npy')),v3(S,np.load('kit/p_shop.npy'))]); D=v3(HU,m,300); 
    W=max(A.shape[1],B.shape[1],D.shape[1]); pad=lambda i:np.hstack([i,np.zeros((i.shape[0],W-i.shape[1],3),np.uint8)]); cv2.imwrite('c.jpg',np.vstack([pad(A),pad(B),pad(D)]))
