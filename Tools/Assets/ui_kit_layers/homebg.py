from cut import *; from lama import paint
a=cv2.imread('kit/KHome.png'); H,W=a.shape[:2]
la=np.zeros((H,W),np.float32); la[20:560,150:1110]=alpha(a[20:560,150:1110]).clip(0,1); la[500:560]*=1; la[:, :150]=0
mm=(la>.5).astype(np.uint8); n,l,st,_=cv2.connectedComponentsWithStats(mm); k=1+np.argmax(st[1:,4]); keep=cv2.dilate((l==k).astype(np.uint8),np.ones((7,7))); la*=keep
# close holes in the plate (its purple field is solid)
inv=1-(la>.5).astype(np.uint8); n,l,st,_=cv2.connectedComponentsWithStats(inv)
for i in range(1,n):
    if st[i,4]<9000: la[l==i]=1
z=np.zeros((H,W),np.uint8); cv2.fillPoly(z,[np.array([(770,345),(860,350),(1000,390),(1030,400),(1010,440),(960,445),(930,415),(860,395),(775,372)],np.int32)],255); la=np.maximum(la,cv2.GaussianBlur(z.astype(np.float32)/255,(0,0),2))
f=np.load('kit/foxa.npy'); np.save('kit/logoa.npy',la)
hole=((la>.05)|(f>.05)).astype(np.uint8); hole=cv2.dilate(hole,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(61,61)))
hole[:, 300:][:460]=hole[:, 300:][:460]
cv2.circle(hole,(700,1040),90,1,-1); cv2.ellipse(hole,(100,1180),(150,130),0,0,360,1,-1); cv2.rectangle(hole,(60,1290),(240,1460),1,-1)
cv2.circle(hole,(840,815),150,1,-1); cv2.rectangle(hole,(190,1095),(1010,1420),1,-1); cv2.rectangle(hole,(0,1385),(W,H),1,-1); cv2.rectangle(hole,(0,0),(W,46),1,-1); cv2.rectangle(hole,(1040,0),(W,64),1,-1); cv2.circle(hole,(90,10),60,1,-1)
s=.4; q=cv2.resize(a,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); hm=cv2.resize(hole,(q.shape[1],q.shape[0]),interpolation=cv2.INTER_NEAREST)
o=paint(q,hm); o=cv2.resize(o,(W,H),interpolation=cv2.INTER_LANCZOS4); w=cv2.GaussianBlur(cv2.dilate(hole,np.ones((9,9)))*1.0,(0,0),7)[...,None]; out=(a*(1-w)+o*w).astype(np.uint8); cv2.imwrite('kit/homebg.png',out)
g=np.hstack([out,(a*la[...,None]+np.array((60,200,90))*(1-la[...,None])).astype(np.uint8)]); cv2.imwrite('c.jpg',cv2.resize(g,None,fx=.6,fy=.6,interpolation=3))
