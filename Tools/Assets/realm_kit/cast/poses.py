import sys,cv2,numpy as np,time,os; sys.path.insert(0,'/home/claude/sweetrealms/Tools/Assets/shop_picture'); from restore import restore
from scipy import ndimage as nd
exec(open('crops.py').read()); M='/tmp/up2/RealESRGAN_x4plus.pth'; os.makedirs('big',exist_ok=True)
FX={'OakMagic','FrostMagic','SolMagic','WizardCast','PipFire'}
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def biggest(m): l,n=nd.label(m); z=np.bincount(l.ravel()); z[0]=0; return l==z.argmax()
def fill(c,solid): q=nd.distance_transform_edt(~solid,return_distances=False,return_indices=True); return c[q[0],q[1]]
def up(a): return cv2.resize(a,None,fx=4,fy=4,interpolation=cv2.INTER_CUBIC)
def body(k,f,i):
    """Body of the figure as a soft mask of four times the size, and which source pixels are surely its own."""
    if f in ('s3','s4'):
        z=np.load(f'm_{k}.npz'); m=(z['m']>.42)&~z['p']; m=biggest(nd.binary_opening(m,iterations=1)); m=nd.binary_fill_holes(m)&(z['m']>.30); e=1.35 if f=='s4' else .55
        d=nd.distance_transform_edt(m)-nd.distance_transform_edt(~m); d=cv2.GaussianBlur(d.astype(np.float32),(0,0),.8); return np.clip((up(d)-e)*1.1+.5,0,1),d>e+1.2
    a=i[...,3].astype(np.float32); hard=dict(s0=226,s1=214,s2=196,s6=238)[f]; m=biggest(nd.binary_opening(a>hard,iterations=1) if f!='s2' else a>hard); near=nd.binary_dilation(m,iterations=2); lo=dict(s0=120,s1=150,s2=90,s6=196)[f]; s=ss(lo,246,a)*near
    d=np.where(near,1,0).astype(np.float32); return np.clip(up(s),0,1),(a>236)&m
if __name__=='__main__':
    for k,(f,x0,y0,x1,y1) in C.items():
        if os.path.exists(f'big/{k}.png'): continue
        t=time.time(); i=cv2.imread(U+S[f]+'-image.png',-1)[y0:y1,x0:x1]; A,own=body(k,f,i); c=fill(i[...,:3],own); r=restore(c,M); cv2.imwrite(f'big/{k}.png',np.dstack([r,(A*255).round().astype(np.uint8)]))
        if k in FX:
            a=i[...,3].astype(np.float32)/255; small=cv2.resize(A,(a.shape[1],a.shape[0]),interpolation=cv2.INTER_AREA); keep=1-np.clip(cv2.GaussianBlur((small>.05).astype(np.float32),(0,0),1.2)*1.6,0,1); g=a*keep; g[g<.03]=0; r=restore(fill(i[...,:3],a>.12),M); cv2.imwrite(f'big/{k}Glow.png',np.dstack([r,(np.clip(up(g),0,1)*255).round().astype(np.uint8)]))
        print(k,r.shape,round(time.time()-t),flush=True)
    print('ALL',flush=True)
