# The five treadmills. Roblox directions, the runner looks to -z: the screen is at z = -5
TONES.clear()
TONES.update({
 "b1": (118, 126, 148), "b2": (72, 78, 96), "b3": (58, 168, 232), "belt": (40, 42, 52), "scr": (24, 30, 44), "rim": (236, 240, 248),
 "r1": (48, 120, 236), "r2": (26, 62, 150), "r3": (96, 240, 255),
 "e1": (150, 76, 232), "e2": (84, 36, 150), "e3": (255, 110, 230),
 "l1": (255, 196, 48), "l2": (214, 128, 24), "l3": (255, 246, 190), "lred": (196, 44, 52),
 "s1": (44, 38, 74), "s2": (24, 20, 44), "s3": (80, 255, 214), "s4": (255, 84, 190)})
def bev(t, c, s, ax=None, b=.18):   # a block with cut edges
    x, y, z = (V(a) for a in (ax or (X, UP, Z))); c = V(c); h = [q / 2 for q in s]; b = min(b, *[q * .9 for q in h]); P, F = [], {}
    for k in range(3):
        for sg in (-1, 1):
            i, j = (k + 1) % 3, (k + 2) % 3; r = []
            for u, w in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                p = [0, 0, 0]; p[k] = sg * h[k]; p[i] = u * (h[i] - b); p[j] = w * (h[j] - b); r.append(len(P)); F[(k, sg, u, w)] = len(P); P.append(c + x * p[0] + y * p[1] + z * p[2])
            F[(k, sg)] = r
    fs = [F[(k, sg)] for k in range(3) for sg in (-1, 1)]
    at = lambda k, d: F[(k, d[k], d[(k + 1) % 3], d[(k + 2) % 3])]
    for k in range(3):   # the edges along k
        i, j = (k + 1) % 3, (k + 2) % 3
        for si in (-1, 1):
            for sj in (-1, 1):
                d0, d1 = [0] * 3, [0] * 3; d0[i] = d1[i] = si; d0[j] = d1[j] = sj; d0[k], d1[k] = -1, 1; fs.append([at(i, d0), at(i, d1), at(j, d1), at(j, d0)])
    for a in (-1, 1):
        for q in (-1, 1):
            for w in (-1, 1): d = [a, q, w]; fs.append([at(0, d), at(1, d), at(2, d)])
    out = []
    for f in fs:
        m = sum((P[i] for i in f), V()) / len(f); n = (P[f[1]] - P[f[0]]).cross(P[f[2]] - P[f[0]]); out.append(tuple(f) if n.dot(m - c) > 0 else tuple(reversed(f)))
    faces(t, P, out)
def studs(t, c, nx, nz, step=1, ax=None, s=.5, h=.1): # square bumps on a face: ax x and z lie in it, y is out
    x, y, z = (V(a) for a in (ax or (X, UP, Z)))
    for i in range(nx):
        for j in range(nz): bev(t, V(c) + x * (i - (nx - 1) / 2) * step + z * (j - (nz - 1) / 2) * step + y * h / 2, (s, h, s), (x, y, z), .05)
def star(t, c, r, d, n=Z, k=5, q=.45, rot=0):
    n = V(n); x = UP.cross(n).normalized(); y = n.cross(x); L = [V(c) + x * sin(pi * i / k + rot) * (r if i % 2 == 0 else r * q) + y * cos(pi * i / k + rot) * (r if i % 2 == 0 else r * q) for i in range(2 * k)]
    b = V(c); P = L + [b + n * d, b - n * d]; m = 2 * k; fs = [(i, (i + 1) % m, m) for i in range(m)] + [(i, (i + 1) % m, m + 1) for i in range(m)]
    faces(t, P, [f if (P[f[1]] - P[f[0]]).cross(P[f[2]] - P[f[0]]).dot(n) * (1 if f[2] == m else -1) > 0 else tuple(reversed(f)) for f in fs])
