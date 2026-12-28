import cv2,numpy as np,json,os,math,cairocffi as cairo
AS='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/'
def put(folder,n,im):
    d=f'{AS}{folder}/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.png',im,[cv2.IMWRITE_PNG_COMPRESSION,9]); json.dump({'images':[{'filename':f'{n}.png','idiom':'universal'}],'info':{'author':'xcode','version':1}},open(d+'/Contents.json','w'),indent=2)
for k in range(1,5): put('AtlasLife',f'BridgeStone{k}',cv2.imread(f'fin/BridgeStone{k}.png',-1))
i=cv2.imread(AS+'Blockers/ChainBlocker.imageset/ChainBlocker.png',-1); s=512/300
P=lambda q:np.int32([((x)*s*16,(y-310)*s*16) for x,y in q])
m=np.zeros(i.shape[:2],np.uint8); cv2.fillPoly(m,[P([(86,460),(98,454),(103,446),(104,428),(112,413),(127,405),(146,402),(166,405),(181,413),(189,428),(190,446),(196,454),(208,458),(215,470),(211,536),(199,551),(101,551),(90,538)])],255,cv2.LINE_AA,4); h=np.zeros_like(m); cv2.fillPoly(h,[P([(123,451),(122,434),(130,424),(146,420),(162,424),(171,434),(170,451)])],255,cv2.LINE_AA,4)
a=cv2.GaussianBlur(cv2.subtract(m,h),(0,0),.9); ys,xs=np.where(a>8); p=np.dstack([i[...,:3],a])[ys.min():ys.max()+1,xs.min():xs.max()+1]; put('AtlasLife','GateLock',p); print(p.shape)
def link(front):
    W,H=(84,120) if front else (40,120); f=cairo.ImageSurface(cairo.FORMAT_ARGB32,W,H); c=cairo.Context(f)
    def cap(x,y,w,h): r=min(w,h)/2; c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,1.5*math.pi); c.close_path()
    w=20
    if front:
        for lw,col in ((w+5,(.42,.18,.03)),(w,(.86,.50,.08)),(w*.62,(1,.74,.20)),(w*.22,(1,.95,.62))):
            cap(3+w/2,3+w/2,W-6-w,H-6-w); c.set_line_width(lw); c.set_source_rgb(*col); 
            if lw==w*.22: c.translate(-2,-2.5)
            c.stroke()
    else:
        cap(4,2,W-8,H-4); c.set_source_rgb(.42,.18,.03); c.fill(); g=cairo.LinearGradient(6,0,W-6,0); [g.add_color_stop_rgb(*q) for q in ((0,.80,.44,.06),(.32,1,.90,.50),(.55,1,.72,.18),(1,.62,.30,.04))]; cap(6.5,4.5,W-13,H-9); c.set_source(g); c.fill()
    b=np.frombuffer(f.get_data(),np.uint8).reshape(H,W,4).astype(np.float32); al=b[...,3:]/255; return np.dstack([np.where(al>0,b[...,:3]/np.maximum(al,1e-3),0).clip(0,255),b[...,3]]).round().astype(np.uint8)
put('AtlasLife','ChainLinkFront',link(True)); put('AtlasLife','ChainLinkSide',link(False))
v=[p,link(True),link(False)]; c=np.full((270,520,3),110,np.uint8); x=8
for q in v: h,w=q.shape[:2]; r=c[5:5+h,x:x+w]; r[:]=r*(1-q[...,3:]/255.)+q[...,:3]*(q[...,3:]/255.); x+=w+12
cv2.imwrite('/tmp/x.png',c)
