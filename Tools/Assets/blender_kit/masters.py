"""The three Realm Masters, modelled from code: Oakheart (Emerald), Glacira (Crystal), Astrion (Celestial).
   /opt/bl/bin/python masters.py oakheart|glacira|astrion proud|hurt|friend OUT.png SIZE SAMPLES"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector, Matrix, Quaternion
import kit as K, boosters as B
from kit import TAU

PART = {}; _now = ['']; _seen = set()
def P(name):
    for o in bpy.context.scene.collection.objects:
        if o not in _seen and o.type not in {'CAMERA', 'LIGHT'}: PART.setdefault(_now[0], []).append(o)
        _seen.add(o)
    _now[0] = name
def side(k): return 'L' if k < 0 else 'R'
def egg(x, y, z, rx, ry, rz, m, pinch=0.0, seg=128):
    """A soft body. `pinch` narrows the top."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg // 2, radius=1, rotation=(math.pi / 2, 0, 0)); o = bpy.context.object; bpy.ops.object.transform_apply(rotation=True)
    for v in o.data.vertices: k = 1 - pinch * (v.co.y + 1) / 2; v.co.x *= k; v.co.z *= k
    o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Diagonal((rx, ry, rz, 1)); o.data.materials.append(m); bpy.ops.object.shade_smooth(); return o
def skin(name, dark, mid, light, emit=.30, rough=.32, coat=.5, scale=1.1, sss=0): return K.once(name, lambda: K.tint(K.mat(name, rough=rough, coat=coat, emit=emit), [(.25, dark), (.50, mid), (.78, light)], scale, distort=.4))
def flat(name, c, rough=.25, coat=.8, emit=.35, ec=None): return K.once(name, lambda: K.mat(name, c, rough=rough, coat=coat, emit=emit, emit_color=ec or c))
def on(cx, cy, cz, rx, ry, rz, x, y):
    """Depth of the body's surface over (x, y)."""
    q = 1 - ((x - cx) / rx) ** 2 - ((y - cy) / ry) ** 2; return cz + rz * math.sqrt(max(.02, q))
def eye(x, y, z, s, iris, mood, side, lid):
    """Large glossy eye: white, iris in two tones, pupil, two lights, and a lid that shows the mood."""
    look = -.10 * side if mood != 'hurt' else 0; W = flat('eyewhite', (1, .98, .96), .08, 1, .55); dark, light = iris
    if mood == 'hurt':                                          # squeezed shut
        for k in (1, -1): K.tube([(x - side * s * .75, y + k * s * .62, z + .10), (x + side * s * .50, y, z + .14)][::1], s * .15, flat('ink', (.05, .01, .08), .3, .5, .02), res=10)
        return
    if mood == 'shut':
        egg(x, y, z, s * 1.01, s * 1.13, s * .47, lid); K.tube([(x + s * .86 * t, y - s * .30 - s * .26 * (1 - t * t), z + s * .47 * math.sqrt(max(.05, 1 - (t * .86) ** 2 - .10))) for t in [(-1 + 2 * i / 24) for i in range(25)]], s * .085, flat('ink', (.05, .01, .08), .3, .5, .02), taper=lambda t: .45 + .7 * math.sin(math.pi * t) ** .5, res=10); return
    egg(x, y, z, s, s * 1.12, s * .42, W); ix, iy, iz = x + look * s, y - s * .02, z + s * .16
    egg(ix, iy, iz, s * .74, s * .84, s * .34, flat('irisD' + str(dark), dark, .10, 1, .30)); egg(ix, iy - s * .16, iz + s * .045, s * .60, s * .62, s * .32, flat('irisL' + str(light), light, .08, 1, .60))
    egg(ix, iy + s * .03, iz + s * .10, s * .40, s * .50, s * .30, flat('pupil', (.012, .004, .03), .05, 1, .0)); L = flat('glint', (1, 1, 1), .1, 0, 3.0)
    egg(ix - s * .24, iy + s * .36, iz + s * .34, s * .20, s * .22, s * .08, L); egg(ix + s * .22, iy - s * .28, iz + s * .34, s * .11, s * .11, s * .06, L)
    if mood == 'proud':                                          # a half lid, slanted inward
        v, f = [], []; N, M = 36, 14; tiltv = side * .30
        for i in range(N + 1):
            for j in range(M + 1):
                a = math.pi * i / N; r = 1.10; px = r * math.cos(a); top = r * 1.12 * math.sin(a); low = .42 + tiltv * px * 1.0; py = low + (max(top, low) - low) * j / M; q = max(0, 1.24 - px * px - (py / 1.12) ** 2); v.append((x + px * s, y + py * s, z + s * .50 * math.sqrt(q) + s * .05))
        for i in range(N):
            for j in range(M): a = i * (M + 1) + j; f.append((a, a + 1, a + M + 2, a + M + 1))
        o = K.mesh('lid', v, f, lid, smooth=True); sd = o.modifiers.new('s', 'SOLIDIFY'); sd.thickness = s * .10; sd.offset = 0