rx = lambda a: (X, Matrix.Rotation(a, 3, X) @ UP, Matrix.Rotation(a, 3, X) @ Z)
SIDE = lambda s: (Z * -s, X * s, UP * -1)   # x along the machine, y outwards
def mill(name, a, b, glow, rim, belt="belt", frame=None):
    kind(name); f = frame or b
    bev(b, (0, .45, 0), (7.2, .9, 11.4), None, .25)
    for s in (-1, 1):
        bev(a, (s * 3.05, 1.0, .1), (1.3, 1.0, 11.2), None, .22); studs(a, (s * 3.05, 1.5, .1), 1, 10, 1.05)
        bev(glow, (s * 3.62, .5, .4), (.16, .42, 8.6), None, .07)
        bev(rim, (s * 3.05, 1.0, 5.65), (1.36, 1.06, .5), None, .15)
        for z in (-4.6, 4.6): bev(b, (s * 3.1, .2, z), (1.7, .5, 1.5), None, .12)
    bev(belt, (0, .98, .3), (4.9, .36, 10.2), None, .1); tube(b, [(-2.45, .92, 5.35), (2.45, .92, 5.35)], [.5, .5], 10); bev(a, (0, 1.05, -5.1), (5.2, 1.1, 1.5), None, .25); studs(a, (0, 1.6, -5.1), 4, 1, 1.1)
    for s in (-1, 1):   # the posts lean back to the runner, then the arms
        lo, hi = V((s * 2.95, 1.2, -4.9)), V((s * 2.95, 5.5, -4.0)); d = (hi - lo).normalized(); ax = (X, d, X.cross(d)); bev(f, (lo + hi) / 2, (1.05, (hi - lo).length, 1.5), ax, .22); studs(f, (lo + hi) / 2 + X * s * .52, 1, 4, 1, (d.cross(X) , X * s, d), .5)
        bev(a, (s * 2.95, 4.25, -2.6), (.95, .85, 3.5), rx(.1), .22); bev(rim, (s * 2.95, 4.1, -.95), (1.02, .92, .7), rx(.1), .2); bev("belt", (s * 2.95, 4.74, -2.3), (.7, .16, 1.9), rx(.1), .06)
    c, ax = V((0, 6.1, -4.1)), rx(-.38); bev(a, c, (7, 2.9, 1.1), ax, .3); bev(b, c + V(ax[2]) * .5, (6, 2.2, .3), ax, .12); bev("scr", c + V(ax[2]) * .62, (5.5, 1.75, .2), ax, .06); bev(glow, c - V(ax[1]) * 1.25 + V(ax[2]) * .55, (4.6, .18, .2), ax, .05)
    studs(a, c + V(ax[1]) * 1.45, 6, 1, 1.05, ax); studs(a, c - V(ax[2]) * .55, 6, 2, 1.05, (ax[0], V(ax[2]) * -1, ax[1]), .55)
    return c, ax
c, ax = mill("Basic", "b1", "b2", "b3", "rim")
c, ax = mill("Rare", "r1", "r2", "r3", "rim")
B_ = V(ax[2]) * -.72; prism("rim", [c + B_ + X * x + V(ax[1]) * y for x, y in ((.5, 1.25), (-.75, -.1), (-.1, -.1), (-.5, -1.25), (.75, .2), (.1, .2))], V(ax[2]), .3) # lightning on the back
for s in (-1, 1):
    bev("rim", (s * 1.2, 7.9, -4.75), (.5, .9, .7), rx(-.38), .12)
bev("r1", (0, 8.4, -4.9), (5.4, .35, 1.3), rx(-.2), .12)
c, ax = mill("Epic", "e1", "e2", "e3", "rim")
def crystal(t, p, d, r, L): d = V(d).normalized(); p = V(p); tube(t, [p, p + d * L * .62, p + d * L], [r * .75, r, .02], 6)
for s in (-1, 1):
    for z, L, r, o in ((-3.4, 2.6, .5, .5), (-2.5, 1.7, .38, .9), (-4.2, 1.8, .4, .7), (3.9, 2.0, .42, .7), (4.7, 1.3, .32, 1.0)): crystal("e3" if r > .41 else "e1", (s * 3.4, .9, z), (s * o, 1, (z > 0) * .5 - .2), r, L)
    for x, L in ((2.9, 2.2), (2.1, 1.5)): crystal("e3", (s * x, 7.3, -4.6), (s * .35, 1, -.3), .42 if L > 2 else .32, L)
