# Moonfire Kitsune, from KatScriptx's Imagety sheet, with shorter legs. Low poly: flat faces, one object per color and part.
# 1 unit = 1 stud before SCALE. The front looks to -Y, the ground is z = 0
import bpy, random
from math import pi, sin, cos, radians
from mathutils import Vector as V
rng = random.Random(5)
TONES = {"mid": (25, 43, 89), "midL": (36, 56, 110), "navy": (16, 24, 49), "silver": (232, 235, 246), "silverD": (200, 206, 228), "violet": (116, 59, 194), "violetL": (138, 78, 218),
         "teal": (33, 229, 209), "eye": (33, 229, 209), "black": (16, 18, 28), "rope": (30, 32, 44), "charm": (240, 246, 255)}
mesh = {}
def poly(group, tone, pts, out):
    pts = [V(p) for p in pts]; n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
    if len(pts) > 3: n = (pts[2] - pts[0]).cross(pts[3] - pts[1])
    if n.dot(V(out)) < 0: pts.reverse()
    vs, fs = mesh.setdefault((group, tone), ([], []))
    fs.append(tuple(range(len(vs), len(vs) + len(pts)))); vs.extend(tuple(p) for p in pts)
def bez(a, b, c, t): return a * (1 - t) ** 2 + b * 2 * t * (1 - t) + c * t * t
def lerp(a, b, t): return V(a).lerp(V(b), t)
def tones(tone, i): return tone if isinstance(tone, str) else tone[i % len(tone)]
# Joins rings of points. The middle of each ring decides what is outside
def loft(group, tone, rings, cap=(True, True)):
    mids = [sum(r, V()) / len(r) for r in rings]; n = len(rings[0])
    for i in range(len(rings) - 1):
        for k in range(n):
            j = (k + 1) % n; f = [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]; m = (mids[i] + mids[i + 1]) / 2
            if (f[2] - f[3]).length < 1e-4: f = f[:3]
            elif (f[0] - f[1]).length < 1e-4: f = f[1:]
            if len(f) == 3: poly(group, tones(tone, k + i), f, sum(f, V()) / 3 - m); continue
            poly(group, tones(tone, k + i), [f[0], f[1], f[2]], sum(f, V()) / 4 - m); poly(group, tones(tone, k + i), [f[0], f[2], f[3]], sum(f, V()) / 4 - m)
    for end, r, m, o in ((cap[0], rings[0], mids[0], mids[1]), (cap[1], rings[-1], mids[-1], mids[-2])):
        if end and (r[0] - r[1]).length > 1e-4:
            for k in range(n): poly(group, tones(tone, 0), [r[k], r[(k + 1) % n], m], m - o)
# Rings around a line of points. rows: (center, half width, half depth)
def tube(group, tone, rows, n=8, turn=.5, cap=(True, True)):
    rings = []
    for i, (c, rx, ry) in enumerate(rows):
        d = (V(rows[min(len(rows) - 1, i + 1)][0]) - V(rows[max(0, i - 1)][0])).normalized()
        x = V((1, 0, 0)); x = (x - d * x.dot(d)).normalized(); y = d.cross(x).normalized()
        rings.append([V(c) + x * cos(2 * pi * (k + turn) / n) * rx + y * sin(2 * pi * (k + turn) / n) * ry for k in range(n)])
    loft(group, tone, rings, cap); return rings
