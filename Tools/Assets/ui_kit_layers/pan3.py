from pan2 import *
import pickle
C,E,S=pickle.load(open('kit/panels.pkl','rb'))
def solid(img,box,pad=4):
    """parchment with nothing on it: blend between the clean columns either side"""
    x0,y0,x1,y1=box; o=img.astype(np.float32); L=cv2.blur(np.median(o[y0:y1,x0-pad-4:x0-pad],1)[:,None],(1,41)); R=cv2.blur(np.median(o[y0:y1,x1+pad:x1+pad+4],1)[:,None],(1,41)); t=np.linspace(0,1,x1-x0)[None,:,None]
    f0=L*(1-t)+R*t+5*np.sin(np.pi*t)+np.random.default_rng(1).normal(0,1.5,(y1-y0,x1-x0,1)); z=np.zeros(img.shape[:2],np.float32); z[y0:y1,x0:x1]=1; z=cv2.GaussianBlur(z,(0,0),4)[...,None]; o2=o.copy(); o2[y0:y1,x0:x1]=f0; return (o*(1-z)+o2*z).clip(0,255).astype(np.uint8)
def cream(img): p=img[::3,::3].reshape(-1,3).astype(int); k=(p[:,2]>225)&(p[:,1]>180)&(p[:,1]<232)&(p[:,0]>135)&(p[:,0]<205); return np.median(p[k],0)
def flat(img,shape,top,bot=None,feather=7):
    z=np.zeros(img.shape[:2],np.uint8); cv2.fillPoly(z,[np.array(shape,np.int32)],1); ys=np.where(z.any(1))[0]; y0,y1=ys[0],ys[-1]; bot=top if bot is None else bot
    t=np.clip((np.arange(img.shape[0])-y0)/(y1-y0),0,1)[:,None,None]; f0=np.array(top)*(1-t)+np.array(bot)*t+np.random.default_rng(2).normal(0,1.3,(img.shape[0],img.shape[1],1)); a=cv2.GaussianBlur(z.astype(np.float32),(0,0),feather)[...,None]; return (img*(1-a)+f0*a).clip(0,255).astype(np.uint8)
def purple(img,shape):
    z=np.zeros(img.shape[:2],np.uint8); cv2.fillPoly(z,[np.array(shape,np.int32)],1); p=img[z>0].astype(int); k=(p[:,2]>90)&(p[:,0]>100)&(p[:,1]<85)&(p[:,0]>p[:,1]+60); p=p[k]; v=p.sum(1); o=np.argsort(v); return p[o[int(len(o)*.55):int(len(o)*.95)]].mean(0),p[o[int(len(o)*.30):int(len(o)*.6)]].mean(0)
box=lambda x0,y0,x1,y1:[(x0,y0),(x1,y0),(x1,y1),(x0,y1)]
def topkey(img,y1): g=cv2.GaussianBlur(img,(0,0),1.3).max(-1).astype(np.float32); a=np.clip((g-84)/66,0,1); return a
def panel(name,img,ribbon,top,bot,inner,wall,extra=None,grow=5):
    W0=img.shape[1]; o=flat(img,ribbon,*purple(img,ribbon),5); cr=cream(img); o=flat(o,box(*inner),cr,None,5) if inner else o
    a=topkey(o,top); x0,x1,ys=wall; b=np.zeros_like(a); cv2.rectangle(b,(x0,ys),(x1,1300),1,-1); 
    for p in (extra or []): cv2.fillPoly(b,[np.array(p,np.int32)],1)
    out=np.maximum(a,cv2.GaussianBlur(b,(0,0),1.6)); out[:10]=0; out[:,:7]=0
    z0=(out>.4).astype(np.uint8); n,l,st,_=cv2.connectedComponentsWithStats(1-z0)
    for i in range(1,n):
        if st[i,4]<500: out[l==i]=1
    return o,out