crystal("e3", (0, 7.4, -4.6), (0, 1, -.25), .55, 3.0)
c, ax = mill("Legendary", "l1", "l2", "l3", "l3", "lred", "l1")
for s in (-1, 1):   # wings, and a crown on top
    for i, (L, w, r_) in enumerate(((5.6, 1.15, .95), (4.7, 1.05, .55), (3.7, .95, .15), (2.6, .8, -.25))):
        d = V((s * cos(r_), sin(r_), -.25)).normalized(); u = V((-s * sin(r_), cos(r_), 0)); p = V((s * 3.3, 5.6 - i * .75, -4.7 - i * .12)); prism("l3" if i % 2 == 0 else "l1", [p - u * w * .4, p + d * L * .7 - u * w * .5, p + d * L, p + d * L * .62 + u * w * .55, p + u * w * .45], V((0, 0, 1)), .34)
    bev("lred", (s * 3.75, 1.0, .1), (.2, .5, 3.2), None, .07)
q = rx(-.38); o = c + V(q[1]) * 1.5; bev("l1", o + V(q[1]) * .25, (3.6, .6, 1.2), q, .12)
for x, h in ((-1.55, 1.3), (-.78, 1.0), (0, 1.8), (.78, 1.0), (1.55, 1.3)): tube("l1", [o + X * x + V(q[1]) * .4, o + X * x + V(q[1]) * (.5 + h)], [.42, .06], 4); tube("lred" if x else "l3", [o + X * x + V(q[1]) * (.5 + h), o + X * x + V(q[1]) * (.9 + h)], [.2, .2], 6)
for x in (-1.1, 0, 1.1): bev("lred" if x else "l3", o + X * x + V(q[1]) * .25 + V(q[2]) * .6, (.45, .35, .2), q, .08)
c, ax = mill("Secret", "s1", "s2", "s3", "s4")
n = 18   # a star gate around the runner
for k in range(n + 1):
    a = -.62 + (pi + 1.24) * k / n; p = V((cos(a) * 5.0, 4.9 + sin(a) * 5.0, -5.5)); q = (V((cos(a), sin(a), 0)), V((-sin(a), cos(a), 0)), Z); bev("s1" if k % 2 else "s2", p, (1.1, 1.5, 1.2), q, .2); bev("s3" if k % 2 else "s4", p + q[0] * -.5, (.22, 1.1, .5), q, .07)
star("s4", (0, 11.0, -5.5), 1.5, .5); star("s3", (-4.6, 9.4, -5.3), .8, .3, rot=.3); star("s3", (4.6, 9.4, -5.3), .8, .3, rot=-.3)
for s in (-1, 1): star("s4", (s * 3.8, 1.05, 2.6), .6, .14, X); star("s3", (s * 3.8, 1.05, -.2), .45, .12, X); star("s4", (s * 3.8, 1.05, -2.8), .6, .14, X)
ORDER = ["Basic", "Rare", "Epic", "Legendary", "Secret"]; OFF = {k: i * 16 for i, k in enumerate(ORDER)}
def objects():
    for k in ORDER:
        for t, (vs, fs) in KINDS[k]["mesh"].items():
            me = bpy.data.meshes.new("m"); me.from_pydata([(p[0] + OFF[k], -p[2], p[1]) for p in vs], [], fs); me.update(); nm = "%s_%s_%d_%d_%d" % (k, t, *TONES[t]); me.name = nm; bpy.context.scene.collection.objects.link(bpy.data.objects.new(nm, me))
