from inpaint import *
def words(n,L): im=panel(n); return fill(im,rects(im.shape,L))
cv2.imwrite('powers_t.png',words('powers',[(122,78,292,116),(98,140,302,166)]))
# events: logo without the ribbon below, blank ribbons, chest without the banner
cv2.imwrite('events_t.png',words('events',[(150,140,254,172),(166,322,348,350)]))
c=panel('collection'); m=rects(c.shape,[(46,282,122,308),(160,282,236,308),(272,282,348,308),(46,414,122,440),(160,414,236,440)]); cv2.imwrite('collection_f.png',fill(c,m))