def brow(x, y, z, w, m, mood, side, r=.045):
    slant = {'proud': .36, 'hurt': -.42, 'friend': -.10}[mood] * side; lift = {'proud': 0, 'hurt': .07, 'friend': .09}[mood]
    K.tube([(x + w * t, y + lift + -slant * -w * t * 1.0 + .10 * w * (1 - t * t), z) for t in [(-1 + 2 * i / 24) for i in range(25)]], r, m, taper=lambda t: .35 + .9 * math.sin(math.pi * t) ** .6, flat=.8, res=10)
def mouth(x, y, z, w, mood):
    ink, red, tongue = flat('mouthin', (.24, .0, .05), .3, .3, .10), flat('lip', (.30, .02, .06), .3, .4, .1), flat('tongue', (.95, .16, .26), .2, .8, .4)
    if mood == 'proud': K.tube([(x + w * t, y - .05 * (1 - t * t) + .10 * w * t + (.05 * max(0, t) ** 2), z + .02 * (1 - t * t)) for t in [(-1 + 2 * i / 30) for i in range(31)]], .024, red, taper=lambda t: .45 + .75 * math.sin(math.pi * t) ** .5, res=10); return
    if mood == 'hurt': egg(x, y - .03, z - .01, w * .42, w * .46, .05, ink); egg(x, y - .03 - w * .20, z + .015, w * .27, w * .18, .045, tongue); return
    H = [(x + w * math.cos(a), y + w * .10 + w * .86 * math.sin(a) * (1 if math.sin(a) < 0 else .10)) for a in (TAU * i / 72 for i in range(72))]; o = B.puffed(H, .045, ink, centre=(x, y - w * .2), rings=14); o.location.z = z; T = [(x + w * .55 * math.cos(a), y - w * .52 + w * .24 * math.sin(a)) for a in (TAU * i / 48 for i in range(48))]; o = B.puffed(T, .050, tongue, centre=(x, y - w * .52), rings=12); o.location.z = z + .012
def cheeks(x, y, z, s, c=(1, .30, .38)):
    m = K.once('blush', lambda: K.mat('blush', c, rough=.6, emit=.55, alpha=.55))
    for k in (-1, 1): egg(k * x, y, z, s, s * .62, .02, m)
def leafy(x, y, z, L, W, rot, m, lean=0.0): o = K.leaf(0, 0, L, W, 0, 0, m, .14); K.bevel; o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rot, 4, 'Z') @ Matrix.Rotation(-lean, 4, 'Y') @ Matrix.Rotation(math.pi, 4, 'X') @ Matrix.Rotation(math.pi, 4, 'X'); return o
def crown(y, r, h, points, gemkind, tilt_=0, z=0, x=0, scale=1.0):
    """A thick gold crown, seen a little from above, with a jewel on every point."""
    b = K.objs(); g = B.rich_gold(); N = 240; v, f = [], []
    prof = lambda a: h * (.34 + .66 * (.5 + .5 * math.cos(a * points)) ** 1.5)
    for i in range(N):
        a = TAU * i / N; c, s = math.cos(a), math.sin(a); t = prof(a - math.pi / 2)
        for rr, yy in ((r, 0), (r * 1.12, t), (r * 1.04, t), (r * .92, 0)): v.append((rr * c, yy, rr * s))
    for i in range(N):
        p, q = i * 4, ((i + 1) % N) * 4
        for k in range(4): f.append((p + k, q + k, q + (k + 1) % 4, p + (k + 1) % 4))
    K.bevel(K.mesh('crown', v, f, g), .02, 4, .7); K.tube([(r * 1.01 * math.cos(TAU * i / 160), .03, r * 1.01 * math.sin(TAU * i / 160)) for i in range(160)], .05, g, closed=True, res=12)
    for k in range(points):
        a = math.pi / 2 + TAU * k / points; c, s = math.cos(a), math.sin(a)
        if s < -.35: continue
        K.ball(r * 1.13 * c, h * 1.03, r * 1.13 * s, .055, g)
        if s > .15:
            o = K.gem(B.circle(10, .085 if s > .9 else .06), K.PAL[gemkind if k % 2 == 0 else 'pink'], height=.07, emit=.75); o.matrix_world = Matrix.Translation((r * 1.07 * c, h * .40, r * 1.09 * s)) @ Matrix.Rotation(-(a - math.pi / 2), 4, 'Y')
    for o in bpy.context.scene.collection.objects:
        if o not in b: o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(tilt_, 4, 'Z') @ Matrix.Rotation(.30, 4, 'X') @ Matrix.Scale(scale, 4) @ o.matrix_world
