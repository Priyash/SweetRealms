"""Light and small stones of the board, made by formula: the glow of a lit cell, the trail of a falling jewel, a mote of
light, and seven cut stones with few, large facets, so that they still sparkle when they are only a few points wide."""
import numpy as np,cv2,os,json
X=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../SweetRealms/Assets.xcassets/PowerUps'))
def put(n,rgb,a):
    d=f'{X}/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',np.dstack([np.clip(rgb,0,1)[...,::-1]*255,np.clip(a,0,1)*255]).round().astype(np.uint8),[cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({'images':[{'idiom':'universal','filename':n+'.png'}],'info':{'author':'xcode','version':1}},open(d+'/Contents.json','w')); print(n,a.shape)
def grid(n): y,x=np.mgrid[0:n,0:n]; x=(x+.5-n/2)/(n/2); y=(y+.5-n/2)/(n/2); return x,y,np.hypot(x,y),np.arctan2(y,x)
g=lambda v,m,s: np.exp(-((v-m)/s)**2)
# a lit cell
x,y,r,t=grid(200); k=.30; d=np.hypot(np.maximum(np.abs(x)-(.90-k),0),np.maximum(np.abs(y)-(.90-k),0))-k; a=np.where(d<0,.30+.55*np.exp(d/.20),0)+g(d,-.02,.030)*.75; a=np.maximum(a*np.clip(.02-d,0,.02)/.02,g(np.maximum(d,0),0,.045)*.55*(d>=0)); put('BloomCell',np.ones((200,200,3)),a)
# the trail of what falls: bright at the foot
yy,xx=np.mgrid[0:384,0:96]; v=(yy+.5)/384; h=(xx+.5-48)/48; a=v**2.2*np.clip((1-v)/.03,0,1)*(np.exp(-(h/.30)**2)*.8+np.exp(-(h/.62)**2)*.35)*np.clip((1-np.abs(h))/.2,0,1); put('BloomFall',np.ones((384,96,3)),a)

# a mote: a hard bright heart in a soft halo
x,y,r,t=grid(128); put('BloomMote',np.ones((128,128,3)),np.clip(g(r,0,.16)+g(r,0,.42)*.42,0,1)*np.clip((1-r)/.15,0,1))
# cut stones: crown facets that alternate between dark and bright, a clear table with a slash of light, a glowing rim
def cut(n,deep,main,pale,corners,table=.52,S=512):
    O=np.array(corners,float); O=(O-O.mean(0)); O/=np.abs(O).max(); O*=.86; N=len(O); I=O*table; img=np.zeros((S,S,3),np.float32); a=np.zeros((S,S),np.uint8)
    P=lambda q: np.int32((np.array(q)*[1,-1]*S/2+S/2)*16)
    deep,main,pale=[np.array(c,float)*255 for c in (deep,main,pale)]
    def shade(l): return deep+(main-deep)*min(1,l/.5) if l<.5 else main+(pale-main)*min(1,(l-.5)/.5)
    cv2.fillPoly(a,[P(O)],255,cv2.LINE_AA,4); cv2.fillPoly(img,[P(O*1.05)],tuple(shade(.5)[::-1]),cv2.LINE_AA,4)
    for i in range(N):
        j=(i+1)%N; m=(O[i]+O[j])/2; d=m/np.hypot(*m); l=.44+.46*(d@np.array([-.55,.83]))
        for tri,k in (([O[i],m,I[i]],.10),([m,O[j],I[j]],-.16),([m,I[i],I[j]],.24)): cv2.fillPoly(img,[P(tri)],tuple(shade(np.clip(l+k,0,1))[::-1]),cv2.LINE_AA,4)
    # inner fire: light that entered above leaves below
    yy,xx=np.mgrid[0:S,0:S]; u=(xx-S/2)/(S/2); v=-(yy-S/2)/(S/2); T=np.zeros((S,S),np.uint8); cv2.fillPoly(T,[P(I)],255,cv2.LINE_AA,4); w=(T/255.)[...,None]
    q=np.clip(.62-.55*(v*.8-u*.45)/table*1.0,0,1)[...,None]; tab=main*.92+(pale-main*.92)*q**1.7*.72
    slash=((np.abs(u+v*.55+.16)<.075)|(np.abs(u+v*.55+.02)<.028))[...,None]; tab=tab+(255-tab)*slash*.62
    img=img*(1-w)+tab[...,::-1]*w
    for i in range(N): cv2.line(img,tuple(int(k) for k in P(I[i])),tuple(int(k) for k in P(I[(i+1)%N])),tuple(pale[::-1]),5,cv2.LINE_AA,4); cv2.line(img,tuple(int(k) for k in P(O[i])),tuple(int(k) for k in P(I[i])),tuple((pale*.6+main*.4)[::-1]),3,cv2.LINE_AA,4)
    e=cv2.distanceTransform((a>127).astype(np.uint8),cv2.DIST_L2,5)[...,None]; rim=np.exp(-(e/9.)**2); img=img*(1-rim*.75)+pale[::-1]*rim*.75
    sx,sy=S*.33,S*.30; f=np.exp(-((xx-sx)**2+(yy-sy)**2)/(2*(S*.05)**2))+.9*np.exp(-np.abs(xx-sx)/(S*.012)-np.abs(yy-sy)/(S*.10))+.9*np.exp(-np.abs(yy-sy)/(S*.012)-np.abs(xx-sx)/(S*.10)); f=np.clip(f,0,1)[...,None]; img=img+(255-img)*f
    out=np.dstack([img.clip(0,255),a]).astype(np.float32); out[...,:3]*=out[...,3:]/255; ys,xs=np.where(a>8); m=6; out=out[ys.min()-m:ys.max()+m,xs.min()-m:xs.max()+m]; k=144/max(out.shape[:2]); out=cv2.resize(out,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); out[...,:3]/=np.maximum(out[...,3:],1)/255; put(n,out[...,2::-1]/255,out[...,3]/255)
ngon=lambda n,o=0,sx=1,sy=1:[(sx*np.cos(2*np.pi*i/n+o),sy*np.sin(2*np.pi*i/n+o)) for i in range(n)]
cut('FXJewel1',(.45,0,.10),(1,.08,.28),(1,.80,.86),ngon(6,np.pi/2,.88,1))
cut('FXJewel2',(.55,.14,0),(1,.45,.05),(1,.90,.62),[(0,1.15),(.62,.15),(.70,-.35),(.38,-.85),(-.38,-.85),(-.70,-.35),(-.62,.15)])
cut('FXJewel3',(.62,.32,0),(1,.76,.08),(1,.98,.74),ngon(8,np.pi/8))
cut('FXJewel4',(0,.32,.12),(.06,.86,.34),(.78,1,.82),[(.45,1),(.80,.66),(.80,-.66),(.45,-1),(-.45,-1),(-.80,-.66),(-.80,.66),(-.45,1)])
cut('FXJewel5',(0,.10,.55),(.08,.46,1),(.74,.92,1),[(0,1),(.72,.18),(0,-1),(-.72,.18)],.46)
cut('FXJewel6',(.26,0,.52),(.68,.20,1),(.94,.80,1),[(0,1),(.45,.45),(.45,-.45),(0,-1),(-.45,-.45),(-.45,.45)])
cut('FXJewel7',(0,.30,.42),(.05,.84,.92),(.80,1,1),ngon(5,np.pi/2))