# A lock of fur: a pointed leaf with a ridge
def lock(group, a, c, n, w, tone=("silver", "silverD"), bend=.12, t=.1):
    a, c, n = V(a), V(c), V(n).normalized(); L = (c - a).length; b = a.lerp(c, .5) + n * bend * L; rows = []
    for s, k in ((0, .55), (.35, 1), (.7, .62), (1, 0)):
        p = bez(a, b, c, s); d = (bez(a, b, c, min(1, s + .05)) - bez(a, b, c, max(0, s - .05))).normalized(); side = d.cross(n).normalized(); m = side.cross(d)
        rows.append((p + m * t * k, p + side * w * k, p - side * w * k, p - m * t * .5 * k, m, side))
    for i in range(3):
        r, q = rows[i], rows[i + 1]
        for x, e in ((1, 1), (2, -1)):
            for z, g in ((0, 1), (3, -1)):
                f = [r[z], q[z], r[x]] if i == 2 else [r[z], q[z], q[x], r[x]]
                poly(group, tone[0] if x == 1 else tone[1], f, r[4] * g + r[5] * e * .3)

# ---- body
tube("Body", "mid", [((0, -1.5, 3.55), .4, .5), ((0, -1.05, 3.5), .74, .86), ((0, -.3, 3.45), .88, 1.0), ((0, .7, 3.5), .74, .84), ((0, 1.6, 3.62), .66, .74), ((0, 2.5, 3.65), .78, .84), ((0, 3.05, 3.7), .58, .62), ((0, 3.4, 3.78), .28, .32)], turn=0)
# ---- legs: an upper and a lower piece each
def leg(s, front):
    g = ("F" if front else "B") + ("L" if s > 0 else "R")
    if front: top = [((s * .56, -.6, 4.0), .22, .4), ((s * .66, -.62, 3.4), .42, .6), ((s * .66, -.68, 2.6), .38, .46), ((s * .62, -.78, 1.75), .3, .33), ((s * .62, -.78, 1.15), .25, .27)]; f = V((s * .62, -.8, 0))
    else: top = [((s * .5, 2.35, 4.1), .22, .45), ((s * .66, 2.35, 3.4), .44, .8), ((s * .7, 2.45, 2.7), .42, .64), ((s * .68, 2.85, 2.0), .31, .38), ((s * .66, 3.1, 1.55), .27, .3), ((s * .66, 3.05, 1.1), .24, .26)]; f = V((s * .66, 2.98, 0))
    tube("Leg" + g + "Up", "mid", top, n=7)
    low = "Leg" + g + "Low"; n = 8; rings = []
    for z, r, dy in ((1.42, .345, .04), (.75, .27, .02), (.42, .3, -.04)):
        rings.append([V((f.x + cos(2 * pi * k / n) * r, f.y + dy + (.06 if not front and z > 1 else 0) + sin(2 * pi * k / n) * r * 1.08, z + ((.34 if k % 2 else -.1) if z > 1 else 0))) for k in range(n)])
    loft(low, ("silver", "silverD"), rings, (False, False))
    tube(low, ("silver", "silverD"), [((f.x, f.y + .34, .26), .26, .22), ((f.x, f.y + .1, .33), .35, .33), ((f.x, f.y - .35, .28), .4, .28), ((f.x, f.y - .72, .2), .33, .18)], turn=.5)
    for k in (-1, 0, 1):
        o = V((f.x + k * .22, f.y - .62 - (.06 if k == 0 else 0), .22)); r = [o + V((.075, 0, 0)), o + V((0, .02, .1)), o + V((-.075, 0, 0)), o + V((0, .02, -.1))]; tip = o + V((0, -.36, -.19))
        loft(low, "black", [r, [tip] * 4], (False, False))
for s in (1, -1): leg(s, True); leg(s, False)

# ---- head. Points of the right half, mirrored
H = V((0, -1.55, 6.45)); P = dict(T=(0, -1.45, 7.55), F=(0, -2.02, 7.22), BR=(0, -2.5, 6.62), N=(0, -3.34, 6.08), SK=(.56, -1.4, 7.32), BW=(.5, -2.02, 7.06), EI=(.17, -2.5, 6.42), EO=(.8, -1.86, 6.8), CK=(1.08, -1.2, 6.95),
    MS=(.13, -3.24, 6.04), ML=(.2, -2.75, 5.84), MF=(.11, -3.22, 5.86), CL=(.5, -2.0, 6.08), JB=(.66, -1.15, 6.0), B=(0, -.65, 7.15), BS=(.6, -.65, 6.7), BL=(.45, -.7, 6.0), U=(0, -2.75, 5.8), UF=(0, -3.26, 5.84), UB=(0, -1.1, 5.85))
