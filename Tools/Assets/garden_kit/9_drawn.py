"""The plain furniture of the garden pages, drawn at full size with cairo: nothing here is enlarged."""
import cairocffi as C, numpy as np, cv2, math, os
OUT=os.environ.get('OUT','out')
hx=lambda s:tuple(int(s[i:i+2],16)/255 for i in (0,2,4))
class Pic:
    def __init__(s,w,h,k): s.w,s.h,s.k=w,h,k; s.a=np.zeros((int(h*k),int(w*k),4),np.float32)
    def layer(s,draw,blur=0,op=1,add=False):
        f=C.ImageSurface(C.FORMAT_ARGB32,s.a.shape[1],s.a.shape[0]); c=C.Context(f); c.scale(s.k,s.k); draw(c); f.flush(); l=np.frombuffer(bytes(f.get_data()),np.uint8).reshape(s.a.shape).astype(np.float32)/255*op
        if blur: l=cv2.GaussianBlur(l,(0,0),blur*s.k)
        if add: s.a[...,:3]=np.minimum(s.a[...,:3]+l[...,:3]*s.a[...,3:],s.a[...,3:]); return s
        s.a=l+s.a*(1-l[...,3:]); return s
    def save(s,n): a=s.a.clip(0,1); al=a[...,3:]; o=np.dstack([np.where(al>0,a[...,:3]/np.maximum(al,1e-4),0),al]); cv2.imwrite(f'{OUT}/{n}.png',(o*255+.5).astype(np.uint8)); print(n,o.shape[1],'x',o.shape[0])
def lin(c,y0,y1,*st,x=False):
    g=C.LinearGradient(y0,0,y1,0) if x else C.LinearGradient(0,y0,0,y1)
    for i,v in enumerate(st): p,col=(v if isinstance(v,tuple) else (i/(len(st)-1),v)); al=1
    for i,v in enumerate(st):
        p,col=v if isinstance(v,tuple) else (i/(len(st)-1),v); al=int(col[6:8],16)/255 if len(col)>6 else 1; g.add_color_stop_rgba(p,*hx(col),al)
    c.set_source(g)
def rr(c,x,y,w,h,r): c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,math.pi*1.5); c.close_path()
def el(c,x,y,a,b): c.save(); c.translate(x,y); c.scale(a,b); c.new_sub_path(); c.arc(0,0,1,0,math.tau); c.restore()
def hexa(c,x0,x1,y0,y1,t,r=5):
    m=(y0+y1)/2; P=[(x0,m),(x0+t,y0),(x1-t,y0),(x1,m),(x1-t,y1),(x0+t,y1)]; n=len(P); c.new_sub_path()
    for i in range(n):
        p,a,q=P[i-1],P[i],P[(i+1)%n]; u=[(p[j]-a[j]) for j in (0,1)]; v=[(q[j]-a[j]) for j in (0,1)]; U,V=math.hypot(*u),math.hypot(*v); c.line_to(a[0]+u[0]/U*r,a[1]+u[1]/U*r); c.curve_to(*a,*a,a[0]+v[0]/V*r,a[1]+v[1]/V*r)
    c.close_path()
def star4(c,x,y,r):
    c.new_path()
    for i in range(8): q=r if i%2==0 else r*.24; t=i*math.pi/4; c.line_to(x+q*math.cos(t),y+q*math.sin(t))
    c.close_path()
def F(path,*g,y=(0,1),x=False): 
    def d(c): path(c); lin(c,*y,*g,x=x); c.fill()
    return d
def S(path,w,*g,y=(0,1)): 
    def d(c): path(c); lin(c,*y,*g); c.set_line_width(w); c.set_line_join(C.LINE_JOIN_ROUND); c.stroke()
    return d
