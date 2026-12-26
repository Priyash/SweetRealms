from m1 import *
C,D=L('C_nobadge'),L('D_nobadge'); B=cv2.imread('B2.png'); Bs=cv2.imread('B_scene2.png')
J=dict(ItemWand=(C,(126,432,372,690)),ItemHammer=(C,(442,430,682,672)),ItemBomb=(C,(768,382,1028,676)),ItemShuffle=(C,(126,794,366,990)),ItemHourglass=(C,(464,776,674,1000)),ItemRocket=(C,(738,776,1012,980)),
 ItemRainbow=(D,(130,440,366,650)),ItemStar=(D,(436,428,694,650)),ItemLightning=(D,(764,436,998,650)),ItemBlast=(D,(124,766,360,970)),ItemWrapped=(D,(448,772,690,970)),ItemColorBomb=(D,(772,764,1000,970)))
for n,(im,b) in J.items(): i=crop(im,b); cv2.imwrite(f'out/_{n}.png',i); save(n,i,crisp(big(matte(i[...,:3]))))
for n,b in dict(HomeLogo=(222,128,858,400),HomeGift=(908,240,1058,362),HomeCrown=(908,416,1058,512),HomeTrophy=(904,780,1052,892),HomeAvatar=(12,16,222,230),HomeGear=(970,40,1084,142)).items(): i=crop(B,b); save(n,i,crisp(big(matte(i))))
b=(0,440,640,1050); f=cv2.imread('fox_a.png',0).astype(np.float32)/255; f=cv2.resize(f,B.shape[1::-1],interpolation=cv2.INTER_CUBIC); save('HomeFox',crop(B,b),crisp(crop(f,b),.3,.8))
