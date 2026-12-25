import cairocffi as cr, math, numpy as np, cv2, os, pickle
OUT='/tmp/art/out/'
def surf(w,h): s=cr.ImageSurface(cr.FORMAT_ARGB32,w,h); return s,cr.Context(s)
def arr(s):
    a=np.frombuffer(s.get_data(),np.uint8).reshape(s.get_height(),s.get_width(),4).astype(np.float32).copy(); al=a[...,3:]/255.; a[...,:3]=np.where(al>0,a[...,:3]/np.maximum(al,1e-4),0); return np.clip(a,0,255).astype(np.uint8)
def save(n,a): cv2.imwrite(OUT+n+'.png',a)
def lin(c,x0,y0,x1,y1,st):
    g=cr.LinearGradient(x0,y0,x1,y1); [g.add_color_stop_rgba(p,*k) for p,k in st]; c.set_source(g)
def rad(c,x,y,r0,r1,st,fx=None,fy=None):
    g=cr.RadialGradient(fx if fx is not None else x,fy if fy is not None else y,r0,x,y,r1); [g.add_color_stop_rgba(p,*k) for p,k in st]; c.set_source(g)
def ell(c,x,y,rx,ry): c.save(); c.translate(x,y); c.scale(rx,ry); c.arc(0,0,1,0,2*math.pi); c.restore()
def medallion(name,face,rim,glow=None):
    s,c=surf(384,300); cx,cy=192,132
    if glow: ell(c,cx,cy+16,188,132); rad(c,cx,cy+16,60,188,[(0,(*glow,.95)),(.55,(*glow,.45)),(1,(*glow,0))]); c.fill()
    # side wall
    for d,(k0,k1) in ((46,(.30,.42)),(40,(.55,.75))):
        c.new_path(); ell(c,cx,cy+d,150,96); c.rectangle(cx-150,cy,300,d); lin(c,42,0,342,0,[(0,(*[v*k0 for v in rim[1]],1)),(.25,(*[min(1,v*k1*1.35) for v in rim[0]],1)),(.55,(*[v*k1 for v in rim[1]],1)),(.8,(*[min(1,v*k1*1.25) for v in rim[0]],1)),(1,(*[v*k0 for v in rim[1]],1))]); c.fill()
    for i in range(9):  # carved facets on the rim wall
        t=math.pi*(.08+.84*i/8); x,y=cx+math.cos(t)*150,cy+math.sin(t)*96; c.move_to(x,y+4); c.line_to(x-(x-cx)*.012,y+38); c.set_source_rgba(.25,.10,0,.30); c.set_line_width(2.4); c.stroke()
    ell(c,cx,cy,150,96); lin(c,60,30,320,240,[(0,(1,1,.86,1)),(.3,(*rim[0],1)),(.62,(*rim[1],1)),(1,(*rim[0],1))]); c.fill()
    ell(c,cx,cy,146,92); c.set_source_rgba(1,1,.9,.75); c.set_line_width(3); c.stroke()
    ell(c,cx,cy+2,124,76); c.set_source_rgba(.22,.06,.10,.85); c.fill()
    ell(c,cx,cy+3,118,71); rad(c,cx,cy+34,6,128,[(0,(*face[0],1)),(.55,(*face[1],1)),(1,(*face[2],1))]); c.fill()
    c.save(); ell(c,cx,cy+3,118,71); c.clip(); ell(c,cx,cy-46,112,52); lin(c,0,cy-90,0,cy+8,[(0,(1,1,1,.62)),(1,(1,1,1,.05))]); c.fill(); ell(c,cx,cy+66,86,20); c.set_source_rgba(1,1,1,.13); c.fill(); c.restore()
    ell(c,cx-74,cy-34,16,8); c.set_source_rgba(1,1,1,.75); c.fill(); save(name,arr(s))
gold=((1,.84,.36),(.93,.55,.12)); medallion('NodeDone',((.93,.50,1),(.58,.16,.82),(.30,.05,.50)),gold)
medallion('NodeCurrent',((1,.62,1),(.86,.18,.95),(.48,.05,.66)),((1,.90,.50),(1,.62,.16)),(1,.82,.35)); medallion('NodeLocked',((.66,.68,.78),(.42,.43,.54),(.24,.25,.35)),((.80,.82,.90),(.50,.52,.62)))
def starpath(c,x,y,R,r,n=5,rot=-math.pi/2,rd=0):
    P=[(x+math.cos(rot+i*math.pi/n)*(R if i%2==0 else r),y+math.sin(rot+i*math.pi/n)*(R if i%2==0 else r)) for i in range(2*n)]; c.new_path()
    for i in range(2*n):
        a,b,d=P[i-1],P[i],P[(i+1)%(2*n)]; k=rd if i%2==0 else rd*.6; p=(b[0]+(a[0]-b[0])*k,b[1]+(a[1]-b[1])*k); q=(b[0]+(d[0]-b[0])*k,b[1]+(d[1]-b[1])*k)
        (c.move_to if i==0 else c.line_to)(*p); c.curve_to(p[0]+(b[0]-p[0])*.6,p[1]+(b[1]-p[1])*.6,q[0]+(b[0]-q[0])*.6,q[1]+(b[1]-q[1])*.6,*q)
    c.close_path(); return P
