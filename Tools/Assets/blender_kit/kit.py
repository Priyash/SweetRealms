"""Shared modelling, materials, lighting and render helpers for SweetRealms' original 3D asset kit.

Every sprite is modelled from code and rendered with Cycles; no picture is sampled.
Objects lie in the XY plane facing +Z, about two units wide, and are lit from the upper left.
"""
import math, random, colorsys
import bpy, bmesh
from mathutils import Vector, Matrix, noise

TAU = math.tau


# ---------------------------------------------------------------- scene
def reset(width=1024, height=None, span=2.5, samples=40):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.device = 'CPU'
    s.cycles.samples = samples
    s.cycles.use_adaptive_sampling = True
    s.cycles.adaptive_threshold = 0.03
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 6
    s.cycles.transparent_max_bounces = 6
    s.cycles.caustics_reflective = s.cycles.caustics_refractive = False
    s.render.film_transparent = True
    s.render.resolution_x, s.render.resolution_y = width, height or width
    s.render.image_settings.file_format = 'PNG'
    s.render.image_settings.color_mode = 'RGBA'
    s.view_settings.view_transform = 'Standard'
    s.view_settings.look = 'None'
    cam = bpy.data.cameras.new('cam'); cam.type = 'ORTHO'; cam.ortho_scale = span; cam.clip_end = 100
    o = bpy.data.objects.new('cam', cam); o.location = (0, 0, 20); s.collection.objects.link(o); s.camera = o
    world()
    area((-3.2, 4.2, 6), 150, 2.6, (1, .97, .92))
    area((4.5, -1.5, 4.5), 42, 3.0, (.78, .84, 1))
    area((0, -5, 3), 40, 2.4, (1, .78, .55))
    return s


