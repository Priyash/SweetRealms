from inpaint import *
# coordinates in panel pixels
g=panel('gems'); m=rects(g.shape,[(8,4,402,44),(40,40,372,190),(18,190,404,345),(18,345,404,492),(70,500,342,584),(2,578,407,658)])
cv2.imwrite('gems_bg.png',fill(g,m))
p=panel('powers'); m=rects(p.shape,[(8,4,392,44),(44,38,350,180),(8,166,394,462),(60,464,344,550),(2,548,398,646)])
cv2.imwrite('powers_bg.png',fill(p,m))
e=panel('events'); m=rects(e.shape,[(8,4,382,44),(80,38,312,196),(0,208,166,430),(150,196,384,392),(66,384,352,436),(34,436,366,514),(84,510,328,576),(2,570,389,658)])
cv2.imwrite('events_bg.png',fill(e,m))
# plates with only the words gone
def words(n,L): im=panel(n); return fill(im,rects(im.shape,L))
cv2.imwrite('gems_t.png',words('gems',[(106,86,300,128),(72,152,340,180),(26,306,404,334),(26,456,404,482),(84,272,116,304),(220,272,250,304),(344,272,378,304),(98,424,126,454),(218,424,250,454),(350,424,378,454),(124,516,294,552)]))
cv2.imwrite('collection_t.png',words('collection',[(122,78,272,118),(100,498,234,518),(136,526,196,550)]))
