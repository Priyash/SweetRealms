import cv2,numpy as np,subprocess,sys
def inpaint(img,mask,tag):
    h,w=mask.shape; img[...,::-1].tofile(f'/tmp/art/{tag}.rgb'); ((mask>0).astype(np.uint8)).tofile(f'/tmp/art/{tag}.m')
    subprocess.check_call(['/tmp/art/patch_inpaint',f'/tmp/art/{tag}.rgb',f'/tmp/art/{tag}.m',str(w),str(h),f'/tmp/art/{tag}.o'])
    return np.fromfile(f'/tmp/art/{tag}.o',np.uint8).reshape(h,w,3)[...,::-1].copy()
def ell(m,x,y,rx,ry): cv2.ellipse(m,(int(x),int(y)),(int(rx),int(ry)),0,0,360,255,-1)