def world():
    """Studio bands: gold needs something bright and something dark to reflect."""
    w = bpy.data.worlds.new('w'); bpy.context.scene.world = w; w.use_nodes = True
    n, l = w.node_tree.nodes, w.node_tree.links
    geo = n.new('ShaderNodeTexCoord'); sep = n.new('ShaderNodeSeparateXYZ'); ramp = n.new('ShaderNodeValToRGB')
    m = n.new('ShaderNodeMath'); m.operation = 'MULTIPLY_ADD'; m.inputs[1].default_value = .5; m.inputs[2].default_value = .5
    l.new(geo.outputs['Generated'], sep.inputs[0]); l.new(sep.outputs['Y'], m.inputs[0]); l.new(m.outputs[0], ramp.inputs[0])
    stops = [(0, (.55, .30, .16)), (.22, (.95, .62, .36)), (.36, (.20, .09, .06)), (.50, (.42, .27, .20)),
             (.60, (.95, .86, .74)), (.74, (1.5, 1.45, 1.35)), (.80, (.34, .24, .22)), (1, (.95, .92, .95))]
    e = ramp.color_ramp.elements
    while len(e) < len(stops): e.new(.5)
    for el, (p, c) in zip(e, stops): el.position, el.color = p, (*c, 1)
    bg = next(x for x in n if x.type == 'BACKGROUND'); l.new(ramp.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = .72


def area(loc, power, size, color):
    d = bpy.data.lights.new('a', 'AREA'); d.energy, d.size, d.color = power, size, color
    o = bpy.data.objects.new('a', d); o.location = loc
    o.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.collection.objects.link(o); return o


def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


# ---------------------------------------------------------------- materials
def mat(name, color=(1, 1, 1), metallic=0, rough=.3, coat=0, emit=0, emit_color=None, attr=None, trans=0, sss=0, alpha=1):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'); i = b.inputs
    i['Base Color'].default_value = (*color, 1); i['Metallic'].default_value = metallic; i['Roughness'].default_value = rough
    i['Coat Weight'].default_value = coat; i['Coat Roughness'].default_value = .04
    i['Transmission Weight'].default_value = trans; i['Subsurface Weight'].default_value = sss; i['Alpha'].default_value = alpha
    i['Emission Color'].default_value = (*(emit_color or color), 1); i['Emission Strength'].default_value = emit
    if attr:
        a = m.node_tree.nodes.new('ShaderNodeVertexColor'); a.layer_name = attr
        m.node_tree.links.new(a.outputs[0], i['Base Color']); m.node_tree.links.new(a.outputs[0], i['Emission Color'])
    return m


def bump(m, scale=6, strength=.25, stretch=(1, 1, 1), detail=5, distance=.03):
    n, l = m.node_tree.nodes, m.node_tree.links
    b = next(x for x in n if x.type == 'BSDF_PRINCIPLED'); t = n.new('ShaderNodeTexCoord'); mp = n.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = stretch; z = n.new('ShaderNodeTexNoise'); z.inputs['Scale'].default_value = scale; z.inputs['Detail'].default_value = detail
    bp = n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = strength; bp.inputs['Distance'].default_value = distance
    l.new(t.outputs['Object'], mp.inputs[0]); l.new(mp.outputs[0], z.inputs['Vector']); l.new(z.outputs[0], bp.inputs['Height']); l.new(bp.outputs[0], b.inputs['Normal'])
    return z


def tint(m, stops, scale=3, stretch=(1, 1, 1), detail=5, distort=0):
    """Noise-driven colour, for stone, bark, moss and wood."""
    n, l = m.node_tree.nodes, m.node_tree.links
    b = next(x for x in n if x.type == 'BSDF_PRINCIPLED'); t = n.new('ShaderNodeTexCoord'); mp = n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = stretch
    z = n.new('ShaderNodeTexNoise'); z.inputs['Scale'].default_value = scale; z.inputs['Detail'].default_value = detail; z.inputs['Distortion'].default_value = distort
    r = n.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    while len(e) < len(stops): e.new(.5)
    for el, (p, c) in zip(e, stops): el.position, el.color = p, (*c, 1)
    l.new(t.outputs['Object'], mp.inputs[0]); l.new(mp.outputs[0], z.inputs['Vector']); l.new(z.outputs[0], r.inputs[0])
    l.new(r.outputs[0], b.inputs['Base Color']); l.new(r.outputs[0], b.inputs['Emission Color']); return m


_cache = {}
def once(key, make):
    m = _cache.get(key)
    try:
        if m and m.name in bpy.data.materials and bpy.data.materials[m.name] == m: return m
    except ReferenceError: pass
    _cache[key] = make(); return _cache[key]

def gold(): return once('gold', lambda: mat('gold', (1.0, .56, .10), 1, .17, .35, .10, (1, .45, .05)))
def darkgold(): return once('dgold', lambda: mat('dgold', (.80, .36, .05), 1, .30, .1, .05, (1, .35, .03)))
def leafmat(): return once('leaf', lambda: tint(mat('leaf', rough=.32, coat=.5, emit=.22), [(.30, (.05, .28, .03)), (.52, (.20, .58, .05)), (.75, (.56, .86, .12))], 2.2))
def petalmat(): return once('petal', lambda: mat('petal', rough=.35, coat=.25, emit=.35, attr='Col'))


# ---------------------------------------------------------------- mesh helpers
def link(o): bpy.context.scene.collection.objects.link(o); return o

def mesh(name, verts, faces, material=None, colors=None, smooth=False):
    """colors: one RGB per face corner list, matching `faces`."""
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], faces); me.validate(); me.update()
    if colors:
        a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); k = 0
        for f in colors:
            for c in f: a.data[k].color = (*c, 1); k += 1
    if material: me.materials.append(material)
    if smooth: me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    return link(bpy.data.objects.new(name, me))

def bevel(o, width=.03, segments=4, angle=.6):
    b = o.modifiers.new('b', 'BEVEL'); b.width, b.segments = width, segments; b.limit_method = 'ANGLE'; b.angle_limit = angle
    b.harden_normals = False; o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons)); return o

def subdiv(o, n=2):
    m = o.modifiers.new('s', 'SUBSURF'); m.levels = m.render_levels = n; o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons)); return o

