"""Pictures of what each power gem and booster does, made from the board's own jewels and effects, so that
the pages need few words. Left: what to match (or tap). Right: what it does. The shapes follow GameEngine.
python rules.py ../../../SweetRealms/Assets.xcassets OUT_DIR"""
import cv2, glob, os, sys, random, numpy as np
cat, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True)
S, GAP, PAD = 560, 112, 20; C = (S - 2 * PAD) / 5; W, H = 2 * S + GAP + 40, S + 40
def art(n):
    f = [x for x in glob.glob(f'{cat}/**/{n}.imageset/*.png', recursive=True)][0]; i = cv2.imread(f, cv2.IMREAD_UNCHANGED).astype(np.float32) / 255
    if i.shape[2] == 3: i = np.dstack([i, np.ones(i.shape[:2], np.float32)])
    i[..., :3] *= i[..., 3:]; return i
A = {}
def get(n): A.setdefault(n, art(n)); return A[n]
def put(im, a, x, y, w, h=None, op=1., add=False, dim=0., turn=0, tint=None):
    """Lays artwork over the picture, its middle at x, y, inside a box of w by h."""
    h = h or w; k = min(w / a.shape[1], h / a.shape[0]) if not add or h == w else None
    size = (round(a.shape[1] * k), round(a.shape[0] * k)) if k else (round(w), round(h)); a = cv2.resize(a, size, interpolation=cv2.INTER_AREA if size[0] < a.shape[1] else cv2.INTER_CUBIC)
    if turn: q = int(np.ceil(np.hypot(*size))); b = np.zeros((q, q, 4), np.float32); oy, ox = (q - size[1]) // 2, (q - size[0]) // 2; b[oy:oy + size[1], ox:ox + size[0]] = a; a = cv2.warpAffine(b, cv2.getRotationMatrix2D((q / 2, q / 2), turn, 1), (q, q), flags=cv2.INTER_CUBIC).clip(0, 1)
    if tint is not None: a = a * np.float32([*tint[::-1], 1])
    if dim: g = a[..., :3].mean(2, keepdims=True); a = np.dstack([(a[..., :3] * (1 - dim * .55) + g * dim * .55) * (1 - dim * .52), a[..., 3]])
    h_, w_ = a.shape[:2]; x0, y0 = round(x - w_ / 2), round(y - h_ / 2); X0, Y0, X1, Y1 = max(0, x0), max(0, y0), min(im.shape[1], x0 + w_), min(im.shape[0], y0 + h_); a = a[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0] * op; r = im[Y0:Y1, X0:X1]
    if add: r[..., :3] = 1 - (1 - r[..., :3]) * (1 - a[..., :3].clip(0, 1)); r[..., 3] = np.maximum(r[..., 3], 0)
    else: r[:] = a + r * (1 - a[..., 3:])
def round_rect(im, x, y, w, h, r, top, foot):
    k = 4; m = np.zeros((round(h * k), round(w * k)), np.uint8); q = int(r * k); hh, ww = m.shape; cv2.rectangle(m, (q, 0), (ww - q, hh), 255, -1); cv2.rectangle(m, (0, q), (ww, hh - q), 255, -1); [cv2.circle(m, p, q, 255, -1) for p in ((q, q), (ww - q - 1, q), (q, hh - q - 1), (ww - q - 1, hh - q - 1))]
    m = cv2.resize(m, (round(w), round(h)), interpolation=cv2.INTER_AREA).astype(np.float32)[..., None] / 255; t = np.linspace(0, 1, m.shape[0], dtype=np.float32)[:, None, None]; col = np.float32(top)[::-1] * (1 - t) + np.float32(foot)[::-1] * t; a = np.concatenate([np.broadcast_to(col, (*m.shape[:2], 3)) * m, m], 2)
    x, y = round(x), round(y); im[y:y + a.shape[0], x:x + a.shape[1]] = a + im[y:y + a.shape[0], x:x + a.shape[1]] * (1 - m)
G = {'r': 'Ruby', 's': 'Sapphire', 'e': 'Emerald', 'c': 'Citrine', 'a': 'Amethyst', 'p': 'Pearl'}
def mid(side, row, col): return 20 + side * (S + GAP) + PAD + (col + .5) * C, 20 + PAD + (row + .5) * C
def tray(im, side):
    x = 20 + side * (S + GAP); round_rect(im, x, 20, S, S, 74, (1, .91, .56), (.72, .38, .06)); round_rect(im, x + 5, 25, S - 10, S - 10, 69, (1, .78, .30), (.94, .62, .16)); round_rect(im, x + 11, 31, S - 22, S - 22, 63, (.17, .07, .37), (.10, .03, .24))
    for r in range(5):
        for c in range(5): a, b = mid(side, r, c); round_rect(im, a - C / 2 + 3, b - C / 2 + 3, C - 6, C - 6, 22 if (r in (0, 4) and c in (0, 4)) else 15, *(((.31, .17, .58), (.23, .11, .46)) if (r + c) % 2 else ((.26, .13, .51), (.19, .08, .40))))
