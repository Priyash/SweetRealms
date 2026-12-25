"""Card and buttons of the Collections, Power Gems and Power-Ups pages: real bevels, gold rims and enamel.
SPP=40 python gallery_set.py OUT_DIR [name ...]     One unit is 100 points of the painting's 1000-wide view."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from counters import GOLD, DEEP, puff, grow, mix, shine
from home_dock import ring, ccw, violet
from treasure import resample

def cream(): return once('cream', lambda: mat('cream', (.96, .66, .42), rough=.62, coat=0, emit=.30, emit_color=(1, .70, .44)))
def tan(): return once('tan', lambda: mat('tan', (.78, .36, .17), rough=.40, coat=.4, emit=.16, emit_color=(.9, .42, .20)))
def light(): return once('light', lambda: mat('light', (1, .82, .62), rough=.36, coat=.45, emit=.34, emit_color=(1, .83, .62)))
def round_box(w, h, r, n=14): return ccw(rrect(w, h, r, n))
def plate(): card(8.30, 7.60, .62)
def filigree(w, h):
    """A gold scroll and a leaf in each corner, laid into the card."""
    for sx in (-1, 1):
        for sy in (-1, 1):
            b = objs(); swirl(0, 0, .105, 1.2, 0, 1, .016, .02, .55, GOLD()); leaf(.20, -.02, .17, .05, .1, .02, GOLD(), .03); leaf(-.03, .20, .17, .05, 1.5, .02, GOLD(), .03); bpy.context.view_layer.update()
            for o in objs() - b: o.matrix_world = Matrix.Translation((sx * (w / 2 - .30), sy * (h / 2 - .30), .115)) @ Matrix.Diagonal((-sx, -sy, 1, 1)) @ o.matrix_world
def card(w=2.62, h=4.40, r=.42):
    o = prism(round_box(w - .02, h - .10, r), .34, -.36, tan(), .13, 8); o.location.y -= .05
    prism(round_box(w - .06, h - .16, r - .02), .24, -.10, light(), .115, 9).location.y += .03
    prism(round_box(w - .32, h - .42, r - .12), .10, .062, cream(), .035, 6).location.y += .03
    b = objs(); ring(resample(round_box(w - .33, h - .43, r - .125), 260), .021, .150); bpy.context.view_layer.update()
    for x in objs() - b: x.location.y += .03
    filigree(w - .10, h - .20)
def gel(line, deep, body, top, height=.20, z=.02):
    ys = [y for _, y in line]; a, b = min(ys), max(ys); m = mat('gel', rough=.10, coat=1, emit=.34, attr='Col')
    return puff(line, height, m, lambda x, y, h: mix([(0, deep), (.45, body), (.80, body), (1, top)], (y - a) / (b - a)), z=z)
def capsule(w, h, deep, body, top, r=.050):
    p = resample(round_box(w - 2 * r - .02, h - 2 * r - .06, (h - 2 * r - .06) / 2 - .003, 20), 240)
    prism(ccw(grow(p, r * 1.5)), .12, -.17, DEEP(), .04, 5).location.y -= .035; prism(ccw(grow(p, r * .5)), .10, -.06, DEEP(), .03, 4)
    gel(p, deep, body, top, .15); ring(p, r, .045); ring(grow(p, -r * 1.05), .010, .075, DEEP())
GLOSS = dict(GalleryPill=(1.96, .66, 2.06, .78), GalleryPillOff=(1.96, .66, 2.06, .78), GalleryTabOn=(3.72, .98, 3.86, 1.12), GalleryTab=(3.72, .98, 3.86, 1.12))
def gloss(path, w, h, W, H):
    """The soft light along the upper half of a gel button, which path tracing makes too hard."""
    import cv2, numpy as np
    i = cv2.imread(path, -1).astype(np.float32); y, x = np.mgrid[:i.shape[0], :i.shape[1]].astype(np.float32); u = i.shape[1] / W; x = np.abs(x / u - W / 2); y = y / u - H / 2 + h * .17
    rx, ry = w / 2 - h * .30, h * .155; d = np.hypot(np.maximum(x - rx + ry, 0), y) / ry; a = np.clip((1 - d) / .16, 0, 1) * (.62 - .40 * np.clip(y / ry * .5 + .5, 0, 1)); a *= i[..., 3] / 255; i[..., :3] = i[..., :3] * (1 - a[..., None]) + 255 * a[..., None]; cv2.imwrite(path, i.round().clip(0, 255).astype(np.uint8))
G = dict(deep=(.02, .20, .005), body=(.06, .50, .005), top=(.42, .92, .06)); V = dict(deep=(.10, .005, .22), body=(.28, .02, .50), top=(.60, .13, .82)); C = dict(deep=(.40, .17, .07), body=(.62, .33, .17), top=(.90, .62, .40))
def pill(): capsule(1.96, .66, **G)
def pill_off(): capsule(1.96, .66, **C)
def tab_on(): capsule(3.72, .98, **G, r=.062)
def tab_off(): capsule(3.72, .98, **V, r=.062)
def disc(s=1.30, c=V):
    p = [(s / 2 * .84 * math.cos(TAU * i / 200), s / 2 * .84 * math.sin(TAU * i / 200)) for i in range(200)]; prism(ccw(grow(p, .10)), .14, -.20, DEEP(), .05, 5).location.y -= .03; gel(p, **c, height=.16); ring(p, .080, .05); ring(grow(p, -.085), .012, .09, DEEP())
def back():
    disc(); p = ccw([(-.34, 0), (-.02, .33), (-.02, .145), (.33, .145), (.33, -.145), (-.02, -.145), (-.02, -.33)]); prism(ccw(grow(p, .035)), .08, .13, DEEP(), .03, 4); prism(p, .10, .19, mat('white', (1, .97, .90), rough=.25, coat=.8, emit=.55, emit_color=(1, .97, .92)), .04, 6)
def check():
    disc(1.30, G); tube([(-.27, .0, .26), (-.07, -.21, .27), (.30, .23, .26)], .088, mat('white', (1, .97, .90), rough=.25, coat=.8, emit=.55, emit_color=(1, .97, .92)), smooth=False)
RED = dict(deep=(.30, .0, .008), body=(.80, .012, .018), top=(1, .26, .16))
def close():
    disc(1.30, RED); white = mat('white', (1, .97, .90), rough=.25, coat=.8, emit=.55, emit_color=(1, .97, .92))
    for a in (.785, -.785):
        for g, z, m in ((.035, .13, DEEP()), (0, .20, white)): o = prism(ccw(rrect(.76 + 2 * g, .215 + 2 * g, .07, 6)), .09, z, m, .035, 4); o.rotation_euler = (0, 0, a)
def badge(): disc(1.30, V)
SET = dict(GalleryCard=(card, 660, 2.78, 4.58), GalleryPlate=(plate, 1300, 8.46, 7.78), GalleryPill=(pill, 700, 2.06, .78), GalleryPillOff=(pill_off, 700, 2.06, .78), GalleryTabOn=(tab_on, 1040, 3.86, 1.12), GalleryTab=(tab_off, 1040, 3.86, 1.12), GalleryBack=(back, 460, 1.46, 1.46), GalleryClose=(close, 460, 1.46, 1.46), GalleryCheck=(check, 330, 1.46, 1.46), GalleryBadge=(badge, 330, 1.46, 1.46))
if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for n in sys.argv[2:] or SET: f, px, w, h = SET[n]; reset(px, round(px * h / w), max(w, h), int(os.environ.get('SPP', 40))); f(); render(f'{out}/{n}.png'); n in GLOSS and gloss(f'{out}/{n}.png', *GLOSS[n]); print('rendered', n, flush=True)