def tube(pts, radius=.05, material=None, closed=False, taper=None, flat=1.0, res=6, smooth=True):
    """Round (or flattened) rod through 2D/3D points; taper maps 0…1 to a radius factor."""
    c = bpy.data.curves.new('t', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = radius; c.bevel_resolution = res; c.use_fill_caps = True; c.resolution_u = 6
    s = c.splines.new('POLY'); s.points.add(len(pts) - 1); s.use_cyclic_u = closed; s.use_smooth = smooth
    for i, p in enumerate(pts):
        z = p[2] if len(p) > 2 else 0; s.points[i].co = (p[0], p[1], z / flat if flat != 1 else z, 1)
        s.points[i].radius = taper(i / max(1, len(pts) - 1)) if taper else 1
    o = link(bpy.data.objects.new('t', c)); o.scale.z = flat
    if material: c.materials.append(material)
    return o

def spline(pts, n=60, closed=False):
    """Catmull-Rom through control points."""
    P = [Vector((*p, 0)) if len(p) == 2 else Vector(p) for p in pts]; out = []; m = len(P); segs = m if closed else m - 1
    for i in range(segs):
        a, b, c, d = (P[(i + k) % m] if closed else P[min(max(i + k, 0), m - 1)] for k in (-1, 0, 1, 2)); q = max(2, n // segs)
        for j in range(q):
            t = j / q; out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed: out.append(P[-1])
    return out

def prism(outline, depth=.2, z=0, material=None, bev=.03, seg=4):
    """Extruded plate with rounded edges."""
    n = len(outline); v = [(x, y, z - depth / 2) for x, y in outline] + [(x, y, z + depth / 2) for x, y in outline]
    f = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    o = mesh('prism', v, f, material); return bevel(o, bev, seg) if bev else o

def rrect(w, h, r, n=10):
    p = []
    for cx, cy, a in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)):
        for i in range(n + 1): t = math.radians(a + 90 * i / n); p.append((cx + r * math.cos(t), cy + r * math.sin(t)))
    return p

def star(n, r1, r2, rot=math.pi / 2, c=(0, 0)):
    return [(c[0] + (r1 if i % 2 == 0 else r2) * math.cos(rot + math.pi * i / n), c[1] + (r1 if i % 2 == 0 else r2) * math.sin(rot + math.pi * i / n)) for i in range(2 * n)]

def move(o, x=0, y=0, z=0, rot=0, s=1):
    o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rot, 4, 'Z') @ Matrix.Diagonal((s, s, s, 1)) @ o.matrix_world; return o

def group(before, **k):
    for o in bpy.context.scene.collection.objects:
        if o not in before and o.type not in {'CAMERA', 'LIGHT'}: move(o, **k)

def objs(): return set(bpy.context.scene.collection.objects)


# ---------------------------------------------------------------- jewels
def lerp(a, b, t): return tuple(x + (y - x) * t for x, y in zip(a, b))

def facet_colors(verts, faces, pal, seed=0, hue=None, spread=.42):
    """Cut-stone colouring: every facet gets its own tone, darker toward the girdle."""
    r = random.Random(seed); dark, mid, light = pal; out = []
    R = max(math.hypot(v[0], v[1]) for v in verts)
    for f in faces:
        c = [sum(verts[i][k] for i in f) / len(f) for k in range(3)]
        a, b, d = (Vector(verts[f[k]]) for k in range(3)); nrm = (b - a).cross(d - a); nrm.normalize()
        lit = nrm.dot(Vector((-.45, .62, .64))); t = .41 + (lit - .62) * 1.2 + r.uniform(-spread, spread) * .5; row = []
        D, M, L = (hue(c) if hue else (dark, mid, light))
        for i in f:
            q = t + .24 * (.55 - math.hypot(verts[i][0], verts[i][1]) / R); q = min(1, max(0, q))
            row.append(lerp(D, M, q * 2) if q < .5 else lerp(M, L, q * 2 - 1))
        out.append(row)
    return out