def halo(im, x, y, w, col=(1, .78, .30), op=.9): put(im, get('FXGlow'), x, y, w, w, op, add=True, tint=col)
def gem(im, side, r, c, n, bright=True, size=.88):
    x, y = mid(side, r, c)
    if bright: halo(im, x, y, C * 1.75)
    put(im, get(n), x, y, C * size, dim=0 if bright else 1)
def board(im, side, rows, lit=(), swap={}):
    tray(im, side); lit = set(lit)
    for bright in (False, True):
        for r in range(5):
            for c in range(5):
                if ((r, c) in lit) == bright and (r, c) not in swap: gem(im, side, r, c, G[rows[r][c]], bright)
    for (r, c), n in swap.items(): gem(im, side, r, c, n, True, 1.06)
def burst(im, side, cells, size=1.25, name='VFXBurst'): [put(im, get(name), *mid(side, r, c), C * size, op=.92) for r, c in cells]
def beam(im, side, r=None, c=None):
    x, y = mid(side, 2 if r is None else r, 2 if c is None else c); a = get('SolidBeam')
    for w, op, tint in ((1.25, .55, (1, .45, .95)), (.72, .95, (1, .80, .34)), (.32, 1, (1, 1, 1))): put(im, a, x, y, 5.0 * C, C * w, op, add=True, turn=0 if c is None else 90, tint=tint)
def arrow(im): x = 20 + S + GAP / 2; halo(im, x, H / 2, 210, op=.55); put(im, get('MenuPlay'), x + 5, H / 2, 122)
def tap(im, r, c): x, y = mid(0, r, c); [put(im, get('SolidRing'), x, y, C * w, op=o, tint=(1, .86, .42)) for w, o in ((1.42, 1), (1.85, .55))]
def ring(im, side, r, c, w=1.5): put(im, get('SolidRing'), *mid(side, r, c), C * w, op=.95, tint=(1, .92, .62))
def bolt(im, a, b):
    (x, y), (u, v) = mid(1, *a), mid(1, *b); d = np.hypot(u - x, v - y); put(im, get('SolidBolt1'), (x + u) / 2, (y + v) / 2, d, C * .55, op=.95, add=True, turn=-np.degrees(np.arctan2(v - y, u - x)), tint=(1, .88, 1))
def make(name, draw):
    im = np.zeros((H, W, 4), np.float32); draw(im); arrow(im); a = im[..., 3:]; o = np.dstack([im[..., :3] / np.maximum(a, 1e-4), a]).clip(0, 1); cv2.imwrite(f'{out}/{name}.png', (o * 255 + .5).astype(np.uint8))
X = lambda s: [(r, c) for r, l in enumerate(s.split()) for c, ch in enumerate(l) if ch == '#']
B1 = 'ecsap spcea rrrrc apesc csape'.split(); B2 = 'escap ccspe aepca pscse sacpr'.split(); row, col = X('..... ..... ##### ..... .....'), X('..#.. ..#.. ..#.. ..#.. ..#..')
def f_row(im): board(im, 0, B1, X('..... ..... ####. ..... .....')); board(im, 1, B2, row, {(2, 2): 'LightningRow'}); beam(im, 1, r=2); burst(im, 1, [(2, 0), (2, 4)]); gem(im, 1, 2, 2, 'LightningRow', True, 1.12)
def f_col(im): board(im, 0, 'ecsap spspe rcsrc aesec cpape'.split(), X('..#.. ..#.. ..#.. ..#.. .....')); im_fix(im); board(im, 1, B2, col, {(2, 2): 'LightningColumn'}); beam(im, 1, c=2); burst(im, 1, [(0, 2), (4, 2)]); gem(im, 1, 2, 2, 'LightningColumn', True, 1.12)
def im_fix(im): gem(im, 0, 1, 2, 'Sapphire')
def f_bomb(im): board(im, 0, 'ecsap seaec rescp aeees cpaca'.split(), X('..... .#... .#... .###. .....')); board(im, 1, B2, X('..... .###. .###. .###. .....'), {(2, 2): 'BoosterBomb'}); ring(im, 1, 2, 2, 3.5); burst(im, 1, X('..... .#.#. ..... .#.#. .....'), 1.3); gem(im, 1, 2, 2, 'BoosterBomb', True, 1.15)
def f_star(im): board(im, 0, 'ecsap scccs recrp ascae cpape'.split(), X('..... .###. ..#.. ..#.. .....')); board(im, 1, B2, set(row) | set(col), {(2, 2): 'StarCrystal'}); beam(im, 1, r=2); beam(im, 1, c=2); burst(im, 1, [(2, 0), (2, 4), (0, 2), (4, 2)], 1.1); gem(im, 1, 2, 2, 'StarCrystal', True, 1.35)
SC = 'aesca pcaes ea.ap sarec caepa'.split()
def many(im, letters, name, frm=(2, 2)):
    rows = [l.replace('.', 'r') for l in SC]; hit = [(r, c) for r in range(5) for c in range(5) if rows[r][c] in letters and (r, c) != frm]; board(im, 1, rows, hit, {frm: name}); [bolt(im, frm, h) for h in hit]; [gem(im, 1, *h, G[rows[h[0]][h[1]]]) for h in hit]; burst(im, 1, hit, .62); gem(im, 1, *frm, name, True, 1.3)
