"""Blossom corners put together from the cut branches, each used at or below its own size."""
import cv2,numpy as np,os
D=os.environ.get('OUT','out')+'/'; L=lambda n:cv2.imread(D+n+'.png',-1).astype(np.float32)/255
def pre(o): o=o.copy(); o[...,:3]*=o[...,3:]; return o
def put(C,o,x,y,s,rot=0,flip=False,fade=None):
    o=pre(o)
    if fade: h=o.shape[0]; t=((np.arange(h)/h-fade[0])/(fade[1]-fade[0])).clip(0,1); o*=(t*t*(3-2*t))[:,None,None]
    if flip: o=o[:,::-1]
    h,w=o.shape[:2]; M=cv2.getRotationMatrix2D((w/2,h/2),rot,s); M[0,2]+=x-w/2; M[1,2]+=y-h/2; q=cv2.warpAffine(o,M,(C.shape[1],C.shape[0]),flags=cv2.INTER_AREA if s<.7 else cv2.INTER_CUBIC).clip(0,1); C[:]=q+C*(1-q[...,3:])
def out(n,C):
    h=C.shape[0]; t=((h-np.arange(h))/110.).clip(0,1); C=C*(t*t*(3-2*t))[:,None,None]; a=C[...,3:]; cv2.imwrite(D+n+'.png',(np.dstack([np.where(a>0,C[...,:3]/np.maximum(a,1e-4),0),a]).clip(0,1)*255+.5).astype(np.uint8)); print(n,C.shape[1],'x',C.shape[0])
T,BL,BR=L('TreeLeft'),L('BlossomLeft'),L('BlossomRight')
C=np.zeros((1440,440,4),np.float32); put(C,BL,145,900,1,fade=(.22,.32)); put(C,T,118,150,.80,-16); put(C,T,150,440,.92,4); out('GardenLeft',C)
C=np.zeros((1440,440,4),np.float32); put(C,BR,440-142,880,1,fade=(.44,.56)); put(C,T,440-110,160,.78,12,True); put(C,T,440-140,470,.88,-10,True); out('GardenRight',C)
