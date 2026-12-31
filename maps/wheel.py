# Waterwheel for the spawn. Center of the axle = 0,0,0. The axle is along X, the front looks to -X, the ground is at z = -15
import bpy, bmesh, random
from math import pi, radians, cos, sin
from mathutils import Matrix, Vector
rng = random.Random(4)
TONES = {"rim": (164, 102, 54), "rimL": (196, 134, 74), "dark": (92, 54, 36), "mid": (138, 82, 46), "light": (214, 158, 92),
         "stone": (112, 119, 136), "stoneL": (146, 154, 172), "stoneD": (80, 86, 104), "gold": (250, 194, 52), "moss": (142, 200, 48), "leaf": (84, 160, 50)}
STONE = {"stone", "stoneL", "stoneD", "gold", "moss", "leaf"}
groups = {}

# A beam with soft edges, a little uneven, like it was cut by hand. The studs follow its longest side
def beam(group, tone, size, at, soft=0.16, wobble=0.05):
    bm = groups.setdefault((group, tone), bmesh.new())
    one = bmesh.new()
    bmesh.ops.create_cube(one, size=1)
    for v in one.verts:
        v.co = Vector([v.co[i] * size[i] + rng.uniform(-wobble, wobble) for i in range(3)])
    soft = min(soft, min(size) * 0.3)
    bmesh.ops.bevel(one, geom=one.edges[:], offset=soft, segments=2 if min(size) > 1.6 else 1, profile=0.5, affect="EDGES")
    uv = one.loops.layers.uv.new("UVMap")
    for f in one.faces:
        n = f.normal
        axis = max(range(3), key=lambda i: abs(n[i]))
        a, b = [i for i in range(3) if i != axis]
        if size[b] > size[a]: a, b = b, a
        # whole studs, in the middle of each side
        across = [0.5 if round(size[i]) % 2 else 0.0 for i in (a, b)]
        for l in f.loops: l[uv].uv = (l.vert.co[a] + across[0], l.vert.co[b] + across[1])
    one.transform(at)
    tmp = bpy.data.meshes.new("tmp")
    one.to_mesh(tmp); one.free()
    bm.from_mesh(tmp)
    bpy.data.meshes.remove(tmp)
T = lambda x, y, z: Matrix.Translation((x, y, z))
RX = lambda d: Matrix.Rotation(radians(d), 4, "X")
RY = lambda d: Matrix.Rotation(radians(d), 4, "Y")
RZ = lambda d: Matrix.Rotation(radians(d), 4, "Z")
def between(group, tone, w, a, b, **k):
    a, b = Vector(a), Vector(b)
    beam(group, tone, (w[0], w[1], (b - a).length), T(*((a + b) / 2)) @ (b - a).to_track_quat("Z", "X").to_matrix().to_4x4(), **k)

# ---- the part that turns
N, R = 14, 11.2
seg = 2 * R * sin(pi / N)
for side in (-1, 1):
    for i in range(N):
        spin = RX(360 / N * i)
        off = rng.uniform(-0.12, 0.12)
        # two layers: a thick outer ring and a thinner lip on the inside, joints not at the same spot
        beam("Wheel", "rim" if i % 2 else "rimL", (2, seg + 0.5, 2.3), spin @ T(side * 3.4 + off * 0.5, 0, R + off))
        beam("Wheel", "mid", (1.3, seg * 0.86, 1), RX(360 / N * (i + 0.5)) @ T(side * 3.4, 0, R - 1.55))
        # a lighter block over every joint, with a peg
        joint = RX(360 / N * (i + 0.5))
        beam("Wheel", "light", (2.6, 1.9, 2.9), joint @ T(side * 3.4, 0, R + 0.05) @ RX(rng.uniform(-3, 3)))
        beam("Wheel", "dark", (0.5, 0.8, 0.8), joint @ T(side * 4.85, 0, R + 0.05), soft=0.1, wobble=0.02)
    for i in range(7):
        # double spokes, a short brace where they meet the rim
        for d, tone in ((-0.72, "rimL"), (0.72, "rim")):
            beam("Wheel", tone, (1.1, 1.15, 8.2 + d * 0.4), RX(360 / 7 * i + rng.uniform(-1, 1)) @ T(side * 3.4 + d * 0.25, d, 5.4))
        beam("Wheel", "dark", (1.8, 3.6, 1), RX(360 / 7 * i) @ T(side * 3.4, 0, 8.7))
        beam("Wheel", "mid", (1.5, 3.2, 0.9), RX(360 / 7 * i) @ T(side * 3.4, 0, 3.1))
    # hub: three layers
    beam("Wheel", "dark", (1.9, 5, 5), T(side * 3.4, 0, 0))
    beam("Wheel", "mid", (2.3, 4.4, 4.4), T(side * 3.4, 0, 0) @ RX(45))
    beam("Wheel", "light", (2.8, 3, 3), T(side * 3.5, 0, 0))
