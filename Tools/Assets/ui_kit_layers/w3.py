from cut import *; from lama import paint
w=cv2.imread('kit/KWin.png'); H,W=w.shape[:2]
def big(m,only=1):
    b=(m>.5).astype(np.uint8); n,l,st,_=cv2.connectedComponentsWithStats(b); o=np.argsort(-st[1:,4])[:only]+1; return m*cv2.GaussianBlur(cv2.dilate(np.isin(l,o).astype(np.uint8),np.ones((9,9))).astype(np.float32),(0,0),2)
def cutf(box,adds=(),only=1,kill=()):
    x0,y0,x1,y1=box; m=alpha(w[y0:y1,x0:x1]).clip(0,1); m=np.clip((m-.12)/.74,0,1)
    for p in adds: z=np.zeros(m.shape,np.uint8); cv2.fillPoly(z,[np.array(p,np.int32)],255); m=np.maximum(m,cv2.GaussianBlur(z.astype(np.float32)/255,(0,0),3))
    for p in kill: z=np.zeros(m.shape,np.uint8); cv2.fillPoly(z,[np.array(p,np.int32)],255); m=m*(1-cv2.GaussianBlur(z.astype(np.float32)/255,(0,0),3))
    return big(m,only),box
Y={}
Y['fox']=cutf((280,1090,1480,1850),adds=[[(852,585),(900,565),(965,525),(1000,572),(1010,580),(940,640),(885,695),(865,680)],[(970,510),(985,460),(1015,440),(1070,460),(1080,520),(1010,560)],[(60,640),(140,600),(260,600),(400,690),(410,740),(130,740)],[(480,700),(620,600),(860,640),(870,755),(470,755)]])
Y['body']=cutf((0,660,1824,1380))
Y['tl']=cutf((0,860,330,1380)); Y['tr']=cutf((1494,860,1824,1380))
Y['s0']=cutf((180,300,680,780)); Y['s1']=cutf((620,110,1230,710)); Y['s2']=cutf((1190,300,1680,780))
Y['moon']=cutf((80,2260,540,2640))
Y['next']=cutf((60,2440,1780,3000)); Y['plaque']=cutf((290,1830,1580,2400))
Y['cl']=cutf((60,1730,470,2220)); Y['cr']=cutf((1290,1640,1720,2150))
import pickle; pickle.dump(Y,open('kit/win.pkl','wb')); t=[]
for n,(m,b) in Y.items(): c=w[b[1]:b[3],b[0]:b[2]]; v=(c*m[...,None]+np.array((70,190,80))*(1-m[...,None])).astype(np.uint8); s=min(440/v.shape[1],330/v.shape[0]); v=cv2.resize(v,None,fx=s,fy=s,interpolation=3); q=np.zeros((340,450,3),np.uint8); q[:v.shape[0],:v.shape[1]]=v; cv2.putText(q,n,(5,335),0,.6,(255,255,255),1); t.append(q)
cv2.imwrite('c.jpg',np.vstack([np.hstack(t[i:i+4]) for i in range(0,12,4)]))
