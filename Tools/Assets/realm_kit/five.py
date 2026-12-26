import cv2,numpy as np,sys
sys.path.insert(0,'/home/claude/sweetrealms/Tools/Assets/shop_picture'); R='/home/claude/sweetrealms/'
def out(n,i,cat='Realm'):
    if cat=='Realm': cv2.imwrite(R+f'Art/Masters/Realm/{n}.png',i)
    cv2.imwrite(R+f'SweetRealms/Assets.xcassets/{cat}/{n}.imageset/{n}.png',i)
def soft(i,s=.8):
    b=i.copy(); m=(i[...,3]>200).astype(np.uint8); c=i[...,:3].copy(); c[m==0]=0; k=np.ones((3,3),np.uint8) # colour runs out under the edge
    for _ in range(4):
        d=cv2.dilate(c,k); md=cv2.dilate(m,k); c[(m==0)&(md>0)]=d[(m==0)&(md>0)]; m=md
    b[...,:3]=np.where(i[...,3:]>200,i[...,:3],c); b[...,3]=cv2.GaussianBlur(cv2.erode(i[...,3],k),(0,0),s); return b
for n in ('PanelPill','MenuPlate'): out(n,soft(cv2.imread(R+f'Art/Masters/Realm/{n}.png',-1)))
p='/home/claude/sweetrealms/SweetRealms/Assets.xcassets/Storybook/NavInbox.imageset/NavInbox.png'; i=cv2.imread(p,-1); i=cv2.copyMakeBorder(i,5,5,5,5,cv2.BORDER_CONSTANT,value=(0,0,0,0)); out('NavInbox',soft(i),'Storybook')
i=cv2.imread(R+'Art/Masters/Realm/PanelPedestal.png',-1); h,w=i.shape[:2]; x=(np.arange(w)+.5)/w*2-1; foot=h-46+46*np.sqrt(np.clip(1-x*x,0,1))-2; m=np.clip(foot[None]-np.arange(h)[:,None],0,1); i[...,3]=(i[...,3]*m).astype('uint8'); out('PanelPedestal',i)