def face(tone, names, s, group="Head"):
    f = [V((P[n][0] * s, *P[n][1:])) for n in names.split()]; m = sum(f, V()) / len(f); c = V((0, max(-2.6, min(-1.2, m.y)), 6.4 if m.y > -2.4 else 5.98))
    if len(f) == 4: poly(group, tone, [f[0], f[1], f[2]], m - c); poly(group, tone, [f[0], f[2], f[3]], m - c)
    else: poly(group, tone, f, m - c)
def on(names, ks, s, up):
    f = [V((P[n][0] * s, *P[n][1:])) for n in names.split()]; n = (f[1] - f[0]).cross(f[2] - f[0]).normalized(); m = sum(f, V()) / 3
    if n.dot(m - V((0, -1.6, 6.3))) < 0: n = -n
    return [f[0] * a + f[1] * b + f[2] * (1 - a - b) + n * up for a, b in ks], n
for s in (1, -1):
    for tone, names in (("mid", "T SK BW F"), ("midL", "F BW EI BR"), ("mid", "BR EI MS N"), ("midL", "SK CK EO BW"), ("navy", "BW EO EI"), ("mid", "T B BS SK"), ("mid", "SK BS CK"), ("silver", "EI EO CL"), ("silver", "EI CL ML"), ("silverD", "EI ML MS"),
                        ("silver", "EO CK CL"), ("silverD", "CK JB CL"), ("silverD", "MS ML MF"), ("silverD", "ML CL JB"), ("silverD", "ML JB UB U"), ("silverD", "ML U UF MF"), ("mid", "CK BS JB"), ("silverD", "BS BL JB"), ("mid", "B BS BL")): face(tone, names, s)
    # eye: a slanted almond with a glow
    e, n = on("EI EO BW", [(.74, .1), (.3, .28), (.06, .86), (.46, .52)], s, .05); poly("Head", "eye", e, n)
    # diamond on the forehead, over the ridge
    q = [lerp(P["T"], P["F"], .5), V(P["F"]), lerp(P["F"], P["BR"], .55)]; side = lerp(P["F"], (P["BW"][0] * s, *P["BW"][1:]), .4); up = V((0, -.03, .025))
    for f in ([q[0], q[1], side], [q[1], q[2], side]): poly("Head", "silver", [p + up + V((s * .008, 0, 0)) for p in f], (s * .2, -1, .6))
    # dark marks on the cheek
    for k in (0, 1):
        f, n = on("EO CK CL", [((.3, .62), (.12, .62), (.42, .1)), ((.16, .42), (.02, .42), (.2, .04))][k], s, .05); poly("Head", "mid", f, n)
    # tufts of the cheek and the dark brow
    lock("Head", (s * .86, -1.45, 6.93), (s * 1.42, -.85, 7.12), (s * .3, -1, .3), .17, ("midL", "mid"))
    for k in range(3): lock("Head", (s * (.78 - k * .1), -1.4, 6.6 - k * .26), (s * (1.42 - k * .2), -.95, 6.5 - k * .42), (s * .5, -1, .1), .24)
    # ears
    g = "EarL" if s > 0 else "EarR"; b = [V((s * x, y, z)) for x, y, z in ((.1, -1.5, 7.42), (1.0, -1.15, 7.0), (.6, -.72, 7.0))]; tip = V((s * .92, -1.05, 9.15)); mid = V((s * .62, -1.42, 7.25))
    for f, t in (([b[0], b[2], tip], "mid"), ([b[1], b[2], tip], "midL"), ([b[0], mid, tip], "mid"), ([mid, b[1], tip], "midL")): m = sum(f, V()) / 3; poly(g, t, f, m - V((s * .62, -1.08, m.z)))
    w = [lerp(b[0], tip, .06), lerp(b[1], tip, .06)]; c = lerp(w[0], w[1], .5); i = [c.lerp(w[0], .66), c.lerp(w[1], .66)]; it = c.lerp(tip, .8); fo = V((-s * .1, -.13, 0)); fold = lerp(i[0], i[1], .5).lerp(it, .12)
    ff = V((-s * .05, -.2, 0)); poly(g, "silver", [i[0] + ff, fold + ff * .85, it + V((0, -.05, 0))], (-s * .3, -1, 0)); poly(g, "silverD", [fold + ff * .85, i[1] + ff, it + V((0, -.05, 0))], (s * .3, -1, 0))
