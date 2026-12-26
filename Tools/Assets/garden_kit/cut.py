import sys; sys.path.insert(0,'/tmp/k')
from matte import *
from scipy import ndimage as nd
def crop(s,b): a,t,c,d=b; return cv2.imread(s+'.png')[t*4:d*4,a*4:c*4]
def biggest(m,least=.02):
    l,n=nd.label(m>.5); 
    if n<2: return m
    z=nd.sum(m>.5,l,range(1,n+1)); keep=nd.binary_dilation(np.isin(l,1+np.where(z>z.max()*least)[0]),iterations=5); return m*keep
def crisp(m,lo=.35,hi=.75): t=((m-lo)/(hi-lo)).clip(0,1); return cv2.GaussianBlur((t*t*(3-2*t)).astype(np.float32),(0,0),.8)
def clean(im,a):   # the colour of the piece's own rim, so nothing of the old background shows
    solid=a>.97; i=nd.distance_transform_edt(~solid,return_distances=False,return_indices=True); r=im[i[0],i[1]]; w=((.97-a)/.97).clip(0,1)[...,None]**.5; return (im*(1-w)+r*w).astype(np.uint8)
def save(n,im,a,trim=True):
    o=np.dstack([clean(im,a),(a*255).astype(np.uint8)])
    if trim: y,x=np.where(a>.02); o=o[max(0,y.min()-3):y.max()+4,max(0,x.min()-3):x.max()+4]
    cv2.imwrite(f'out/{n}.png',o); print(n,o.shape[1],'x',o.shape[0]); return o
def field(im,words,hue=(138,160),skip=None,only=False,feather=5):   # a smooth field instead of the filled-in words
    h=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); x0,y0,x1,y1=[4*v for v in words]; H,W=im.shape[:2]
    if only: c=np.zeros((H,W),bool); c[y0:y1,x0:x1]=1; core=c
    else:
        gold=((h[...,0]<32)|(h[...,0]>174))&(h[...,1]>70); box=np.zeros((H,W),bool); box[y0:y1,x0:x1]=1; gold&=~box
        f=nd.binary_opening(~gold,iterations=5); l,_=nd.label(f); c=nd.binary_fill_holes(l==l[(y0+y1)//2,(x0+x1)//2])
        if skip: a,b,d,e=[4*v for v in skip]; c[b:e,a:d]=0
        core=nd.binary_erosion(c,iterations=9)
    ys,xs=np.mgrid[0:H,0:W]; X=(xs/W-.5)*2; Y=(ys/H-.5)*2; A=np.stack([X**i*Y**j for i in range(5) for j in range(4) if i+j<5],-1)
    good=core&(h[...,0]>=hue[0])&(h[...,0]<=hue[1]); s=np.where(good.ravel())[0]; s=s[np.random.default_rng(1).choice(len(s),min(30000,len(s)),False)]; P=A.reshape(-1,A.shape[-1]); y=im.reshape(-1,3).astype(np.float64); w=np.ones(len(s))
    for _ in range(8):
        q=np.linalg.lstsq(P[s]*w[:,None],y[s]*w[:,None],rcond=None)[0]; e=np.abs(P[s]@q-y[s]).sum(1); w=1/(1+(e/12)**2)
    fit=(P@q).reshape(H,W,3).clip(0,255); t=cv2.GaussianBlur(nd.binary_erosion(core,iterations=feather).astype(np.float32) if only else core.astype(np.float32),(0,0),feather)[...,None]; t=t if only else ((t-.5)*2).clip(0,1)
    return (im*(1-t)+fit*t).astype(np.uint8)
