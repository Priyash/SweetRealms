# the flower sprite glows into its paper: its outline comes from the figure model instead of the transparency
import cv2,numpy as np; exec(open('matte.py').read().split('out=[]')[0])
exec(open('poses.py').read().split('if __name__')[0].replace('def body','def B')); C0=C
for k in ('PetalIdle','PetalCheer','PetalSleep'):
    f,x0,y0,x1,y1=C[k]; i=cv2.imread(U+S[f]+'-image.png',-1)[y0:y1,x0:x1]; a=i[...,3:].astype(np.float32)/255; w=(i[...,:3]*a+255*(1-a)).astype(np.uint8); m=isnet(w); m=np.minimum(m,np.clip((a[...,0]-.55)*5,0,1)); g=cv2.resize(m,None,fx=4,fy=4,interpolation=cv2.INTER_CUBIC); old=B(k,f,i)[0]; g=np.maximum(g,cv2.GaussianBlur(old.astype(np.float32),(0,0),3)); q=cv2.imread(f'big/{k}.png',-1); own=(cv2.resize(np.clip(g,0,1).astype(np.float32),(a.shape[1],a.shape[0]),interpolation=cv2.INTER_AREA)>.9)&(a[...,0]>.62); q[...,:3]=restore(fill(i[...,:3],own),M); q[...,3]=(np.clip(g,0,1)*255).astype(np.uint8); cv2.imwrite(f'big/{k}.png',q)
