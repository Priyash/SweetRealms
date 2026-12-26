"""Level Complete as a clean plate, in the third panel's own places (box 1030,0,1500,545)."""
import sys; sys.path.insert(0,'/tmp/k')
from plates import *; from foxes import F
from lama import fill as lama
B=(1030,0,1504,545)
def el(k): return cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*k+1,2*k+1))
def grow(m,u): return cv2.dilate((m>.5).astype(np.uint8),el(int(u*K)))>0
def lm(p,m,box,scale=2,soft=1.2):
    """Paint what is missing from its surroundings, inside a box of the sheet, at a scale of the sheet's pixels."""
    x0,y0,x1,y1=[int(round(v*K)) for v in (box[0]-p.b[0],box[1]-p.b[1],box[2]-p.b[0],box[3]-p.b[1])]; i=p.i[y0:y1,x0:x1]; mm=m[y0:y1,x0:x1].astype(np.uint8)*255; s=scale/K
    a=cv2.resize(i,None,fx=s,fy=s,interpolation=cv2.INTER_AREA).clip(0,255).astype(np.uint8); b=(cv2.resize(mm,a.shape[1::-1],interpolation=cv2.INTER_AREA)>8).astype(np.uint8)*255
    o=cv2.resize(lama(a,b),i.shape[1::-1],interpolation=cv2.INTER_CUBIC).astype(np.float32); w=np.zeros(p.i.shape[:2],np.float32); w[y0:y1,x0:x1]=mm/255.; v=p.i.copy(); v[y0:y1,x0:x1]=o; p.blend(v,w,soft)
def rows(p,box,soft=.8,lo=0,hi=0,L=None,R=None):
    """Words on a bar: every row runs from its colour left of the words to its colour right of them."""
    x0,y0,x1,y1=box; X=lambda v:int((v-p.b[0])*K); Y=lambda v:int((v-p.b[1])*K); l=p.i[Y(y0):Y(y1),X(x0)-14:X(x0)].mean(1); r=p.i[Y(y0):Y(y1),X(x1):X(x1)+14].mean(1); n=X(x1)-X(x0); t=np.linspace(0,1,n)[None,:,None]
    v=p.i.copy(); v[Y(y0):Y(y1),X(x0):X(x1)]=l[:,None]*(1-t)+r[:,None]*t; m=np.zeros((p.h,p.w),np.float32); m[Y(y0):Y(y1),X(x0):X(x1)]=1; p.blend(v,m,soft)
def ribbon(p,ends,ytop,ybot,span,words,grow_=2.4):
    """The words come off the ribbon; its own light stays. Trims are followed column by column."""
    q=cv2.cvtColor(p.i.clip(0,255).astype(np.uint8),cv2.COLOR_BGR2HSV); g=(q[...,0]>=8)&(q[...,0]<=34)&(q[...,1]>70)&(q[...,2]>190); T,Bt=[],[]
    for x in np.arange(span[0],span[1],4):
        c=int((x-p.b[0])*K)
        for L,(a,b_),pick in ((T,ytop,-1),(Bt,ybot,0)):
            w=np.where(g[int((a-p.b[1])*K):int((b_-p.b[1])*K),c])[0]
            if len(w)>4: L.append((x,a+w[pick]/K))
    f=[]
    for L in (T,Bt):
        L=np.array(L)
        for _ in range(6): c=np.polyfit(L[:,0]-p.cx,L[:,1],4); e=np.abs(np.polyval(c,L[:,0]-p.cx)-L[:,1]); L=L[e<max(.7,np.percentile(e,88))]
        f.append(c); print('trim err',e.mean().round(2),len(L),end=' ')
    xs=np.linspace(span[0],span[1],60); top=[(x,np.polyval(f[0],x-p.cx)+1.6) for x in xs]; bot=[(x,np.polyval(f[1],x-p.cx)-1.6) for x in xs[::-1]]
    R=p.poly(top+bot); w=p.text(p.poly(words),grow_); V=(p.Y-np.polyval(f[0],p.X-p.cx))/(np.polyval(f[1],p.X-p.cx)-np.polyval(f[0],p.X-p.cx)); print('fit',p.fit(p.X,V,R,w&(R>.5),deg=7)); return f,w
