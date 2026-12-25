import torch,cv2,numpy as np,sys
torch.set_num_threads(2); M=torch.jit.load('/opt/m/lama.pt',map_location='cpu').eval()
def paint(img,mask):
    h,w=img.shape[:2]; H=(h+7)//8*8; W=(w+7)//8*8; i=cv2.copyMakeBorder(img,0,H-h,0,W-w,cv2.BORDER_REFLECT); m=cv2.copyMakeBorder(mask,0,H-h,0,W-w,cv2.BORDER_REFLECT)
    with torch.no_grad(): o=M(torch.from_numpy(i[...,::-1].copy()).permute(2,0,1)[None].float()/255,torch.from_numpy((m>0).astype(np.float32))[None,None])
    return (o[0].permute(1,2,0).numpy()[...,::-1].clip(0,1)*255).astype(np.uint8)[:h,:w]
