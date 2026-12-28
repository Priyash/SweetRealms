exec(open('paint.py').read().split("sb=two(")[0])
sb=cv2.imread('sb.png'); eb=cv2.imread('eb.png'); sa=cv2.imread('sa.png'); ea=cv2.imread('ea.png')
# stone path: anything on it that is darker than the path takes a new coat
G=[(347,325,29,22),(416,310,28,21),(476,295,26,19),(530,280,24,18),(579,261,23,16),(559,230,19,14),(505,204,20,14),(518,186,17,11),(547,174,19,12),(587,159,18,13),(574,141,16,10),(550,133,16,9)]
full=B.copy(); full[0:384,270:768]=sb
sb=erase(full,(270,0,768,384),ell=G,rect=[(676,244,694,268),(674,320,696,342)],s=1)
full=B.copy(); full[0:384,990:1536]=eb
j=cv2.resize(full[0:384,990:1536],None,fx=.35,fy=.35,interpolation=cv2.INTER_AREA); k=np.zeros((384,546),np.uint8); cv2.fillPoly(k,[np.int32([(352,170),(352,120),(400,92),(546,50),(546,214),(500,212),(440,200),(400,196)])],255)
l=cv2.resize(lama(j,cv2.resize(k,(j.shape[1],j.shape[0]),interpolation=cv2.INTER_NEAREST)),(546,384),interpolation=cv2.INTER_CUBIC); m=cv2.GaussianBlur(k,(0,0),6).astype(np.float32)[...,None]/255; eb=(full[0:384,990:1536]*(1-m)+l*m).astype(np.uint8)
def join(b,a,yj,H,seam):
    """b above (mirrored), a below; yj: row of a that lies under row 380 of b"""
    W=470; h=380+H; o=np.zeros((h,W,3),np.float32); y=np.arange(h)[:,None]; a0=yj-380
    aa=np.zeros_like(o); r0=max(0,-a0)
    for i in range(h):
        q=min(a.shape[0]-1,max(0,a0+i)); aa[i]=a[q]
    bb=np.zeros_like(o); bb[:384]=b[:384]; bb[384:]=b[383]
    x=np.arange(W); wob=seam(x); w=np.clip((wob[None]+0-y)/14+.5,0,1).astype(np.float32); w=cv2.GaussianBlur(w,(0,0),2)[...,None]
    return (bb*w+aa*(1-w)).clip(0,255).astype(np.uint8)
S=join(sb[:,20:490][:,::-1],sa[:,20:490],42,178,lambda x:360+8*np.sin(x*.05)+5*np.sin(x*.13+1))
E=join(eb[:,20:490][:,::-1],ea[:,20:490],52,178,lambda x:362+7*np.sin(x*.045+2)+5*np.sin(x*.11))
cv2.imwrite('S.png',S); cv2.imwrite('E.png',E); cv2.imwrite('/tmp/x.png',cv2.resize(np.hstack([S,E]),None,fx=1.7,fy=1.7,interpolation=cv2.INTER_CUBIC))