def gem(outline, pal, table=.46, crown=.74, height=.40, seed=1, hue=None, center=(0, 0), z=0, emit=.40, name='gem', motif=None):
    """Brilliant-style cut: girdle, crown facets, star facets and a table fan."""
    n = len(outline); cx, cy = center; v = []
    ring = lambda k, h, half: [((cx + (p[0] - cx) * k), (cy + (p[1] - cy) * k), z + h) for p in
                               ([((outline[i][0] + outline[(i + 1) % n][0]) / 2, (outline[i][1] + outline[(i + 1) % n][1]) / 2) for i in range(n)] if half else outline)]
    v += ring(1, 0, False) + ring(crown, height * .72, True) + ring(table, height, False) + [(cx, cy, z + height * (1.0 if not motif else .86))]
    f = []
    for i in range(n):
        j = (i + 1) % n
        f += [(i, j, n + i), (n + i, j, n + j), (n + i, n + j, 2 * n + j), (2 * n + i, n + i, 2 * n + j), (3 * n, 2 * n + i, 2 * n + j)]
    f += [tuple(range(n - 1, -1, -1))]
    col = facet_colors(v, f, pal, seed, hue)
    m = once('gemmat%.2f' % emit, lambda: mat('gem', rough=.10, coat=1, emit=emit, attr='Col'))
    return mesh(name, v, f, m, col)

PAL = {
    'ruby': ((.30, .0, .03), (.86, .01, .10), (1, .42, .52)), 'sapphire': ((.0, .04, .40), (.0, .22, .95), (.35, .78, 1)),
    'emerald': ((.0, .10, .02), (.01, .46, .06), (.45, .95, .30)), 'citrine': ((.50, .13, .0), (1, .42, .0), (1, .88, .30)),
    'amethyst': ((.13, .0, .32), (.42, .03, .82), (.86, .50, 1)), 'aqua': ((.0, .13, .25), (.0, .52, .68), (.50, .98, .98)),
    'pink': ((.40, .0, .22), (.95, .06, .50), (1, .65, .88)), 'ice': ((.02, .30, .72), (.18, .66, 1), (.84, .97, 1)),
}

def stud(x, y, s=.16, pal='pink', z=.30, tall=1.25):
    """Gold-set diamond jewel used as the family signature."""
    g = [(0, s * tall), (s, 0), (0, -s * tall), (-s, 0)]
    move(prism([(a * 1.52, b * 1.52) for a, b in g], .14, 0, gold(), .025), x, y, z)
    move(mesh('st', [(a, b, 0) for a, b in g] + [(0, 0, s * .8)], [(1, 0, 4), (2, 1, 4), (3, 2, 4), (0, 3, 4)], once('gemmat0.60', lambda: mat('gem', rough=.08, coat=1, emit=.6, attr='Col')),
              [[PAL[pal][1]] * 3, [PAL[pal][0]] * 3, [lerp(PAL[pal][1], PAL[pal][2], .45)] * 3, [PAL[pal][2]] * 3]), x, y, z + .08)

def frame(outline, r=.085, material=None, z=.05, flat=.95): return tube([(x, y, z) for x, y in outline], r, material or gold(), closed=True, flat=flat)

def swirl(x, y, size=.3, turns=1.35, rot=0, flip=1, r=.05, z=.2, tail=.9, material=None):
    """Tapered scroll: a spiral that opens into a leaf-like tail."""
    p = []; N = 60
    for i in range(N + 1):
        t = i / N; a = t * turns * TAU; q = size * (.16 + .84 * t ** 1.25); p.append((q * math.cos(a), q * math.sin(a) * flip, 0))
    e = Vector(p[-1]); d = Vector(p[-1]) - Vector(p[-2]); d.normalize()
    for i in range(1, 9): p.append(tuple(e + d * size * tail * i / 8 + Vector((d.y, -d.x, 0)) * (-flip) * size * .30 * (i / 8) ** 2))
    o = tube(p, r, material or gold(), taper=lambda t: .55 + 1.0 * math.sin(math.pi * min(1, t * 1.04)) ** .8 if t < .97 else .12); return move(o, x, y, z, rot)

def leaf(x, y, L=.34, W=.15, rot=0, z=.2, material=None, curl=.10):
    v, f = [], []; N = 9
    for i in range(N + 1):
        t = i / N; w = W * math.sin(math.pi * t ** .85) ** .9 * (1 - .25 * t); zc = curl * math.sin(math.pi * t)
        v += [(t * L, w, zc - w * .28), (t * L, 0, zc + .035), (t * L, -w, zc - w * .28)]
    for i in range(N):
        a = i * 3; f += [(a, a + 1, a + 4, a + 3), (a + 1, a + 2, a + 5, a + 4)]
    o = mesh('leaf', v, [tuple(reversed(q)) for q in f], material or leafmat(), smooth=material is not None); s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = .02; return move(o, x, y, z, rot)

