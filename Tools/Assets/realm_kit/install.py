import os,json,shutil,cv2,glob
R='/home/claude/sweetrealms/'; X=R+'SweetRealms/Assets.xcassets'; M=R+'Art/Masters/Realm/'; os.makedirs(M,exist_ok=True); O='/tmp/m/out/'
IX={os.path.basename(d)[:-9]:d for d in glob.glob(X+'/**/*.imageset',recursive=True)}
def put(name,src,side=None,jpg=False,group='Realm'):
    src=O+src; d=IX.get(name) or f'{X}/{group}/{name}.imageset'; os.makedirs(d,exist_ok=True)
    for f in glob.glob(d+'/*'): os.remove(f)
    f=name+('.jpg' if jpg else '.png'); i=cv2.imread(src,-1)
    if side and max(i.shape[:2])>side: k=side/max(i.shape[:2]); i=cv2.resize(i,None,fx=k,fy=k,interpolation=cv2.INTER_AREA)
    cv2.imwrite(d+'/'+f,i,[1,92] if jpg else []); json.dump({"images":[{"filename":f,"idiom":"universal"}],"info":{"author":"xcode","version":1}},open(d+'/Contents.json','w'),indent=1); shutil.copy(src,M+name+os.path.splitext(src)[1])
os.makedirs(X+'/Realm',exist_ok=True); json.dump({"info":{"author":"xcode","version":1}},open(X+'/Realm/Contents.json','w'))
# pieces of the game: one picture each, wherever they are shown
for n,s in dict(LightningGem='ItemLightning',LightningRow='LightningRow',LightningColumn='LightningColumn',RocketVertical='RocketVertical',BoosterBomb='ItemBlast',StarCrystal='ItemStar',PrismaticSurge='ItemColorBomb',SwirlOrb='ItemRainbow',HeartlightWrappedJewel='ItemWrapped',
  BoosterMallet='ItemHammer',BoosterBlast='ItemBomb',BoosterRockets='ItemRocket',BoosterStarWand='ItemWand',BoosterShuffle='ItemShuffle',BoosterCrate='ItemHourglass',CurrencyCoin='CurrencyCoin',ShopCoinHeap='ShopCoinHeap2').items(): put(n,s+'.png',512)
for n,s in dict(PanelViolet=1690,PanelCollections=2010,PanelCard=700,PanelPill=None,PanelButton=1100,PanelBanner=1100,PanelLabel=None,PanelPedestal=None,FamilyBloom=None,FamilyCrystals=None,FamilyElixirs=None,FamilyArtifacts=None,FamilyCompanions=None,FamilyRelics=None,MenuBar=1500,MenuPlate=None,HomeLogo=None,HomeGift=None,HomeCrown=None,HomeTrophy=None,HomeAvatar=None,HomeFox=None,HomeRock=None).items(): put(n,('Pedestal' if n=='PanelPedestal' else n)+'.png',s)
put('HomeScene','HomeScene.jpg',2868,True)
