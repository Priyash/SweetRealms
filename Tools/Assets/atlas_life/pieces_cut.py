import sys,glob,os; sys.path.insert(0,'/tmp/cut')
from matte import *
def L(n): i=cv2.imread(f'/tmp/cut/u_{n}.png'); p=f'/tmp/cut/m_{n}.png'; m=cv2.imread(p,0) if os.path.exists(p) else None; return i,(m.astype(np.float32)/255 if m is not None and m.shape==i.shape[:2] else matte(i))
def P(i,pts): k=np.zeros(i.shape[:2],np.uint8); cv2.fillPoly(k,[np.int32(np.float32(pts)*4)],255); return k
E_=lambda r:cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*r+1,2*r+1))
def grab(i,fg,bg,maybe):
    s=.5; j=cv2.resize(i,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); z=lambda k:cv2.resize(k,(j.shape[1],j.shape[0]),interpolation=cv2.INTER_NEAREST)
    g=np.where(z(maybe)>0,3,2).astype(np.uint8); g[z(fg)>0]=1; g[z(bg)>0]=0; cv2.grabCut(j,g,None,np.zeros((1,65)),np.zeros((1,65)),6,cv2.GC_INIT_WITH_MASK)
    a=((g==1)|(g==3)).astype(np.float32); return np.clip((cv2.resize(cv2.GaussianBlur(a,(0,0),1.0),(i.shape[1],i.shape[0]),interpolation=cv2.INTER_CUBIC)-.3)/.45,0,1)
def band(n,pts,inn=22,out=8,feather=0):
    i,_=L(n); k=P(i,pts); a=grab(i,cv2.erode(k,E_(inn)),255-cv2.dilate(k,E_(out)),k); a*=cv2.GaussianBlur(cv2.dilate(k,E_(out)),(0,0),3).astype(np.float32)/255
    if feather: a*=np.clip(cv2.GaussianBlur(k,(0,0),feather).astype(np.float32)/255*2-.6,0,1)
    return i,a
def one(a,n=1,floor=.4):
    c,lab,st,_=cv2.connectedComponentsWithStats((a>floor).astype(np.uint8)); o=np.argsort(-st[1:,4])[:n]+1; return a*cv2.dilate(np.isin(lab,o).astype(np.uint8),E_(4))
