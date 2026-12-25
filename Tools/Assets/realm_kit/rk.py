import sys; sys.path.insert(0,'/tmp/m'); from lm import *
im,_=load('B'); b=(140,800,720,1176); c=im[b[1]:b[3],b[0]:b[2]].copy(); f=cv2.dilate((cv2.imread('fox_a.png',0)>20).astype(np.uint8)*255,np.ones((13,13)))[b[1]:b[3],b[0]:b[2]]
m=f.copy(); cv2.fillPoly(m,[np.int32([(232,1060),(270,1000),(290,955),(330,955),(440,945),(500,900),(560,895),(620,945),(860,960),(860,1176),(290,1176),(255,1110)])-np.int32([b[0],b[1]])],255)
s=.5; a=cv2.resize(c,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); k=(cv2.resize(m,a.shape[1::-1])>0).astype(np.uint8)*255; o=cv2.resize(fill(a,k),c.shape[1::-1],interpolation=cv2.INTER_CUBIC); w=cv2.GaussianBlur(m,(0,0),1.5)[...,None]/255.; cv2.imwrite('rock.png',(c*(1-w)+o*w).astype(np.uint8))