# pedestal with its name plate: 280 x 150, the disc's top lies at y 34
def pedestal():
    p=Pic(280,150,4.3); X=140
    wall=lambda c:(c.new_path(),c.move_to(X-106,34),c.line_to(X-98,80),c.curve_to(X-60,98,X+60,98,X+98,80),c.line_to(X+106,34),c.close_path())
    p.layer(F(lambda c:el(c,X,52,122,44),'b078ff','b078ff'),12,1)
    p.layer(F(wall,(0,'7a66c4'),(.10,'a898ea'),(.3,'efe8ff'),(.48,'c0b0f4'),(.75,'9c88e0'),(1,'6450b0'),y=(X-106,X+106),x=True))
    p.layer(S(wall,2.4,'e3d5ff','6a4cc0',y=(30,96)))
    p.layer(F(lambda c:el(c,X,34,107,25),'f0eaff','a996e8',y=(10,60))); p.layer(S(lambda c:el(c,X,34,106,24),3,'f6f0ff','b9a4f4',y=(10,58)))
    p.layer(F(lambda c:el(c,X,35.5,92,18.5),'a494e2','d4c8fa',y=(17,54))); p.layer(F(lambda c:el(c,X-34,28,38,5),'ffffff66','ffffff00',y=(23,33)),1.5)
    p.layer(F(lambda c:hexa(c,6,274,72,142,16),'2a0c4e','2a0c4e'),5,.6)
    p.layer(F(lambda c:hexa(c,6,274,70,138,16),(0,'ffe9a6'),(.35,'f0b24c'),(.7,'c9782a'),(1,'8d4716'),y=(70,138)))
    p.layer(F(lambda c:hexa(c,10.5,269.5,74,134,15),'fff7dc','f7c67e',y=(74,134))); p.layer(F(lambda c:hexa(c,14,266,77.5,130.5,14),'ffeecb','f6cf95',y=(77,131)))
    p.layer(F(lambda c:hexa(c,18,262,79,101,9),'ffffffaa','ffffff10',y=(79,101)),1.2)
    for x in (13,267): p.layer(F(lambda c:star4(c,x,104,8),'ffffff','ffffff'),.4); p.layer(F(lambda c:el(c,x,104,9,9),'fff6c8','fff6c8'),4,.7)
    p.save('Pedestal')
def badge():
    p=Pic(116,70,5); b=lambda i:(lambda c:rr(c,5+i,4+i,106-2*i,58-2*i,29-i))
    p.layer(F(b(0),'1a0320','1a0320'),3,.6); p.layer(F(b(0),(0,'fff0a8'),(.4,'f5b43a'),(1,'a85a14'),y=(4,62))); p.layer(F(b(5),(0,'7a0510'),(.25,'c4141c'),(1,'7c060e'),y=(9,57))); p.layer(F(lambda c:rr(c,17,11.5,82,15,7.5),'ff8a7acc','ff5a4a10',y=(11,27)),1); p.save('CountBadge')
def arrow():
    p=Pic(64,112,5); t=lambda i:(lambda c:(c.new_path(),c.move_to(56-i*1.5,56),c.line_to(12+i,8+i*2),c.curve_to(7+i,5+i*2,5+i,8+i*2,5+i,12+i*2),c.line_to(5+i,100-i*2),c.curve_to(5+i,104-i*2,7+i,107-i*2,12+i,104-i*2),c.close_path()))
    p.layer(F(t(0),'3a1050','3a1050'),3.5,.7); p.layer(F(t(0),'c86a12','8a3c08',y=(5,107))); p.layer(F(t(3),'fff2a0','ffc02e',y=(8,104)))
    p.layer(F(lambda c:(c.move_to(51,56),c.line_to(9,99),c.line_to(22,56),c.close_path()),'ffb21e','f08a10',y=(56,99))); p.layer(F(lambda c:(c.move_to(9,14),c.line_to(22,56),c.line_to(9,99),c.close_path()),'ffe680','ffcf4a',y=(14,99))); p.layer(S(t(3),1.6,'fffbe0','ffd978',y=(8,104))); p.save('PageArrow')
