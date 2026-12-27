"""Three boosters modelled from code: Golden Key, Meteor Shower, Heart Potion. Native render at any size.
   /opt/bl/bin/python boosters.py key|meteor|rock|potion OUT.png SIZE SAMPLES"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector, Matrix
import kit as K
from kit import TAU

def circle(n, r=1): return [(r * math.cos(TAU * i / n), r * math.sin(TAU * i / n)) for i in range(n)]
def heart(n=96, s=1.0):
    p = []
    for i in range(n):
        t = TAU * i / n; p.append((s * math.sin(t) ** 3, s * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16))
    return p
def tilt(before, x=0, y=0, z=0, scale=1.0, shift=(0, 0)):
    """Turns everything added since `before` as one object, so the depth of the model shows."""
    m = Matrix.Translation((*shift, 0)) @ Matrix.Rotation(z, 4, 'Z') @ Matrix.Rotation(x, 4, 'X') @ Matrix.Rotation(y, 4, 'Y') @ Matrix.Scale(scale, 4)
    for o in bpy.context.scene.collection.objects:
        if o not in before and o.type not in {'CAMERA', 'LIGHT'}: o.matrix_world = m @ o.matrix_world
def lathe(profile, material, n=320):
    """Turned part around the Y axis; profile is (radius, y)."""
    v = [(r * math.cos(TAU * i / n), y, r * math.sin(TAU * i / n)) for r, y in profile for i in range(n)]; f = []
    for k in range(len(profile) - 1):
        for i in range(n): f.append((k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n))
    f += [tuple(range(n)), tuple(range((len(profile) - 1) * n, len(profile) * n))[::-1]]
    o = K.mesh('lathe', v, f, material); return K.bevel(o, .012, 3, .5)
def puffed(outline, h, material, colour=None, rings=60, centre=(0, 0), power=2.2):
    """A cushion over an outline: flat girdle, full crown, both sides."""
    n = len(outline); v, f, c = [], [], []; cx, cy = centre
    for side in (1, -1):
        base = len(v)
        for k in range(rings):
            q = max(0, math.cos(math.pi / 2 * k / (rings - 1))); z = h * (1 - q ** power) ** (1 / power)
            v += [(cx + (x - cx) * q, cy + (y - cy) * q, side * z) for x, y in outline]
        for k in range(rings - 1):
            for i in range(n):
                a, b = base + k * n + i, base + k * n + (i + 1) % n; g = (a, b, b + n, a + n); f.append(g if side > 0 else g[::-1])
    if colour: c = [[colour(v[i]) for i in g] for g in f]
    o = K.mesh('puff', v, f, material, c or None, smooth=True)
    o.data.validate(); w = o.modifiers.new('w', 'WELD'); w.merge_threshold = .0005; return o
def glass(tint=(1, .86, .97), strength=.5):
    """A clear shell that only shows where light grazes it. Keeps the alpha channel clean."""
    m = bpy.data.materials.new('glass'); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; n.clear()
    out = n.new('ShaderNodeOutputMaterial'); mix = n.new('ShaderNodeMixShader'); t = n.new('ShaderNodeBsdfTransparent'); g = n.new('ShaderNodeBsdfGlossy'); w = n.new('ShaderNodeLayerWeight'); r = n.new('ShaderNodeValToRGB')
    g.inputs['Color'].default_value = (*tint, 1); g.inputs['Roughness'].default_value = .10; w.inputs['Blend'].default_value = strength
    e = r.color_ramp.elements; e[0].position, e[0].color = .15, (.10, .10, .10, 1); e[1].position, e[1].color = .95, (.85, .85, .85, 1)
    l.new(w.outputs['Facing'], r.inputs[0]); l.new(r.outputs[0], mix.inputs[0]); l.new(t.outputs[0], mix.inputs[1]); l.new(g.outputs[0], mix.inputs[2]); l.new(mix.outputs[0], out.inputs[0]); return m
def rich_gold(): return K.once('rgold', lambda: K.mat('rgold', (1.0, .60, .07), 1, .13, .6, .30, (1, .42, .02)))
def purple(): return K.once('candy', lambda: K.mat('candy', (.40, .015, .72), rough=.10, coat=1, emit=.40, emit_color=(.42, .01, .95)))
def ring(x, y, r, w, m, z=0, flat=1.0): return K.tube([(x + a, y + b, z) for a, b in circle(320, r)], w, m, closed=True, flat=flat, res=20)

# ---------------------------------------------------------------- Golden Key
def key():
    b = K.objs(); gold = rich_gold()
    for a in (90, 210, 330):                                   # a clover of three rings
        t = math.radians(a); ring(.375 * math.cos(t), .62 + .375 * math.sin(t), .275, .118, gold)
        ring(.375 * math.cos(t), .62 + .375 * math.sin(t), .275, .034, K.starry(), z=.103)
        t += math.pi; x, y = .425 * math.cos(t), .62 + .425 * math.sin(t); K.ball(x, y, .02, .125, gold); K.move(K.gem(circle(8, .088), K.PAL['aqua'], height=.09, emit=.6), x, y, .115)
    K.prism([(x, y + .62) for x, y in circle(240, .37)], .22, 0, gold, .06, 8)
    ring(0, .62, .295, .042, purple(), z=.115)
    K.move(K.gem([(x * .255, y * .255 + .01) for x, y in heart(26)], K.PAL['pink'], table=.55, crown=.8, height=.20, emit=.75), 0, .625, .12)
    lathe([(.0, .20), (.17, .20), (.21, .16), (.21, .09), (.15, .05), (.13, .03), (.13, -.02), (.19, -.05), (.19, -.11), (.105, -.15), (.0, -.15)], gold)
    lathe([(.0, .035), (.150, .035), (.158, .005), (.150, -.025), (.0, -.025)], purple())
    lathe([(.0, -.10), (.138, -.10), (.130, -.60), (.130, -1.12), (.0, -1.12)], gold)
    for y in (-.36, -.44): lathe([(.0, y + .045), (.155, y + .045), (.185, y + .02), (.185, y - .02), (.155, y - .045), (.0, y - .045)], purple() if y > -.4 else gold)
    lathe([(.0, -1.08), (.17, -1.08), (.205, -1.12), (.205, -1.17), (.17, -1.21), (.0, -1.21)], purple()); K.ball(0, -1.27, 0, .145, gold)
    # The bit: two wards with a notch, thick and rounded.
    K.prism([(.06, -.52), (.50, -.52), (.50, -.60), (.64, -.60), (.64, -.755), (.47, -.755), (.47, -.845), (.64, -.845), (.64, -1.04), (.06, -1.04)], .25, 0, gold, .045, 7)
    K.move(K.gem(circle(10, .105), K.PAL['ruby'], height=.10, emit=.8), .305, -.785, .125)
    tilt(b, x=-.26, y=.28, z=math.radians(40), scale=.99, shift=(.02, .02))

# ---------------------------------------------------------------- Meteor
def rock_only(x=0, y=0, r=.62, seed=4):
    m = K.once('rock', lambda: K.tint(K.mat('rock', rough=.34, coat=.35, emit=.34), [(.30, (.055, .0, .17)), (.50, (.20, .005, .46)), (.74, (.55, .02, .78))], 2.4, detail=4, distort=.6))
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=7, radius=1); o = bpy.context.object; rnd = random.Random(seed)
    pits = [((.10, .20, .97), .40), ((-.62, .30, .72), .27), ((.38, -.52, .76), .30), ((-.30, -.62, .72), .22), ((.74, .28, .60), .22), ((-.10, .80, .60), .20), ((-.80, -.30, .5), .20)]
    P = [(Vector(p).normalized(), w) for p, w in pits]
    for v in o.data.vertices:
        d = v.co.normalized(); h = 1 + .055 * K.noise.noise(d * 2.1) + .018 * K.noise.noise(d * 6)
        for p, w in P:
            a = d.angle(p) / w
            if a < 1.35: h += -.115 * w / .3 * max(0, 1 - a * a) ** 1.2 + .050 * math.exp(-((a - 1.02) / .16) ** 2)
        v.co = d * h
    o.data.materials.append(m); bpy.ops.object.shade_smooth(); o.matrix_world = Matrix.Translation((x, y, .2)) @ Matrix.Scale(r, 4)
    glow = K.once('lava', lambda: K.mat('lava', (1, .50, .05), rough=.25, coat=1, emit=1.6, emit_color=(1, .33, .01)))
    for p, w in P:                                              # a pool of light at the bottom of every crater
        q = p * (1 - .085 * w / .3) * r; bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=w * r * .47); s = bpy.context.object
        s.matrix_world = Matrix.Translation(Vector((x, y, .2)) + q) @ p.to_track_quat('Z', 'Y').to_matrix().to_4x4() @ Matrix.Diagonal((1, 1, .30, 1)); s.data.materials.append(glow); bpy.ops.object.shade_smooth()
def flame(points, width, inner, outer, z, thick=.30):
    """One tongue of fire: a rounded blade along a curve, hot at the root and cool at the tip."""
    s = K.spline(points, 160); n = len(s); M = 64; v, f, c = [], [], []
    for i, p in enumerate(s):
        t = i / (n - 1); d = (s[min(n - 1, i + 1)] - s[max(0, i - 1)]).normalized(); side = Vector((-d.y, d.x, 0)); w = width * (math.sin(math.pi * min(1, .32 + t * .68)) ** .85) * (1 - t ** 5)
        for k in range(M):
            a = TAU * k / M; q = p + side * w * math.cos(a) + Vector((0, 0, z + w * thick * math.sin(a))); v.append(q); e = min(1, t * .85 + .25 * abs(math.cos(a)) ** 2); c.append(K.lerp(inner, outer, e))
    for i in range(n - 1):
        for k in range(M): f.append((i * M + k, i * M + (k + 1) % M, (i + 1) * M + (k + 1) % M, (i + 1) * M + k))
    m = K.once('fire', lambda: K.mat('fire', rough=.20, coat=.8, emit=.62, attr='Col')); return K.mesh('flame', v, f, m, [[c[i] for i in g] for g in f], smooth=True)
def meteor():
    b = K.objs(); red, orange, yellow, white, pink = (.90, .02, .02), (1, .13, .0), (1, .50, .01), (1, .90, .35), (.80, .0, .34)
    B = (-.38, -.38)                                            # the rock falls down and to the left
    def go(a, L, w, inner, outer, z, bend=.0, root=.30):
        t = math.radians(45 + a); d = Vector((math.cos(t), math.sin(t), 0)); e = Vector((math.cos(math.radians(45)), math.sin(math.radians(45)), 0)); s = Vector((-e.y, e.x, 0)); o = Vector((*B, 0)) + d * root
        flame([o, o + d * L * .30, o + (d * .6 + e * .4) * L * .62 + s * bend, o + (d * .25 + e * .75) * L + s * bend * .2], w, inner, outer, z)
    for a, L, w, k in ((62, 1.02, .22, .10), (38, 1.42, .25, .10), (14, 1.72, .27, .07), (-12, 1.80, .27, -.07), (-37, 1.45, .25, -.10), (-62, 1.05, .22, -.10)): go(a, L, w, red, pink, -.34, k, .42)
    for a, L, w, k in ((50, .98, .20, .08), (25, 1.30, .22, .08), (1, 1.52, .24, .04), (-25, 1.32, .22, -.08), (-50, 1.0, .20, -.08)): go(a, L, w, yellow, orange, -.14, k, .40)
    for a, L, w, k in ((32, .86, .15, .06), (8, 1.12, .17, .04), (-17, .98, .16, -.05), (-40, .74, .13, -.06)): go(a, L, w, white, yellow, .06, k, .42)
    rock_only(*B, .60)
    for x, y, s, r in ((.86, .20, .115, .3), (.16, .92, .135, -.2), (1.02, .66, .075, .5), (.62, 1.06, .07, .1)): K.move(K.prism(K.star(5, s, s * .52), .07, 0, K.starry(e=.55), .018, 5), x, y, .3, r)
    tilt(b, x=-.10, y=.10, scale=.98, shift=(-.10, -.11))

# ---------------------------------------------------------------- Heart Potion
def potion():
    b = K.objs(); gold = rich_gold(); H = [(x * .86, y * .84) for x, y in heart(520)]; top = .30
    deep, mid, hot, foam = (.22, .0, .26), (.90, .0, .30), (1, .16, .46), (1, .80, .92)
    def liquid(p):
        x, y, z = p; t = min(1, max(0, (y + .85) / 1.2)); c = K.lerp(deep, mid, min(1, t * 1.7)) if t < .59 else K.lerp(mid, hot, (t - .59) / .41); return K.lerp(c, hot, .35 * max(0, z / .5) ** 2)
    m = K.once('liquid', lambda: K.mat('liquid', rough=.12, coat=1, emit=.42, attr='Col'))
    def level(o):                                               # cut the filling flat, then close it with a bright surface
        wave = lambda x: top + .035 * math.sin(x * 5.2 + .6)
        for v in o.data.vertices:
            w = wave(v.co.x)
            if v.co.y > w: v.co.y = w + (v.co.y - w) * .02
    q = puffed([(x * .925, y * .925) for x, y in H], .47, m, liquid); level(q)
    surface = K.once('foam', lambda: K.mat('foam', foam, rough=.15, coat=1, emit=.8, emit_color=(1, .55, .80)))
    line = [(x, top + .035 * math.sin(x * 5.2 + .6) + .008, .30 * math.sqrt(max(0, 1 - (x / .80) ** 2)) + .10) for x in [(-.64 + 1.26 * i / 260) for i in range(261)]]; K.tube(line, .026, surface, taper=lambda t: .06 + 1.1 * math.sin(math.pi * t) ** .6, res=10)
    puffed(H, .53, glass()); K.tube([(x, y, 0) for x, y in H], .040, gold, closed=True, res=20)
    bubble = K.once('bubble', lambda: K.mat('bubble', (1, .72, .90), rough=.05, coat=1, emit=.75, emit_color=(1, .55, .82)))
    for x, y, r in ((-.36, .02, .060), (-.20, -.30, .042), (.40, .06, .050), (.28, -.18, .034), (-.46, .19, .032), (.10, .20, .036), (.50, .20, .028), (.02, -.56, .030), (-.09, .12, .026)): K.ball(x, y, .50 * (1 - (x / .86) ** 2 - (y / .9) ** 2 * .55) ** .5 + .02, r, bubble)
    # A gold heart floats in the middle, with a star of light in it.
    K.move(K.prism([(x * .255, y * .245) for x, y in heart(260)], .11, 0, gold, .040, 8), .01, -.10, .56); K.move(K.gem([(x * .165, y * .16) for x, y in heart(22)], K.PAL['citrine'], table=.5, height=.10, emit=.75), .01, -.095, .615)
    # Neck, collar and cork.
    lathe([(.0, .36), (.24, .36), (.215, .44), (.205, .62), (.0, .62)], K.once('neck', lambda: K.mat('neck', (.95, .70, .90), rough=.05, coat=1, emit=.35, emit_color=(1, .60, .85))))
    lathe([(.0, .46), (.265, .46), (.300, .43), (.300, .36), (.262, .33), (.0, .33)], gold); lathe([(.0, .735), (.255, .735), (.292, .70), (.292, .64), (.255, .605), (.0, .605)], gold)
    lathe([(.0, .592), (.236, .592), (.246, .535), (.236, .478), (.0, .478)], purple())
    cork = K.once('cork', lambda: K.tint(K.mat('cork', rough=.55, coat=.2, emit=.20), [(.3, (.42, .14, .03)), (.5, (.78, .36, .10)), (.75, (.98, .62, .26))], 7)); lathe([(.0, .72), (.195, .72), (.225, .92), (.205, .97), (.0, .97)], cork)
    K.ball(0, 1.03, 0, .115, gold); K.move(K.gem(circle(10, .075), K.PAL['pink'], height=.08, emit=.8), 0, 1.03, .10)
    for s in (-1, 1): K.swirl(s * .335, .545, .125, 1.15, math.radians(150 if s < 0 else 30), -s, .030, .10, .55)
    K.stud(0, .395, .062, 'aqua', .30)
    tilt(b, x=-.20, y=-.16, z=math.radians(-11), scale=1.12, shift=(.0, -.13))

if __name__ == '__main__':
    what, out, size, spp = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
    K.reset(size, None, 2.5 if what != 'rock' else 1.7, spp); bpy.context.scene.cycles.adaptive_threshold = .04; bpy.context.scene.cycles.adaptive_min_samples = 8; bpy.context.scene.cycles.use_auto_tile = False; bpy.context.scene.cycles.max_bounces = 4
    bpy.context.scene.render.image_settings.compression = 40; bpy.context.scene.render.threads_mode = 'AUTO'
    dict(key=key, meteor=meteor, potion=potion, rock=lambda: rock_only(0, 0, .74))[what](); K.render(out)
