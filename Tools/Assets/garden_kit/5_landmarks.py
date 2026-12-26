import sys; sys.path.insert(0,'/home/claude/sweetrealms/Tools/Assets/shop_picture')
from cut import *; from restore import restore
import os; os.makedirs('out/marks',exist_ok=True); q=[]
W={'E':('WorldPreviewEmerald',0),'C':('WorldPreviewCrystal',655),'S':('WorldPreviewCelestial',1406)}
for lv,r,b in [(3,'E',(0,650,150,800)),(5,'E',(0,470,185,655)),(7,'E',(498,295,655,452)),(10,'E',(297,250,507,460)),(13,'C',(1246,535,1405,694)),(15,'C',(730,530,920,720)),(17,'C',(662,298,812,448)),(20,'C',(1030,165,1345,480)),(23,'S',(1668,895,1818,1045)),(25,'S',(1408,785,1598,975)),(27,'S',(1492,190,1642,340)),(30,'S',(1770,132,2045,407))]:
    f,o=W[r]; im=cv2.imread(f'/tmp/art/out/{f}.jpg'); k=im.shape[0]/1200; a,t,c,d=[int(round(v*k)) for v in (b[0]-o,b[1],b[2]-o,b[3])]; p=im[t:d,max(0,a):c]
    if p.shape[0]<500: p=restore(p,'/tmp/up2/RealESRGAN_x4plus_anime_6B.pth')
    p=cv2.resize(p,(512,512),interpolation=cv2.INTER_AREA); cv2.imwrite(f'out/marks/Landmark{lv}.png',p); q.append(cv2.resize(p,(310,310),interpolation=cv2.INTER_AREA))
cv2.imwrite('/tmp/art/q.png',np.vstack([np.hstack(q[:6]),np.hstack(q[6:])]))
