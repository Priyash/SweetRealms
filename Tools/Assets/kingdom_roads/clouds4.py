s=open('clouds3.py').read(); exec(s.split("H=dict(CloudCastle")[0]); i0=s.index("P=dict("); exec(s[i0:s.index("for n,(x0,y0,x1,y1,W) in P.items()")])
D=cv2.imread('D4.png'); t=[]; P.update(BridgeFlower=(637,189,871,275,640),BridgeLava=(1316,180,1520,280,620),PortalVine=(634,320,781,441,420),PortalLocked=(1369,305,1519,443,480),PortalShell=(1087,316,1222,441,400))
def small(a,most):
    """holes smaller than `most` are filled; the arch of a bridge stays open"""
    q=(a<.5).astype(np.uint8); k,l,st,_=cv2.connectedComponentsWithStats(q); H_,W_=a.shape; f=np.isin(l,[j for j in range(1,k) if st[j,4]<most and st[j,0]>0 and st[j,1]>0 and st[j,0]+st[j,2]<W_ and st[j,1]+st[j,3]<H_]); return np.maximum(a,cv2.GaussianBlur(f.astype(np.float32),(0,0),1.2))
for n in('RoadTile','BridgeFlower','BridgeCoral','BridgeLava','PortalVine','PortalShell','PortalLava','PortalLocked','RoadBush','RoadFlag','RoadCrystalPink','RoadBanner'):
    x0,y0,x1,y1,W=P[n]; i=D[y0*4:y1*4,(x0-616)*4:(x1-616)*4]; f=i.astype(np.float32); h,w=i.shape[:2]
    # the panel is not quite even: its colour is taken along the upper and lower edge and mixed between
    top=np.median(f[:10].reshape(-1,3),0); bot=np.median(f[-10:].reshape(-1,3),0) if n not in('RoadFlag',) else top; L=lambda c:c.sum(); bg=min((top,bot),key=L); d=np.abs(f-bg).max(2); v=f.max(2); g=max(float(np.percentile(v[:,:12],50)),float(np.percentile(v[:,-12:],50)),float(np.percentile(v[:10],50)),float(bg.max())) if n not in('RoadTile','RoadBush') else float(bg.max()); g=min(g,84); a=np.clip((v-g-22)/30,0,1); a=np.maximum(a,np.clip((matte(i)-.3)/.4,0,1))
    a=cv2.morphologyEx(a.astype(np.float32),cv2.MORPH_CLOSE,np.ones((11,11))); a=small(a,h*w*(.5 if n.startswith(('Portal','Road')) else .012))
    a=cv2.morphologyEx(a,cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(7,7))); a=one(cv2.GaussianBlur(a,(0,0),1.2),.03 if not n.startswith('Bridge') else .015); p=trim(clean_edge(i,a),a,W or None); cv2.imwrite(f'fin/{n}.png',p); print(n,p.shape,bg.round()); t.append(view(p))
while len(t)%6: t.append(t[0]*0)
cv2.imwrite('/tmp/x.jpg',np.vstack([np.hstack(t[i:i+6]) for i in range(0,len(t),6)]),[1,92])
