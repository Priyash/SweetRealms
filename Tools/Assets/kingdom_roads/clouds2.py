exec(open('clouds.py').read().split("t=[]")[0])
def bgplane(i):
    h,w=i.shape[:2]; b=np.concatenate([i[:24].reshape(-1,3),i[-24:].reshape(-1,3),i[:,:24].reshape(-1,3),i[:,-24:].reshape(-1,3)]).astype(np.float32); L=b.sum(1); return np.median(b[L>=np.percentile(L,60)],0)
t=[]
for n,(x0,y0,x1,y1,W) in Q.items():
    if n=='CloudBank1': y0=946
    i=C[y0*4:y1*4,x0*4:x1*4].copy(); h,w=i.shape[:2]; bg=bgplane(i); f=i.astype(np.float32); d=np.abs(f-bg).max(2)
    if n in('CloudPuff1','CloudPuff3'):
        # the old picture reaches in from the corner
        k=np.zeros((h,w),np.uint8); cv2.fillPoly(k,[np.int32([(0,0),(150,0),(150,60),(0,130)]) if n[-1]=='1' else np.int32([(w-260,0),(w,0),(w,170),(w-130,120)])],255); i[k>0]=bg; f=i.astype(np.float32); d=np.abs(f-bg).max(2)
    if n in('MistRing','MistFountain','CloudSwirl'): a=np.clip((d-10)/110,0,1)
    else:
        m=matte(i); a=np.clip((m-.12)/.5,0,1)
        if n in('CloudVortex','CloudCastle','CloudWisp3','CloudPuff3') or n.startswith('CloudBank'): a=np.maximum(a,np.clip((d-(12 if n!='CloudCastle' else 16))/34,0,1))
        # light places inside a cloud belong to it
        q=(a>.35).astype(np.uint8); kk=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(41,41) if n in('CloudCastle','CloudVortex') else (13,13)); q=cv2.morphologyEx(np.pad(q,60),cv2.MORPH_CLOSE,kk)[60:-60,60:-60]; g=np.pad(q,2); ff=g.copy(); cv2.floodFill(ff,None,(0,0),2); inn=((ff!=2)[2:-2,2:-2]).astype(np.uint8); inn=cv2.erode(inn,np.ones((7,7))); a=np.maximum(a,cv2.GaussianBlur(inn.astype(np.float32),(0,0),2.5))
    r=20; e=np.minimum(np.minimum(np.arange(w),np.arange(w)[::-1])[None],np.minimum(np.arange(h),np.arange(h)[::-1])[:,None]); a=cv2.GaussianBlur(a.astype(np.float32),(0,0),1.4)*np.clip(e/r,0,1); a=one(a,.02 if n[0]=='C' else .2)
    A=np.maximum(a,.05)[...,None]; c=np.where(a[...,None]>.97,f,(f-(1-A)*bg)/A).clip(0,255); 
    if n[0]=='C' and n!='CloudSwirl': c=clean_edge(i,a)
    p=trim(c.astype(np.uint8),a,W); cv2.imwrite(f'fin/{n}.png',p)
    v=(p[...,:3]*(p[...,3:]/255.)+np.float32([70,26,40])*(1-p[...,3:]/255.)).astype(np.uint8); s=300/max(v.shape[:2]); v=cv2.resize(v,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); k=np.full((200,310,3),(70,26,40),np.uint8); v=v[:200]; k[:v.shape[0],:v.shape[1]]=v; t.append(k)
while len(t)%6: t.append(t[0]*0)
cv2.imwrite('/tmp/x.jpg',np.vstack([np.hstack(t[i:i+6]) for i in range(0,len(t),6)]),[1,92])
