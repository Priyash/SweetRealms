from cut import *
def key(im,bg,lo,hi,fade=None,grow=0):
    L=cv2.cvtColor(im,cv2.COLOR_BGR2LAB).astype(np.float32); R=cv2.cvtColor(np.uint8([[bg]]),cv2.COLOR_BGR2LAB).astype(np.float32)[0,0]; d=np.hypot(L[...,1]-R[1],L[...,2]-R[2])+.25*np.abs(L[...,0]-R[0])
    a=((cv2.GaussianBlur(d,(0,0),1.2)-lo)/(hi-lo)).clip(0,1); a=a*a*(3-2*a)
    hole=nd.binary_fill_holes(a>.5); a=np.maximum(a,cv2.GaussianBlur(nd.binary_erosion(hole,iterations=2).astype(np.float32),(0,0),1)); a=biggest(a,.01)
    if fade is not None: a=a*fade
    return a
def ramp(h,w,side,a,b): x=np.arange(w)[None]/4. if side in 'lr' else np.arange(h)[:,None]/4.; t=((x-a)/(b-a)).clip(0,1); t=t*t*(3-2*t); return np.broadcast_to(1-t,(h,w)) if side=='l' else np.broadcast_to(t,(h,w))
def bgof(im,x0,x1): return np.median(im[:,x0*4:x1*4].reshape(-1,3),0).astype(np.uint8)
O={}
def poly(shape,pts): m=np.zeros(shape[:2],np.uint8); cv2.fillPoly(m,[np.int32(np.array(pts)*4)],255); return cv2.GaussianBlur(m,(0,0),3)/255.
def go(n,s,b,bgx,lo=26,hi=46,warm=False,keep=None,edge=2):
    im=crop(s,b); a=key(im,bgof(im,*bgx),lo,hi); H=cv2.cvtColor(im,cv2.COLOR_BGR2HSV).astype(int)
    if warm: q=((H[...,0]>96)&(H[...,0]<136))|((H[...,1]<62)&(H[...,2]>150)); q=nd.binary_opening(q,iterations=3); a=a*(1-cv2.GaussianBlur(nd.binary_dilation(q,iterations=2).astype(np.float32),(0,0),1.5)); a=biggest(a,.06); k=nd.binary_closing(np.pad(a>.5,60),iterations=16)[60:-60,60:-60]; k=nd.binary_fill_holes(k)&(key(im,bgof(im,*bgx),lo-8,hi-8)>.5); a=np.maximum(a,cv2.GaussianBlur(k.astype(np.float32),(0,0),1.2))
    if keep: a=a*poly(im.shape,keep)
    if edge: im=im[:,edge:-edge]; a=a[:,edge:-edge]
    O[n]=save(n,im,a)
go('BlossomLeft','gems_bg4',(0,18,74,232),(56,70)); go('BlossomRight','gems_bg4',(330,0,407,236),(2,12),warm=True)
go('TreeLeft','events_bg4',(0,18,104,216),(96,103),24,44,warm=True,keep=[(0,20),(16,12),(30,20),(48,26),(62,26),(76,36),(104,48),(104,120),(80,146),(20,150),(0,146)])
go('CrystalsLeft','gems_bg4',(0,462,84,580),(78,83),14,30,keep=[(0,0),(40,0),(72,60),(78,80),(76,112),(84,113),(84,118),(0,118)]); go('CrystalsRight','gems_bg4',(336,462,407,580),(0,5),22,42)
go('PetalsLeft','events_bg4',(0,440,80,620),(70,79),22,40)
go('VineLeft','collection_t4',(0,428,72,584),(68,71),26,44,keep=[(0,14),(14,14),(24,10),(44,24),(58,40),(72,58),(70,70),(60,96),(56,136),(40,132),(30,156),(0,156)])
go('VineRight','collection_t4',(312,440,389,584),(0,3),26,44,keep=[(26,30),(40,16),(56,14),(62,6),(77,6),(77,144),(24,144),(20,128),(12,122),(16,108),(30,96),(24,70),(28,60),(12,52),(8,44),(22,42)])
v=[]
for n,o in O.items():
    a=o[...,3:]/255.; g=np.uint8([150,70,60]); q=(o[...,:3]*a+g*(1-a)).astype(np.uint8); h=520; q=cv2.resize(q,(int(h*q.shape[1]/q.shape[0]),h),interpolation=cv2.INTER_AREA); v.append(cv2.copyMakeBorder(q,0,8,0,8,cv2.BORDER_CONSTANT))
r=[np.hstack(v[:4]),np.hstack(v[4:])]; w=max(x.shape[1] for x in r); cv2.imwrite('/tmp/art/p.png',np.vstack([cv2.copyMakeBorder(x,0,0,0,w-x.shape[1],cv2.BORDER_CONSTANT) for x in r]))
