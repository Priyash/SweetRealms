import sys; sys.path.insert(0,'/tmp/m')
from plates import *
S=dict(s1=(85,20,220,135),s2=(195,0,315,115),s3=(290,20,420,135))
def star(n,th):
    b=S[n]; i=crop(b); m=cv2.imread(f'/tmp/m/pl/m_{n}.png',0)/255.; k=(cv2.GaussianBlur(m,(0,0),2)>th).astype(np.uint8); E=lambda r:cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*r+1,2*r+1))
    k=cv2.morphologyEx(k,cv2.MORPH_CLOSE,E(10)); h=1-k; N,L,st,_=cv2.connectedComponentsWithStats(h); 
    for j in range(1,N):
        if st[j,4]<12000: k[L==j]=1
    k=cv2.morphologyEx(k,cv2.MORPH_OPEN,E(20)); N,L,st,_=cv2.connectedComponentsWithStats(k); j=1+np.argmax(st[1:,4]); k=(L==j).astype(np.float32); s=cv2.GaussianBlur(k,(0,0),4); a=np.clip((s-.5)*4+.5,0,1); print(n,[st[j,0]/K+b[0],st[j,1]/K+b[1],st[j,2]/K,st[j,3]/K]); return i,a
if __name__=='__main__':
    T=[]
    for n,th in (('s1',.25),('s2',.4),('s3',.22)):
        i,a=star(n,th); np.save(f'/tmp/m/pl/{n}.npy',np.dstack([i,a*255])); T.append(cv2.resize(i*a[...,None]+np.array([60,40,40])*(1-a[...,None]),(560,510),interpolation=cv2.INTER_AREA))
    cv2.imwrite('/tmp/x.jpg',np.hstack(T).astype(np.uint8))
