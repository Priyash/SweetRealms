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
