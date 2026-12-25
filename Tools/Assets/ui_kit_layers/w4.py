from w3lib import *; import pickle
from scipy.interpolate import splprep,splev
OUT='/home/claude/sweetrealms/ui-kit/public/art/'; import os; os.makedirs(OUT,exist_ok=True)
Y=pickle.load(open('kit/win.pkl','rb'))
def trace(p,smooth=1,closed=True):
    p=np.array(p,float); t,_=splprep(np.vstack([p,p[:1]]).T,s=len(p)*smooth,per=True,k=3); q=np.array(splev(np.linspace(0,1,len(p)*14),t)).T
    z=np.zeros((H,W),np.uint8); cv2.fillPoly(z,[np.round(q*16).astype(np.int32)],255,cv2.LINE_AA,4); return cv2.GaussianBlur(z.astype(np.float32)/255,(0,0),1.8)
def full(k): m,b=Y[k]; o=np.zeros((H,W),np.float32); o[b[1]:b[3],b[0]:b[2]]=m; return o
tail=trace([(400,930),(250,930),(210,938),(120,950),(60,975),(15,1015),(2,1045),(8,1062),(50,1062),(110,1072),(140,1088),(135,1105),(110,1140),(85,1200),(74,1260),(74,1310),(92,1335),(125,1346),(155,1333),(163,1312),(148,1298),(142,1284),(150,1263),(180,1245),(250,1232),(330,1235),(400,1215)],3)
star=trace([(912,133),(948,155),(1000,230),(1025,264),(1100,268),(1180,290),(1207,330),(1192,380),(1130,440),(1106,472),(1122,520),(1136,600),(1126,650),(1090,670),(1040,662),(960,636),(925,622),(890,636),(830,672),(790,677),(750,657),(737,600),(742,530),(748,490),(700,445),(650,385),(645,345),(665,310),(720,290),(805,278),(830,240),(870,163)],4)
moon=trace([(338,2280),(270,2295),(200,2330),(140,2390),(108,2450),(100,2520),(112,2562),(180,2560),(250,2540),(330,2520),(400,2510),(452,2492),(472,2462),(450,2445),(425,2430),(422,2400),(440,2375),(480,2365),(500,2368),(488,2345),(440,2320),(400,2312),(360,2325),(330,2310)],3)
def lp(img,mask,s=.4):
    q=cv2.resize(img,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); m=cv2.resize(mask,(q.shape[1],q.shape[0]),interpolation=cv2.INTER_NEAREST); o=cv2.resize(paint(q,m),(img.shape[1],img.shape[0]),interpolation=cv2.INTER_CUBIC)
    a=cv2.GaussianBlur(cv2.dilate(mask,np.ones((5,5))).astype(np.float32),(0,0),4)[...,None]; return (img*(1-a)+o*a).astype(np.uint8)
def save(name,img,m,k=1.0):
    ys,xs=np.where(m>.02); y0,y1,x0,x1=max(ys.min()-3,0),ys.max()+4,max(xs.min()-3,0),xs.max()+4; o=np.dstack([img[y0:y1,x0:x1],(m[y0:y1,x0:x1]*255).astype(np.uint8)])
    if k!=1: f=o.astype(np.float32); f[...,:3]*=f[...,3:]/255; f=cv2.resize(f,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); f[...,:3]/=np.maximum(f[...,3:]/255,1e-3); o=f.clip(0,255).astype(np.uint8)
    cv2.imwrite(OUT+name+'.png',o); print(name,o.shape,(x0,y0,x1,y1))
