import sys; sys.path.insert(0,'/tmp/art'); from inp import *
U='/mnt/user-data/uploads/'
def gcut(img,rect,fgpoly=None,bgpolys=(),iters=7,feather=.8,pad=26,minA=150):
    x0,y0,x1,y1=rect; X0,Y0=max(0,x0-pad),max(0,y0-pad); X1,Y1=min(img.shape[1],x1+pad),min(img.shape[0],y1+pad)
    sub=img[Y0:Y1,X0:X1].copy(); gc=np.full(sub.shape[:2],cv2.GC_BGD,np.uint8); gc[y0-Y0:y1-Y0,x0-X0:x1-X0]=cv2.GC_PR_BGD if fgpoly is not None else cv2.GC_PR_FGD
    if fgpoly is not None:
        p=np.zeros(sub.shape[:2],np.uint8); cv2.fillPoly(p,[np.array(fgpoly,np.int32)-[X0,Y0]],255); gc[p>0]=cv2.GC_PR_FGD
        k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(23,23)); gc[cv2.erode(p,k)>0]=cv2.GC_FGD; gc[cv2.dilate(p,k)==0]=cv2.GC_BGD
    for b in bgpolys: cv2.fillPoly(gc,[np.array(b,np.int32)-[X0,Y0]],cv2.GC_BGD)
    cv2.grabCut(sub,gc,None,np.zeros((1,65)),np.zeros((1,65)),iters,cv2.GC_INIT_WITH_MASK)
    m=np.where((gc==1)|(gc==3),255,0).astype(np.uint8); n,lab,st,_=cv2.connectedComponentsWithStats(m)
    for i in range(1,n):
        if st[i,4]<minA: m[lab==i]=0
    a=cv2.GaussianBlur(cv2.erode(m,np.ones((2,2),np.uint8)),(0,0),feather)
    # bleed edge colour outward to avoid background fringes
    core=cv2.erode(m,np.ones((5,5),np.uint8)); bleed=cv2.inpaint(sub,((core==0)&(cv2.dilate(m,np.ones((7,7),np.uint8))>0)).astype(np.uint8),3,cv2.INPAINT_TELEA)
    w=cv2.GaussianBlur(core,(0,0),1.2)[...,None]/255.; col=(sub*w+bleed*(1-w)).astype(np.uint8)
    out=np.dstack([col,a]); ys,xs=np.where(a>6); return out[ys.min():ys.max()+1,xs.min():xs.max()+1],(X0+xs.min(),Y0+ys.min())
R={}
em=cv2.imread('/tmp/art/em.png')
spark=[(38,868),(75,895),(120,905),(100,868),(150,885),(185,905),(190,877),(203,912),(235,945),(246,975),(232,1008),(275,985),(280,1002),(228,1055),(205,1062),(208,1090),(232,1098),(226,1112),(150,1146),(105,1150),(98,1120),(70,1118),(66,1106),(20,1104),(40,1065),(0,1040),(0,990),(60,1010),(80,1012),(60,985),(15,960),(5,940),(45,945),(36,905)]
R['spark'],p=gcut(em,(0,860,285,1158),spark); print('spark',R['spark'].shape,p)
im=cv2.imread(U+'0ce8e5b5-image.png')
for n,r in {'blossomR':(868,770,1024,1010),'blossomL':(0,770,142,945),'blossomL2':(0,1165,135,1410),'leavesR':(870,560,1024,770),'leavesTL':(0,60,215,250),'leavesTop':(245,60,440,170),'mothR':(860,90,1000,230)}.items():
    R[n],p=gcut(im,r); print(n,R[n].shape,p)
p3=cv2.imread('/tmp/art/p2.png'); R['island'],p=gcut(p3,(122,138,198,238)); print('island',R['island'].shape,p)
wf=cv2.imread(U+'98db3a70-image.png'); 
for n,r in {'flowerBL':(0,560,350,1024),'mush':(1240,560,1536,1024)}.items(): R[n],p=gcut(wf,r); print(n,R[n].shape,p)
sh=[]
for n,v in R.items():
    bg=np.zeros(v.shape[:2]+(3,),np.uint8); bg[:]=(90,60,200) if len(sh)%2 else (70,140,60); a=v[...,3:]/255.; o=(v[...,:3]*a+bg*(1-a)).astype(np.uint8); s=300/o.shape[0]; sh.append(cv2.resize(o,(int(o.shape[1]*s),300)))
r1=np.hstack(sh[:7]); r2=np.hstack(sh[7:]); W=max(r1.shape[1],r2.shape[1]); cv2.imwrite('/tmp/art/s4.jpg',np.vstack([np.pad(r,((0,0),(0,W-r.shape[1]),(0,0))) for r in (r1,r2)]))
import pickle; pickle.dump(R,open('/tmp/art/cut.pkl','wb'))