def brooch(x, y, z, s, pal):
    g = B.rich_gold(); K.move(K.prism(B.circle(64, s * 1.38), .10, 0, g, .035, 6), x, y, z); [K.ball(x + s * 1.38 * math.cos(TAU * i / 10), y + s * 1.38 * math.sin(TAU * i / 10), z + .05, s * .17, g) for i in range(10)]; K.move(K.gem(B.circle(14, s), K.PAL[pal], height=.12, emit=.8), x, y, z + .05)

RIG = [False]
def tag(part, mood): return part + '.' + mood
def arms(k, arm, mood):
    """One pose for a picture; both for the puppet."""
    for up in ((False, True) if RIG[0] else (mood == 'hurt',)): P(('up' if up else 'arm') + side(k)); arm(k, up)
def faces(mood, face):
    for q in (('proud', 'shut', 'hurt', 'friend') if RIG[0] else (mood,)): face(q)

# ---------------------------------------------------------------- Oakheart, master of the Emerald Kingdom
def oakheart(mood):
    bark = K.once('bark', lambda: K.tint(K.mat('bark', rough=.42, coat=.35, emit=.28), [(.28, (.15, .045, .010)), (.50, (.40, .15, .030)), (.74, (.70, .33, .08))], 1.6, (5.5, 1.1, 5.5), 6, .8)); K.bump(bark, 2.0, .55, (7, 1.0, 7), 6, .03)
    face = skin('oakface', (.68, .32, .09), (.90, .54, .20), (1, .74, .38), .34, .34, .5, .9); lid = skin('oaklid', (.42, .16, .03), (.55, .23, .05), (.68, .32, .09), .3)
    green = [K.once('lf%d' % i, lambda c=c: K.tint(K.mat('lf', rough=.28, coat=.7, emit=.34), c, 2.0)) for i, c in enumerate(([(.3, (.01, .20, .02)), (.55, (.04, .46, .05)), (.8, (.24, .74, .10))], [(.3, (.04, .30, .02)), (.55, (.16, .62, .05)), (.8, (.55, .90, .16))], [(.3, (.16, .40, .02)), (.55, (.42, .78, .06)), (.8, (.82, .98, .28))]))]
    rnd = random.Random(5); P('body'); egg(0, -.26, 0, .74, .80, .56, bark, .10); egg(0, -.12, .16, .56, .52, .50, face, .06)
    def arm(k, up):
        Q = K.spline([(k * .62, -.34, .10), (k * .90, -.44, .30), (k * .84, -.62, .52), (k * .56, -.66, .66)], 60) if not up else K.spline([(k * .62, -.30, .10), (k * .95, -.22, .25), (k * 1.03, .04, .38)], 60); K.tube(Q, .115, bark, taper=lambda t: 1 - .30 * t, res=14); e = Q[-1]; d = (Q[-1] - Q[-8]).normalized(); base = math.atan2(d.y, d.x)
        for j in (-1, 0, 1): t = base + j * .62; K.tube(K.spline([e, e + Vector((.12 * math.cos(t), .12 * math.sin(t), .03)), e + Vector((.20 * math.cos(t + j * .2), .20 * math.sin(t + j * .2), .02))], 20), .055, bark, taper=lambda t: 1 - .55 * t, res=10)
    for k in (-1, 1):
        arms(k, arm, mood); P('body')
        for j, (dx, L) in enumerate(((.22, .26), (.42, .34), (.60, .24))): K.tube(K.spline([(k * dx * .8, -.92, .22), (k * (dx + .08), -1.04, .40), (k * (dx + L * .7), -1.10, .46)], 24), .115, bark, taper=lambda t: 1 - .75 * t, res=12)
        P('antler' + side(k))
        # antlers of living wood with leaves and a flower
        A = K.spline([(k * .30, .44, -.12), (k * .52, .72, -.10), (k * .66, .92, -.06), (k * .92, 1.08, -.02)], 50); K.tube(A, .075, bark, taper=lambda t: 1 - .62 * t, res=12); K.tube(K.spline([A[24], A[24] + Vector((k * .02, .20, 0)), A[24] + Vector((-k * .06, .36, .02))], 24), .050, bark, taper=lambda t: 1 - .65 * t, res=10)
        for q, r_ in ((A[-1], .5), (A[36], 1.9), (A[24] + Vector((-k * .06, .34, .02)), 1.4), (A[-6], -.7)): leafy(q.x, q.y, q.z + .06, .22, .085, r_ if k > 0 else math.pi - r_, green[rnd.randrange(1, 3)], .2)
        K.blossom(k * .60, .84, .125, .06, 0)
    P('hair')
    for ring, (rad, y0, z0, n, L) in enumerate(((.60, .30, -.02, 17, .34), (.50, .38, .14, 14, .32), (.36, .47, .26, 11, .28))):   # hair of leaves
        for i in range(n): t = math.pi * (-.06 + 1.12 * i / (n - 1)); leafy(rad * math.cos(t) * .95, y0 + rad * math.sin(t) * .34, z0 + .16 * math.sin(t) * (ring + 1) * .5, L * rnd.uniform(.88, 1.12), L * .40, t + rnd.uniform(-.2, .2), green[(i + ring) % 3], .15)
    P('beard')
    for ring, (y0, z0, n, L) in enumerate(((-.50, .54, 11, .34), (-.42, .62, 9, .26))):                                          # beard
        for i in range(n): t = math.pi * (1.10 + .80 * i / (n - 1)); leafy(.34 * math.cos(t), y0 + .10 * math.sin(t), z0, L * (1.15 - .5 * abs(i / (n - 1) - .5)), L * .36, t * .55 + 1.5 * math.pi * .45, green[(i + ring + 1) % 3], .25)
    P('stache')
    for k in (-1, 1): leafy(k * .05, -.27, .70, .32, .10, -.18 if k > 0 else math.pi + .18, green[2], .05)                         # moustache
    egg(0, -.155, .685, .105, .085, .085, skin('nose', (.62, .20, .05), (.82, .34, .09), (.95, .52, .20), .32))
    def face(mood):
        for k in (-1, 1):
            P(tag('eyes', mood)); eye(k * .235, .055, on(0, -.12, .16, .56, .52, .50, k * .235, .055) - .035, .165, ((.04, .30, .06), (.35, .86, .12)), mood, k, lid)
            if mood != 'shut': P(tag('brow' + side(k), mood)); brow(k * .245, .285, .62, .17, green[0], mood, k, .055)
        if mood != 'shut': P(tag('mouth', mood)); mouth(0, -.345, .665, .13, mood)
    faces(mood, face); P('body'); cheeks(.41, -.10, .515, .085); brooch(0, -.74, .56, .10, 'emerald'); P('crown'); crown(.70, .33, .34, 7, 'emerald', 0 if mood != 'hurt' else .22, .22); P('')

