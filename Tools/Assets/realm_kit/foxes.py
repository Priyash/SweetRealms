import sys; sys.path.insert(0,'/tmp/k')
from plates import *
# name: crop box in the sheet, and the polygon the fox stays inside (everything else is panel)
F=dict(three=(115,140,350,300),two=(605,140,895,305),one=(1140,145,1355,300),sad=(130,670,400,885),call=(525,700,790,985),tip=(1018,715,1220,975))
if __name__=='__main__':
    from isnet import matte
    T=[]
    for n,b in F.items():
        i=crop(b).astype(np.uint8); m=matte(i); cv2.imwrite(f'/tmp/m/pl/m_{n}.png',(m*255).astype(np.uint8))
        o=(i*m[...,None]+np.array([200,200,40])*(1-m[...,None])).astype(np.uint8); s=560/max(o.shape[:2]); o=cv2.resize(o,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); c=np.zeros((560,560,3),np.uint8); c[:o.shape[0],:o.shape[1]]=o
        for k in range(0,int(b[2]-b[0]),20): cv2.putText(c,str(b[0]+k),(int(k*4*s),10),0,.32,(255,255,255),1)
        for k in range(0,int(b[3]-b[1]),20): cv2.putText(c,str(b[1]+k),(0,int(k*4*s)+4),0,.32,(255,255,255),1)
        T.append(c)
    cv2.imwrite('/tmp/x.jpg',np.vstack([np.hstack(T[:3]),np.hstack(T[3:])]))
