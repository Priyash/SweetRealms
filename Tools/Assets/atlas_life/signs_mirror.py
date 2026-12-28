import cv2,numpy as np
t=[]
for n,ax,side in (('SignEmerald',242,'r'),('SignCrystal',245,'r'),('SignCelestial',246,'l')):
    o=cv2.imread(f'out/{n}.png',-1); a=o[...,3]; cs,_=cv2.findContours((a>120).astype(np.uint8),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); k=np.zeros_like(a); cv2.drawContours(k,cs,-1,255,-1); hole=(cv2.erode(k,np.ones((5,5)))>0)&(a<250)
    c=o[...,:3].copy(); bad=(hole).astype(np.uint8)*255
    if n=='SignEmerald': cv2.circle(bad,(242,232),24,255,-1)
    if n=='SignCelestial': cv2.rectangle(bad,(352,80),(402,200),255,-1); 
    c=cv2.inpaint(c,cv2.dilate(bad,np.ones((5,5))),5,cv2.INPAINT_TELEA); a=np.where(hole,255,a).astype(np.uint8); o=np.dstack([c,a])
    if side=='r': h=o[:,ax:]; m=np.hstack([h[:,::-1],h])
    else: h=o[:,:ax]; m=np.hstack([h,h[:,::-1]])
    ys,xs=np.where(m[...,3]>6); m=m[ys.min():ys.max()+1,xs.min():xs.max()+1]; cv2.imwrite(f'out/{n}.png',m); print(n,m.shape); A=m[...,3:]/255.; v=(m[...,:3]*A+np.float32([170,140,150])*(1-A)).astype(np.uint8); t.append(cv2.copyMakeBorder(v,0,400-v.shape[0],0,8,0))
cv2.imwrite('/tmp/y.jpg',np.hstack(t))