nose = V((0, -3.36, 6.02)); loft("Head", "black", [[nose + V(p) for p in ((.15, .1, .07), (0, .1, .11), (-.15, .1, .07), (-.08, .1, -.12), (.08, .1, -.12))], [nose + V(p) for p in ((.09, -.06, .04), (0, -.05, .07), (-.09, -.06, .04), (-.04, -.05, -.08), (.04, -.05, -.08))]])
tube("Jaw", ("silver", "silverD"), [((0, -1.5, 5.82), .5, .16), ((0, -2.3, 5.74), .34, .12), ((0, -3.0, 5.76), .14, .07)], n=6, turn=0)

# ---- neck and ruff
tube("Ruff", ("silverD",), [((0, -1.0, 6.6), .5, .5), ((0, -1.05, 5.8), .66, .66), ((0, -.95, 4.9), .84, .84), ((0, -.75, 4.0), .86, .8), ((0, -.75, 3.4), .6, .6)], n=10)
ROWS = [(6.95, -.95, .5, 6, 80, 1.05), (6.3, -.98, .62, 8, 58, 1.2), (5.65, -1.05, .72, 9, 0, 1.2), (4.95, -.98, .88, 10, 0, 1.3), (4.15, -.82, .98, 11, 0, 1.35)]
for i, (z, y, r, count, gap, L) in list(enumerate(ROWS))[::-1]:
    for k in range(count):
        ph = radians(gap) + (2 * pi - 2 * radians(gap)) * (k + (.5 if i % 2 or gap else 0)) / count
        o = V((sin(ph), -cos(ph), 0)); back = max(0, -cos(ph)); front = max(0, cos(ph)); a = V((0, y, z)) + V((o.x * r * .92, o.y * r * .92, back * .12))
        out = .32 * front + .78 * (1 - front) + .55 * back; down = -(.95 * front + .52 * (1 - front) - .3 * back)
        if i == 4: out *= .75; L2 = L * (1 + .35 * front ** 3)
        else: L2 = L
        d = V((o.x * out, o.y * out + .25 * (1 - front), down)); c = a + d * L2 * rng.uniform(.92, 1.08)
        n = o + V((0, 0, .55 + .5 * back)); lock("Ruff", a, c, n, .46 * (.9 + .06 * i), bend=.15, t=.14)
# collar: a braided rope, low in front, and the moon charm
C = V((0, -1.02, 4.95)); N = 26
def ring(a): return C + V((sin(a) * 1.24, -cos(a) * 1.22, -cos(a) * .52))
for k in range(N):
    a = radians(-128 + 256 * (k + .5) / N); p = ring(a); d = (ring(a + .05) - ring(a - .05)).normalized(); o = V((sin(a), -cos(a), 0)); u = d.cross(o).normalized(); d2 = (d + u * (.7 if k % 2 else -.7)).normalized(); v = d2.cross(o).normalized()
    loft("Collar", "black" if k % 2 else "rope", [[p + d2 * h * .2 + (v * cos(q * pi / 2) + o * sin(q * pi / 2)) * w for q in range(4)] for h, w in ((-1, .06), (0, .14), (1, .06))])
