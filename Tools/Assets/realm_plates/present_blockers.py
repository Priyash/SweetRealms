"""Stone Blossom and Crystal Crate, cut along hand-placed outlines so nothing is nibbled.
python present_blockers.py LockRow.png OUT_DIR   (LockRow.png: 4x ESRGAN strip of the asset board)"""
import cv2,numpy as np,sys
L=cv2.imread(sys.argv[1])[:,2100:]; O=sys.argv[2]; F=972/1257; Z=8
def smooth(p,n=10):
    p=np.float32(p); out=[]
    for i in range(len(p)): a,b,c=p[i-1],p[i],p[(i+1)%len(p)]; s=(a*.16+b*.84),(c*.16+b*.84); out+=[(s[0]*(1-t)**2+2*b*t*(1-t)+s[1]*t*t) for t in np.linspace(0,1,n)]
    return np.float32(out)
def cut(n,polys):
    q=np.concatenate([np.float32(p) for p in polys])*F; x0,y0=np.maximum(0,np.floor(q.min(0))-3).astype(int); x1,y1=np.ceil(q.max(0)).astype(int)+3; im=L[y0:y1,x0:x1]; m=np.zeros((im.shape[0]*2,im.shape[1]*2),np.uint8)
    for p in polys: cv2.fillPoly(m,[((smooth(p)*F-[x0,y0])*2*Z).round().astype(np.int32)],255,cv2.LINE_AA,3)
    a=cv2.GaussianBlur(cv2.resize(m,(im.shape[1],im.shape[0]),interpolation=cv2.INTER_AREA).astype(np.float32)/255,(0,0),1.0); a=np.clip((a-.12)/.88,0,1)
    # the outermost pixels take the colour just inside the edge, so no dark board shows through
    core=cv2.erode((a>.98).astype(np.uint8),np.ones((5,5),np.uint8)).astype(np.float32); f=im.astype(np.float32); g=cv2.GaussianBlur(core,(0,0),3); v=cv2.GaussianBlur(f*core[...,None],(0,0),3)/np.maximum(g,1e-4)[...,None]; w=np.where(g>1e-3,1-core,0)[...,None]; c=f*(1-w)+v*w
    cv2.imwrite(f'{O}/{n}.png',np.dstack([c,a*255]).clip(0,255).round().astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9]); print(n,im.shape)
petal=[(425,34),(462,66),(476,118),(520,122),(565,126),(602,146),(572,196),(524,236),(520,262),(528,318),(524,352),(488,368),(462,398),(432,392),(380,352),(352,318),(300,332),(238,316),(200,298),(206,262),(262,214),(262,170),(248,118),(256,68),(304,72),(352,92),(360,62)]
cut('StoneBlossom',[[(150,170),(196,104),(300,96),(560,98),(590,130),(594,300),(592,496),(562,540),(190,542),(152,500),(148,330)],petal,[(146,300),(210,250),(250,300),(210,400),(150,372)]])
cut('CrystalCrate',[[(676,214),(700,190),(760,196),(1050,196),(1112,190),(1136,214),(1134,318),(1142,336),(1138,374),(1130,480),(1126,500),(1098,540),(1036,546),(906,548),(790,546),(720,542),(686,494),(684,376),(672,360),(674,334),(682,316)],
 [(907,2),(986,92),(1000,136),(990,320),(826,320),(815,138),(828,96)],[(764,104),(812,168),(806,240),(742,240),(732,160)],[(1048,106),(1080,162),(1074,240),(1006,240),(1002,170)]])