# ---------------------------------------------------------------- Glacira, master of the Crystal Kingdom
K.PAL['frost'] = ((.0, .16, .66), (.04, .50, .98), (.62, .94, 1)); K.PAL['frost2'] = ((.16, .06, .62), (.28, .34, .98), (.72, .86, 1))
def shard(x, y, z, r, L, rot, lean=0, pal='ice', seed=1):
    """A six-sided ice crystal with a cut tip."""
    P = B.circle(6, r); D, M_, L_ = K.PAL[pal]; rr = random.Random(seed); v = [(a * .72, 0, b * .72) for a, b in P] + [(a, L * .30, b) for a, b in P] + [(a * .84, L * .74, b * .84) for a, b in P] + [(0, L, 0)]; f, c = [], []
    for k in range(2):
        for i in range(6): q = (k * 6 + i, k * 6 + (i + 1) % 6, k * 6 + 6 + (i + 1) % 6, k * 6 + 6 + i); f.append(q[::-1]); t = rr.uniform(.25, .95); lo, hi = K.lerp(D, M_, t), K.lerp(M_, L_, t); c.append([hi, hi, lo, lo])
    for i in range(6): f.append((18, 12 + (i + 1) % 6, 12 + i)); t = rr.uniform(.4, 1); c.append([L_, K.lerp(M_, L_, t), K.lerp(M_, L_, t * .7)])
    f.append(tuple(range(6))); c.append([D] * 6); o = K.mesh('shard', v, f, K.once('icem', lambda: K.mat('icem', rough=.07, coat=1, emit=.20, attr='Col')), c); K.bevel(o, r * .07, 2, .3); o.data.polygons.foreach_set('use_smooth', [False] * len(o.data.polygons))
    o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rot, 4, 'Z') @ Matrix.Rotation(lean, 4, 'X') @ Matrix.Rotation(rr.uniform(0, 1), 4, 'Y'); return o
