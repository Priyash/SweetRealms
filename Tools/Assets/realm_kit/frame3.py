# The two losing frames, from the pieces of frame2.py: one with a plain tray, one open to the ground.
import sys; src2=open('/tmp/m/frame2.py').read(); a=src2.index("lay(leafSide,120,1092"); exec(src2[:a]); rub(np.maximum(poly([(-5,740),(79,740),(79,1300),(-5,1300)]),poly([(1061,740),(1130,740),(1130,1300),(1061,1300)]))); base=f.copy()
X=lambda x,fl:1121-x+19 if fl else x
def corner(kind):
    for fl in (False,True):
        S=lambda r:-r if fl else r
        lay(leafUp,X(204,fl),188,1.0,S(24),not fl); lay(leafSide,X(150,fl),268,.95,S(38),not fl); lay(topLeaf,X(128,fl),228,1.06,S(0),fl); lay(leafSide,X(232,fl),245,.72,S(150),not fl); lay(flower,X(205,fl),236,1.04,S(10),fl)
def foots():
    for fl in (False,True):
        S=lambda r:-r if fl else r
        lay(leafUp,X(92,fl),905,.95,S(-14),not fl); lay(leafSide,X(62,fl),985,1.0,S(6),not fl); lay(leafSide,X(170,fl),1075,.8,S(205),not fl,.88)
        lay(crystal,X(190,fl),1128,.86,S(-26),fl); lay(crystal,X(122,fl),1080,1.08,S(0),not fl); lay(leafSide,X(80,fl),1190,.95,S(24),not fl); lay(leafSide,X(205,fl),1226,.7,S(200),not fl,.92); lay(flower,X(152,fl),1184,1.16,S(12),fl)
def cairo(draw):
    s=C.ImageSurface(C.FORMAT_ARGB32,W,H); c=C.Context(s); c.scale(K,K); draw(c); s.flush(); return np.ndarray((H,W,4),np.uint8,bytes(s.get_data())).astype(np.float32)
def over(t):
    global f; f=t+f*(1-t[...,3:]/255)
def lg(c,y0,y1,*st):
    g=C.LinearGradient(0,y0,0,y1)
    for o,r,gg,b in st: g.add_color_stop_rgb(o,r/255,gg/255,b/255)
    return g
def rr(c,x0,y0,x1,y1,r): c.new_path(); c.arc(x0+r,y0+r,r,math.pi,1.5*math.pi); c.arc(x1-r,y0+r,r,-math.pi/2,0); c.arc(x1-r,y1-r,r,0,math.pi/2); c.arc(x0+r,y1-r,r,math.pi/2,math.pi); c.close_path()
def tube(c,path,w):
    for k,g in ((1.13,(.47,.20,.04)),(1,(.98,.60,.08)),(.60,(1,.74,.18)),(.22,(1,.93,.55))): path(); c.set_line_width(w*k); c.set_source_rgb(*g); c.stroke()
def wall_down():
    """The wall and the side rails go on to the ground."""
    global f
    yy,xx=np.mgrid[0:H,0:W]/K; r2=((xx-570)/330.)**2+((yy-CY)/250.)**2; g=np.exp(-r2*1.25)[...,None]; q=np.float32([116,38,74])*(1-g)+np.float32([238,170,226])*g; e=np.clip(np.minimum(np.minimum(xx-136,1004-xx),1230-yy)/70,0,1)[...,None]; q=np.dstack([q*(.66+.34*e**.6),np.full((H,W,1),255.)]).astype(np.float32)
    m=poly([(136,680),(1004,680),(1004,1226),(136,1226)] if False else [(150,283),(990,283),(1004,310),(1004,1226),(136,1226),(136,310)],1.5)[...,None]/255.; q=np.where(yy[...,None]>1150,q,q); W2=m
    f=q*m+f*(1-m)
    for x0,x1 in ((60,137),(1003,1080)):
        m=np.zeros((H,W,1),np.float32); m[int(735*K):int(1165*K),int(x0*K):int(x1*K)]=1; row=f[int(640*K):int(660*K)].mean(0)[None]; f=row*m+f*(1-m)
    m=poly([(0,1165),(1121,1165),(1121,1300),(0,1300)])[...,None]/255.*(1-W2); f=f*(1-m)
def ground():
    def path(c): c.new_path(); r=62; c.move_to(106,1120); c.line_to(106,1238-r); c.arc_negative(106+r,1238-r,r,math.pi,math.pi/2); c.line_to(1033-r,1238); c.arc_negative(1033-r,1238-r,r,math.pi/2,0); c.line_to(1033,1120)
    def d(c):
        c.save(); c.rectangle(0,1150,1200,200); c.clip(); tube(c,lambda:path(c),40); c.restore()
    over(cairo(d))
def store(n):
    g=f.clip(0,255); g[g[...,3]>244,3]=255; a=g[...,3:]; o=np.dstack([np.where(a>0,g[...,:3]/np.maximum(a,1)*255,0).clip(0,255),a]).round().astype('uint8'); cv2.imwrite(R+f'Art/Masters/Realm/{n}.png',o)
    d=R+f'SweetRealms/Assets.xcassets/Result/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',cv2.resize(o,(1294,1500),interpolation=cv2.INTER_AREA)); open(d+'/Contents.json','w').write(open(d.replace(n+'.im','ResultFrame.im')+'/Contents.json').read().replace('ResultFrame',n))
    A=o[...,3:]/255.; return cv2.resize((o[...,:3]*A+200*(1-A)).astype('uint8'),(780,905),interpolation=cv2.INTER_AREA)
v=[]
TRAY,CY=False,700; f=base.copy(); wall_down(); ground(); corner(0); foots(); v.append(store('ResultFrameOpen'))
TRAY,CY=True,560; f=base.copy(); wall_down(); ground()
def tray2(c):
    rr(c,160,716,980,1236,58); c.set_source(lg(c,716,1236,(0,253,232,212),(1,244,200,164))); c.fill(); tube(c,lambda:rr(c,160,716,980,1236,58),22)
over(cairo(tray2)); corner(0); foots(); v.append(store('ResultFrameTray'))
cv2.imwrite('/tmp/x.jpg',np.hstack(v))
# the plants of the ground alone, to stand before a fox who stands inside the frame
f=np.zeros_like(f); foots(); o=f.clip(0,255); a=o[...,3:]; o=np.dstack([np.where(a>0,o[...,:3]/np.maximum(a,1)*255,0).clip(0,255),a]).round().astype('uint8')[int(780*K):int(1290*K)]
n='ResultPlants'; print('plants units',780/1300*545,1290/1300*545,o.shape); cv2.imwrite(R+f'Art/Masters/Realm/{n}.png',o); d=R+f'SweetRealms/Assets.xcassets/Result/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',cv2.resize(o,(1294,int(1294*o.shape[0]/o.shape[1])),interpolation=cv2.INTER_AREA)); open(d+'/Contents.json','w').write(open(d.replace(n+'.im','ResultFrame.im')+'/Contents.json').read().replace('ResultFrame',n))
