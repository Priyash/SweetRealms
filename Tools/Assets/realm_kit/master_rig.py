"""Turns the parts of a Realm Master (masters.py rig ...) into sprites and the table that puts them together.
   master_rig.py PARTS_DIR FRAME_PIXELS [--preview OUT.jpg]
Every part gets the colour finish of the still pictures. The light along the edge is worked out on the whole figure,
so no part shows a bright seam where another covers it."""
import cv2, numpy as np, os, json, sys, shutil
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'blender_kit'))
ORDER = dict(oakheart='antlerL antlerR crown body armL armR upL upR eyes mouth beard stache hair browL browR', glacira='crystals body armL armR upL upR lockL lockR eyes mouth hair browL browR', astrion='sunA sunB hornL hornR body armL armR upL upR flame eyes mouth band browL browR planet')
# The still pictures' frame inside the square render: left, top, right, bottom.
R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..')) + '/'; D = R + 'SweetRealms/Assets.xcassets/'
def load(p):
    """One part, halved on the way in where it is larger than needed: a whole master must fit into memory."""
    i = cv2.imread(p, -1); f = np.iinfo(i.dtype).max; i = i.astype(np.float32) / f
    if i.shape[0] <= 1440: return i
    q = cv2.resize(pre(i), (1440, 1440), interpolation=cv2.INTER_AREA); return np.dstack([np.where(q[..., 3:] > 1e-4, q[..., :3] / np.maximum(q[..., 3:], 1e-4), 0), q[..., 3]]).astype(np.float32)
def over(p, q): return q + p * (1 - q[..., 3:])
def pre(i): return np.dstack([i[..., :3] * i[..., 3:], i[..., 3]])
def finish(i, rim):
    a = i[..., 3:]; c = i[..., :3]; y = (c @ np.float32([.114, .587, .299]))[..., None]; c = np.clip(y + (c - y) * 1.30, 0, 1); c = np.clip(c * 1.10, 0, 1); c = c + .28 * (c * c * (3 - 2 * c) - c); c = 1 - (1 - c) * (1 - .55 * rim[..., None] * np.float32([.80, .95, 1]))
    k = 512; small = cv2.resize(np.dstack([c * a, a]), (k, k), interpolation=cv2.INTER_AREA); b = cv2.GaussianBlur(small, (0, 0), 6); S = i.shape[0]; fill = cv2.resize(b[..., :3] / np.maximum(b[..., 3:], 1e-4), (S, S)); return np.dstack([np.where(a > .004, c, fill), a])
