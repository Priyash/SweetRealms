"""The replay and home buttons of the result panels: one drawn gold ring for both, round and the same size, with the owner's painted sign inside."""
import cv2,numpy as np,cairocffi as C,math,os,sys
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..',''); S=480; OUT=232; IN=184
def ring():
    s=C.ImageSurface(C.FORMAT_ARGB32,S,S); c=C.Context(s); m=S/2
    def disc(r,st,y0=None,y1=None):
        g=C.LinearGradient(0,m-r,0,m+r); [g.add_color_stop_rgb(o,*[v/255 for v in q]) for o,q in st]; c.new_path(); c.arc(m,m,r,0,2*math.pi); c.set_source(g); c.fill()
    disc(OUT,[(0,(176,92,14)),(1,(118,52,8))]); disc(OUT-5,[(0,(255,214,96)),(.45,(250,160,24)),(1,(214,112,10))]); disc(OUT-14,[(0,(255,246,190)),(.22,(255,214,92)),(.6,(255,176,34)),(1,(255,206,84))]); disc(OUT-34,[(0,(236,140,18)),(.5,(222,122,12)),(1,(255,226,132))]); disc(IN+4,[(0,(92,18,70)),(1,(120,40,30))])
    c.set_line_cap(C.LINE_CAP_ROUND)
    for a,b,w,al in ((3.75,4.75,9,.85),(4.95,5.15,8,.7),(.7,1.25,6,.45)): c.new_path(); c.arc(m,m,OUT-23,a,b); c.set_source_rgba(1,1,.92,al); c.set_line_width(w); c.stroke()
    return np.ndarray((S,S,4),np.uint8,bytes(s.get_data())).astype(np.float32)
y,x=np.mgrid[0:S,0:S]; d=np.hypot(x+.5-S/2,y+.5-S/2); q=np.clip(IN-d+.5,0,1)[...,None]
for n,(cx,cy,r) in {'ResultReplay':(205,196,141),'ResultHome':(210.5,208,138)}.items():
    f=R+f'Art/Masters/Realm/{n}.png'; b=f'/tmp/m/{n}_first.png'
    if not os.path.exists(b): cv2.imwrite(b,cv2.imread(f,-1))
    i=cv2.imread(b,-1)[...,:3]; k=IN/r; p=cv2.warpAffine(i,np.float64([[k,0,S/2-cx*k],[0,k,S/2-cy*k]]),(S,S),flags=cv2.INTER_CUBIC).astype(np.float32); g=ring(); o=np.dstack([p*q+g[...,:3]*(1-q),np.maximum(g[...,3:],q*255)]); a=o[...,3:]; o[...,:3]=np.where((a>0)&(q==0),o[...,:3]/np.maximum(a,1)*255,o[...,:3]); o=o.clip(0,255).astype(np.uint8); cv2.imwrite(f,o); cv2.imwrite(R+f'SweetRealms/Assets.xcassets/Result/{n}.imageset/{n}.png',o)