def glacira(mood):
    snow = skin('snow', (.16, .42, .92), (.36, .66, 1), (.70, .90, 1), .16, .30, .6, .8); face = skin('gface', (.62, .80, 1), (.76, .89, 1), (.90, .96, 1), .12, .34, .4, .8); lid = skin('glid', (.24, .40, .92), (.36, .56, .98), (.56, .76, 1), .34); fur = skin('fur', (.50, .72, 1), (.74, .88, 1), (.94, .98, 1), .10, .65, .1, 3.0); robe = K.enamel('robe', (.10, .02, .42), (.22, .07, .72), (.46, .22, .98), .24); hair = K.enamel('ghair', (.03, .12, .70), (.08, .36, .95), (.24, .70, 1), .22)
    rnd = random.Random(3); P('body'); egg(0, -.50, -.02, .72, .62, .52, robe, .30); egg(0, .02, .08, .60, .56, .52, snow, .02); egg(0, -.03, .20, .50, .45, .46, face, .0)
    for i in range(15): t = math.pi * (.98 + 1.04 * i / 14); egg(.60 * math.cos(t), -.42 + .20 * math.sin(t), .30 + .24 * abs(math.sin(t)), .118, .110, .110, fur, seg=40)             # collar
    for i in range(19): t = math.pi * (1.03 + .94 * i / 18); egg(.70 * math.cos(t), -.80 + .19 * math.sin(t), .12 + .34 * abs(math.sin(t)), .085, .080, .085, fur, seg=36)               # hem
    def arm(k, up):
        Q = K.spline([(k * .52, -.46, .16), (k * .80, -.58, .30), (k * .72, -.76, .50)], 40) if not up else K.spline([(k * .52, -.42, .16), (k * .86, -.34, .26), (k * .98, -.08, .36)], 40); K.tube(Q, .150, robe, taper=lambda t: 1 - .10 * t, res=16); e = Q[-1]
        for j in range(8): a = TAU * j / 8; egg(e.x + .10 * math.cos(a), e.y + .10 * math.sin(a), e.z + .04, .062, .062, .062, fur, seg=28)
        egg(e.x, e.y, e.z + .10, .115, .115, .115, snow, seg=48)
    for k in (-1, 1):
        arms(k, arm, mood); P('lock' + side(k))
        # two locks of frozen hair, each a rounded wave
        L = K.spline([(k * .30, .46, .30), (k * .60, .34, .32), (k * .68, .02, .34), (k * .58, -.24, .42), (k * .74, -.44, .46)], 90); K.tube(L, .135, hair, taper=lambda t: .35 + .85 * math.sin(math.pi * min(1, .10 + t * .92)) ** .7, res=16); L = K.spline([(k * .18, .52, .36), (k * .46, .42, .44), (k * .56, .16, .46)], 60); K.tube(L, .10, hair, taper=lambda t: .3 + .9 * math.sin(math.pi * min(1, .08 + t * .92)) ** .7, res=14)
        P('body'); egg(k * .62, .02, .02, .13, .20, .08, snow)
    P('hair'); B.puffed([(x * .56, .40 + y * .30) for x, y in B.circle(96)], .44, hair, centre=(0, .40))
    P('crystals')
    for i, (a, L, r) in enumerate(((-64, .46, .085), (-43, .66, .10), (-21, .84, .115), (0, 1.02, .135), (21, .84, .115), (43, .66, .10), (64, .46, .085))): t = math.radians(-a); shard(.34 * math.sin(-t) * 1.05, .42 + .10 * math.cos(t), .02, r, L * .78, t * .80, 0, 'frost' if i % 2 else 'frost2', i)
    P('hair')
    for i, a in enumerate((-32, -11, 11, 32)): t = math.radians(-a); shard(.36 * math.sin(-t), .46, .20, .065, .34, t * .7, 0, 'sapphire' if i % 2 else 'frost', 20 + i)
    band = [(.52 * math.cos(t), .37 + .17 * math.sin(t), .36 + .14 * math.sin(t)) for t in (math.pi * (.02 + .96 * i / 80) for i in range(81))]; K.tube(band, .042, B.rich_gold(), res=12)
    K.move(K.gem([(0, .13), (.085, 0), (0, -.13), (-.085, 0)], K.PAL['pink'], height=.08, emit=.8), 0, .545, .56)
    def face(mood):
        for k in (-1, 1):
            P(tag('eyes', mood)); eye(k * .205, .035, on(0, -.03, .20, .50, .45, .46, k * .205, .035) - .035, .160, ((.10, .12, .62), (.25, .74, 1)), mood, k, lid)
            if mood != 'hurt':
                for j in range(3): x0, y0 = k * (.205 + .145 + .012 * j), .10 - .050 * j; K.tube([(x0, y0, .60 - .02 * j), (x0 + k * .060, y0 + .035 - .012 * j, .60 - .02 * j)], .013, flat('ink', (.05, .01, .08), .3, .5, .02), taper=lambda t: 1 - .7 * t, res=8)
            if mood != 'shut': P(tag('brow' + side(k), mood)); brow(k * .215, .262, .66, .135, flat('gbrow', (.14, .22, .72), .3, .5, .3), mood, k, .034)
        if mood != 'shut': P(tag('mouth', mood)); mouth(0, -.205, .655, .105, mood)
    faces(mood, face); P('body'); egg(0, -.085, .672, .036, .028, .03, flat('gnose', (.98, .52, .66), .3, .6, .4)); cheeks(.325, -.105, .565, .080); brooch(0, -.545, .555, .105, 'sapphire'); P('')

