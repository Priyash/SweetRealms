import sys; sys.path.insert(0,'/tmp/cut')
import cv2,numpy as np,torch
torch.set_num_threads(2); net=torch.jit.load('/tmp/lama/big-lama.pt',map_location='cpu').eval()
def lama(i,k):
    h,w=k.shape; H,W=-(-h//8)*8,-(-w//8)*8; i=cv2.copyMakeBorder(i,0,H-h,0,W-w,cv2.BORDER_REFLECT); k=cv2.copyMakeBorder(k,0,H-h,0,W-w,cv2.BORDER_REFLECT)
    with torch.no_grad(): o=net(torch.from_numpy(i[...,::-1].copy()).permute(2,0,1)[None].float()/255,torch.from_numpy((k>0).astype(np.float32))[None,None])
    return (o[0].permute(1,2,0).numpy()[...,::-1]*255).clip(0,255).astype(np.uint8)[:h,:w]
A=cv2.imread('A.png'); B=cv2.imread('B.png')
def erase(im,box,ell=(),rect=(),poly=(),s=2):
    x0,y0,x1,y1=box; i=im[y0:y1,x0:x1]; k=np.zeros(i.shape[:2],np.uint8)
    for x,y,a,b in ell: cv2.ellipse(k,(x-x0,y-y0),(a,b),0,0,360,255,-1)
    for a,b,c,d in rect: cv2.rectangle(k,(a-x0,b-y0),(c-x0,d-y0),255,-1)
    for p in poly: cv2.fillPoly(k,[np.int32(p)-[x0,y0]],255)
    j=cv2.resize(i,None,fx=s,fy=s,interpolation=cv2.INTER_CUBIC); kk=cv2.resize(k,(j.shape[1],j.shape[0]),interpolation=cv2.INTER_NEAREST)
    o=cv2.resize(lama(j,kk),(i.shape[1],i.shape[0]),interpolation=cv2.INTER_AREA); m=cv2.GaussianBlur(k,(0,0),1).astype(np.float32)[...,None]/255
    return (i*(1-m)+o*m).astype(np.uint8)
def two(im,box,big,small,**q):
    t=im.copy(); x0,y0,x1,y1=box; t[y0:y1,x0:x1]=erase(im,box,**big,s=1); return erase(t,box,**small,**q)
sb=two(B,(270,0,768,384),dict(rect=[(290,66,353,154),(374,12,462,100),(686,3,752,84),(738,2,760,20)],poly=[[(672,250),(700,232),(706,212),(728,208),(752,216),(764,250),(764,340),(736,360),(690,358),(676,340),(690,322),(686,290),(690,262)]],ell=[(361,30,13,13),(352,46,9,9),(377,92,9,9),(366,105,9,9)]),
  dict(ell=[(347,323,27,24),(416,308,25,21),(476,293,23,20),(530,278,21,18),(579,259,20,15),(559,229,17,13),(505,202,17,14),(518,184,14,10),(547,172,16,11),(587,157,15,12),(574,139,13,9),(550,131,13,9)]))
cv2.imwrite('sb.png',sb)
sa=two(A,(270,430,790,680),dict(rect=[(270,430,325,542)],poly=[[(405,600),(470,580),(535,580),(605,600),(700,620),(720,680),(400,680)]]),dict(rect=[(298,550,380,616),(386,520,464,586),(488,503,564,570),(580,486,656,550),(670,463,744,526)]))
cv2.imwrite('sa.png',sa)
ea=two(A,(270,150,790,400),dict(rect=[(270,190,330,300),(470,150,540,172)],poly=[[(340,400),(365,372),(430,350),(480,335),(540,335),(600,352),(660,365),(790,372),(790,400)]]),dict(rect=[(300,286,376,352),(383,260,454,320),(454,238,527,298),(538,213,610,276)]))
cv2.imwrite('ea.png',ea)
eb=two(B,(990,0,1536,384),dict(poly=[[(1358,150),(1380,108),(1424,112),(1452,88),(1536,56),(1536,210),(1505,215),(1508,240),(1490,270),(1422,322),(1410,314),(1420,288),(1470,258),(1486,230),(1410,236),(1372,218),(1395,190),(1400,160)]]),
  dict(ell=[(1187,328,21,18),(1123,312,18,14),(1079,298,17,14),(1101,277,17,14),(1156,264,18,15),(1217,248,17,14),(1258,232,16,13),(1252,209,15,12),(1210,197,15,11),(1171,182,13,11),(1185,165,13,10),(1216,152,14,10),(1244,134,14,11),(1238,117,11,8)]))
cv2.imwrite('eb.png',eb)
W=1100
cv2.imwrite('/tmp/x.png',np.vstack([np.hstack([cv2.copyMakeBorder(i,0,384-i.shape[0],0,560-i.shape[1],0) for i in p]) for p in ((sb,eb),(sa,ea))]))