def star(name,a,b,edge):
    s,c=surf(192,192); starpath(c,96,102,86,46,rd=.28); c.set_source_rgba(*edge,1); c.set_line_width(12); c.set_line_join(cr.LINE_JOIN_ROUND); c.stroke_preserve(); c.fill()
    starpath(c,96,100,80,42,rd=.26); lin(c,0,20,0,180,[(0,(*a,1)),(1,(*b,1))]); c.fill()
    c.save(); starpath(c,96,100,80,42,rd=.26); c.clip()
    for i in range(5):
        t=-math.pi/2+i*2*math.pi/5; c.move_to(96,100); c.line_to(96+math.cos(t)*84,100+math.sin(t)*84); c.line_to(96+math.cos(t+math.pi/5)*44,100+math.sin(t+math.pi/5)*44); c.close_path(); c.set_source_rgba(1,.45,0,.20); c.fill()
    ell(c,80,66,34,22); c.set_source_rgba(1,1,1,.5); c.fill(); c.restore(); save(name,arr(s))
star('NodeStar',(1,.95,.45),(1,.68,.08),(.62,.28,.03)); star('NodeStarEmpty',(.52,.42,.60),(.32,.22,.42),(.20,.10,.28))
# ---- FX (white, tinted at runtime, additive)
def fx(name,n,f): y,x=np.mgrid[0:n,0:n].astype(np.float32); x=(x+.5)/n*2-1; y=(y+.5)/n*2-1; v=np.clip(f(x,y,np.hypot(x,y),np.arctan2(y,x)),0,1); save(name,np.dstack([np.full((n,n,3),255,np.uint8),(v*255).astype(np.uint8)]))
fx('FXGlow',256,lambda x,y,r,t:np.clip(1-r,0,1)**2.4)
fx('FXSpark',128,lambda x,y,r,t:np.clip(1-r,0,1)**1.5*np.clip(.055/(np.abs(x)*np.abs(y)*9+.055*(.35+r)),0,1)*1.15+np.clip(1-r*4,0,1))
fx('FXRing',512,lambda x,y,r,t:np.exp(-((r-.80)/.028)**2)+.55*np.exp(-((r-.74)/.085)**2)*(r<.80)+.12*np.clip(r/.8,0,1)**4*(r<.8))
fx('FXRays',512,lambda x,y,r,t:np.clip(1-r,0,1)**1.3*(np.clip(np.cos(t*9)*.6+np.cos(t*14+1.3)*.5+.05,0,1)**1.6)+np.clip(1-r*2.6,0,1)**2)
fx('FXSwirl',512,lambda x,y,r,t:(np.clip(np.cos(t*4+np.log(r+.02)*5.2),0,1)**3)*np.clip(1-r,0,1)**.8*np.clip(r*5,0,1)+np.clip(1-r*3.4,0,1)**2)
b=np.mgrid[0:64,0:512].astype(np.float32); X=(b[1]+.5)/512*2-1; Y=(b[0]+.5)/64*2-1; v=np.exp(-(Y/.16)**2)+.42*np.exp(-(Y/.46)**2); v*=np.clip((1-np.abs(X))*7,0,1); save('FXBeam',np.dstack([np.full((64,512,3),255,np.uint8),(np.clip(v*np.clip((1-np.abs(Y))*4,0,1),0,1)*255).astype(np.uint8)]))
def shape(name,w,h,f): s,c=surf(w,h); f(c,w,h); save(name,arr(s))
def petal(c,w,h): c.move_to(w*.5,h*.96); c.curve_to(w*-.02,h*.7,w*.12,h*.12,w*.42,h*.05); c.line_to(w*.5,h*.16); c.line_to(w*.58,h*.05); c.curve_to(w*.88,h*.12,w*1.02,h*.7,w*.5,h*.96); lin(c,0,0,0,h,[(0,(1,.86,.95,1)),(.6,(1,.55,.80,1)),(1,(.92,.30,.62,1))]); c.fill()
def shard(c,w,h):
    P=[(w*.5,2),(w-4,h*.34),(w*.66,h-3),(w*.22,h*.78),(4,h*.30)]; c.move_to(*P[0]); [c.line_to(*p) for p in P[1:]]; c.close_path(); lin(c,0,0,w,h,[(0,(1,1,1,1)),(1,(.72,.72,.80,1))]); c.fill(); c.move_to(*P[0]); c.line_to(w*.46,h*.46); c.line_to(*P[4]); c.close_path(); c.set_source_rgba(1,1,1,.8); c.fill(); c.move_to(w*.46,h*.46); c.line_to(*P[1]); c.line_to(*P[2]); c.close_path(); c.set_source_rgba(.3,.25,.5,.30); c.fill()