p = ring(0) + V((0, -.12, -.5))
def disc(r, y): return [p + V((cos(2 * pi * k / 10) * r, y, sin(2 * pi * k / 10) * r)) for k in range(10)]
loft("Charm", "silverD", [disc(.3, .07), disc(.36, 0), disc(.29, -.08)]); loft("Charm", "charm", [disc(.26, -.07), disc(.22, -.13)], (False, True)); tube("Charm", "silverD", [(p + V((0, .02, .32)), .07, .05), (p + V((0, .06, .52)), .07, .05)], n=4)

# ---- tails: 9, each a base, a middle and a tip
ROOT = V((0, 3.2, 3.85))
JOINTS = {}
TAILS = [(0, 2.5, 5.7)] + [(s * x, y, z) for s in (1, -1) for x, y, z in ((2.5, 3.0, 5.1), (4.1, 3.5, 3.95), (4.85, 4.0, 2.15), (4.6, 4.3, -.05))]
PROF = [(0, .1), (.14, .19), (.27, .38), (.38, .6), (.49, .8), (.6, .83), (.7, .74), (.8, .54), (.89, .3), (.95, .14), (1, 0)]
for i, e in enumerate(TAILS):
    e = V(e); s = 1 if e.x > 0 else -1; ang = V((e.x, 0, e.z)).normalized(); side0 = V((ang.z, 0, -ang.x)) # to the right of the way it points
    a = ROOT + V((ang.x * .2, 0, ang.z * .2)); c = ROOT + e
    # hangs through a little and the tip turns up
    low = V((ang.z * s, 0, -abs(ang.x))) if i else V((0, .5, -.2))
    b1 = ROOT + V((e.x * .32, e.y * .5, e.z * .3)) + low * [.5, -.1, .4, .6, .6][(i - 1) % 4 + 1 if i else 0]; b2 = ROOT + V((e.x * .86, e.y * 1.05, e.z * .72)) + low * [1.6, .1, 1.05, 1.6, 1.75][(i - 1) % 4 + 1 if i else 0]
    def cur(t): return a * (1 - t) ** 3 + b1 * 3 * t * (1 - t) ** 2 + b2 * 3 * t * t * (1 - t) + c * t ** 3
    def ringat(t, w, jag=0):
        p = cur(t); d = (cur(min(1, t + .03)) - cur(max(0, t - .03))).normalized(); n = V((0, 1, .25)); u = d.cross(n).normalized(); v = u.cross(d).normalized()
        return [p + u * cos(2 * pi * k / 6) * w * .86 + v * sin(2 * pi * k / 6) * w * .72 + d * jag * (1 if k in (1, 2, 4, 5) else -1) for k in range(6)]
    R = [ringat(t, w, .13 if t == .6 else .04 if t == .95 else 0) for t, w in PROF]; g = "Tail%d" % (i + 1)
    JOINTS.update({g + "Base": ROOT, g + "Mid": cur(.38), g + "Tip": cur(.6)})
    loft(g + "Base", "mid", R[:4]); loft(g + "Mid", "mid", R[3:6]); loft(g + "Tip", "violet", R[5:10], (True, False)); loft(g + "Tip", "teal", R[9:], (False, False))

if "OUT" in globals(): OUT.update(JOINTS); OUT["ys"] = [v[1] for (g, t), (vs, f) in mesh.items() if g == "Body" for v in vs]
SCALE = globals().get("SCALE", 1)
for (group, tone), (vs, fs) in mesh.items():
    if PART and group not in PART: continue
    me = bpy.data.meshes.new("m"); me.from_pydata([tuple(c * SCALE for c in v) for v in vs], [], fs); me.validate(); me.update()
    name = "%s_%s_%d_%d_%d" % (group, tone, *TONES[tone]); me.name = name
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