def blossom(x, y, s=.3, z=.35, rot=0, colors=((.86, .03, .36), (1, .50, .76)), petals=5):
    b = objs(); deep, pale = colors
    for k in range(petals):
        v, f, c = [], [], []; N, M = 8, 6
        for i in range(N + 1):
            t = i / N
            for j in range(M + 1):
                u = j / M * 2 - 1; w = .40 * math.sin(math.pi * min(1, .10 + .86 * t ** .8)) ** .7; notch = .10 * (1 - abs(u)) ** 2 * (t > .9)
                v.append((t * (1 - notch), u * w, .10 + .26 * t * t * .6 - .12 * u * u * t + .10 * math.sin(t * math.pi)))
        for i in range(N):
            for j in range(M):
                a = i * (M + 1) + j; q = (a, a + M + 1, a + M + 2, a + 1); f.append(q); c.append([lerp(deep, pale, min(1, v[p][0] * 1.1) ** 1.7) for p in q])
        o = mesh('petal', v, f, petalmat(), c, smooth=True); o.matrix_world = Matrix.Rotation(TAU * k / petals + rot, 4, 'Z') @ Matrix.Rotation(-.10, 4, 'Y')
    for k in range(6):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.075, location=(.12 * math.cos(k * 1.047), .12 * math.sin(k * 1.047), .24)); bpy.context.object.data.materials.append(once('pollen', lambda: mat('pollen', (1, .72, .10), rough=.4, emit=.4)))
    group(b, x=x, y=y, z=z, s=s)

def ball(x, y, z, r, material, sx=1, sy=1, sz=1):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, radius=r, location=(x, y, z)); o = bpy.context.object; o.scale = (sx, sy, sz); o.data.materials.append(material); bpy.ops.object.shade_smooth(); return o


# ---------------------------------------------------------------- wood, parchment and enamel
def wood(kind='oak'):
    """Long-grain timber; the grain runs along the object's local X axis."""
    pal = {'oak': ((.075, .016, .006), (.225, .062, .020), (.40, .145, .048)), 'walnut': ((.022, .006, .008), (.070, .020, .016), (.125, .042, .026)),
           'plum': ((.024, .006, .022), (.072, .018, .056), (.125, .036, .088)), 'honey': ((.24, .08, .02), (.48, .20, .055), (.68, .34, .12))}[kind]
    def make():
        m = tint(mat('wood' + kind, rough=.36, coat=.45, emit=.10), [(.28, pal[0]), (.50, pal[1]), (.70, pal[2])], 1.5, (1.1, 13, 6), 8, 1.1); bump(m, 2.0, .55, (1.2, 22, 8), 7, .02); return m
    return once('wood' + kind, make)
def parchment(): return once('parch', lambda: bump_only(tint(mat('parch', rough=.6, emit=.22), [(.25, (.80, .56, .34)), (.50, (.96, .80, .58)), (.75, (1, .90, .72))], 1.3)))
def bump_only(m): bump(m, 14, .12); return m
def enamel(name, dark, mid, light, emit=.30): return once('en' + name, lambda: tint(mat('en' + name, rough=.14, coat=1, emit=emit), [(.25, dark), (.5, mid), (.8, light)], .8, distort=.5))
def purple(): return enamel('p', (.13, .01, .26), (.26, .025, .46), (.42, .07, .66))
def green(): return enamel('g', (.02, .22, .01), (.05, .44, .02), (.16, .68, .05), .36)
def red(): return enamel('r', (.42, .0, .02), (.76, .01, .05), (.95, .08, .12))
def ivory(): return once('ivory', lambda: mat('ivory', (1, .88, .70), rough=.35, coat=.4, emit=.25))
def starry(name='sg', e=.35): return once(name, lambda: mat(name, (1, .62, .08), .55, .20, .7, e, (1, .58, .05)))
