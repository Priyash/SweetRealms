"""Cuts every pose into its parts along the outlines of skeleton.py. The cut snaps to the painted edges, and whatever a
part hides is painted on underneath, so nothing tears when it moves. Writes the textures, the closed eyes and CastRigs."""
import cv2,numpy as np,os,sys,json
from scipy import ndimage as nd
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from skeleton import POSES,HEAD
ROOT=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../..')); SRC=os.environ.get('CAST_SRC',ROOT+'/Art/Cast/Whole'); OUT=os.environ.get('CAST_OUT','/tmp/k/parts')
os.makedirs(OUT,exist_ok=True)
def cut(name):
    p=POSES[name]; im=cv2.imread(f'{SRC}/{name}.png',-1); h,w=im.shape[:2]; A=im[...,3]/255.; rgb=im[...,:3].astype(np.float32)
    order=[('body',0)]+[(l[0],l[1]) for l in p['layers']]; ids={n:i+1 for i,(n,_) in enumerate(order)}
    lab=np.where(A>.02,1,0).astype(np.int32)
    for n,z,o,*_ in sorted(p['layers'],key=lambda l:l[1]):
        m=np.zeros((h,w),np.uint8); cv2.fillPoly(m,[np.int32([(x*w,(1-y)*h) for x,y in o])],1); lab[(m>0)&(A>.02)]=ids[n]
    # the outlines are drawn by eye: let the painted edges decide inside a narrow band
    k=max(3,int(h*.013)); mark=np.zeros_like(lab)
    for i in ids.values():
        e=nd.binary_erosion(lab==i,iterations=k,border_value=1)|((lab==i)&~nd.binary_dilation((lab!=i)&(lab>0),iterations=k)); mark[e]=i
    solid=cv2.bilateralFilter(np.where(A[...,None]>.5,rgb,110).astype(np.uint8),7,30,5); mark[A<=.02]=99; ws=cv2.watershed(solid,mark.copy())
    bad=ws<=0; ind=nd.distance_transform_edt(bad,return_distances=False,return_indices=True); ws=ws[tuple(ind)]; ws=np.where(A<=.02,0,np.where(ws==99,lab,ws))
    # crumbs go to their neighbours
    for i in ids.values():
        l,c=nd.label(ws==i); z=np.bincount(l.ravel()); z[0]=0
        if c>1:
            keep=z>=max(z.max()*(.20 if i==ids['body'] else .10),1); crumbs=(l>0)&~keep[l]; ws[crumbs]=-1
    b=ws==ids['body']; core=nd.binary_dilation(nd.binary_opening(b,iterations=max(3,int(h*.006))),iterations=int(h*.014)); ws[b&~core]=-1
    ind=nd.distance_transform_edt(ws==-1,return_distances=False,return_indices=True); ws=ws[tuple(ind)]; ws[A<=.02]=0
    out=[]; depth=dict(order)
    for n,z in order:
        i=ids[n]; own=ws==i
        if own.sum()<60: print('empty',name,n); continue
        above=np.isin(ws,[ids[q] for q,zz in order if zz>z and q!=n]); under=np.isin(ws,[ids[q] for q,zz in order if zz<z])|(ws==0)
        reach=h*((.10 if name not in ('ReefIdle','EmberIdle') else .045) if n=='body' else .075); d,ind=nd.distance_transform_edt(~own,return_indices=True); hid=above&(d<reach)
        if n not in('body','head'):
            # a limb is only covered where it joins; further out nothing may peep out when it swings
            rx,ry=next(l[3] for l in p['layers'] if l[0]==n); tx,ty=next(l[4] for l in p['layers'] if l[0]==n); yy,xx=np.mgrid[0:h,0:w]; far=np.hypot(xx-rx*w,yy-(1-ry)*h)/max(1,np.hypot((tx-rx)*w,(ty-ry)*h)); hid&=d<reach*np.clip(1.15-far*2.1,.10,1)*(.6 if n.startswith('arm') else 1)
        if n=='body': hid[:max(0,int((1-p['body'][0][1]-.09)*h))]=False
        l_,c_=nd.label(own|hid); has=np.zeros(c_+1,bool); has[np.unique(l_[own])]=True; hid&=has[l_]
        # soft towards what lies behind it, solid where something in front covers the cut
        solidm=(own|hid).astype(np.float32); soft=cv2.GaussianBlur(solidm,(0,0),1.1)*1.0; soft=np.clip((soft-.18)/.64,0,1); a=np.where(under|~(own|hid),soft,solidm); a=np.where(own|under|hid,a,0)*np.where(hid,1,A if True else 1)
        fade=np.clip((reach-d)/(reach*.25),0,1); a=np.where(hid,a*fade,a)
        inner=nd.binary_erosion(own&(A>.9),iterations=2); 
        if inner.sum()<30: inner=own
        ind2=nd.distance_transform_edt(~inner,return_distances=False,return_indices=True); near=rgb[tuple(ind2)]; f1=cv2.GaussianBlur(near,(0,0),h*.006); col=np.where(own[...,None]&(A[...,None]>.05),rgb,f1)
        col=np.where((hid&(d<3))[...,None],(near+f1)/2,col)
        ys,xs=np.where(a>.02); x0,x1,y0,y1=max(0,xs.min()-3),min(w,xs.max()+4),max(0,ys.min()-3),min(h,ys.max()+4)
        out.append(dict(name=n,z=z,box=(x0/w,1-y1/h,(x1-x0)/w,(y1-y0)/h),px=np.dstack([np.clip(col,0,255),a*255]).round().astype(np.uint8)[y0:y1,x0:x1],at=(x0,y0)))
    return out,(w,h),ws
