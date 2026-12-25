import sys; sys.path.insert(0,'/tmp/k'); from isnet import matte
import cv2,numpy as np; from scipy import ndimage as nd
B=cv2.imread('B.png',-1)[...,:3]; b=(0,440,640,1050); c=B[b[1]:b[3],b[0]:b[2]]; m=matte(c); 
l,n=nd.label(m>.5); z=nd.sum(m>.5,l,range(1,n+1)); m=m*nd.binary_dilation(l==1+z.argmax(),iterations=4); f=np.zeros(B.shape[:2],np.float32); f[b[1]:b[3],b[0]:b[2]]=m; cv2.imwrite('fox_a.png',(f*255).astype(np.uint8))
G=cv2.imread('G0.png')[...,:3]; d=G.max(2)<34; l,n=nd.label(d); e=set(np.unique(np.r_[l[0],l[-1],l[:,0],l[:,-1]]))-{0}; out=np.isin(l,list(e)); 
sz=nd.sum(d,l,range(n+1)); 
a=1-cv2.GaussianBlur(nd.binary_dilation(out,iterations=1).astype(np.float32),(0,0),.8); 
glow=G.max(2).astype(float)/255   # the shine round the book fades into black
top=np.zeros_like(a); top[:215]=1; 
hs=cv2.cvtColor(G,cv2.COLOR_BGR2HSV)
cv2.imwrite('G.png',np.dstack([G,(a*255).astype(np.uint8)]))
v=(c*m[...,None]+np.uint8([90,200,90])*(1-m[...,None])).astype(np.uint8); g=(G*a[...,None]+np.uint8([170,80,60])*(1-a[...,None])).astype(np.uint8); g=cv2.resize(g,(int(1024*.6),int(1536*.6))); v=cv2.copyMakeBorder(v,0,max(0,g.shape[0]-v.shape[0]),0,0,0); cv2.imwrite('/tmp/art/p.png',np.hstack([v,g[:v.shape[0]]]))
