# trees and rocks for the island. Every mesh is Name_part_R_G_B and stands on 0
import bpy, random
from math import pi, sin, cos, sqrt
from mathutils import Vector as V, noise, Matrix
COL = {"trunk": (98, 82, 66), "pine": (62, 84, 58), "pineL": (74, 98, 64), "oak": (92, 112, 58), "oakD": (78, 98, 52), "birch": (134, 148, 76), "white": (206, 202, 190), "dead": (84, 76, 70), "rock": (128, 126, 122)}
def obj(name, part, vs, fs, sm=False):
    me = bpy.data.meshes.new("m"); me.from_pydata(vs, [], fs); me.validate(); me.update()
    if sm: me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    n = "%s_%s_%d_%d_%d" % (name, part, *COL[part]); me.name = n; bpy.context.scene.collection.objects.link(bpy.data.objects.new(n, me))
def tube(P, R, n, vs, fs):
    b = len(vs)
    for i, p in enumerate(P):
        d = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); x = d.cross(V((.2, .95, .1))).normalized(); y = d.cross(x)
        vs += [tuple(p + (x * cos(2 * pi * k / n) + y * sin(2 * pi * k / n)) * R[i]) for k in range(n)]
    for i in range(len(P) - 1):
        for k in range(n): fs.append((b + i * n + k, b + i * n + (k + 1) % n, b + i * n + n + (k + 1) % n, b + i * n + n + k))
    fs.append(tuple(b + (len(P) - 1) * n + k for k in range(n)))
def trunk(name, r, h, r0, lean=.5, part="trunk", n=7):
    vs, fs = [], []; a = r.uniform(0, 6.3)
    P = [V((cos(a) * lean * t * t, sin(a) * lean * t * t, h * t - (.8 if t == 0 else 0))) for t in (0, .06, .4, .75, 1)]
    tube(P, [r0 * 1.5, r0 * 1.05, r0 * .8, r0 * .55, r0 * .25], n, vs, fs); obj(name, part, vs, fs, True); return P
def pine(name, seed, h, w):
    r = random.Random(seed); P = trunk(name, r, h * .93, h * .024, .3)
    for part, off in (("pine", 0), ("pineL", 1)):
        vs, fs = [], []; L = 8
        for l in range(off, L, 2):
            t = l / (L - 1); z = h * (.17 + .72 * t); R = w * (1 - t) ** .85 + .8; hh = h * .2 * (1.1 - .45 * t); n = 11; b = len(vs); a0 = r.uniform(0, 6)
            vs.append((0, 0, z + hh))
            for k in range(n * 2):
                a = a0 + pi * k / n; q = R * (r.uniform(.9, 1.15) if k % 2 == 0 else r.uniform(.55, .7)); vs.append((cos(a) * q, sin(a) * q, z - (R * .24 if k % 2 == 0 else R * .02) + r.uniform(-.2, .2)))
            vs.append((0, 0, z + hh * .25))
            for k in range(n * 2): p, q = b + 1 + k, b + 1 + (k + 1) % (n * 2); fs += [(b, p, q), (b + n * 2 + 1, q, p)]
        obj(name, part, vs, fs)
def blob(vs, fs, c, R, r, seed, flat=.8, sub=2):
    import bmesh
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1); b = len(vs)
    for v in bm.verts:
        d = v.co.normalized(); k = 1 + .38 * noise.noise(d * 2.1 + V((seed, 0, 0))) + .2 * noise.noise(d * 4.7 + V((0, seed, 0))); p = d * R * k; vs.append((c[0] + p.x, c[1] + p.y, c[2] + p.z * flat * (.72 if d.z < 0 else 1)))
    for f in bm.faces: fs.append(tuple(b + v.index for v in f.verts))
    bm.free()
def leafy(name, seed, h, R, part, part2, tp="trunk", slim=1, count=6):
    r = random.Random(seed); P = trunk(name, r, h * .72, h * .034 * slim, .9, tp); vs, fs = [], []; V1, F1, V2, F2 = [], [], [], []
    for i in range(count):
        a = 2 * pi * i / count + r.uniform(-.3, .3); q = R * r.uniform(.45, .68); z = h * r.uniform(.55, .78); c = (P[3].x + cos(a) * q, P[3].y + sin(a) * q, z)
        tube([P[2] + V((0, 0, r.uniform(-.5, 2))), (P[2] + V(c)) / 2 + V((0, 0, -.6)), V(c)], [h * .014 * slim, h * .01 * slim, .08], 5, vs, fs)
        blob(*((V1, F1) if i % 2 else (V2, F2)), c, R * r.uniform(.5, .66), r, seed + i * 3.1, sub=2)
    blob(V1, F1, (P[3].x, P[3].y, h * .83), R * .68, r, seed + 50, .85); obj(name, part, V1, F1, False); obj(name, part2, V2, F2, False)
    if tp == "trunk": obj(name + "b", tp, vs, fs, True)
def dead(name, seed, h):
    r = random.Random(seed); P = trunk(name, r, h, h * .045, 1.1, "dead"); vs, fs = [], []
    for i in range(7):
        t = r.uniform(.4, .95); o = P[0].lerp(P[-1], t); a = r.uniform(0, 6.3); L = r.uniform(1.6, 4.2) * (1.2 - t * .5); e = o + V((cos(a) * L, sin(a) * L, L * r.uniform(.3, .9))); m = (o + e) / 2 + V((0, 0, -.25))
        tube([o, m, e], [.24, .15, .04], 5, vs, fs); tube([m, m + V((cos(a + 1) * L * .4, sin(a + 1) * L * .4, L * .4))], [.1, .03], 4, vs, fs)
    obj(name + "b", "dead", vs, fs, True)
def rock(name, seed, sx, sy, sz):
    vs, fs = [], []; blob(vs, fs, (0, 0, 0), 1, None, seed, 1, 2); vs = [(round(x * 3) / 3 * .35 * sx + x * .65 * sx, y * sy, max(z, -.45) * sz + sz * .12) for x, y, z in vs]; obj(name, "rock", vs, fs)
pine("pine1", 1, 30, 7.2); pine("pine2", 5, 23, 6.2); leafy("oak1", 2, 25, 8.5, "oak", "oakD"); leafy("oak2", 9, 20, 9, "oakD", "oak", count=7); leafy("birch", 4, 23, 5.2, "birch", "oak", "white", .7, 5)
dead("dead1", 3, 15); dead("dead2", 8, 10); rock("rock1", 1, 3.2, 2.5, 2.4); rock("rock2", 7, 2.3, 2.9, 3.4)
