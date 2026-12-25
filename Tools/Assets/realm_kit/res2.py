# the other three foxes and the +5 seal of the owner's sheet
from m1 import *
O=cv2.imread('R4x4.png',-1)
def g4(b): return O[b[1]*4:b[3]*4,b[0]*4:b[2]*4,:3].copy()
B=dict(ResultFoxTwo=(662,152,856,302),ResultFoxCall=(536,706,778,922),ResultFoxTip=(1022,724,1212,938),ResultSeal=(782,784,904,900))
if __name__=='__main__':
    v=[]
    for n,b in B.items():
        i=g4(b); m=matte(i); print(n,i.shape,m.shape,m.dtype,m.max()); np.save(f'mm_{n}.npy',m); a=crisp(big(m))[...,None]; o=(i*a+np.array((90,200,90))*(1-a)).astype('uint8'); k=560/i.shape[0]; v+=[cv2.resize(i,None,fx=k,fy=k),cv2.resize(o,None,fx=k,fy=k)]
    w=sum(x.shape[1] for x in v[:4]); r=[np.hstack(v[:4]),np.hstack(v[4:])]; W=max(x.shape[1] for x in r); cv2.imwrite('/tmp/x.jpg',np.vstack([np.pad(x,((0,0),(0,W-x.shape[1]),(0,0))) for x in r]))
