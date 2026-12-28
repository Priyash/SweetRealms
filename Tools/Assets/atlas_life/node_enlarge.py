import sys; sys.path.insert(0,'/tmp/cut')
from up import *
a=cv2.imread('/mnt/user-data/uploads/da083420-image.png',-1)
for n,(x0,y0,x1,y1) in dict(big=(262,30,690,450),crest=(872,60,1102,190),boss=(1015,485,1165,670),new=(300,510,440,665)).items():
    c=a[y0:y1,x0:x1]; al=c[...,3:].astype(np.float32)/255; bg=np.float32([60,10,50]) if n=='crest' else np.float32([40,90,140])
    # premultiplied look on a plain ground keeps the net from guessing at hidden colour
    f=(c[...,:3]*1.0).astype(np.uint8); o=up(f); A=cv2.resize(c[...,3],(o.shape[1],o.shape[0]),interpolation=cv2.INTER_CUBIC); cv2.imwrite(f'/tmp/cut/{n}4.png',np.dstack([o,A])); print(n,o.shape,np.percentile(c[...,3],[1,25,50,75,99]))
