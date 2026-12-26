import cv2,numpy as np,onnxruntime as ort
S=ort.InferenceSession('/tmp/lama/isnet-general-use.onnx',providers=['CPUExecutionProvider'])
def matte(im):
    x=cv2.resize(im,(1024,1024),interpolation=cv2.INTER_AREA)[...,::-1].astype(np.float32)/255-.5
    o=S.run(None,{S.get_inputs()[0].name:x.transpose(2,0,1)[None]})[0][0,0]; o=(o-o.min())/(o.max()-o.min()+1e-6)
    return cv2.resize(o,im.shape[1::-1],interpolation=cv2.INTER_CUBIC).clip(0,1)