def f_prism(im): board(im, 0, 'ecspe spcer aaaaa rpesc csper'.split(), row); many(im, 'a', 'PrismaticSurge')
def f_swirl(im): board(im, 0, 'ecspe spaer aaaaa rpasc csper'.split(), X('..... ..#.. ##### ..#.. .....')); many(im, 'ae', 'SwirlOrb')
def f_heart(im): board(im, 0, 'ecsap srrec prras aespc cpaes'.split(), X('..... .##.. .##.. ..... .....')); z = X('.###. ##### ##### ##### .###.'); board(im, 1, B2, z, {(2, 2): 'HeartlightWrappedJewel'}); burst(im, 1, X('.#.#. #...# ..... #...# .#.#.'), 1.05); ring(im, 1, 2, 2, 3.2); ring(im, 1, 2, 2, 5.0); gem(im, 1, 2, 2, 'HeartlightWrappedJewel', True, 1.7)
def f_butter(im):
    z = X('###.. .###. ..### .###. .....'); board(im, 0, 'rrrac esssa pceee aaaap cpsec'.replace('aaaap', 'pcccs').split(), z); [put(im, get('FXSpark'), *mid(0, r, c), C * .9, op=.9) for r, c in ((0, 1), (1, 2), (2, 3), (3, 2))]
    t = [(0, 3), (3, 1), (4, 4)]; board(im, 1, B2, t, {(2, 2): 'ButterflyJewel'}); [ring(im, 1, *q, 1.35) for q in t]; [put(im, get('VFXButterfly'), *mid(1, *q), C * 1.25) for q in t]
def f_surge(im):
    tray(im, 0); x, y = mid(0, 2, 2); w = 4.5 * C; put(im, get('FXRays'), x, y, 5 * C, op=.6, add=True); round_rect(im, x - w / 2, y - 48, w, 96, 48, (1, .90, .52), (.75, .40, .07)); q = np.zeros((72, round(w) - 24, 4), np.float32); hue = np.linspace(0, 150, q.shape[1]).astype(np.uint8); q[..., :3] = cv2.cvtColor(np.dstack([np.tile(hue, (72, 1)), np.full((72, len(hue)), 205, np.uint8), np.full((72, len(hue)), 255, np.uint8)]), cv2.COLOR_HSV2BGR) / 255.; q[8:26, 24:-24, :3] += .35; q[..., 3] = 1; m = np.zeros((*im.shape[:2], 4), np.float32); round_rect(m, x - w / 2 + 12, y - 36, q.shape[1], 72, 36, (1, 1, 1), (1, 1, 1)); full = np.zeros_like(im); full[round(y - 36):round(y - 36) + 72, round(x - w / 2 + 12):round(x - w / 2 + 12) + q.shape[1]] = q.clip(0, 1); a = m[..., 3:]; im[:] = full * a + im * (1 - a); put(im, get('FXSpark'), x + w / 2 - 40, y, 170, op=1)
    p = {(1, 1): 'LightningColumn', (1, 3): 'StarCrystal', (3, 2): 'BoosterBomb', (3, 4): 'LightningRow'}; board(im, 1, B2, (), p); [put(im, get('FXSpark'), *mid(1, *q), C * 1.1, op=.8) for q in p]; [gem(im, 1, *q, n, True, 1.05) for q, n in p.items()]
