import numpy as np,cv2,cairocffi as cr,math
OUT='/tmp/art/out/'
def fbm(r,h,w,o,b):
    s=np.zeros((h,w),np.float32);a=1
    for i in range(o): s+=a*cv2.resize(r.normal(0,1,(max(2,h//b+2),max(2,w//b+2))).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC); a*=.55; b=max(2,b//2)
    return s
def cloud(seed,w,h,lit,mid,shade):
    r=np.random.default_rng(seed); yy,xx=np.mgrid[0:h,0:w].astype(np.float32); wx=fbm(r,h,w,4,70)*7; wy=fbm(r,h,w,4,70)*7; X=xx+wx; Y=yy+wy; Z=np.full((h,w),-1e3,np.float32)
    for lvl,(n,R0) in enumerate([(9,.36),(22,.21),(60,.115),(110,.062)]):
        for i in range(n):
            u=r.uniform(.07,.93); env=max(.05,1-abs(u-.5)**1.7*3.6); R=h*R0*r.uniform(.75,1.2)*(.55+.45*env); cx=u*w; top=h*(.86-.62*env); cy=top+ (h*.86-top)*r.uniform(.05,1.0)**1.1+R*.35
            q=1-((X-cx)**2+(Y-cy)**2)/R**2; z=np.where(q>0,np.sqrt(np.maximum(q,0))*R+ (h-cy)*.16+lvl*2.5,-1e3); Z=np.maximum(Z,z) if lvl==0 else np.log(np.exp(np.clip(Z/7,-60,60))+np.exp(np.clip(z/7,-60,60)))*7
    a=np.clip((Z+4)/16,0,1); a=cv2.GaussianBlur(a,(0,0),1.8); ZZ=np.where(Z<-50,0,Z); L=np.zeros((h,w),np.float32)
    for s,k in ((3,.42),(9,.62),(22,.8)):
        g=cv2.GaussianBlur(ZZ,(0,0),s); gx=cv2.Sobel(g,cv2.CV_32F,1,0,scale=.125); gy=cv2.Sobel(g,cv2.CV_32F,0,1,scale=.125); L+=k*np.tanh((gy*1.0+gx*.45)*.85)
    L=.56+.30*L+.22*(1-yy/h)-.06; L=np.clip(cv2.GaussianBlur(L,(0,0),1.2),0,1)[...,None]; c=np.where(L<.5,np.array(shade,np.float32)*(1-2*L)+np.array(mid,np.float32)*2*L,np.array(mid,np.float32)*(2-2*L)+np.array(lit,np.float32)*(2*L-1))
    a*=np.clip((h*.99-yy-6*np.sin(xx*.02)-10)/(h*.34),0,1)**.8*np.clip(xx/(w*.09),0,1)*np.clip((w-xx)/(w*.09),0,1); return np.dstack([np.clip(c,0,255),a*255]).astype(np.uint8)
S=[((255,250,255),(240,205,214),(205,138,140)),((255,246,252),(238,196,220),(204,128,152)),((246,250,255),(226,208,240),(190,150,190))]
ims=[]
for i,s in enumerate(S): c=cloud(31+i*7,860,300,*s); cv2.imwrite(OUT+f'WorldCloud{i+1}.png',c); a=c[...,3:]/255.; ims.append((c[...,:3]*a+np.array([150,80,60])*(1-a)).astype(np.uint8))
# padlock
W=160;s=cr.ImageSurface(cr.FORMAT_ARGB32,W,W);c=cr.Context(s)
def lin(x0,y0,x1,y1,st): g=cr.LinearGradient(x0,y0,x1,y1);[g.add_color_stop_rgba(p,*k) for p,k in st];c.set_source(g)
c.set_line_cap(cr.LINE_CAP_BUTT)
for lw,st in ((30,[(0,(.20,.14,.26,1)),(1,(.20,.14,.26,1))]),(20,[(0,(.98,.98,1,1)),(.5,(.70,.72,.82,1)),(1,(.46,.47,.58,1))])): c.new_path(); c.arc(80,62,32,math.pi,2*math.pi); c.line_to(112,84); c.move_to(48,62); c.line_to(48,84); lin(40,30,120,90,st); c.set_line_width(lw); c.stroke()
def rr(x,y,w,h,r): c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,1.5*math.pi); c.close_path()
rr(27,70,106,80,18); c.set_source_rgba(.30,.12,.04,1); c.fill(); rr(32,75,96,70,14); lin(32,75,128,145,[(0,(1,.93,.55,1)),(.45,(.98,.70,.22,1)),(1,(.76,.40,.08,1))]); c.fill(); rr(38,79,84,20,9); c.set_source_rgba(1,1,1,.35); c.fill()
c.arc(80,104,10,0,7); c.set_source_rgba(.30,.10,.06,1); c.fill(); c.move_to(76,106); c.line_to(84,106); c.line_to(88,130); c.line_to(72,130); c.close_path(); c.fill()
b=np.frombuffer(s.get_data(),np.uint8).reshape(W,W,4).astype(np.float32).copy(); al=b[...,3:]/255.; b[...,:3]=np.where(al>0,b[...,:3]/np.maximum(al,1e-4),0); cv2.imwrite(OUT+'NodeLock.png',np.clip(b,0,255).astype(np.uint8))
k=np.clip(b,0,255); k=(k[...,:3]*al+80*(1-al)).astype(np.uint8); ims.append(np.pad(k,((0,140),(0,0),(0,0)))); cv2.imwrite('/tmp/art/cl.jpg',np.hstack(ims))
