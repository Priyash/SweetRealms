import onnxruntime as ort,cv2,numpy as np,sys
def alpha(img,model='isnet'):
    s=ort.InferenceSession(f'/opt/m/{model}.onnx',providers=['CPUExecutionProvider']); h,w=img.shape[:2]
    x=cv2.resize(img[...,::-1],(1024,1024),interpolation=cv2.INTER_AREA).astype(np.float32); x/=max(x.max(),1e-6); m=(.485,.456,.406) if model=='anime' else (.5,.5,.5); x=(x-m)/(1 if 1 else 1)
    y=s.run(None,{s.get_inputs()[0].name:x.transpose(2,0,1)[None].astype(np.float32)})[0][0,0]; y=(y-y.min())/(y.max()-y.min()); return cv2.resize(y,(w,h),interpolation=cv2.INTER_CUBIC)
if __name__=='__main__':
    a=cv2.imread('kit/KHome.png'); o=[]
    for (x0,y0,x1,y1) in((0,440,1000,1300),(150,20,1110,560)):
        c=a[y0:y1,x0:x1]
        for m in('isnet','anime'):
            k=alpha(c,m)[...,None].clip(0,1); v=c*k+np.array([90,200,90])*(1-k); o.append(cv2.resize(v,(700,560)))
    cv2.imwrite('c.jpg',np.vstack([np.hstack(o[:2]),np.hstack(o[2:])]))
