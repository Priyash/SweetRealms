import os,json,shutil,cv2,glob
R='/home/claude/sweetrealms/'; C=R+'SweetRealms/Assets.xcassets/Garden'; M=R+'Art/Masters/Garden/'; os.makedirs(C,exist_ok=True); json.dump({"info":{"author":"xcode","version":1}},open(C+'/Contents.json','w'))
def put(name,src,jpg=False,side=None):
    d=f'{C}/{name}.imageset'; os.makedirs(d,exist_ok=True); f=name+('.jpg' if jpg else '.png'); im=cv2.imread(src,-1)
    if side and max(im.shape[:2])>side: k=side/max(im.shape[:2]); im=cv2.resize(im,None,fx=k,fy=k,interpolation=cv2.INTER_AREA)
    cv2.imwrite(f'{d}/{f}',im,[1,93] if jpg else []); json.dump({"images":[{"filename":f,"idiom":"universal"}],"info":{"author":"xcode","version":1}},open(d+'/Contents.json','w'),indent=1)
    shutil.copy(src,M+name+os.path.splitext(src)[1])
O='/tmp/k/out/'
put('GardenSky',O+'GardenSky.jpg',True)
for n,s in dict(GardenLeft=None,GardenRight=None,TitleGems=None,TitlePowers=None,TitleCollection=None,LogoRibbon=None,ButtonPlay=None,Chest=None,Pedestal=560,CountBadge=260,PageArrow=260,GardenDock=1500,GardenDockLit=300,FrameBlue=None,FramePink=None,CrystalsLeft=None,CrystalsRight=None,PetalsLeft=None,VineLeft=None,DockHome=None,DockAtlas=None,DockPlay=None,DockEvents=None,DockCollection=None,Clock=None).items():
    put(n if n.startswith('Garden') else 'Garden'+n.replace('Dock','Icon') if n.startswith('Dock') else 'Garden'+n,O+n+'.png',side=s)
for f in glob.glob(O+'marks/Landmark*.png'): put(os.path.basename(f)[:-4],f,True)
