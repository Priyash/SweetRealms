exec(open('paint.py').read().split("sb=two(")[0])
S=cv2.imread('S.png'); E=cv2.imread('E.png'); rng=np.random.default_rng(3)
def er(im,**k): return erase(im,(0,0,im.shape[1],im.shape[0]),s=1,**k)
def cat(p,n=24):
    p=[np.float32(q) for q in p]; p=[2*p[0]-p[1]]+p+[2*p[-1]-p[-2]]; o=[]
    for a,b,c,d in zip(p,p[1:],p[2:],p[3:]):
        for t in np.linspace(0,1,n,endpoint=False): o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.array(o+[p[-2]])
def road(im,pts,w0,w1,edge,inner,fade=14):
    s=4; h,w=im.shape[:2]; c=cat(pts); M=np.zeros((h*s,w*s),np.uint8); N=M.copy()
    for i,(x,y) in enumerate(c):
        r=(w0+(w1-w0)*i/len(c))/2; cv2.ellipse(M,(int(x*s),int(y*s)),(int(r*s),int(r*s*.62)),0,0,360,255,-1); cv2.ellipse(N,(int(x*s),int((y-1)*s)),(int((r-2.6)*s),int((r-2.6)*s*.60)),0,0,360,255,-1)
    M=cv2.resize(M,(w,h),interpolation=cv2.INTER_AREA)/255.; N=cv2.GaussianBlur(cv2.resize(N,(w,h),interpolation=cv2.INTER_AREA)/255.,(0,0),.8)
    n=cv2.GaussianBlur(rng.normal(0,1,(h,w)).astype(np.float32),(0,0),2.2); n/=n.std(); col=np.float32(edge)*(1-N[...,None])+(np.float32(inner)*(1+.018*n[...,None]))*N[...,None]
    yy,xx=np.mgrid[0:h,0:w]
    for p,q in ((c[0],c[10]),(c[-1],c[-11])):
        d=(q-p)/np.hypot(*(q-p)); M=M*np.clip(((xx-p[0])*d[0]+(yy-p[1])*d[1])/fade,0,1)
    return (im*(1-M[...,None])+col*M[...,None]).clip(0,255).astype(np.uint8)
S=er(S,poly=[[(40,358),(80,344),(170,350),(270,346),(272,372),(240,384),(200,382),(120,386),(60,380)],[(440,346),(470,340),(470,392),(440,380)],[(0,330),(40,336),(40,372),(0,372)]])
S=road(S,[(436,338),(420,350),(405,363),(400,380),(412,398),(420,416)],33,20,(40,165,250),(128,228,255))
h,w=E.shape[:2]; yy,xx=np.mgrid[0:h,0:w].astype(np.float32)
# evening clouds in place of the old wing
sky=np.zeros_like(E,np.float32); 
for y,c in ((60,(190,80,190)),(110,(175,75,150)),(170,(140,62,110)),(230,(130,60,95))): sky+=np.float32(c)*np.exp(-((yy-y)/32)**2)[...,None]
wt=sum(np.exp(-((yy-y)/32)**2) for y in (60,110,170,230)); sky/=np.maximum(wt,1e-3)[...,None]
n=np.zeros((h,w),np.float32)
for s,a in ((34,1),(16,.6),(8,.35),(4,.2)): q=cv2.GaussianBlur(rng.normal(0,1,(h,w)).astype(np.float32),(0,0),s*1.6,sigmaY=s*.8); n+=a*q/q.std()
sky=sky*(1+.05*n[...,None])+np.float32([40,30,60])*np.clip(n,0,2)[...,None]*.35
m=np.zeros((h,w),np.uint8); cv2.fillPoly(m,[np.int32([(0,78),(70,82),(92,96),(128,122),(134,150),(120,196),(90,200),(60,206),(0,206)])],255); m=cv2.GaussianBlur(m,(0,0),15).astype(np.float32)[...,None]/255
E=(E*(1-m)+sky.clip(0,255)*m).astype(np.uint8)
E=er(E,poly=[[(0,240),(26,246),(56,262),(66,276),(50,284),(20,270),(0,268)]])
E=road(E,[(272,330),(262,344),(264,362),(280,380),(302,395),(326,410)],27,18,(30,150,250),(140,232,255))
cv2.imwrite('S2.png',S); cv2.imwrite('E2.png',E); cv2.imwrite('/tmp/x.png',cv2.resize(np.hstack([S,E])[80:470],None,fx=1.9,fy=1.9,interpolation=cv2.INTER_CUBIC))
