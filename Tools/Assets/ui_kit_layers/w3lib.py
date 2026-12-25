from cut import *; from lama import paint
w=cv2.imread('kit/KWin.png'); H,W=w.shape[:2]
def big(m,only=1):
    b=(m>.5).astype(np.uint8); n,l,st,_=cv2.connectedComponentsWithStats(b); o=np.argsort(-st[1:,4])[:only]+1; return m*cv2.GaussianBlur(cv2.dilate(np.isin(l,o).astype(np.uint8),np.ones((9,9))).astype(np.float32),(0,0),2)
def cutf(box,adds=(),only=1,kill=()):
    x0,y0,x1,y1=box; m=alpha(w[y0:y1,x0:x1]).clip(0,1); m=np.clip((m-.12)/.74,0,1)
    for p in adds: z=np.zeros(m.shape,np.uint8); cv2.fillPoly(z,[np.array(p,np.int32)],255); m=np.maximum(m,cv2.GaussianBlur(z.astype(np.float32)/255,(0,0),3))
    for p in kill: z=np.zeros(m.shape,np.uint8); cv2.fillPoly(z,[np.array(p,np.int32)],255); m=m*(1-cv2.GaussianBlur(z.astype(np.float32)/255,(0,0),3))
    return big(m,only),box
