import sys; sys.path.insert(0,'/tmp/cut')
from matte import *
import torch
torch.set_num_threads(2); net=torch.jit.load('/tmp/lama/big-lama.pt',map_location='cpu').eval()
def lama(i,k):
    h,w=k.shape; H,W=-(-h//8)*8,-(-w//8)*8; i=cv2.copyMakeBorder(i,0,H-h,0,W-w,cv2.BORDER_REFLECT); k=cv2.copyMakeBorder(k,0,H-h,0,W-w,cv2.BORDER_REFLECT)
    with torch.no_grad(): o=net(torch.from_numpy(i[...,::-1].copy()).permute(2,0,1)[None].float()/255,torch.from_numpy((k>0).astype(np.float32))[None,None])
    return (o[0].permute(1,2,0).numpy()[...,::-1]*255).clip(0,255).astype(np.uint8)[:h,:w]
b=cv2.imread('/tmp/cut/big4.png',-1); im=b[...,:3]; al=b[...,3:].astype(np.float32)/255; im=(im*al+np.float32([235,235,240])*(1-al)).astype(np.uint8)
# centre line: the gem's axis, 361.5/1000 of the width in the 1000-px view
s=1712/713; cx=int(round(363*s)); L=im[:,:cx]; full=np.hstack([L,L[:,::-1]]); full=full[int(10*s):]; oy=int(10*s)
h,w=full.shape[:2]; print(full.shape); cv2.imwrite('/tmp/cut/mir.png',full)
S=900/w; v=cv2.resize(full,(900,int(h*S)),interpolation=cv2.INTER_AREA); q=lambda x,y:(int(x*s*S),int((y-10)*s*S))
k=np.zeros(v.shape[:2],np.uint8)
def poly(*p): cv2.fillPoly(k,[np.int32([q(*t) for t in p]+[q(726-x,y) for x,y in p[::-1]])],255)
poly((363,18),(236,146),(262,176),(300,215),(363,270))          # gem
kk=k.copy(); k[:]=0
poly((363,278),(228,278),(228,446),(363,446))          # number
k2=k.copy(); k[:]=0
poly((363,460),(290,462),(228,458),(160,520),(166,560),(180,614),(363,614))         # stars
k3=k.copy()
o=v.copy(); o=lama(o,k2); o=lama(o,k3); o=lama(o,kk); cv2.imwrite('/tmp/cut/frame_a.png',o)
cv2.imwrite('/tmp/x.jpg',np.hstack([v,o]))