def parts(src, who):
    N = [n for n in os.listdir(src) if n.startswith(who + '.')]; I = {n[len(who) + 1:-4]: load(f'{src}/{n}') for n in N}
    order = ORDER[who].split(); names = set(I)
    def pose(face, up): return [n for q in order for n in ([q] if q in names else [f'{q}.{face}']) if n in names and not (n.startswith('up') and not up) and not (n.startswith('arm') and up)]
    whole = None
    for n in pose('proud', False): whole = pre(I[n]) if whole is None else over(whole, pre(I[n]))
    S = whole.shape[0]; m = whole[..., 3]; d = max(1, S // 170); sh = np.zeros_like(m); sh[d:, d:] = m[:-d, :-d]; rim = cv2.GaussianBlur(np.clip(m - sh, 0, 1), (0, 0), max(.6, S / 700)) * m
    zero = np.zeros_like(rim); return {n: finish(I.pop(n), zero if n.startswith('up') or n == 'planet' else rim).astype(np.float32) for n in list(I)}, pose
if __name__ == '__main__':
    src, W = sys.argv[1], int(sys.argv[2]); show = []; table = []; still = []
    for who in ORDER:
        F, pose = parts(src, who)
        for face, up in (('proud', False), ('shut', False), ('hurt', True), ('friend', True)):
            o = None
            for n in pose(face, up) + ([f'brow{k}.proud' for k in 'LR'] + ['mouth.proud'] if face == 'shut' else []): o = pre(F[n]) if o is None else over(o, pre(F[n]))
            show.append(cv2.resize(o[..., :3] + np.float32((.43, .16, .24)) * (1 - o[..., 3:]), (560, 560), interpolation=cv2.INTER_AREA))
        if '--preview' in sys.argv: continue
        # As the still pictures are cut: one frame round every mood.
        B = [np.where(sum(F[n][..., 3] for n in pose(face, up)) > .02) for face, up in (('proud', False), ('hurt', True), ('friend', False))]; S = next(iter(F.values())).shape[0]; y0, y1, x0, x1 = min(b[0].min() for b in B) / S - .006, max(b[0].max() + 1 for b in B) / S + .006, min(b[1].min() for b in B) / S - .006, max(b[1].max() + 1 for b in B) / S + .006
        still.append(f'        "{who}": CGRect(x: {x0:.4f}, y: {1 - y1:.4f}, width: {x1 - x0:.4f}, height: {y1 - y0:.4f}),')
        atlas = f'{D}Master{who.capitalize()}.spriteatlas'; shutil.rmtree(atlas, ignore_errors=True); os.makedirs(atlas); json.dump(dict(info=dict(author='xcode', version=1)), open(atlas + '/Contents.json', 'w'), indent=2)
        for n, i in F.items():
            if n.startswith('brow') and not n.endswith('proud'): continue
            S = i.shape[0]; y, x = np.where(i[..., 3] > .02)
            if len(x) == 0: print('EMPTY', who, n); continue
            q = S // 128; x0, x1, y0, y1 = max(0, x.min() - q), min(S, x.max() + 1 + q), max(0, y.min() - q), min(S, y.max() + 1 + q); k = W / S; w, h = max(4, round((x1 - x0) * k)), max(4, round((y1 - y0) * k))
            p = cv2.resize(pre(i[y0:y1, x0:x1]), (w, h), interpolation=cv2.INTER_AREA); b = cv2.resize(i[y0:y1, x0:x1, :3], (w, h), interpolation=cv2.INTER_AREA); c = np.where(p[..., 3:] > .01, p[..., :3] / np.maximum(p[..., 3:], 1e-4), b)
            t = 'M' + who.capitalize() + ''.join(v[0].upper() + v[1:] for v in n.replace('brow', 'brow').split('.') if v != 'proud' or n.startswith(('eyes', 'mouth'))); d = f'{atlas}/{t}.imageset'; os.makedirs(d); cv2.imwrite(f'{d}/{t}.png', (np.dstack([c, p[..., 3]]) * 255 + .5).clip(0, 255).astype(np.uint8)); json.dump(dict(images=[dict(filename=t + '.png', idiom='universal')], info=dict(author='xcode', version=1)), open(d + '/Contents.json', 'w'), indent=2)
            table.append(f'        "{t}": CGRect(x: {x0 / S:.4f}, y: {1 - y1 / S:.4f}, width: {(x1 - x0) / S:.4f}, height: {(y1 - y0) / S:.4f}),')
    if '--preview' in sys.argv:
        cv2.imwrite(sys.argv[sys.argv.index('--preview') + 1], (np.vstack([np.hstack(show[k:k + 4]) for k in (0, 4, 8)]) * 255).clip(0, 255).astype(np.uint8))
    else:
        open(R + 'SweetRealms/RealmMasterParts.swift', 'w').write('import CoreGraphics\n\n/// Where every part of a master sits in the square it was painted in, from the bottom left.\n/// Written by Tools/Assets/realm_kit/master_rig.py; do not edit by hand.\nenum RealmMasterParts {\n    static let place: [String: CGRect] = [\n' + '\n'.join(table) + '\n    ]\n    /// The frame of the still picture in the same square.\n    static let still: [String: CGRect] = [\n' + '\n'.join(still) + '\n    ]\n}\n'); print(len(table), 'parts')