beam("Wheel", "dark", (15.4, 2, 2), Matrix.Identity(4))
for i in range(N):
    # paddles: two boards and a rib
    spin = RX(360 / N * (i + 0.5)) @ T(0, 0, R + 0.2) @ RX(16)
    beam("Wheel", "rimL", (4.9, 0.7, 1.9), spin @ T(0, 0, -0.95))
    beam("Wheel", "rim", (4.9, 0.7, 1.7), spin @ T(0, 0.05, 0.95) @ RX(2))
    if i % 2: beam("Wheel", "dark", (0.9, 0.5, 3.6), spin @ T(0, 0.5, 0))

# ---- what holds it
for side in (-1, 1):
    x = side * 6.7
    for q in (-1, 1):
        a, b = (x, q * 8.6, -13.2), (x, q * 0.9, 1.2)
        between("Stand", "mid", (2, 2), a, b, soft=0.2)
        mid = Vector(a).lerp(Vector(b), 0.45)
        rot = (Vector(b) - Vector(a)).to_track_quat("Z", "X").to_matrix().to_4x4()
        for t in (0.2, 0.62): beam("Stand", "light", (2.5, 2.5, 0.9), T(*Vector(a).lerp(Vector(b), t)) @ rot)
        beam("Stand", "stone", (4.2, 4.6, 2.6), T(x, q * 8.9, -13.4))
        beam("Stand", "stoneL", (3.4, 3.6, 0.9), T(x, q * 8.8, -11.8) @ RZ(q * 4))
        beam("Stand", "dark", (0.6, 0.9, 0.9), T(x + side * 1.2, mid.y, mid.z), soft=0.1)
        between("Stand", "dark", (1, 1), (x, q * 3.2, -8.3), (x, q * 5.9, -12.5))
    beam("Stand", "dark", (1.5, 13, 1.5), T(x, 0, -8))
    beam("Stand", "rimL", (1.9, 3, 1.9), T(x, 0, -8))
    # the block the axle sits in, with a gold cap
    beam("Stand", "dark", (2.8, 4, 4.2), T(x, 0, 0.1))
    beam("Stand", "light", (3.3, 4.8, 1), T(x, 0, 2.5))
    beam("Stand", "moss", (3, 4, 0.6), T(x, 0.2, 3.2) @ RZ(3))
    beam("Stand", "gold", (1, 2.9, 2.9), T(x + side * 1.6, 0, 0) @ RX(45))
    beam("Stand", "light", (0.9, 1.4, 1.4), T(x + side * 2.1, 0, 0) @ RX(45))

# ---- the pool rim: boards in two rows, posts, a light top and stone under it
def rim(cx, cy, length, along_x):
    turn = Matrix.Identity(4) if along_x else RZ(90)
    base = T(cx, cy, 0) @ turn
    n = max(2, round(length / 5.2)); w = length / n
    for i in range(n):
        at = -length / 2 + w * (i + 0.5)
        beam("Pool", rng.choice(["stone", "stoneD", "stone"]), (w - 0.1, 4.2, 1.5), base @ T(at, 0, -14.4))
        beam("Pool", ("rim", "mid")[i % 2], (w - 0.15, 3, 1.1), base @ T(at, rng.uniform(-0.1, 0.1), -13.1))
        beam("Pool", ("mid", "rim")[i % 2], (w + 0.1, 3, 1), base @ T(at, rng.uniform(-0.1, 0.1), -12.1))
        beam("Pool", ("light", "rimL")[i % 2], (w - 0.12, 3.9, 0.9), base @ T(at, rng.uniform(-0.12, 0.12), -11.2) @ RZ(rng.uniform(-1, 1)))
        for q in (-1, 1): beam("Pool", "dark" if i % 3 else "leaf", (1.1, 0.7, 2.6), base @ T(at + w / 2 - 0.5, q * 1.7, -12.7))
rim(2, -16, 33, True); rim(2, 16, 33, True); rim(-14, 0, 31, False)

# ---- the channel that brings the water
z = 14.6
for i in range(4):
    x = 14.4 - i * 4.4
    beam("Channel", ("rim", "mid")[i % 2], (4.3, 5.4, 0.9), T(x, 0, z))
    for q in (-1, 1):
        beam("Channel", ("light", "rimL")[(i + (q > 0)) % 2], (4.5, 0.9, 1.9), T(x, q * 2.5, z + 1.1))
        beam("Channel", "dark", (1, 0.8, 3), T(x - 2.1, q * 3.1, z + 0.6))
for q in (-1, 1):
    between("Channel", "mid", (1.3, 1.3), (14, q * 2, z - 9.5), (4.5, q * 2, z - 0.4))
    beam("Channel", "moss", (3.2, 1.3, 0.5), T(9, q * 2.6, z + 2.2) @ RZ(5))

for (group, tone), bm in groups.items():
    if PART and group not in PART: continue
    kind = "stud" if tone in STONE else "woodstud"
    name = "%s_%s_%s_%d_%d_%d" % (group, tone, kind, *TONES[tone])
    me = bpy.data.meshes.new(name); bm.to_mesh(me)
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
