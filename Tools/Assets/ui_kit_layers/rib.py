import cv2,numpy as np
A='/home/claude/sweetrealms/ui-kit/public/art/'; r=cv2.imread(A+'ribbon.webp',-1); H,W=r.shape[:2]
P=np.array([(196,120),(280,88),(480,51),(684,37),(888,51),(1088,88),(1172,120),(1150,215),(1130,268),(1104,240),(960,208),(684,192),(408,208),(264,240),(238,268),(218,215)],np.int32)
z=np.zeros((H,W),np.uint8); cv2.fillPoly(z,[P],255,cv2.LINE_AA); a=cv2.GaussianBlur(z.astype(np.float32)/255,(0,0),5)[...,None]
x=np.arange(W); u=np.abs(x-684)/490; top=37+83*u**2.0; bot=192+60*u**2; t=np.clip((np.arange(H)[:,None]-top)/(bot-top),0,1)
c0,c1,c2=[np.array(v,np.float32) for v in ((214,74,214),(190,42,176),(150,24,132))]   # BGR: lit shoulder, face, lower roll
t=t[...,None]; col=np.where(t<.35,c0+(c1-c0)*(t/.35),c1+(c2-c1)*((t-.35)/.65)**1.6)
sh=(1-.34*np.clip((u-.72)/.28,0,1)**1.3)+.05*np.sin(x/61.)+.035*np.sin(x/23.+1); col=col*sh[None,:,None]
g=np.exp(-((t-.13)/.06)**2)*.16*(1-np.clip((u-.8)/.2,0,1))[None,:,None]; col=col+(255-col)*g
o=r.astype(np.float32); o[...,:3]=o[...,:3]*(1-a)+col*a; o[...,3:]=np.maximum(o[...,3:],a*255); cv2.imwrite(A+'ribbon.webp',o.clip(0,255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,93])
k=o[...,3:]/255; cv2.imwrite('c.jpg',o[...,:3]*k+np.array([80,40,70])*(1-k))
