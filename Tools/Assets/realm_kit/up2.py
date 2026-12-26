import sys,cv2,numpy as np,time; sys.path.insert(0,'/home/claude/sweetrealms/Tools/Assets/shop_picture'); from restore import restore
from scipy import ndimage as nd
def bleed(i):
    if i.shape[2]==3: return i
    a=i[...,3]; q=nd.distance_transform_edt(a<200,return_distances=False,return_indices=True); o=i[...,:3].copy(); o=o[q[0],q[1]]; return o
J=[('C_nobadge','C'),('D_nobadge','D'),('G','G'),('B',None),('B_scene',None)]
for n,al in J:
    t=time.time(); i=cv2.imread(n+'.png',-1)
    if al and i.shape[2]==3: i=np.dstack([i,cv2.imread(al+'.png',-1)[...,3]])
    if n=='B': i=i[...,:3]
    r=restore(bleed(i),'/tmp/up2/RealESRGAN_x4plus_anime_6B.pth'); r=cv2.resize(r,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA)
    if i.shape[2]==4: r=np.dstack([r,cv2.resize(i[...,3],r.shape[1::-1],interpolation=cv2.INTER_CUBIC)])
    cv2.imwrite(n+'2.png',r); print(n,r.shape,round(time.time()-t),flush=True)