def fade(a,y0,y1): y=np.arange(a.shape[0])[:,None]/4; t=np.clip((y1-y)/(y1-y0),0,1); return a*t
R={}
i,m=L('deer'); h=cv2.cvtColor(i,cv2.COLOR_BGR2HSV); poly=P(i,[(8,200),(8,140),(14,115),(50,102),(66,88),(68,66),(30,52),(16,30),(28,8),(84,8),(90,30),(100,26),(120,20),(124,50),(116,70),(126,88),(120,102),(130,102),(150,108),(168,102),(170,128),(162,150),(164,198),(110,198)])
warm=((h[...,0]>4)&(h[...,0]<27)&(h[...,1]>60)&(h[...,2]>115))|((h[...,2]>215)&(h[...,0]<30)); grass=((h[...,0]>28)&(h[...,0]<100)); may=((warm&(poly>0)).astype(np.uint8))*255; may=cv2.morphologyEx(may,cv2.MORPH_CLOSE,E_(4)); fg=cv2.erode(may,E_(5)); a=grab(i,np.maximum(fg,(m>.95).astype(np.uint8)*255),np.where((poly==0)|grass&(may==0),255,0).astype(np.uint8),may); R['LifeDeer']=(i,fade(one(a,2),193,197),300)
i,m=L('bears'); R['LifeBears']=(i,one(m*np.clip((P(i,[(0,0),(174,0),(174,100),(150,104),(80,112),(0,118)]).astype(np.float32)/255),0,1)),330)
i,m=L('griffin'); a=m*cv2.GaussianBlur(P(i,[(14,86),(34,74),(36,62),(58,44),(62,62),(78,62),(92,40),(128,22),(160,8),(172,4),(172,70),(150,100),(128,112),(140,138),(150,146),(150,130),(168,132),(170,152),(158,170),(30,180),(14,110)]),(0,0),2)/255.; R['LifeGriffin']=(i,one(np.clip((a-.25)/.5,0,1)),330)
i,m=L('stag3'); hv=cv2.cvtColor(i,cv2.COLOR_BGR2HSV); k=P(i,[(4,20),(20,4),(40,18),(60,6),(76,8),(78,40),(66,56),(70,72),(100,78),(124,82),(138,100),(136,130),(138,146),(24,146),(28,110),(20,66),(4,60)]); lite=((hv[...,2]>205)&(k>0)).astype(np.uint8)*255; a=grab(i,((m>.9)&(k>0)).astype(np.uint8)*255,255-cv2.dilate(k,E_(6)),lite); R['LifeStag']=(i,one(a),300)
i,m=L('mill'); #R['LifeMill']=(i,one(np.clip((np.maximum(m,0)-.2)/.45,0,1)),260)
i,m=L('wheel'); R['LifeWaterMill']=(i,one(np.clip((m-.25)/.5,0,1)),330)
i,m=L('lotus'); R['LifeLotus']=(i,one(np.clip((m-.3)/.45,0,1)),240)
i,m=L('pines'); R['LifePines']=(i,one(np.clip((m-.25)/.5,0,1)*(P(i,[(36,0),(116,0),(116,118),(36,118)])/255.),2),260)
R['LifeGateLeaf']=(*band('gateG',[(24,150),(22,112),(16,95),(8,80),(10,62),(20,45),(38,36),(44,20),(58,12),(66,4),(76,10),(90,18),(90,28),(100,32),(115,36),(126,48),(128,60),(142,66),(150,80),(152,95),(135,108),(126,122),(122,132),(114,150),(102,152),(100,166),(40,166),(36,155)],16,5),330)
R['LifeGateStar']=(*band('gateM',[(28,113),(28,92),(22,78),(20,68),(30,60),(36,50),(46,40),(56,34),(60,24),(66,18),(74,14),(82,8),(92,16),(100,20),(104,30),(116,36),(126,44),(134,56),(138,64),(134,72),(130,100),(128,113)],16,5),330)
i,a=band('cottage',[(74,118),(72,88),(88,64),(112,54),(150,56),(200,48),(240,40),(268,46),(284,66),(300,72),(326,92),(334,130),(330,170),(318,188),(300,190),(285,215),(262,236),(200,238),(190,228),(130,222),(100,226),(50,222),(44,192),(14,178),(20,162),(52,146),(84,140),(92,128)],26,6); R['LifeCottage']=(i,fade(one(a),218,236),420)
i,a=band('icecastle',[(16,200),(20,150),(22,140),(24,95),(22,82),(36,48),(48,82),(46,108),(52,90),(62,64),(70,90),(78,78),(84,60),(92,55),(102,14),(113,55),(120,62),(122,90),(128,80),(138,78),(146,86),(154,50),(166,84),(164,120),(172,120),(180,150),(184,196)],12,4); R['LifeIceCastle']=(i,fade(one(a),164,173),420)
i,m=L('igloo'); k=P(i,[(30,98),(25,80),(38,60),(55,30),(80,15),(105,16),(128,35),(142,62),(150,76),(140,90),(120,100),(60,102)]); R['LifeIgloo']=(i,np.clip(cv2.GaussianBlur(k,(0,0),7).astype(np.float32)/255*1.7-.5,0,1),300)
for n,o,w,pts in (('unicorn','LifeUnicorn',300,[(4,34),(24,14),(50,30),(70,8),(128,2),(138,20),(112,76),(118,116),(74,114),(60,84),(34,80),(14,56)]),('phoenix','LifePhoenix',330,[(4,80),(30,86),(60,82),(90,50),(110,4),(146,10),(150,60),(110,130),(158,194),(150,199),(80,140),(20,128)]),('whale','LifeWhale',360,[(2,20),(14,8),(60,14),(98,36),(106,44),(126,52),(150,62),(156,68),(172,66),(178,72),(176,84),(166,96),(150,98),(146,86),(100,78),(110,90),(104,96),(70,80),(40,80),(24,74),(4,40)])):
    i,m=L(n); k=P(i,pts); f=i.astype(np.float32); out=k==0; bg=cv2.GaussianBlur(f*out[...,None],(0,0),60)/np.maximum(cv2.GaussianBlur(out.astype(np.float32),(0,0),60),1e-3)[...,None]; d=np.sqrt(((f-bg)**2).sum(-1)); a=np.clip((d-34)/85,0,1); a=one(np.maximum(a,np.clip(m*1.2-.1,0,1)),1,.12); a*=cv2.GaussianBlur(cv2.dilate(k,E_(6)),(0,0),6).astype(np.float32)/255; R[o]=(i,a,w)
t=[]; 
for n,(i,a,w) in R.items():
    a=a.astype(np.float32); c=clean_edge(i,a); ys,xs=np.where(a>.04); c=c[ys.min():ys.max()+1,xs.min():xs.max()+1].astype(np.float32); a=a[ys.min():ys.max()+1,xs.min():xs.max()+1]
    c=cv2.copyMakeBorder(c,6,6,6,6,cv2.BORDER_REPLICATE); a=cv2.copyMakeBorder(a,6,6,6,6,cv2.BORDER_CONSTANT); s=w/max(c.shape[:2]); z=(int(round(c.shape[1]*s)),int(round(c.shape[0]*s))); p=cv2.resize(c*a[...,None],z,interpolation=cv2.INTER_AREA); A=cv2.resize(a,z,interpolation=cv2.INTER_AREA); p=np.where(A[...,None]>.004,p/np.maximum(A,.004)[...,None],0).clip(0,255); o=np.dstack([p,A*255]).astype(np.uint8); cv2.imwrite(f'/tmp/cut/out/{n}.png',o)
    v=(p*A[...,None]+np.float32([120,150,90])*(1-A[...,None])).astype(np.uint8); q=300/max(v.shape[:2]); v=cv2.resize(v,None,fx=q,fy=q); e=np.zeros((318,304,3),np.uint8); e[18:18+v.shape[0],2:2+v.shape[1]]=v; cv2.putText(e,n,(4,14),0,.5,(255,255,255),1); t.append(e)
while len(t)%6: t.append(t[0]*0)
cv2.imwrite('/tmp/x.jpg',np.vstack([np.hstack(t[i:i+6]) for i in range(0,len(t),6)]))