def colfill(img,mask,grow=5):
    # plain cloth: carry the colours above and below the lettering across it, column by column
    m=cv2.dilate(mask,np.ones((2*grow+1,7),np.uint8)); m=np.maximum(m,np.roll(m,16,0)); o=img.astype(np.float32).copy(); xs=np.where(m.any(0))[0]; T=np.zeros((len(xs),3),np.float32); B=T.copy(); Y0=[];Y1=[]
    for i,x in enumerate(xs):
        y=np.where(m[:,x])[0]; Y0.append(y[0]);Y1.append(y[-1]); T[i]=np.median(o[y[0]-7:y[0]+1,x],0); B[i]=np.median(o[y[-1]:y[-1]+8,x],0)
    bl=lambda q:cv2.GaussianBlur(cv2.medianBlur(q[None].clip(0,255).astype(np.uint8).repeat(5,0),5)[2:3].astype(np.float32),(0,0),18,borderType=cv2.BORDER_REPLICATE)[0]
    T=np.repeat(np.median(T,0)[None],len(xs),0); B=np.repeat(np.median(B,0)[None],len(xs),0); mid=(T+B)/2*1.05+3
    for i,x in enumerate(xs):
        t=np.linspace(0,1,Y1[i]-Y0[i]+1)[:,None]; o[Y0[i]:Y1[i]+1,x]=np.where(t<.5,T[i]*(1-2*t)+mid[i]*2*t,mid[i]*(2-2*t)+B[i]*(2*t-1))
    a=cv2.GaussianBlur(m.astype(np.float32),(0,0),3)[...,None]; return (img*(1-a)+o*a).clip(0,255).astype(np.uint8)
rect=lambda *r:(lambda z:(cv2.rectangle(z,r[:2],r[2:],1,-1),z)[1])(np.zeros((H,W),np.uint8))
if __name__=='__main__':
    body=full('body'); lab=np.zeros((H,W),np.uint8); cv2.fillPoly(lab,[np.array([(318,890),(480,838),(700,798),(920,784),(1140,798),(1360,830),(1580,885),(1565,1015),(1280,950),(930,922),(600,945),(335,1028)],np.int32)],1)
    rib=colfill(w,lab); tl=tail; 
    tr=cv2.flip(tail,1); ribbon=np.maximum(np.maximum(body,tl),0); rimg=rib.copy()
    half=W//2; fl=cv2.flip(rib,1); fm=cv2.flip(np.maximum(body,tl),1); # right side mirrors the clean left side
    ribbon[:,half:]=fm[:,half:]; bl=np.clip((np.arange(W)-half+30)/60,0,1)[None,:,None]; rimg=(rimg*(1-bl)+fl*bl).astype(np.uint8); save('ribbon',rimg,ribbon,.75)
    save('star',w,star); save('foxwin',w,full('fox'))
    nx=np.maximum(full('next'),moon); nimg=lp(w,rect(760,2600,1660,2790)); save('nextbar',nimg,nx,.8)
    pq=full('plaque'); z=np.zeros((H,W),np.float32); y=np.arange(H)[:,None]; pq=pq*(np.abs(0)+1); pimg=lp(w,rect(600,1900,1330,2230)); 
    cutp=np.zeros((H,W),np.uint8); cv2.fillPoly(cutp,[np.array([(290,2400),(290,1935),(420,1925),(500,1900),(560,1858),(700,1850),(1200,1850),(1310,1880),(1370,1925),(1580,1960),(1580,2400)],np.int32)],1); cv2.fillPoly(cutp,[(np.array([(40,26),(118,-6),(196,-6),(166,26)])*2.155+(288,1843)).astype(np.int32),(np.array([(440,-6),(480,-6),(560,30),(452,24)])*2.155+(288,1843)).astype(np.int32)],0); save('plaque',pimg,pq*cv2.GaussianBlur(cutp.astype(np.float32),(0,0),2),.8)
    save('crystal',w,full('cl')*(1-pq))
    hole=np.maximum.reduce([ribbon,star,full('fox'),nx,pq,full('body'),tr,tl]); hole=(hole>.05).astype(np.uint8)
    for c,r in (((480,560),250),((1390,560),250),((925,420),320),((260,1920),190),((1470,1860),240),((1600,2000),120),((130,2070),110),((900,1500),560)): cv2.circle(hole,c,r,1,-1)
    cv2.rectangle(hole,(20,2280),(1800,2990),1,-1); cv2.rectangle(hole,(0,700),(W,1370),1,-1); hole=cv2.dilate(hole,np.ones((41,41)))
    bg=lp(w,hole,.25); cv2.imwrite('kit/winbg.png',bg); cv2.imwrite('c.jpg',cv2.resize(bg,None,fx=.3,fy=.3))
