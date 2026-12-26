import cv2,numpy as np,onnxruntime as ort; exec(open('crops.py').read()); from scipy import ndimage as nd
s=ort.InferenceSession('/opt/m/isnet.onnx',providers=['CPUExecutionProvider']); n=s.get_inputs()[0].name
def isnet(b):
    h,w=b.shape[:2]; q=cv2.resize(b,(1024,1024),interpolation=cv2.INTER_CUBIC)[...,::-1].astype(np.float32)/255-.5; o=s.run(None,{n:q.transpose(2,0,1)[None]})[0].squeeze(); o=(o-o.min())/(o.max()-o.min()); return cv2.resize(o,(w,h),interpolation=cv2.INTER_LINEAR)
out=[]
for k,(f,x0,y0,x1,y1) in C.items():
    if f not in ('s3','s4'): continue
    i=cv2.imread(U+S[f]+'-image.png')[y0:y1,x0:x1]; m=isnet(i)
    # the paper: everything pale and colourless that reaches the border
    c=i.astype(int); pale=(c.min(2)>(241 if f=='s4' else 238))&((c.max(2)-c.min(2))<9); pale=np.pad(pale,1,constant_values=True); lab,_=nd.label(pale); paper=(lab==lab[0,0])[1:-1,1:-1]
    np.savez(f'm_{k}.npz',m=m,p=paper); bg=np.float32((110,40,60))
    a=(~paper).astype(np.float32)[...,None]; q1=i*a+bg*(1-a); a=m[...,None]; q2=i*a+bg*(1-a); r=[cv2.resize(q.astype(np.uint8),(330,300)) for q in (q1,q2)]; out.append(np.vstack(r))
cv2.imwrite('/tmp/x.jpg',np.vstack([np.hstack(out[:6]),np.hstack(out[6:]+[np.zeros_like(out[0])]*(12-len(out)))]))