def raw(name,img,m): cv2.imwrite(OUT+name+'.png',np.dstack([img,(np.clip(m,0,1)*255).astype(np.uint8)]))
if __name__=='__main__':
    # collections
    o,a=panel('coll',C,[(216,196),(330,186),(420,183),(510,186),(622,200),(616,284),(520,270),(420,267),(330,270),(228,284)],360,1040,(62,352,772,1130),(38,798,330),[[(60,330),(60,260),(110,232),(730,232),(780,270),(790,340)]])
    g=topkey(o,0); cv2.rectangle(cu:=np.zeros(a.shape,np.uint8),(38,0),(798,1150),1,-1); cv2.fillPoly(cu,[np.array([(46,1140),(60,1178),(200,1196),(300,1212),(385,1200),(425,1250),(466,1200),(560,1212),(660,1196),(785,1178),(796,1140)],np.int32)],1); a[1035:]=np.maximum(np.clip(g[1035:]*1.0,0,1),cv2.GaussianBlur(cu.astype(np.float32),(0,0),1.2)[1035:]); a[1254:]=0; a[:,:12]=0; a[:, 806:]=0; a[345:1020,:33]*=0; a[345:1020,803:]=0
    np.save('kit/ca.npy',a); raw('p_coll_top',o[:372,:820],a[:372,:820]); raw('p_bot',o[1035:1262,:820],a[1035:1262,:820]); mid=np.median(o[690:760,:820],0)[None].repeat(8,0).astype(np.uint8); mid[:,64:770]=cream(C); ma=np.median(a[690:760,:820],0)[None].repeat(8,0); cv2.imwrite(OUT+'p_mid.png',np.dstack([mid,(ma*255).astype(np.uint8)]))
    x=844-844
    o,a=panel('ev',E,[(262,190),(400,184),(520,185),(580,193),(574,276),(430,266),(272,276)],360,1100,None,(30,798,330),[[(50,330),(50,262),(100,232),(730,232),(780,270),(790,340)]]); o=flat(o,box(66,350,770,420),cream(E),None,4) ; a[:, 812:]=0; raw('p_ev_top',o[:372,:820],a[:372,:820])
    o,a=panel('shop',S,[(222,186),(330,174),(400,172),(470,174),(570,186),(562,268),(400,258),(232,268)],330,1210,None,(2,768,240),None); a[330:,772:]=0; a[:, 794:]=0; raw('p_shop_top',o[:332,:796],a[:332,:796]); mid=np.median(o[496:508,:796],0)[None].repeat(8,0).astype(np.uint8); mid[:,26:744]=np.median(mid[0,26:744],0); ma=np.zeros((8,796),np.float32); ma[:,2:770]=1; cv2.imwrite(OUT+'p_shop_mid.png',np.dstack([mid,(ma*255).astype(np.uint8)])); b=np.zeros(o.shape[:2],np.float32); cv2.rectangle(b,(2,1100),(769,1180),1,-1); r=cv2.ellipse(np.zeros(o.shape[:2],np.uint8),(42,1200),(40,40),0,0,360,1,-1); cv2.ellipse(r,(729,1200),(40,40),0,0,360,1,-1); cv2.rectangle(r,(42,1150),(729,1240),1,-1); cv2.rectangle(r,(2,1100),(769,1200),1,-1); raw('p_shop_bot',o[1214:1244,:796],cv2.GaussianBlur(r.astype(np.float32),(0,0),1)[1214:1244,:796])
    # level bar: clean parchment and plate
    q=1.509; P=lambda *r:tuple(int(v*q) for v in r); cr=cream(HU); h=flat(HU,box(*P(455,140,1130,375)),cr*1.03,cr*.98,9); h=flat(h,box(*P(1238,88,1432,322)),cr*1.03,cr*.98,9); pb=[P(520,2),P(1005,2),P(1022,50),P(985,104),P(550,104),P(500,50)]; h=flat(h,pb,*purple(HU,pb),6)
    a=np.load('kit/huda.npy'); z=np.zeros(a.shape,np.uint8)
    for r in (P(430,120,1170,385),P(1225,120,1440,330),P(520,15,1010,100)): cv2.rectangle(z,r[:2],r[2:],1,-1)
    cv2.circle(z,P(213,250),int(180*q),1,-1); cv2.rectangle(z,P(1040,78),P(1162,380),1,-1); cv2.rectangle(z,P(425,90),P(480,380),1,-1); cv2.ellipse(z,P(1333,118),P(112,70),0,0,360,1,-1); cv2.rectangle(z,P(520,8),P(1005,100),1,-1); a=np.maximum(a,cv2.GaussianBlur(z.astype(np.float32),(0,0),2)); kl=np.zeros(a.shape,np.uint8); cv2.fillPoly(kl,[np.array([P(*v) for v in ((0,0),(272,0),(262,45),(235,62),(150,72),(105,98),(62,88),(40,92),(20,120),(0,200))],np.int32)],1); a*=1-cv2.GaussianBlur(kl.astype(np.float32),(0,0),3); save('hud',h,big(a),.75)
    tr=cv2.imread(OUT+'ev_treasure.jpg').astype(np.float32); H0,W0=tr.shape[:2]; sky=np.repeat(cv2.blur(tr[:,300:640],(301,25))[:,170:171],W0,1); g=np.linspace(-1,1,W0)[None,:,None]; sky=sky*(1+.05*np.cos(g*3))
    for n,(y0,y1),tone in (('ev_blossom',(396,616),(.96,.70,.92)),('ev_crystal',(666,882),(1.0,.66,.66)),('ev_treasure',(926,1152),(.98,.72,.90))):
        c=E[y0:y1,78:756].astype(np.float32); s=cv2.resize(sky,(c.shape[1],c.shape[0]))*np.array(tone); t=np.clip((np.arange(c.shape[1])-(140 if n!='ev_crystal' else 172))/34,0,1)[None,:,None]; m=c*(1-t)+s*t; opaque(n,m.clip(0,255).astype(np.uint8))
    At=cv2.imread('kit/PAtlas.png'); ic('i_chest',At,(112,640,392,900),poly=[(20,104),(36,72),(66,46),(230,44),(258,82),(267,160),(248,220),(116,240),(30,204)]); ic('n_lock',At,(190,376,430,556))
    logo=np.load('kit/logoa.npy'); save('logo',K,logo); save('foxwiz',K,np.load('kit/foxa.npy'))
    hb=cv2.imread('kit/homebg.png'); wb=cv2.imread('kit/winbg.png'); opaque('homebg',hb,1,90); opaque('winbg',cv2.resize(wb,(1000,int(1000*wb.shape[0]/wb.shape[1])),interpolation=cv2.INTER_AREA),1,90)
    q=np.full((1500,2000,3),(70,45,60),np.uint8)
    def put(n,x,y,k,hh=None):
        i=cv2.imread(OUT+n,-1); i=np.dstack([i,np.full(i.shape[:2],255,np.uint8)]) if i.shape[2]==3 else i; i=cv2.resize(i,(int(i.shape[1]*k),hh or int(i.shape[0]*k)),interpolation=3); aa=i[...,3:]/255.; h,w=i.shape[:2]; q[y:y+h,x:x+w]=q[y:y+h,x:x+w]*(1-aa)+i[...,:3]*aa
    put('p_coll_top.png',0,0,.75);put('p_mid.png',0,279,.75,140);put('p_bot.png',0,419,.75); put('p_ev_top.png',640,0,.75);put('p_shop_top.png',1280,0,.75);put('p_shop_mid.png',1280,249,.75,100);put('p_shop_bot.png',1280,349,.75)
    put('hud.png',0,640,.8); put('ev_blossom.jpg',1380,420,.8);put('ev_crystal.jpg',1380,620,.8);put('ev_treasure.jpg',1380,820,.8);put('i_chest.png',700,420,1);put('n_lock.png',1000,420,1); put('foxwiz.png',0,1000,.55);put('logo.png',600,1000,.6); cv2.imwrite('c.jpg',q)
