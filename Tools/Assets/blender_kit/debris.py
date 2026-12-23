"""Solid fragments for the particle system. Usage: python debris.py OUT_DIR"""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from kit import *
from pieces import bump_m, stone

def hull(seed, n=11, squash=.75):
    r = random.Random(seed); bm = bmesh.new()
    for _ in range(n):
        v = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized() * r.uniform(.78, 1.0); bm.verts.new((v.x, v.y * squash, v.z * .7))
    bmesh.ops.convex_hull(bm, input=bm.verts); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.normal_update()
    V = [tuple(v.co) for v in bm.verts]; ix = {v: i for i, v in enumerate(bm.verts)}; F = [tuple(ix[v] for v in f.verts) for f in bm.faces]; bm.free(); return V, F
def chunk(pal, seed, squash=.75, emit=.5):
    V, F = hull(seed, squash=squash); r = random.Random(seed + 5); C = []
    for f in F:
        a, b, c = (Vector(V[i]) for i in f[:3]); n = (b - a).cross(c - a).normalized(); t = min(1, max(0, .42 + (n.dot(Vector((-.45, .62, .64))) - .2) * .75 + r.uniform(-.14, .14))); q = lerp(pal[0], pal[1], t * 2) if t < .5 else lerp(pal[1], pal[2], t * 2 - 1); C.append([q] * len(f))
    o = mesh('chunk', V, F, once('chunk%.2f' % emit, lambda: mat('chunk', rough=.10, coat=1, emit=emit, attr='Col')), C); bevel(o, .035, 3, .2); o.data.polygons.foreach_set('use_smooth', [False] * len(o.data.polygons))
def drop():
    m = once('hd', lambda: mat('hd', (1, .50, .01), rough=.05, coat=1, emit=.35)); lathe_pts = [(.001, .98), (.10, .72), (.30, .34), (.52, -.06), (.60, -.40), (.46, -.74), (.22, -.90), (.001, -.94)]
    from pieces import lathe; lathe(lathe_pts, m); ball(-.18, -.30, .52, .12, once('hi', lambda: mat('hi', (1, 1, 1), rough=.3, emit=.6, alpha=.8)))
def gold_star():
    from interface import star5; star5(.95)
def rock(seed): V, F = hull(seed, 14, .8); o = mesh('rk', V, F, stone('rk', (.10, .08, .15), (.24, .21, .33), (.42, .38, .52))); bevel(o, .08, 3, .2)
def splinter(): o = prism([(-.92, -.16), (-.5, -.24), (.6, -.14), (.96, .02), (.5, .16), (-.4, .22), (-.86, .08)], .26, 0, wood('honey'), .05, 3)
PALS = {'Ruby': PAL['ruby'], 'Sapphire': PAL['sapphire'], 'Emerald': PAL['emerald'], 'Citrine': PAL['citrine'], 'Amethyst': PAL['amethyst'], 'Pearl': PAL['aqua'], 'Opal': ((.45, .20, .85), (.80, .55, 1), (1, .92, 1)), 'Ice': PAL['ice']}
if __name__ == '__main__':
    out = sys.argv[1]; size = int(os.environ.get('SIZE', 320)); jobs = {f'Chunk{n}{k + 1}': (lambda p=p, k=k, i=i: chunk(p, 11 + i * 7 + k * 3, (.62, .88)[k])) for i, (n, p) in enumerate(PALS.items()) for k in range(2)}
    jobs.update(ChunkStone1=lambda: rock(3), ChunkStone2=lambda: rock(9), ChunkHoney1=drop, ChunkStar1=gold_star, ChunkWood1=splinter)
    for n, f in jobs.items(): reset(size, span=2.2, samples=20); f(); render(f'{out}/{n}.png')
    print('done', len(jobs))