def f_over(im):
    tray(im, 0); [(halo(im, *mid(0, r, c), C * 3), put(im, get(n), *mid(0, r, c), C * 1.9)) for r, c, n in ((1, 1, 'LightningColumn'), (1, 3, 'BoosterBomb'), (3.1, 2, 'StarCrystal'))]
    tray(im, 1); x, y = mid(1, 2, 2); put(im, get('FXRays'), x, y, 5 * C, op=.75, add=True); [put(im, get('HomeStar'), *mid(1, r, c), C * s) for r, c, s in ((3.7, .4, 1.0), (3.7, 3.6, 1.0), (2.5, 0, .8), (2.5, 4, .8), (1.0, .5, .7), (1.0, 3.5, .7))]; put(im, get('ComboOverdrive'), x, y, C * 5.0)
def plain(im): board(im, 0, B2, [(r, c) for r in range(5) for c in range(5)])
FULL = [(r, c) for r in range(5) for c in range(5)]
def target(im): board(im, 0, B2, [(2, 2)]); tap(im, 2, 2)
def f_hammer(im): target(im); board(im, 1, B2, [(2, 2)]); burst(im, 1, [(2, 2)], 2.0); put(im, get('BoosterMallet'), *mid(1, 1.45, 2.75), C * 2.1)
def f_blast(im): target(im); z = X('..... .###. .###. .###. .....'); board(im, 1, B2, z); ring(im, 1, 2, 2, 3.6); burst(im, 1, [(2, 2)], 3.6)
def f_rockets(im): target(im); board(im, 1, B2, set(row) | set(col)); beam(im, 1, r=2); beam(im, 1, c=2); burst(im, 1, [(2, 2)], 1.9); burst(im, 1, [(2, 0), (2, 4), (0, 2), (4, 2)], 1.1)
def f_wand(im): target(im); board(im, 1, B2, (), {(2, 2): 'PrismaticSurge'}); put(im, get('FXRays'), *mid(1, 2, 2), C * 4, op=.8, add=True); gem(im, 1, 2, 2, 'PrismaticSurge', True, 1.75)
def f_swarm(im): plain(im); t = [(0, 1), (0, 4), (1, 2), (2, 0), (2, 3), (3, 1), (4, 3)]; board(im, 1, B2, t); [put(im, get('VFXButterfly'), *mid(1, *q), C * 1.3) for q in t]
def f_gift(im): plain(im); p = {(1, 1): 'StarCrystal', (2, 3): 'BoosterBomb', (4, 1): 'ButterflyJewel'}; board(im, 1, B2, (), p); [put(im, get('FXSpark'), *mid(1, *q), C * 1.3, op=.9) for q in p]; [gem(im, 1, *q, n, True, 1.15) for q, n in p.items()]
def f_pr(im): rows = [l.replace('.', 'r') for l in SC]; hit = [(r, c) for r in range(5) for c in range(5) if rows[r][c] == 'a']; board(im, 0, rows, hit); board(im, 1, rows, hit); burst(im, 1, hit, 1.2)
def f_shuffle(im): plain(im); r = random.Random(4); l = [c for w in B2 for c in w]; r.shuffle(l); board(im, 1, [''.join(l[i * 5:i * 5 + 5]) for i in range(5)], FULL); x, y = mid(1, 2, 2); halo(im, x, y, C * 4, (.5, .2, 1), .9); put(im, get('BoosterShuffle'), x, y, C * 2.7)
def f_crate(im):
    tray(im, 0); x, y = mid(0, 2, 2); put(im, get('FXRays'), x, y, C * 5, op=.7, add=True); put(im, get('BoosterCrate'), x, y, C * 3.7)
    tray(im, 1)
    x, y = mid(1, 1.15, 2); halo(im, x, y, C * 4.6); put(im, get('Ruby'), x - C * .62, y - C * .10, C * 1.9); put(im, get('Sapphire'), x + C * .78, y + C * .22, C * 1.9)
for n, f in dict(Row=f_row, Column=f_col, Bomb=f_bomb, Star=f_star, Prism=f_prism, Swirl=f_swirl, Heartlight=f_heart, Butterfly=f_butter, Surge=f_surge, Overdrive=f_over, BoosterHammer=f_hammer, BoosterRockets=f_rockets, BoosterBlast=f_blast, BoosterPrism=f_pr, BoosterSwarm=f_swarm, BoosterWand=f_wand, BoosterGift=f_gift, BoosterCrate=f_crate, BoosterShuffle=f_shuffle).items(): make('Rule' + n, f)