def show(name,parts,size):
    w,h=size; rng=np.random.default_rng(1); o=np.zeros((h,w,3))+np.array([110,100,90]); e=np.zeros((h,int(w*1.5),3))+np.array([110,100,90])
    for q in sorted(parts,key=lambda q:q['z']):
        x,y=q['at']; a=q['px'][...,3:]/255.; H,W=a.shape[:2]; o[y:y+H,x:x+W]=o[y:y+H,x:x+W]*(1-a)+q['px'][...,:3]*a
    return o.astype(np.uint8)

def old():
    """Eyes, small joints and hands as they were measured for the first version."""
    return json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'measures.json')))
def lids(name,im,eyes,blink=None):
    """Two pictures that lie over the eyes: half shut and shut. The lid is the skin round the eye, closed over it."""
    h,w=im.shape[:2]; base=im[...,:3].copy(); out=[]
    m=np.zeros((h,w),np.uint8)
    E=[(x*w,(1-y)*h,ew*w/2,eh*h/2) for x,y,ew,eh in eyes]
    for x,y,a,b in E: cv2.ellipse(m,(int(x),int(y)),(int(a*1.22),int(b*1.24)),0,0,360,255,-1)
    k=.25; sm=cv2.resize(base,None,fx=k,fy=k,interpolation=cv2.INTER_AREA); mm=(cv2.resize(m,(sm.shape[1],sm.shape[0]))>10).astype(np.uint8)
    # a smooth skin: relax the colours from the rim inwards, without the dark lashes
    lum=sm.max(2); dark=(lum<np.percentile(lum[(nd.binary_dilation(mm,iterations=5)>0)&(mm==0)],35))&(nd.binary_dilation(mm,iterations=5)>0); hole=(mm>0)|dark; f=sm.astype(np.float32); ind=nd.distance_transform_edt(hole,return_distances=False,return_indices=True); f=f[tuple(ind)]
    for _ in range(260): g=cv2.blur(f,(3,3)); f=np.where(hole[...,None],g,f)
    skin=cv2.resize(f,(w,h),interpolation=cv2.INTER_CUBIC); yy,xx=np.mgrid[0:h,0:w].astype(np.float32)
    lash=np.array(LASH.get(name[:3],(18,28,58)),np.float32)
    for share in (.52,1.0):
        c=skin.copy(); a=np.zeros((h,w),np.float32)
        for q,(x,y,rx,ry) in enumerate(E):
            u=(xx-x)/(rx*1.10); v=(yy-y)/(ry*1.10); inside=np.clip((1-np.sqrt(u*u+v*v))*min(rx,ry)/1.6+.5,0,1)
            arch=np.clip(1-u*u,0,1); line=y+ry*((-1+share*1.55)+(.42*share if share==1 else .10)*(arch-.5)*1.0)
            lid=(inside if share==1 else np.clip((line-yy)/1.5+.5,0,1)*inside); shade=1-.16*np.exp(-((yy-(line-ry*.32))/(ry*.35))**2)+.07*np.exp(-((yy-(y-ry*.55))/(ry*.35))**2)
            c=np.where((lid>0)[...,None],c*np.where(lid>0,shade,1)[...,None],c)
            wide=np.clip(1-np.abs(u)**4,0,1); thick=ry*(.13+.07*(-u if q==0 else u)*.6); stroke=np.clip((thick*wide-np.abs(yy-line))/1.4+.5,0,1)*(np.abs(u)<.985)
            # three lashes at the outer corner
            side=-1 if q==0 else 1
            for j,(px,ln,an) in enumerate([(.93,.42,.35),(.74,.36,.75),(.52,.28,1.1)]):
                sx,sy=x+side*px*rx*1.05,y+ry*((-1+share*1.55)+(.42*share if share==1 else .10)*((1-(px*.95)**2)-.5)); dx,dy=side*np.cos(an),np.sin(an)*(1 if share==1 else -.6); L=ry*ln
                t=np.clip(((xx-sx)*dx+(yy-sy)*dy)/L,0,1); dist=np.hypot(xx-sx-t*L*dx,yy-sy-t*L*dy); stroke=np.maximum(stroke,np.clip((ry*.085*(1-t)-dist)/1.2+.5,0,1)*(dist<ry*.12))
            c=c*(1-stroke[...,None])+lash*stroke[...,None]; a=np.maximum(a,np.maximum(lid,stroke))
        if blink is not None and share==1: c,a=blink
        ys,xs=np.where(a>.02); x0,x1,y0,y1=max(0,xs.min()-3),xs.max()+4,max(0,ys.min()-3),ys.max()+4
        out.append(((x0/w,1-y1/h,(x1-x0)/w,(y1-y0)/h),np.dstack([np.clip(c,0,255),a*255]).round().astype(np.uint8)[y0:y1,x0:x1]))
    return out