# ---------------------------------------------------------------- Astrion, master of the Celestial Kingdom
def astrion(mood):
    night = K.once('night', lambda: K.tint(K.mat('night', rough=.22, coat=.9, emit=.42), [(.26, (.020, .008, .16)), (.46, (.10, .02, .42)), (.62, (.36, .05, .72)), (.80, (.86, .20, .78))], 1.5, detail=5, distort=1.2)); face = skin('aface', (.72, .46, .98), (.86, .66, 1), (.98, .86, 1), .38, .30, .5, .8); lid = skin('alid', (.24, .06, .56), (.34, .10, .70), (.46, .18, .84), .34); g = B.rich_gold(); cloak = K.enamel('cloak', (.03, .02, .22), (.08, .05, .44), (.20, .14, .74), .30)
    rnd = random.Random(8)
    for n, r1, r2, z, m, rot in ((16, 1.02, .66, -.34, g, 0), (16, .88, .60, -.24, flat('sun', (1, .62, .10), .18, .9, .55, (1, .40, .03)), math.pi / 16)): P('sunB' if z > -.3 else 'sunA'); K.move(K.prism(K.star(n, r1, r2, math.pi / 2 + rot), .10, 0, m, .035, 5), 0, .16, z)               # sun behind the head
    P('body'); egg(0, -.54, -.02, .74, .58, .50, cloak, .34); egg(0, .10, .08, .62, .57, .54, night, .0); egg(0, .02, .22, .49, .43, .46, face, .0)
    for i in range(110):                                           # stars on robe and head
        x, y = rnd.uniform(-.68, .68), rnd.uniform(-1.0, .62); low = y < -.36; c = (0, -.54, -.02, .74 - .20 * max(0, (y + 1.1)) * .5, .58, .50) if low else (0, .10, .08, .62, .57, .54); q = 1 - ((x - c[0]) / c[3]) ** 2 - ((y - c[1]) / c[4]) ** 2
        if q < .10 or (not low and (x / .52) ** 2 + ((y - .02) / .47) ** 2 < 1): continue
        s = rnd.choice((.018, .024, .045)); z = on(*c, x, y)
        if s > .04: s = .06; K.move(K.prism(K.star(5, s, s * .5), .03, 0, K.starry(e=.8), .006, 3), x, y, z + .01, rnd.uniform(0, 1))
        else: egg(x, y, z, s * .7, s * .7, s * .5, flat('speck', (1, .95, .80), .2, 0, 2.2), seg=16)
    K.tube([(.63 * math.cos(t), -.40 + .19 * math.sin(t), .24 + .36 * abs(math.sin(t))) for t in (math.pi * (1 + i / 90) for i in range(91))], .075, g, res=14)     # gold collar
    def arm(k, up):
        Q = K.spline([(k * .54, -.48, .14), (k * .82, -.60, .30), (k * .74, -.76, .52)], 40) if not up else K.spline([(k * .54, -.44, .14), (k * .90, -.32, .26), (k * 1.0, -.04, .36)], 40); K.tube(Q, .150, cloak, res=16); e = Q[-1]; d = (Q[-1] - Q[-6]).normalized()
        K.tube([(e + d * .02 * j) for j in range(-3, 4)], .175, g, res=16); egg(e.x + d.x * .13, e.y + d.y * .13, e.z + d.z * .13, .125, .125, .125, night, seg=48)
    for k in (-1, 1):
        arms(k, arm, mood); P('horn' + side(k))
        # crescent horns
        C = [(k * (.40 + .30 * math.sin(a)), .56 + .34 * (1 - math.cos(a)) , .04) for a in (1.9 * i / 60 for i in range(61))]; K.tube(C, .105, g, taper=lambda t: 1.0 - .90 * t ** 1.4, res=16)
        K.move(K.gem(B.circle(10, .050), K.PAL['pink'], height=.05, emit=.8), C[9][0], C[9][1], .135)
        P('body'); egg(k * .635, .04, .02, .12, .18, .08, night)
    P('flame')
    for i in range(9): t = math.pi * (.16 + .68 * i / 8); L = .24 + .10 * math.sin(math.pi * i / 8); flame_(.42 * math.cos(t), .40 + .20 * math.sin(t), .34, L, .095, t)                    # a flicker of star-fire for hair
    P('band'); K.tube([(.50 * math.cos(t), .37 + .155 * math.sin(t), .40 + .14 * math.sin(t)) for t in (math.pi * (.03 + .94 * i / 80) for i in range(81))], .046, g, res=12)
    K.move(K.prism(K.star(5, .185, .092), .09, 0, g, .030, 6), 0, .545, .575); K.move(K.gem(K.star(5, .115, .060), K.PAL['citrine'], table=.5, height=.07, emit=.9), 0, .545, .625)
    def face(mood):
        for k in (-1, 1):
            P(tag('eyes', mood)); eye(k * .205, .075, on(0, .02, .22, .49, .43, .46, k * .205, .075) - .035, .160, ((.52, .16, .02), (1, .74, .10)), mood, k, lid)
            if mood != 'shut': P(tag('brow' + side(k), mood)); brow(k * .215, .30, .665, .140, g, mood, k, .040)
        if mood != 'shut': P(tag('mouth', mood)); mouth(0, -.165, .675, .110, mood)
    faces(mood, face); P('body'); egg(0, -.045, .690, .045, .035, .035, flat('anose', (.62, .20, .86), .2, .8, .4)); cheeks(.325, -.065, .585, .080, (1, .30, .62)); brooch(0, -.60, .555, .105, 'citrine'); P('planet')
    # a small planet with its ring keeps him company
    x, y = (.98, .62) if mood != 'hurt' else (1.02, .40); egg(x, y, .30, .150, .150, .150, K.enamel('planet', (.02, .30, .55), (.05, .66, .80), (.55, 1, .85), .42)); o = K.tube([(.25 * math.cos(TAU * i / 120), 0, .25 * math.sin(TAU * i / 120)) for i in range(120)], .022, g, closed=True, res=10); o.matrix_world = Matrix.Translation((x, y, .30)) @ Matrix.Rotation(.42, 4, 'Z') @ Matrix.Rotation(.42, 4, 'X'); P('')
