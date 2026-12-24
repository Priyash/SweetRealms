"""The board's panel: 8 x 8 flat indigo cells with a faint lattice inside a thin, softly glowing pink outline.
The art is 8.96 cells wide, the same as the wooden board it replaces, so nothing in the scene moves.
The outline itself is modelled in blender_kit/board_rim.py. python board_panel.py SweetRealms/Assets.xcassets RIM.png"""
import sys, json, os, numpy as np, cv2, cairocffi as cairo
CAT = sys.argv[1]; RIM = cv2.imread(sys.argv[2], -1); PX = RIM.shape[0]
N, M = 8, .48; W = N + 2 * M; n = PX * 2
def rr(c, d, r):
    x0, x1 = -d, N + d; c.new_path(); c.arc(x0 + r, x0 + r, r, np.pi, 1.5 * np.pi); c.arc(x1 - r, x0 + r, r, 1.5 * np.pi, 0); c.arc(x1 - r, x1 - r, r, 0, .5 * np.pi); c.arc(x0 + r, x1 - r, r, .5 * np.pi, np.pi); c.close_path()
def sheet(): s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n, n); c = cairo.Context(s); c.scale(n / W, n / W); c.translate(M, M); return s, c
def grab(s): s.flush(); return cv2.resize(np.frombuffer(s.get_data(), np.uint8).reshape(n, n, 4).astype(np.float32) / 255, (PX, PX), interpolation=cv2.INTER_AREA)
def lin(stops):
    g = cairo.LinearGradient(0, -.2, 0, N + .2); [g.add_color_stop_rgba(t, *[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], a) for t, h, a in stops]; return g
over = lambda a, b: b + a * (1 - b[..., 3:])
D, R = .13, .46
s, c = sheet(); rr(c, .20, R + .04); c.set_line_width(.14); c.set_source_rgba(1, .50, .86); c.stroke(); g = grab(s); out = np.clip(cv2.GaussianBlur(g, (0, 0), PX / W * .10) * 1.10 + cv2.GaussianBlur(g, (0, 0), PX / W * .035) * .5, 0, 1)
s, c = sheet(); rr(c, D, R - .02); c.set_source(lin([(0, '0f0a1e', .75), (1, '0f0a1e', .75)])); c.fill(); c.save(); rr(c, D, R - .02); c.clip()
for row in range(N):
    for col in range(N):
        g = cairo.RadialGradient(col + .5, row + .46, .05, col + .5, row + .5, .74); g.add_color_stop_rgba(0, .38, .30, .74, .30); g.add_color_stop_rgba(.75, .20, .14, .46, .13); g.add_color_stop_rgba(1, .03, .02, .10, .24); c.set_source(g); c.rectangle(col, row, 1, 1); c.fill()
g = cairo.RadialGradient(4, 4.1, .3, 4, 4.1, 5); g.add_color_stop_rgba(0, .62, .30, .95, .13); g.add_color_stop_rgba(1, .10, .04, .30, .04); c.set_source(g); c.paint()
for i in range(1, N):
    for w, a in ((.050, .055), (.018, .20)): c.set_line_width(w); c.set_source_rgba(.72, .66, 1, a); c.move_to(i, 0); c.line_to(i, N); c.stroke(); c.move_to(0, i); c.line_to(N, i); c.stroke()
for k in range(9): rr(c, D, R - .02); c.set_line_width(.04 + k * .045); c.set_source_rgba(.86, .42, 1, .030); c.stroke()
c.restore(); out = over(out, grab(s))
rim = RIM.astype(np.float32) / 255; k = rim[..., :3]; m = k.mean(2, keepdims=True); rim[..., :3] = np.clip(m + (k - m) * 1.15, 0, 1) * rim[..., 3:]; out = over(out, rim)
a = np.maximum(out[..., 3:], 1e-4); im = np.concatenate([np.clip(out[..., :3] / a, 0, 1), np.clip(out[..., 3:], 0, 1)], -1); d = f'{CAT}/Board/BoardPanel.imageset'; os.makedirs(d, exist_ok=True); im[..., :3] *= im[..., 3:]; im = cv2.resize(im, (1344, 1344), interpolation=cv2.INTER_AREA); im[..., :3] /= np.maximum(im[..., 3:], 1e-4); im = np.clip(im, 0, 1); cv2.imwrite(d + '/BoardPanel.png', (im * 255 + .5).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
json.dump({"images": [{"filename": "BoardPanel.png", "idiom": "universal"}], "info": {"author": "xcode", "version": 1}}, open(d + '/Contents.json', 'w'), indent=2); print('BoardPanel', im.shape)
