"""Runs the Real-ESRGAN picture restorer (BSD 3-Clause, github.com/xinntao/Real-ESRGAN) on the CPU.
python restore.py MODEL.pth IN OUT      MODEL is only read as number tables: nothing in it is executed."""
import sys, zipfile, pickle, io, os, numpy as np, cv2, onnx, onnxruntime as ort
from onnx import helper as H, numpy_helper as N, TensorProto as T
class Table(dict): pass
class Safe(pickle.Unpickler):
    def __init__(s, f, z, root): super().__init__(f); s.z, s.root = z, root
    def persistent_load(s, pid): return np.frombuffer(s.z.read(f'{s.root}/data/{pid[2]}'), np.float32)
    def find_class(s, m, n):
        if n == '_rebuild_tensor_v2': return lambda st, off, size, stride, *a: np.lib.stride_tricks.as_strided(st[off:], size, [q * 4 for q in stride]).copy()
        if n == 'OrderedDict': return Table
        if n == 'FloatStorage': return 'FloatStorage'
        raise pickle.UnpicklingError(n)
def weights(path):
    z = zipfile.ZipFile(path); root = z.namelist()[0].split('/')[0]; d = Safe(io.BytesIO(z.read(f'{root}/data.pkl')), z, root).load(); return d.get('params_ema') or d.get('params') or d
def rrdb(w):
    nodes, init, k = [], [], [0]
    def op(t, i, **a): k[0] += 1; o = f't{k[0]}'; nodes.append(H.make_node(t, i, [o], **a)); return o
    def conv(x, n): [init.append(N.from_array(w[f'{n}.{p}'], f'{n}.{p}')) for p in ('weight', 'bias')]; return op('Conv', [x, f'{n}.weight', f'{n}.bias'], pads=[1] * 4)
    lr = lambda x: op('LeakyRelu', [x], alpha=.2); init.append(N.from_array(np.float32(.2), 'k')); init.append(N.from_array(np.float32([1, 1, 2, 2]), 's'))
    add = lambda a, b: op('Add', [a, op('Mul', [b, 'k'])]); up = lambda x: op('Resize', [x, '', 's'], mode='nearest', coordinate_transformation_mode='asymmetric', nearest_mode='floor')
    f = conv('x', 'conv_first'); h = f; B = 1 + max(int(n.split('.')[1]) for n in w if n.startswith('body.'))
    for b in range(B):
        r = h
        for d in (1, 2, 3):
            c = [r]
            for q in range(1, 6): o = conv(op('Concat', c, axis=1) if len(c) > 1 else c[0], f'body.{b}.rdb{d}.conv{q}'); c.append(lr(o) if q < 5 else o)
            r = add(r, c[-1])
        h = add(h, r)
    h = op('Add', [f, conv(h, 'conv_body')]); h = lr(conv(up(h), 'conv_up1')); h = lr(conv(up(h), 'conv_up2')); h = conv(lr(conv(h, 'conv_hr')), 'conv_last')
    g = H.make_graph(nodes, 'g', [H.make_tensor_value_info('x', T.FLOAT, [1, 3, None, None])], [H.make_tensor_value_info(h, T.FLOAT, None)], init); return H.make_model(g, opset_imports=[H.make_opsetid('', 13)], ir_version=8).SerializeToString()
_S = {}
def restore(im, model, tile=192, pad=16):
    if model not in _S: o = ort.SessionOptions(); o.intra_op_num_threads = os.cpu_count(); _S[model] = ort.InferenceSession(rrdb(weights(model)), o, providers=['CPUExecutionProvider'])
    s = _S[model]; h, w = im.shape[:2]; p = cv2.copyMakeBorder(im, pad, pad, pad, pad, cv2.BORDER_REFLECT_101); out = np.zeros((h * 4, w * 4, 3), np.uint8)
    for y in range(0, h, tile):
        for x in range(0, w, tile):
            hh, ww = min(tile, h - y), min(tile, w - x); q = p[y:y + hh + 2 * pad, x:x + ww + 2 * pad, ::-1].astype(np.float32).transpose(2, 0, 1)[None] / 255
            r = s.run(None, {'x': np.ascontiguousarray(q)})[0][0].transpose(1, 2, 0)[..., ::-1]; out[y * 4:(y + hh) * 4, x * 4:(x + ww) * 4] = (r[pad * 4:(pad + hh) * 4, pad * 4:(pad + ww) * 4].clip(0, 1) * 255 + .5).astype(np.uint8)
    return out
if __name__ == '__main__': cv2.imwrite(sys.argv[3], restore(cv2.imread(sys.argv[2])[..., :3], sys.argv[1]))
