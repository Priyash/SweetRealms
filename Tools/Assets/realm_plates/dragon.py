import cv2,numpy as np,sys,os; sys.path.insert(0,'/tmp/art'); from matte import cut,put
from scipy import ndimage as nd
i=cv2.imread('/mnt/user-data/uploads/3732504e-image.jpg'); g=np.zeros(i.shape[:2],np.uint8); P=lambda q,v:cv2.fillPoly(g,[np.int32(q)],v)
WL=[(44,104),(112,100),(204,186),(250,280),(305,370),(305,425),(235,540),(138,542),(90,450),(104,388),(160,382),(80,300)]; WR=[(772,124),(716,118),(598,198),(540,300),(505,390),(536,422),(620,558),(686,526),(716,448),(696,418),(640,398),(706,376),(756,250)]
B=[(262,74),(300,88),(348,92),(368,92),(405,70),(440,88),(484,60),(520,110),(556,114),(592,164),(616,230),(610,300),(585,370),(512,400),(545,430),(568,528),(612,590),(596,688),(520,744),(428,730),(300,720),(170,700),(60,686),(30,612),(56,568),(180,530),(240,528),(300,430),(296,386),(228,372),(186,300),(196,200),(218,146)]
for q in (WL,WR,B): P(q,cv2.GC_PR_FGD)
P([(290,150),(480,140),(540,230),(530,330),(470,370),(330,370),(270,300),(260,220)],1); P([(330,390),(470,390),(530,500),(560,620),(500,700),(300,690),(220,640),(300,480)],1); P([(80,140),(110,130),(190,220),(240,350),(160,340),(90,250)],1); P([(730,150),(700,150),(600,240),(540,370),(640,370),(720,260)],1); P([(130,440),(270,410),(220,510),(150,510)],1); P([(540,430),(690,450),(640,530),(600,510)],1); P([(60,620),(190,560),(200,600),(100,650),(150,680),(70,660)],1)
cv2.grabCut(i,g,None,np.zeros((1,65)),np.zeros((1,65)),6,cv2.GC_INIT_WITH_MASK); m=((g==1)|(g==3)).astype(np.uint8)
m=cv2.morphologyEx(cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((7,7),np.uint8)),cv2.MORPH_OPEN,np.ones((3,3),np.uint8)); l,n=nd.label(m); a=np.bincount(l.ravel()); a[0]=0; m=nd.binary_fill_holes(l==a.argmax())
k=2 if os.path.exists('/tmp/art/up/Dragon.done') else 1; z=np.fromfile('/tmp/art/up/Dragon.out',np.uint8).reshape(1600,1600,3)[...,::-1] if k==2 else i
M=cv2.resize(m.astype(np.uint8)*255,(800*k,800*k),interpolation=cv2.INTER_CUBIC); M=(cv2.GaussianBlur(M,(0,0),1.6*k)>140).astype(np.uint8); core=cv2.erode(M,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(4*k+1,4*k+1)))>0
ix=nd.distance_transform_edt(~core,return_distances=False,return_indices=True); F=np.where(core[...,None],z,cv2.blur(z,(3,3))[ix[0],ix[1]]); al=cv2.GaussianBlur(M.astype(np.float32),(0,0),.8*k); al=np.clip((al-.25)/.7,0,1)
o=np.dstack([F,al*255]).astype(np.uint8); ys,xs=np.where(al>.05); o=o[ys.min():ys.max()+1,xs.min():xs.max()+1]; s=900/max(o.shape); p=o.astype(np.float32); p[...,:3]*=p[...,3:]/255; p=cv2.resize(p,None,fx=s,fy=s,interpolation=cv2.INTER_AREA if s<1 else cv2.INTER_CUBIC); p[...,:3]/=np.maximum(p[...,3:],1)/255; o=p.clip(0,255).astype(np.uint8)
print(k,o.shape,put('Companions','CompanionDragon',o))