def dock():
    p=Pic(1000,184,2.4); L=[(98,92,91,79),(293,96,89,76),(691,96,89,76),(890,92,91,79)]
    def shape(g):
        def d(c):
            for x,y,a,b in L: rr(c,x-a-g,y-b-g,2*a+2*g,2*b+2*g,62+g)
            c.new_sub_path(); c.arc(492,88,86+g,0,math.tau)
            for a,b in ((98,293),(293,492),(492,691),(691,890)): c.rectangle(a,70-g,b-a,46+2*g)
        return d
    p.layer(F(shape(1),'0c0424','0c0424'),7,.8); p.layer(F(shape(3),'d3bff6','6a51a4',y=(2,176))); p.layer(F(shape(0),'4d3a86','2f2160',y=(4,176)))
    p.layer(F(shape(-3),(0,'8f76c4'),(.4,'6b549f'),(1,'473474'),y=(8,172)))
    for x,y,a,b in L: p.layer(F(lambda c:rr(c,x-a+9,y-b+7,2*a-18,52,26),'ffffff55','ffffff00',y=(y-b+7,y-b+60)),1.5)
    c0=lambda r:(lambda c:el(c,492,88,r,r)); p.layer(F(c0(86),'c9b2f8','5a3fa8',y=(4,172))); p.layer(F(c0(80),'3a1a86','3a1a86')); p.layer(F(c0(76),(0,'8a3df2'),(.5,'5a14c8'),(1,'3f0a9a'),y=(12,164))); p.layer(F(lambda c:el(c,492,46,54,26),'ffffff70','ffffff00',y=(20,72)),2.5); p.layer(F(lambda c:el(c,492,150,46,12),'c06cff88','c06cff00',y=(162,138)),4); p.save('GardenDock')
    q=Pic(190,184,2.4); r=lambda i:(lambda c:rr(c,11+i,14+i,168-2*i,156-2*i,62-i)); q.layer(F(r(0),'ffb04a','ffb04a'),8,.9); q.layer(F(r(-3),'fff3c4','f0a040',y=(12,174))); q.layer(F(r(2),(0,'fff6e0'),(.55,'ffdcae'),(1,'f9b578'),y=(16,168))); q.layer(F(lambda c:rr(c,24,22,142,48,24),'ffffffcc','ffffff00',y=(22,70)),2); q.save('GardenDockLit')
def sky():
    # colours read down the owner's painting, then drawn at full size; soft clouds, far leaves, blossoms and lights
    W,H=1800,3900; r=np.random.default_rng(8); st=[(0,(48,98,214)),(.10,(58,104,214)),(.24,(66,88,196)),(.45,(56,68,170)),(.66,(64,58,152)),(.84,(52,50,126)),(1,(22,34,66))]
    q=4; w,h=W//q,H//q; y=np.linspace(0,1,h); g=np.stack([np.interp(y,[a for a,_ in st],[c[i] for _,c in st]) for i in (2,1,0)],1)[:,None].repeat(w,1).astype(np.float32)
    def blobs(n,xr,yr,rad,col,blur,op,flat=1.):
        m=np.zeros((h,w),np.float32)
        for _ in range(n): cv2.ellipse(m,(int(r.uniform(*xr)*w),int(r.uniform(*yr)*h)),(int(r.uniform(*rad)),int(r.uniform(*rad)*flat)),r.uniform(0,180),0,360,float(r.uniform(.5,1)),-1)
        m=cv2.GaussianBlur(m,(0,0),blur)[...,None]*op; g[:]=g*(1-m)+np.float32(col[::-1])*m
    blobs(26,(0,1),(.03,.20),(20,70),(168,190,255),22,.42,.5); blobs(14,(.1,.9),(.25,.42),(30,80),(120,110,230),34,.35,.6); blobs(16,(.1,.9),(.55,.75),(30,90),(150,90,220),36,.35,.6)
    blobs(60,(-.05,.10),(.18,.80),(8,34),(20,58,84),7,.55); blobs(60,(.90,1.05),(.18,.80),(8,34),(20,58,84),7,.55)
    blobs(150,(-.05,1.05),(.86,1.02),(10,40),(18,62,78),7,.75); blobs(60,(-.05,1.05),(.88,1.0),(6,20),(38,104,92),5,.45); blobs(46,(-.05,1.05),(.84,.97),(3,9),(226,110,214),3.5,.55); blobs(20,(0,1),(.1,.8),(3,8),(196,170,255),3,.35)
    G=cv2.resize(g,(W,H),interpolation=cv2.INTER_CUBIC)
    for _ in range(150):
        x,yy,z=int(r.uniform(0,W)),int(r.uniform(0,H*.84)),r.uniform(1.2,3.6); cv2.circle(G,(x,yy),int(z*1.4),(255,240,255),-1,cv2.LINE_AA)
    k=cv2.GaussianBlur(G,(0,0),2.2); G=G*.35+k*.65+r.normal(0,1.0,G.shape); cv2.imwrite(f'{OUT}/GardenSky.jpg',G.clip(0,255).astype(np.uint8),[1,93]); print('GardenSky 1800 x 3900')
sky()
for f in (pedestal,badge,arrow,dock): f()