LASH=dict(Spa=(16,22,44),Wiz=(16,22,44),Pet=(30,20,50),Nov=(40,34,52),Sky=(60,24,28),Hoo=(24,26,44),Pip=(20,18,50),Fro=(70,40,50),Sol=(60,28,48),Oak=(20,34,52),Ree=(40,60,150),Emb=(20,18,50))
def rim(px):
    """Light along the edge, strongest from the upper right, where the magic is."""
    a=cv2.copyMakeBorder(px[...,3],12,12,12,12,cv2.BORDER_CONSTANT).astype(np.float32)/255; a=cv2.resize(a,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA); inn=cv2.GaussianBlur(a,(0,0),5); gx=cv2.Sobel(inn,cv2.CV_32F,1,0,ksize=5)/20; gy=cv2.Sobel(inn,cv2.CV_32F,0,1,ksize=5)/20
    r=np.clip(-(gx*.75)+gy*.66,0,None)*1.0+.25*np.hypot(gx,gy); r=np.clip(r*2.1,0,1)*a; r=cv2.GaussianBlur(r,(0,0),.8); r=r[6:-6,6:-6]; return np.dstack([np.full(r.shape,255,np.uint8)]*3+[(r*255).astype(np.uint8)])
def generate(assets,only=None):
    import shutil,re
    M=old(); T=assets+'/CastParts'; only or shutil.rmtree(T,ignore_errors=True); os.makedirs(T,exist_ok=True); open(T+'/Contents.json','w').write('{"info":{"author":"xcode","version":1}}')
    def put(n,px):
        d=f'{T}/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',px,[cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({'images':[{'idiom':'universal','filename':n+'.png'}],'info':{'author':'xcode','version':1}},open(d+'/Contents.json','w'))
    f=lambda v:('%.4f'%v).rstrip('0').rstrip('.') if abs(v)>5e-5 else '0'
    L=['import CoreGraphics','','/// Every pose, cut into parts on bones. Written by Tools/Assets/realm_kit/cast/parts.py; do not edit by hand.','/// Lengths are heights of the standing character, measured from the point between its feet.','extension CastPose {','    private typealias P = CastPart','    private typealias J = CastJoint','    private static func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }','    private static func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x, y: y, width: w, height: h) }','']
    names=[n for n in POSES if n!='SparkBlink']; members={}
    for n in names: members.setdefault(re.match('[A-Z][a-z]+',n).group(0),[]).append(n)
    L.append('    static let all: [String: CastPose] = ['+', '.join(f'"{n}": {n[0].lower()+n[1:]}' for n in names)+']'); L.append('')
    start=len(L)
    for n in only or names:
        parts,(w,h),_=cut(n); m=M[n]; W,H=m['size']; fx,fy=m['foot']; U=lambda p:((p[0]-fx)*W,(p[1]-fy)*H); pt=lambda p:'at(%s, %s)'%tuple(map(f,U(p))); bx=lambda b:'box(%s, %s, %s, %s)'%(f((b[0]-fx)*W),f((b[1]-fy)*H),f(b[2]*W),f(b[3]*H))
        rows=[]; q=POSES[n]; bones={l[0]:(l[3],l[4]) for l in q['layers']}
        for r in sorted(parts,key=lambda r:r['z']):
            key=r['name'][0].upper()+r['name'][1:]; put(n+key,r['px']); root,tip=bones.get(r['name'],(q['body'][0],(q['body'][0][0],1))) if r['name']!='body' else ((fx,fy),q['body'][0])
            if r['name'] in('head','body'): put(n+key+'Rim',rim(r['px']))
            rows.append(f'P("{key}", {r["z"]}, {bx(r["box"])}, {pt(root)}, {pt(tip)})')
        eyes=m.get('eyes',[]); lid=''
        if eyes:
            im=cv2.imread(f'{SRC}/{n}.png',-1); blink=None
            if n=='SparkIdle':
                b=cv2.imread(f'{SRC}/SparkBlink.png',-1); mb=M['SparkBlink']; bw,bh=b.shape[1],b.shape[0]; sx=W/w/(mb['size'][0]/bw); sy=H/h/(mb['size'][1]/bh); A=np.float32([[sx,0,mb['foot'][0]*bw-fx*w*sx],[0,sy,(1-mb['foot'][1])*bh-(1-fy)*h*sy]]); al=cv2.warpAffine(b,A,(w,h),flags=cv2.INTER_CUBIC|cv2.WARP_INVERSE_MAP)
                g=lambda i:cv2.cvtColor(i[...,:3],cv2.COLOR_BGR2GRAY).astype(np.float32)/255; warp=np.eye(2,3,dtype=np.float32); mask=np.zeros((h,w),np.uint8); mask[int(h*.02):int(h*.52),int(w*.35):]=255
                for x,y,a,c in eyes: cv2.ellipse(mask,(int(x*w),int((1-y)*h)),(int(a*w*.75),int(c*h*.8)),0,0,360,0,-1)
                try: _,warp=cv2.findTransformECC(g(im),g(al),warp,cv2.MOTION_AFFINE,(3,120,1e-6),mask,5); al=cv2.warpAffine(al,warp,(w,h),flags=cv2.INTER_CUBIC|cv2.WARP_INVERSE_MAP)
                except cv2.error as e: print('ecc',e)
                a=np.zeros((h,w),np.float32)
                for x,y,ew,eh in eyes: t=np.zeros((h,w),np.float32); cv2.ellipse(t,(int(x*w),int((1-y)*h)),(int(ew*w*.66),int(eh*h*.68)),0,0,360,1,-1); a=np.maximum(a,cv2.GaussianBlur(t,(0,0),5))
                blink=(al[...,:3].astype(np.float32),a)
            two=lids(n,im,eyes,blink); [put(n+k,p) for k,(_,p) in zip(('LidHalf','LidShut'),two)]; lid=', lids: ['+', '.join(bx(b) for b,_ in two)+']'
        js=[]
        for kind,px,py,tx,ty,wd in m.get('joints',[]):
            head=kind in('ear','hat','beard') or (kind=='hair' and not any(k.startswith('hair') for k in bones)); layered={'tail','wing','paw'}
            if kind in layered or (kind=='hair' and not head) or (n.startswith('Nova') and kind=='ear') or (kind=='cloth' and any(k in bones for k in('cloak','scarf')) and tx>.8): continue
            js.append(f'J(.{kind}, {pt((px,py))}, {pt((tx,ty))}, {f(wd)}, "{"Head" if head else "Body"}")')
        aura='' if n in('WizardCast',) or not m.get('aura') else ', orb: '+bx(m['aura'])
        hand=', hand: '+pt(m['hand']) if m.get('hand') else ''
        L+=[f'    private static let {n[0].lower()+n[1:]} = CastPose(parts: [','        '+',\n        '.join(rows),'    ],',f'        head: [{", ".join(pt(p) for p in q["head"])}],',f'        body: [{", ".join(pt(p) for p in q["body"])}]'+(f',\n        joints: [{", ".join(js)}]' if js else '')+lid+aura+hand+(', flies: true' if m.get('flies') else '')+')']
        print(n,len(rows),flush=True)
    if only:
        # new poses join the file; what is there stays as it is
        f_=ROOT+'/SweetRealms/CastPoses.swift'; s=open(f_).read()
        for n in only: s=s.replace('"HootCheer": hootCheer',f'"{n}": {n[0].lower()+n[1:]}, "HootCheer": hootCheer')
        open(f_,'w').write(s.rstrip()[:-1]+'\n'.join(L[start:])+'\n}\n'); return
    L.append('}'); open(ROOT+'/SweetRealms/CastPoses.swift','w').write('\n'.join(L)+'\n')
if '--add' in sys.argv: generate(ROOT+'/SweetRealms/Assets.xcassets',sys.argv[sys.argv.index('--add')+1:]); sys.exit()
if '--write' in sys.argv: generate(ROOT+'/SweetRealms/Assets.xcassets'); sys.exit()
if __name__=='__main__':
    names=sys.argv[1:] or list(POSES); rows=[]
    for n in names:
        parts,size,ws=cut(n); w,h=size; tiles=[show(n,parts,size)]+[]
        for q in sorted(parts,key=lambda q:q['z']):
            t=np.zeros((h,w,3))+np.array([60,170,60]); x,y=q['at']; a=q['px'][...,3:]/255.; H,W=a.shape[:2]; t[y:y+H,x:x+W]=t[y:y+H,x:x+W]*(1-a)+q['px'][...,:3]*a; t=t.astype(np.uint8); cv2.putText(t,q['name'],(8,40),0,1.2,(255,255,255),3); tiles.append(t)
        rows.append([cv2.resize(t,(int(w*300/h),300),interpolation=cv2.INTER_AREA) for t in tiles])
    R=[np.hstack(r) for r in rows]; W=max(r.shape[1] for r in R); cv2.imwrite('/tmp/x.jpg',np.vstack([np.pad(r,((0,4),(0,W-r.shape[1]),(0,0))) for r in R]))
