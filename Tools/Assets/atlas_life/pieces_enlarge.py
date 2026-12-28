import sys; sys.path.insert(0,'/tmp/cut')
from up import *
U='/mnt/user-data/uploads/%s-image.png'
P={'a6ba4146':[('deer',14,1145,206,1352),('bears',8,722,188,842),('griffin',760,176,932,424),('gateG',530,822,700,995),('gateP',705,0,941,135),('gateM',385,410,560,532),('cottage',570,1105,905,1355),('igloo',120,655,320,765),('icecastle',725,435,915,645),('signC',18,72,305,252),('signA',28,515,262,695),('signE',38,990,300,1170),('lotus',385,1550,540,1655),('mush',765,1500,941,1655),('pines',235,610,350,730)],
'58c79bdd':[('unicorn',755,85,895,205),('mill',798,798,892,908)],
'8ad587d1':[('whale',715,72,898,200),('pines2',0,690,90,860)],
'f3a6a710':[('phoenix',718,255,880,455),('mushhouse',365,900,480,990)],
'dac72d07':[('stag3',780,598,922,745)],
'6b747729':[('wheel',265,950,430,1095)]}
want=sys.argv[1:]
for f,l in P.items():
    a=cv2.imread(U%f)[...,:3]
    for n,x0,y0,x1,y1 in l:
        if want and n not in want: continue
        cv2.imwrite(f'/tmp/cut/u_{n}.png',up(a[y0:y1,max(0,x0):x1])); print(n,flush=True)