if __name__=='__main__':
    p=P(B); p.cx=1268.5; dx=0
    f,w=ribbon(p,None,(105,150),(158,205),(1122,1415),[(1130,120),(1220,112),(1330,112),(1412,132),(1410,172),(1330,158),(1240,158),(1140,172)])
    # score plate
    m=(p.poly([(1234,300.5),(1306,300.5),(1306,320),(1336,324),(1336,357),(1204,357),(1204,324),(1234,320)])>.5); lm(p,m,(1183,299,1358,358.5),1,.5)
    # prizes off the tray
    m=(p.poly([(1174,374),(1196,372.2),(1240,373.2),(1256,374),(1256,441),(1174,441)])+p.poly([(1288,373.4),(1356,372.6),(1356,441),(1288,441)]))>.5; lm(p,m,(1112,374.2,1405,443),1,.5)
    rows(p,(1226,458,1394,499))
    a=cv2.imread('/tmp/m/pl/a_one.png',0)/255.; x0,y0=F['one'][:2]; fm=np.zeros((p.h,p.w)); fm[(y0)*K:(y0)*K+a.shape[0],(x0-1030)*K:(x0-1030)*K+a.shape[1]]=a
    rim=[(1100,303),(1185,306),(1200,300),(1215,295.5),(1235,292.6),(1270,291.2),(1305,292.4),(1325,295.5),(1345,301),(1360,306),(1460,303),(1460,420),(1100,420)]
    m=grow(fm,5)&~(p.poly(rim)>.5); below=p.Y<np.polyval(f[1],p.X-p.cx)+5
    m=np.where(below,grow(fm,1.6),m); lm(p,m,(1085,150,1455,300),2)
    # the first star joins the two grey ones: the third star, turned over
    c=cv2.cvtColor(p.i.clip(0,255).astype(np.uint8),cv2.COLOR_BGR2HSV); st=((c[...,1]<62)&(p.poly([(1361,24),(1372,30),(1382,56),(1408,66),(1406,80),(1388,94),(1388,118),(1374,124),(1352,111),(1332,119),(1318,112),(1324,92),(1306,74),(1308,58),(1340,56)])>.5)).astype(np.uint8)
    st=cv2.morphologyEx(cv2.morphologyEx(st,cv2.MORPH_CLOSE,el(14)),cv2.MORPH_OPEN,el(22)); st[:int(30.5*K)]=0; N,L,S_,_=cv2.connectedComponentsWithStats(st); st=(L==1+np.argmax(S_[1:,4])).astype(np.float32); print('star',[round(v/K+o,1) for v,o in zip(S_[1+np.argmax(S_[1:,4])][:2],B[:2])],S_[1+np.argmax(S_[1:,4])][2:4]/K); st=cv2.GaussianBlur(st,(0,0),2); st=np.clip((st-.5)*2.2+.5,0,1); np.save('/tmp/m/pl/star3.npy',st)
    k=1.07; M=np.float32([[-k,0,(1177.4-1030+k*(1359.2-1030))*K],[0,k,(74.6-k*73.5)*K]]); f_=cv2.warpAffine(p.i,M,(p.w,p.h),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE); sf=cv2.warpAffine(st,M,(p.w,p.h)); p.blend(f_,sf,0); np.save('/tmp/m/pl/star1.npy',sf)
    cv2.imwrite('/tmp/m/pl/win.png',p.i.clip(0,255).astype(np.uint8)); o=p.i[:470*K,:]
    q=P((20,0,490,545)); cv2.imwrite('/tmp/x.jpg',np.hstack([cv2.resize(p.i[0:380*K],None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA),cv2.resize(q.i[0:380*K],None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA)]))
