import cv2,numpy as np,onnxruntime as ort
_s={}
def matte(bgr,name='isnet-general-use',size=1024):
    if name not in _s:
        o=ort.SessionOptions(); o.intra_op_num_threads=2; _s[name]=ort.InferenceSession(f'/tmp/cut/{name}.onnx',o,providers=['CPUExecutionProvider'])
    s=_s[name]; x=cv2.resize(bgr,(size,size),interpolation=cv2.INTER_AREA)[...,::-1].astype(np.float32)/255
    x=(x-np.float32([.485,.456,.406]))/np.float32([.229,.224,.225]) if 'biref' in name else x-.5
    r=s.run(None,{s.get_inputs()[0].name:x.transpose(2,0,1)[None].astype(np.float32)})[-1 if 'biref' in name else 0]; r=np.squeeze(r)
    if 'biref' in name: r=1/(1+np.exp(-r))
    else: r=(r-r.min())/(r.max()-r.min()+1e-6)
    return cv2.resize(r.astype(np.float32),(bgr.shape[1],bgr.shape[0]),interpolation=cv2.INTER_CUBIC).clip(0,1)
def clean_edge(bgr,a,r=9):
    """Colour under soft edges is taken from the solid inside, so no old background glows at the rim."""
    solid=(a>.97).astype(np.float32); c=bgr.astype(np.float32); w=solid.copy(); num=c*solid[...,None]; 
    out=c.copy(); 
    for k in (r,r*3,r*9):
        n=cv2.GaussianBlur(num,(0,0),k/3); d=cv2.GaussianBlur(w,(0,0),k/3)[...,None]; q=n/np.maximum(d,1e-4); use=(d>.02)&(a[...,None]<=.97)&(out[...,:1]>-1); 
        if k==r: fill=np.where(d>.02,q,-1)
        else: fill=np.where(fill<0,np.where(d>.02,q,-1),fill)
    fill=np.where(fill<0,c,fill); t=np.clip((.97-a)/.25,0,1)[...,None]; return (c*(1-t)+fill*t).clip(0,255).astype(np.uint8)
