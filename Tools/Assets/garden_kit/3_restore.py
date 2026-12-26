import sys,cv2; sys.path.insert(0,'/home/claude/sweetrealms/Tools/Assets/shop_picture')
from restore import restore
for n in sys.argv[1:]: cv2.imwrite(n+'4.png',restore(cv2.imread(n+'.png')[...,:3],'/tmp/up2/RealESRGAN_x4plus_anime_6B.pth'))
