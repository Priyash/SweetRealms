"""Home comes alive: the water's mask (red falls, green lake), the small island by itself, and the sky without it. Units: the scene is 783 x 1700."""
import cv2,numpy as np,os,shutil,json
A='/home/claude/sweetrealms/'; S='/tmp/m/HomeScene_first.jpg'
if not os.path.exists(S): shutil.copy(A+'Art/Masters/Realm/HomeScene.jpg',S)
i=cv2.imread(S); H,W=i.shape[:2]; k=H/1700; hs=cv2.cvtColor(i,cv2.COLOR_BGR2HSV); h,s,v=[hs[...,c].astype(int) for c in range(3)]
def P(L): m=np.zeros((H,W),np.uint8); cv2.fillPoly(m,[np.int32(np.array(L)*k)],255); return m>0
fall=(h>=84)&(h<=112)&(v>165)&(P([(208,812),(300,808),(292,838),(262,862),(232,860),(212,842)])|P([(352,884),(388,884),(388,1004),(346,1004)])|P([(450,826),(484,826),(488,878),(448,878)])|P([(494,826),(522,826),(530,884),(494,884)])|P([(560,828),(584,828),(584,872),(562,872)])|P([(508,870),(560,868),(598,884),(606,950),(602,1000),(570,1022),(556,1042),(512,1048),(536,960)]))
fall=cv2.morphologyEx(fall.astype(np.uint8)*255,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8)); fall=cv2.GaussianBlur(cv2.erode(fall,np.ones((5,5),np.uint8)),(0,0),6)
lake=P([(395,1092),(480,1060),(783,1058),(783,1236),(700,1232),(640,1210),(560,1196),(470,1190),(385,1180),(378,1140)])&(h>=88)&(h<=118)&(s>60); lake=cv2.morphologyEx(lake.astype(np.uint8)*255,cv2.MORPH_CLOSE,np.ones((15,15),np.uint8)); lake=cv2.morphologyEx(lake,cv2.MORPH_OPEN,np.ones((9,9),np.uint8)); lake[P([(448,1112),(486,1106),(530,1128),(534,1156),(500,1160),(450,1136)])]=0; lake=cv2.GaussianBlur(lake,(0,0),12)
m=np.dstack([np.zeros_like(fall),lake,fall]); m=cv2.resize(m,(440,round(440*H/W)),interpolation=cv2.INTER_AREA)
isle=cv2.imread('/tmp/m/HomeIsle.png',-1); a=isle[...,3]; y0,x0=int(618*k),int(118*k); bm=np.zeros((H,W),np.uint8); bm[y0:y0+a.shape[0],x0:x0+a.shape[1]]=cv2.dilate(a,np.ones((45,45),np.uint8)); bm[P([(140,622),(240,622),(256,700),(128,700)])]=255
z=.125; sm=cv2.resize(i,None,fx=z,fy=z,interpolation=cv2.INTER_AREA); f=cv2.inpaint(sm,(cv2.resize(bm,sm.shape[1::-1])>8).astype(np.uint8)*255,14,cv2.INPAINT_TELEA); f=cv2.resize(cv2.GaussianBlur(f,(0,0),3),(W,H),interpolation=cv2.INTER_CUBIC); w=cv2.GaussianBlur(bm,(0,0),9)[...,None]/255.; g=((i*(1-w)+f*w)+np.random.default_rng(1).normal(0,1.0,i.shape)*w).clip(0,255).astype(np.uint8)
def put(n,im,ext='png',q=[]):
    d=A+f'SweetRealms/Assets.xcassets/Realm/{n}.imageset'; os.makedirs(d,exist_ok=True); cv2.imwrite(f'{d}/{n}.{ext}',im,q); json.dump(dict(images=[dict(filename=f'{n}.{ext}',idiom='universal')],info=dict(author='xcode',version=1)),open(d+'/Contents.json','w'),indent=1)
cv2.imwrite(A+'Art/Masters/Realm/HomeScene.jpg',g,[1,95]); put('HomeScene',cv2.resize(g,(1321,2868),interpolation=cv2.INTER_AREA),'jpg',[1,91]); cv2.imwrite(A+'Art/Masters/Realm/HomeIsland.png',isle); put('HomeIsland',isle); cv2.imwrite(A+'Art/Masters/Realm/HomeWater.png',m); put('HomeWater',m)
