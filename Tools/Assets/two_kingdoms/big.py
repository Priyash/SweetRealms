import sys,cv2,numpy as np; sys.path.insert(0,'/tmp/cut'); from up import up
for n in 'SE':
    I=cv2.imread(n+'2.png'); h,w=I.shape[:2]; o=np.zeros((h*4,w*4,3),np.uint8); T=256; P=16
    for y in range(0,h,T):
        for x in range(0,w,T):
            y0,x0,y1,x1=max(0,y-P),max(0,x-P),min(h,y+T+P),min(w,x+T+P); u=up(I[y0:y1,x0:x1]); a=u[(y-y0)*4:(y-y0+min(T,h-y))*4,(x-x0)*4:(x-x0+min(T,w-x))*4]; o[y*4:y*4+a.shape[0],x*4:x*4+a.shape[1]]=a
    cv2.imwrite(n+'4.png',o)
