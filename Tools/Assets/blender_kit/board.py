"""Wooden play board. Usage: python board.py OUT_DIR. The 8 x 8 grid spans 2.0 of the 2.24-unit frame."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from kit import *
SPAN, GRID = 2.24, 2.0

def bar(length, width, depth, kind='oak'):
    """Moulded timber with a rounded face, grain along its length."""
    n = 14; v, f = [], []; prof = [(-width / 2, 0)] + [(-width / 2 * math.cos(math.pi * i / n), depth * math.sin(math.pi * i / n) ** .55) for i in range(1, n)] + [(width / 2, 0)]
    N = 40
    for k in range(N + 1): v += [(-length / 2 + length * k / N, y, z) for y, z in prof]
    m = len(prof)
    for k in range(N):
        for i in range(m - 1): a = k * m + i; f.append((a, a + m, a + m + 1, a + 1))
    o = mesh('bar', v, f, wood(kind), smooth=True); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    if o.data.polygons[m // 2].normal.z < 0: o.data.flip_normals()
    return o

def board():
    # planks under the cells
    for i in range(8):
        o = prism(rrect(SPAN - .06, .262, .02, 2), .10, 0, wood('walnut'), .012, 2); o.data.transform(Matrix.Translation((i * 3.7, 0, 0))); move(o, -i * 3.7, 1.0 - .25 * (i + .5), -.06)
    # carved cells: a bevelled lip and an inset face
    from random import Random
    r = Random(4)
    for row in range(8):
        for col in range(8):
            x, y = -1 + .25 * (col + .5), 1 - .25 * (row + .5); k = r.uniform(0, 9)
            lip = tube([(a, b, 0) for a, b in rrect(.228, .228, .050, 6)], .0085, wood('honey'), closed=True, flat=.8); move(lip, x, y, .006)
            o = prism(rrect(.222, .222, .046, 6), .02, 0, wood('plum' if (row + col) % 2 else 'walnut'), .006, 2); o.data.transform(Matrix.Translation((k, k * .37, 0))); move(o, x - k, y - k * .37, -.006)
    # frame
    e = GRID / 2 + .060; g = gold()
    for a in range(4):
        o = bar(SPAN - .05, .125, .105, 'oak'); o.data.transform(Matrix.Translation((a * 5.1, 0, 0))); o.matrix_world = Matrix.Rotation(a * math.pi / 2, 4, 'Z') @ Matrix.Translation((-a * 5.1, e, -.01))
    tube([(x, y, .055) for x, y in rrect(2.018, 2.018, .055, 8)], .0125, g, closed=True); tube([(x, y, .030) for x, y in rrect(2.215, 2.215, .12, 10)], .0145, g, closed=True)
    # corners: gold plate, scrolls, jewel, leaves and a blossom
    for a in range(4):
        b = objs(); c = e
        pl = prism([(c + .058, c + .058), (c - .19, c + .058), (c - .15, c + .012), (c - .05, c - .030), (c - .030, c - .05), (c + .012, c - .15), (c + .058, c - .19)], .05, .085, g, .018, 5)
        for s, rot in ((1, math.pi), (-1, -math.pi / 2)): swirl(c - .20 if s > 0 else c + .004, c + .004 if s > 0 else c - .20, .040, 1.15, rot + (.2 * s), s, .0085, .10, 1.8)
        o = objs() - b
        for q in o: q.matrix_world = Matrix.Rotation(a * math.pi / 2, 4, 'Z') @ q.matrix_world
        d = c * math.sqrt(2) * math.cos(0); ang = math.pi / 4 + a * math.pi / 2; jx, jy = c * math.sqrt(2) * math.cos(ang), c * math.sqrt(2) * math.sin(ang)
        for k in (-1, 1): leaf(jx, jy, .15, .032, ang + math.pi + k * .78, .12, gold(), .02)
        stud(jx, jy, .046, 'pink', .13, 1.05)
    # a jewel at the middle of each side
    for a, p in ((0, 'sapphire'), (1, 'emerald'), (2, 'sapphire'), (3, 'emerald')):
        t = a * math.pi / 2; x, y = e * math.cos(t), e * math.sin(t)
        for k in (-1, 1): leaf(x, y, .16, .024, t + k * math.pi / 2, .10, gold(), .02)
        stud(x, y, .036, p, .115, 1.2)

if __name__ == '__main__':
    size = int(os.environ.get('SIZE', 2048)); reset(size, span=SPAN, samples=int(os.environ.get('SPP', 32))); board(); render(sys.argv[1] + '/BoardSurface.png'); print('rendered BoardSurface')