def purple_(): return K.enamel('hornband', (.20, .02, .50), (.40, .05, .80), (.70, .25, 1), .36)
def flame_(x, y, z, L, w, a): s = Vector((x, y, z)); d = Vector((math.cos(a), math.sin(a), 0)); n = Vector((-d.y, d.x, 0)); B.flame([s, s + d * L * .4 + n * .03, s + d * L * .75 - n * .02, s + d * L + n * .02], w, (1, .55, .95), (.42, .10, 1), 0, .5)

# Back to front. What stands before 'body' is painted whole; what stands after it is cut where the body hides it.
ORDER = dict(oakheart='antlerL antlerR crown body armL armR upL upR eyes mouth beard stache hair browL browR', glacira='crystals body armL armR upL upR lockL lockR eyes mouth hair browL browR', astrion='sunA sunB hornL hornR body armL armR upL upR flame eyes mouth band browL browR planet')
if __name__ == '__main__':
    rig = sys.argv[1] == 'rig'
    if rig: RIG[0] = True; who, mood, out, size, spp = sys.argv[2], 'proud', sys.argv[3], int(sys.argv[4]), int(sys.argv[5])
    else: who, mood, out, size, spp = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]), int(sys.argv[5])
    K.reset(size, None, 2.78, spp); c = bpy.context.scene.cycles
    c.adaptive_threshold = .04; c.adaptive_min_samples = 8; c.use_auto_tile = False; c.max_bounces = 4; bpy.context.scene.render.image_settings.compression = 40
    b = K.objs(); globals()[who](mood)
    m = Matrix.Translation((0, {'oakheart': -.04, 'glacira': -.06, 'astrion': .06}[who], 0)) @ Matrix.Rotation(.09 if mood == 'hurt' else 0, 4, 'Z') @ Matrix.Rotation(.10, 4, 'X') @ Matrix.Rotation(-.10, 4, 'Y')
    for o in bpy.context.scene.collection.objects:
        if o not in b and o.type not in {'CAMERA', 'LIGHT'}: o.matrix_world = m @ o.matrix_world
    if not rig: K.render(out); sys.exit()
    # The puppet: every part on its own, lit as if the rest were there.
    names = [n for n in PART if n]; order = ORDER[who].split(); print(who, {n: len(PART[n]) for n in names}); front = order.index('body')
    for n in names:
        base = n.split('.')[0]; face = n.split('.')[1] if '.' in n else 'proud'; up = base.startswith('up')
        for q in names:
            qb = q.split('.')[0]; there = q == n or not (('.' in q and base in ('body', 'armL', 'armR', 'upL', 'upR')) or ('.' in q and q.split('.')[1] != face) or (qb.startswith('up') and not up) or (qb.startswith('arm') and up))
            for o in PART[q]: o.hide_render = not there; o.is_holdout = there and q != n and order.index(base) > front and (q == 'body' or base == 'hair' and q.startswith('lock')); o.visible_camera = q == n or o.is_holdout
        if len(sys.argv) > 6:                                     # a small draft of the parts says where each one is
            import cv2, numpy as np
            y, x = np.where(cv2.imread(f'{sys.argv[6]}/{who}.{n}.png', -1)[..., 3] > 0); d = cv2.imread(f'{sys.argv[6]}/{who}.{n}.png', -1).shape[0]; r = bpy.context.scene.render; r.use_border, r.use_crop_to_border = True, False
            r.border_min_x, r.border_max_x, r.border_min_y, r.border_max_y = [float(min(1, max(0, v))) for v in (x.min() / d - .012, (x.max() + 1) / d + .012, 1 - (y.max() + 1) / d - .012, 1 - y.min() / d + .012)]
        K.render(f'{out}/{who}.{n}.png'); print('part', n, flush=True)
