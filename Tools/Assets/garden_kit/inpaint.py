import torch,cv2,numpy as np
torch.set_num_threads(2); M=torch.jit.load('/tmp/lama/big-lama.pt',map_location='cpu').eval()
B=cv2.imread('/home/claude/sweetrealms/Art/References/six-pages-1200.png')[...,:3]
P=dict(events=(0,0,389,658),collection=(396,0,785,658),gems=(792,0,1199,658),powers=(0,666,398,1312))
def panel(n): x0,y0,x1,y1=P[n]; return B[y0:y1,x0:x1].copy()
def fill(im,m,passes=1):
    h,w=im.shape[:2]; H,W=-(-h//8)*8,-(-w//8)*8; m=(m>0).astype(np.uint8)
    a=cv2.copyMakeBorder(im,0,H-h,0,W-w,cv2.BORDER_REFLECT); k=cv2.copyMakeBorder(m,0,H-h,0,W-w,cv2.BORDER_REFLECT)
    with torch.no_grad(): o=M(torch.from_numpy(a[...,::-1].copy()).permute(2,0,1)[None].float()/255,torch.from_numpy(k)[None,None].float())[0].permute(1,2,0).numpy()[...,::-1]
    o=(o.clip(0,1)*255+.5).astype(np.uint8)[:h,:w]; r=im.copy(); r[m>0]=o[m>0]; return r
def rects(shape,L):
    m=np.zeros(shape[:2],np.uint8)
    for x0,y0,x1,y1 in L: m[int(y0):int(y1),int(x0):int(x1)]=255
    return m