def wing(c,w,h): c.move_to(3,h*.62); c.curve_to(w*.1,h*.05,w*.8,h*-.08,w*.96,h*.16); c.curve_to(w*1.02,h*.42,w*.6,h*.6,w*.3,h*.62); c.curve_to(w*.75,h*.62,w*.82,h*.92,w*.55,h*.96); c.curve_to(w*.28,h*1.0,w*.06,h*.84,3,h*.62); lin(c,0,0,w,h,[(0,(1,1,1,.95)),(.5,(1,.86,.55,.95)),(1,(1,.66,.30,.95))]); c.fill()
shape('FXPetal',64,80,petal); shape('FXShard',72,84,shard); shape('FXWing',96,96,wing)
# ---- UI repairs
import sys; sys.path.insert(0,'/tmp/art'); src=open('/tmp/art/ui.py').read(); O=pickle.load(open('/tmp/art/ui.pkl','rb')); g={}
exec(src.split("# ---- settings/menu panel")[0],g); a=g['a']; em=g['em']; gcut=g['gcut']; colfill=g['colfill']; rr=g['rr']
b=a.copy(); colfill(b,176,418,606,726); poly=[(38,665),(55,640),(75,602),(120,594),(250,590),(390,594),(440,604),(458,640),(473,665),(458,692),(440,726),(390,736),(256,741),(120,736),(72,726),(54,692)]
z,p=gcut(a,(38,590,474,742),poly,pad=0); z[...,:3]=b[p[1]:p[1]+z.shape[0],p[0]:p[0]+z.shape[1]]; m=z[...,3]; n=z.shape[0]; O['StoryButtonGreen']=z
d=em.copy(); colfill(d,464,546,1448,1498); mm=[(388,1424),(396,1384),(430,1352),(505,1338),(580,1352),(614,1384),(622,1424),(612,1470),(560,1500),(505,1508),(450,1500),(398,1470)]; z,p=gcut(em,(384,1334,626,1512),mm,pad=4); z[...,:3]=np.where(z[...,3:]>200,d[p[1]:p[1]+z.shape[0],p[0]:p[0]+z.shape[1]],z[...,:3]); O['DockMapMedallion']=z
# dock redrawn from its own wood + original corner scrolls
s,c=surf(1320,250); 
def R(x,y,w,h,r): c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,1.5*math.pi); c.close_path()
R(4,6,1312,238,104); c.set_source_rgba(.30,.10,.02,1); c.fill(); R(7,8,1306,230,100); lin(c,0,0,0,240,[(0,(1,.90,.50,1)),(.18,(.95,.62,.18,1)),(.5,(1,.82,.38,1)),(1,(.72,.38,.08,1))]); c.fill(); R(21,22,1278,202,88); c.set_source_rgba(.24,.09,.03,1); c.fill()
D=arr(s); mask=np.zeros((250,1320),np.uint8); s2,c2=surf(1320,250); c=c2; R(25,26,1270,194,85); c.set_source_rgba(1,1,1,1); c.fill(); M=arr(s2)[...,3:]/255.
w=cv2.resize(em[1392:1502,626:650],(120,250),interpolation=cv2.INTER_CUBIC); r=np.random.default_rng(5); tex=cv2.resize(r.normal(0,1,(60,40)).astype(np.float32),(1320,250),interpolation=cv2.INTER_CUBIC); fine=cv2.GaussianBlur(r.normal(0,1,(250,1320)).astype(np.float32),(0,0),sigmaX=26,sigmaY=.9)*14
base=np.array([44,66,116],np.float32); sh=np.linspace(1.12,.80,250)[:,None]; wood=np.clip((base[None,None]+ (tex*3+fine*3.2)[...,None]*np.array([.6,.8,1.1]))*sh[...,None],0,255)
for y in (92,160): wood[y-1:y+2]*=.62; wood[y+2:y+4]*=1.18
D[...,:3]=(D[...,:3]*(1-M)+np.clip(wood,0,255)*M).astype(np.uint8); O['StoryDock']=D
pickle.dump(O,open('/tmp/art/ui2.pkl','wb'))
