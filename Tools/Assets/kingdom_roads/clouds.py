import sys; sys.argv=['x']; ns={}; exec(open('pieces.py').read().split("if __name__=='__main__':\n    os.makedirs('fin'")[0],ns); trim=ns['trim']; clean_edge=ns['clean_edge']; matte=ns['matte']
import cv2,numpy as np
C=cv2.imread('C4.png')
def white(i,lo=5,hi=46,fill=True):
    """how much cloud there is over white paper, and its own colour"""
    f=i.astype(np.float32); d=255-f.min(2); a=np.clip((d-lo)/(hi-lo),0,1); a=cv2.GaussianBlur(a,(0,0),1.2)
    if fill:
        # light places inside a cloud are cloud
        m=(a>.5).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(61,61))); h,w=m.shape; q=np.pad(m,2); ff=q.copy(); cv2.floodFill(ff,None,(0,0),2); inn=((ff!=2)[2:-2,2:-2]).astype(np.uint8); inn=cv2.erode(inn,np.ones((9,9))); a=np.maximum(a,cv2.GaussianBlur(inn.astype(np.float32),(0,0),5))
    A=np.maximum(a,.02)[...,None]; c=(f-(1-A)*255)/A; c=np.where(a[...,None]>.985,f,c).clip(0,255); return c.astype(np.uint8),a
def one(a,least=.05):
    k,l,st,_=cv2.connectedComponentsWithStats((a>.08).astype(np.uint8)); big=st[1:,4].max(); return a*np.isin(l,[j for j in range(1,k) if st[j,4]>=big*least])
Q=dict(CloudBank1=(22,934,327,1014,900),CloudBank2=(327,930,625,1012,900),CloudBank3=(625,932,896,1012,860),CloudBank4=(903,930,1214,1014,900),CloudBank5=(1224,932,1522,1014,900),
 CloudPuff1=(660,342,788,417,420),CloudPuff2=(787,342,912,416,420),CloudPuff3=(24,328,206,406,560),CloudCurl1=(911,342,1044,414,420),CloudCurl2=(1045,342,1161,414,380),CloudWisp1=(1162,346,1271,414,400),CloudWisp2=(1272,342,1405,414,440),CloudWisp3=(1404,346,1527,406,420),
 CloudVortex=(1194,184,1528,343,1000),CloudCastle=(834,194,1202,342,1240),CloudSwirl=(671,543,745,602,290),CloudIsle=(648,824,754,894,400),
 MistCrystal=(1062,828,1111,900,120),MistShard=(1130,838,1156,862,60),MistRing=(1003,740,1074,782,280),MistFountain=(1396,828,1516,898,460))
t=[]
for n,(x0,y0,x1,y1,W) in Q.items():
    i=C[y0*4:y1*4,x0*4:x1*4]; soft=n in('MistRing','MistFountain','CloudSwirl'); c,a=white(i,lo=4 if soft else 7,hi=90 if soft else 40,fill=not soft); 
    # a soft end at every side of the cut
    h,w=a.shape; r=14; e=np.minimum(np.minimum(np.arange(w),np.arange(w)[::-1])[None],np.minimum(np.arange(h),np.arange(h)[::-1])[:,None]); a=a*np.clip(e/r,0,1); a=one(a,.02 if n[0]=='C' else .1); p=trim(c,a,W); cv2.imwrite(f'fin/{n}.png',p)
    v=(p[...,:3]*(p[...,3:]/255.)+np.float32([70,26,40])*(1-p[...,3:]/255.)).astype(np.uint8); s=300/max(v.shape[:2]); v=cv2.resize(v,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); k=np.full((200,310,3),(70,26,40),np.uint8); v=v[:200]; k[:v.shape[0],:v.shape[1]]=v; cv2.putText(k,n,(4,195),0,.45,(255,255,255),1); t.append(k)
i=C[190*4:394*4,318*4:596*4]; cv2.imwrite('out/MistSign_src.png',i); m=matte(i); np.save('out/MistSign.npy',m); v=cv2.resize((i*m[...,None]+90*(1-m[...,None])).astype(np.uint8),(272,200)); k=np.zeros((200,310,3),np.uint8); k[:,:272]=v; t.append(k)
while len(t)%6: t.append(t[0]*0)
cv2.imwrite('/tmp/x.jpg',np.vstack([np.hstack(t[i:i+6]) for i in range(0,len(t),6)]),[1,92])
g=cv2.resize(i,None,fx=1,fy=1)
for x in range(0,g.shape[1],40): cv2.line(g,(x,0),(x,g.shape[0]),(255,255,255) if x%200 else (0,255,0),1)
for y in range(0,g.shape[0],40): cv2.line(g,(0,y),(g.shape[1],y),(255,255,255) if y%200 else (0,255,0),1)
cv2.imwrite('/tmp/y.jpg',g)
