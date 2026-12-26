"""The six result panels as clean plates: the owner's own painting, with only what the game must draw itself taken out
(words, numbers, prizes, fox). Works on the sheet enlarged four times; all places are in the sheet's own pixels."""
import cv2,numpy as np
K=4; O=cv2.imread('/tmp/m/R4x4.png').astype(np.float32); A=cv2.imread('/tmp/m/R4.png',-1)[...,3]
def crop(b): x0,y0,x1,y1=b; return O[int(y0*K):int(y1*K),int(x0*K):int(x1*K)].copy()
class P:
    def __init__(s,b): s.b=b; s.i=crop(b); s.h,s.w=s.i.shape[:2]; y,x=np.mgrid[0:s.h,0:s.w].astype(np.float32); s.X=x/K+b[0]; s.Y=y/K+b[1]
    def poly(s,L,soft=0):
        m=np.zeros((s.h,s.w),np.uint8); cv2.fillPoly(m,[np.int32((np.array(L,float)-s.b[:2])*K*16)],255,cv2.LINE_AA,4); m=m.astype(np.float32)/255; return cv2.GaussianBlur(m,(0,0),soft*K) if soft else m
    def text(s,where,grow=2.2,white=True):
        """Letters (white or maroon) and their shadows inside a region."""
        q=cv2.cvtColor(s.i.clip(0,255).astype(np.uint8),cv2.COLOR_BGR2HSV); H,S,V=[q[...,c].astype(int) for c in range(3)]; m=((S<120)&(V>150)) if white else (V<150)
        if white: m|=(V<118)|((H>168)&(V<170))|(H<8)
        m=(m&(where>.5)).astype(np.uint8); k=int(grow*K)*2+1; return cv2.dilate(m,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(k,k)))>0
    def blend(s,v,m,soft=.6): m=cv2.GaussianBlur(m.astype(np.float32),(0,0),soft*K)[...,None] if soft else m[...,None]; s.i=s.i*(1-m)+v*m
    def fit(s,U,V,region,unknown,deg=5,step=5,rim=0):
        """One smooth light through everything known in the region, laid over what is unknown."""
        r=region>.99; ok=r&~unknown; S=np.zeros_like(r); S[::step,::step]=1; k=ok&S; n=lambda a:(a-a[r].min())/(np.ptp(a[r])+1e-6)*2-1; u,v=n(U),n(V); T=[(a,b) for a in range(deg+1) for b in range(deg+1-a)]
        B=lambda a,b:np.stack([a**i*b**j for i,j in T],-1); c=np.linalg.lstsq(B(u[k],v[k]),s.i[k],rcond=None)[0]; y,x=np.where(r); o=s.i.copy(); o[y,x]=(B(u[y,x],v[y,x])@c).clip(0,255); m=cv2.dilate(unknown.astype(np.uint8),np.ones((5,5),np.uint8))*(region)
        res=np.abs(o-s.i)[k].mean(); s.blend(o,m*1.0); return round(float(res),2)
def trims(p,cx,box,guess):
    """The circles of the ribbon's two gold trims: centre height and radii."""
    q=cv2.cvtColor(p.i.astype(np.uint8),cv2.COLOR_BGR2HSV); g=(q[...,0]>=10)&(q[...,0]<=32)&(q[...,1]>120)&(q[...,2]>205)
    out=[]
    for name,(r0,r1) in guess.items():
        cy=box; d=np.hypot(p.X-cx,p.Y-cy); k=g&(d>r0)&(d<r1)&(np.abs(p.X-cx)<150); out.append((name,int(k.sum()),round(float(np.percentile(d[k],4)),1),round(float(np.median(d[k])),1),round(float(np.percentile(d[k],96)),1)))
    return out
if __name__=='__main__':
    for n,b,cx,cy in (('win',(1030,0,1500,545),1268.5,635),('fail',(20,545,500,1015),264,1170),('call',(525,545,1000,1015),770,1170),('tip',(1025,545,1512,1015),1276,1160)):
        p=P(b); q=cv2.cvtColor(p.i.astype(np.uint8),cv2.COLOR_BGR2HSV); g=((q[...,0]>=10)&(q[...,0]<=32)&(q[...,1]>120)&(q[...,2]>205))
        # centreline of the bottom trim, column by column
        pts=[]
        for dx in range(-128,129,8):
            x=int((cx+dx-b[0])*K); lo,hi=((155,205) if n=='win' else (685,735)); c=np.where(g[int((lo-b[1])*K):int((hi-b[1])*K),x])[0]
            if len(c)>8: pts.append((cx+dx,lo+np.median(c)/K))
        pts=np.array(pts); 
        for _ in range(6):
            M=np.c_[2*pts,np.ones(len(pts))]; s=np.linalg.lstsq(M,(pts**2).sum(1),rcond=None)[0]; R=np.sqrt(s[2]+s[0]**2+s[1]**2); e=np.abs(np.hypot(pts[:,0]-s[0],pts[:,1]-s[1])-R); pts=pts[e<max(1.0,np.percentile(e,85))]
        print(n,'centre',s[:2].round(1),'R',R.round(1),'points',len(pts),'err',e.mean().round(2))
