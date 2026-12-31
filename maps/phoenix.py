# Eclipse Phoenix, from KatScriptx's Imagety sheet. Low poly: flat faces, one object per color and body part.
# 1 unit = 1 stud before SCALE. The front looks to -Y, the ground is z = 0
import bpy, random
from math import pi, sin, cos, radians
from mathutils import Vector as V
rng = random.Random(11)
TONES = {"black": (27, 22, 35), "char": (52, 38, 68), "charL": (74, 56, 95), "deep": (76, 28, 108), "purple": (128, 44, 186), "moon": (182, 166, 226), "moonD": (146, 128, 196),
         "amber": (244, 166, 32), "gold": (255, 216, 40), "eye": (255, 226, 70), "leg": (88, 74, 102), "claw": (48, 40, 58), "stud": (96, 80, 116)}
mesh = {}
def poly(group, tone, pts, out=None):
    # out: a direction the face must look to
    pts = [V(p) for p in pts]
    if out is not None:
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        if len(pts) > 3 and n.length < 1e-6: n = (pts[2] - pts[0]).cross(pts[3] - pts[0])
        if n.dot(V(out)) < 0: pts.reverse()
    vs, fs = mesh.setdefault((group, tone), ([], []))
    fs.append(tuple(range(len(vs), len(vs) + len(pts))))
    vs.extend(tuple(p) for p in pts)
def bez(a, b, c, t): return a * (1 - t) ** 2 + b * 2 * t * (1 - t) + c * t * t

# A feather from a over b to c. n: the side that is seen. Its cross-section is a flat diamond with a ridge
FULL = [(0, .16), (.14, .55), (.36, .92), (.56, 1), (.64, .93), (.82, .56), (.91, .3), (1, 0)]
SHORT = [(0, .2), (.38, 1), (.72, .6), (1, 0)]
def feather(group, a, b, c, n, w, tips=True, prof=None, t=.09, both=True, tones=("black", "char"), stud=0, hook=0):
    a, b, c, n = V(a), V(b), V(c), V(n).normalized()
    prof = prof or FULL
    rows = []
    for s, k in prof:
        d = (bez(a, b, c, min(1, s + .02)) - bez(a, b, c, max(0, s - .02))).normalized()
        side = d.cross(n).normalized(); m = side.cross(d).normalized()
        L = (c - a).length
        # the color borders are V-shaped: the ridge reaches further than the edges
        shift = d * (.045 * L if tips and .5 < s < .88 else 0)
        p = bez(a, b, c, s) + side * hook * L * max(0, (s - .6) / .4) ** 2
        rows.append((p + m * t * k + shift, p + side * w * k - shift * .6, p - side * w * k - shift * .6, p - m * t * .6 * k + shift, m, side))
    for i in range(len(rows) - 1):
        r0, r1 = rows[i], rows[i + 1]
        s = prof[i][0]
        if not tips: l, r = tones
        elif s < .55: l, r = tones
        elif s < .6: l, r = "deep", "deep"
        elif s < .75: l, r = "purple", "deep"
        elif s < .87: l, r = "gold", "amber"
        else: l, r = "gold", "gold"
        for x, tone in ((1, l), (2, r)):
            f = [r0[0], r1[0], r1[x], r0[x]]
            if i == len(rows) - 2: f = [r0[0], r1[0], r0[x]]
            poly(group, tone, f, r0[4] + r0[5] * (.3 if x == 1 else -.3))
            if both:
                f = [r0[3], r1[3], r1[x], r0[x]]
                if i == len(rows) - 2: f = [r0[3], r1[3], r0[x]]
                poly(group, tone, f, -r0[4] + r0[5] * (.3 if x == 1 else -.3))
    for q in range(stud):
        s = rng.uniform(.2, .48); p = bez(a, b, c, s); d = (bez(a, b, c, s + .05) - p).normalized(); side = d.cross(n).normalized()
        o = p + side * w * rng.choice((-.42, .42)) + n * t * .4
        cube(group, "stud", o, d, side, n, .045, .05)
def cube(group, tone, o, d, side, n, h, up):
    q = [o + d * h * i + side * h * j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; top = [p + n * up for p in q]
    poly(group, tone, top, n)
    for i in range(4):
        k = (i + 1) % 4; poly(group, tone, [q[i], q[k], top[k], top[i]], (q[i] + q[k]) / 2 - o)
# A tube with flat sides. rings: (center, half width, half depth)
def tube(group, tone, rings, n=8, turn=0, cap=True, tone2=None):
    R = []
    for i, (c, rx, ry) in enumerate(rings):
        c = V(c); a = V(rings[max(0, i - 1)][0]); b = V(rings[min(len(rings) - 1, i + 1)][0]); d = (b - a).normalized()
        x = V((1, 0, 0)); x = (x - d * x.dot(d)).normalized(); y = d.cross(x).normalized()
        R.append((c, [c + x * cos(2 * pi * (k + turn) / n) * rx + y * sin(2 * pi * (k + turn) / n) * ry for k in range(n)]))
    for i in range(len(R) - 1):
        for k in range(n):
            j = (k + 1) % n; f = [R[i][1][k], R[i][1][j], R[i + 1][1][j], R[i + 1][1][k]]
            poly(group, tone2 if tone2 and (k + i) % 2 else tone, f, sum(f, V()) / 4 - (R[i][0] + R[i + 1][0]) / 2)
    if cap:
        for (c, r), s in ((R[0], R[1][0]), (R[-1], R[-2][0])): poly(group, tone, r, c - s)
    return R

# ---- body: rows of pointed feathers over a dark core
SPINE = [((0, -.62, 6.35), .31, .34), ((0, -.5, 5.85), .34, .37), ((0, -.3, 5.4), .45, .5), ((0, -.1, 4.95), .64, .72), ((0, .02, 4.45), .75, .88), ((0, .14, 3.95), .72, .88), ((0, .28, 3.45), .58, .74), ((0, .38, 3.0), .42, .55), ((0, .42, 2.6), .14, .22)]
tube("Body", "black", [(c, rx * .93, ry * .93) for c, rx, ry in SPINE])
def on(v):
    i = min(len(SPINE) - 2, int(v)); k = v - i; (c0, x0, y0), (c1, x1, y1) = SPINE[i], SPINE[i + 1]
    return V(c0).lerp(V(c1), k), x0 + (x1 - x0) * k, y0 + (y1 - y0) * k
def scale_feather(group, v, th, L, w, tone, lift=.1, stud=False):
    c, rx, ry = on(v); c2, rx2, ry2 = on(min(len(SPINE) - 1.001, v + .9))
    out = V((sin(th) * rx, -cos(th) * ry, 0)); p = c + out; q = c2 + V((sin(th) * rx2, -cos(th) * ry2, 0)); n = V((sin(th) / rx, -cos(th) / ry, .12)).normalized()
    d = (q - p).normalized(); a = p - d * L * .3; tip = a + d * L + n * lift
    feather(group, a - n * .03, a.lerp(tip, .5) + n * .06, tip, n, w, tips=False, prof=SHORT, t=.07, both=False, tones=tone)
    if stud: cube(group, "stud", a.lerp(tip, .5) + n * .075, d, d.cross(n).normalized(), n, .05, .05)
ROWS = [(0.1, 9, .5, .17), (.6, 9, .55, .18), (1.1, 10, .62, .2), (1.65, 11, .7, .22), (2.2, 12, .8, .25), (2.8, 13, .88, .27), (3.4, 14, .92, .28), (4.0, 14, .95, .28), (4.6, 13, .95, .28), (5.2, 12, .92, .26), (5.8, 11, .85, .24), (6.4, 9, .8, .2), (7.0, 6, .65, .15)]
for r, (v, n, L, w) in enumerate(ROWS):
    for k in range(n):
        th = 2 * pi * (k + (r % 2) * .5) / n
        scale_feather("Body", v + rng.uniform(-.05, .05), th, L * rng.uniform(.94, 1.08), w, ("char", "charL") if (k + r) % 3 else ("black", "char"), .1, (k * 5 + r * 3) % 11 == 0)
# the crescent moon on the chest: one smooth curve on top, feather points under it
def chest(x, z, off):
    c, rx, ry = on(3 + (4.95 - z) * 2); th = max(-1.45, min(1.45, x / rx)); n = V((sin(th), -cos(th), .12)).normalized()
    return V((sin(th) * rx, c.y - cos(th) * ry, z)) + n * off, n
M = 10
for k in range(M):
    top, low = [], []
    for q in (k, k + .5, k + 1):
        u = q / M * 2 - 1; au = abs(u); x = u * .6; z = 4.6 + .5 * au ** 2
        w = .4 * (1 - au ** 2.4); top.append(chest(x, z, .15)); low.append(chest(x * .97, z - w * .5 - .01, .2)); 
        if q == k + .5: tip = chest(x * .9, z - w * 1.25 - .16 * (1 - au), .15)[0]
    n = top[1][1]
    poly("Body", "moon", [top[0][0], top[2][0], low[2][0], low[0][0]], n); poly("Body", "moonD", [low[0][0], low[1][0] + n * .02, tip], n); poly("Body", "moon", [low[1][0] + n * .02, low[2][0], tip], n)
    poly("Body", "moonD", [top[0][0], top[2][0], chest((k + 1) / M * 1.2 - .6, 4.6 + .5 * abs((k + 1) / M * 2 - 1) ** 2, .02)[0], chest(k / M * 1.2 - .6, 4.6 + .5 * abs(k / M * 2 - 1) ** 2, .02)[0]], (0, 0, 1))
# rump, down to where the tail joins
RUMP = [((0, .35, 4.35), .72, .6), ((0, .85, 4.0), .6, .55), ((0, 1.3, 3.65), .42, .4), ((0, 1.6, 3.4), .2, .2)]
tube("Body", "black", RUMP)
for r, (k0, m, L) in enumerate([(.1, 9, .8), (.7, 9, .8), (1.3, 8, .75), (2.0, 7, .6)]):
    i = int(k0); f = k0 - i; c = V(RUMP[i][0]).lerp(V(RUMP[i + 1][0]), f); rx = RUMP[i][1] * (1 - f) + RUMP[i + 1][1] * f; d = (V(RUMP[i + 1][0]) - V(RUMP[i][0])).normalized(); up = d.cross(V((1, 0, 0))).normalized(); up = up if up.z > 0 else -up
    for k in range(m):
        th = 2 * pi * (k + r % 2 * .5) / m; o = V((sin(th), 0, 0)) + up * cos(th); a = c + o * rx * 1.02 - d * .15
        feather("Body", a, a + d * L * .5 + o * .06, a + d * L + o * .05, o, .24, tips=False, prof=SHORT, t=.07, both=False, tones=("char", "charL") if k % 2 else ("black", "char"))

# ---- legs
for s in (-1, 1):
    TH = [((s * .4, .3, 3.6), .25, .4), ((s * .56, .28, 3.0), .44, .56), ((s * .66, .24, 2.45), .4, .46), ((s * .76, .2, 1.9), .28, .32), ((s * .78, .2, 1.65), .2, .22)]
    tube("Body", "black", TH)
    for r, (k0, m, L, w) in enumerate([(.35, 8, .75, .24), (.7, 10, .75, .25), (1.1, 10, .72, .25), (1.65, 9, .68, .22), (2.2, 8, .62, .19), (2.75, 7, .55, .16)]):
        i = int(k0); f = k0 - i; c = V(TH[i][0]).lerp(V(TH[i + 1][0]), f); rx = TH[i][1] * (1 - f) + TH[i + 1][1] * f; ry = TH[i][2] * (1 - f) + TH[i + 1][2] * f
        for k in range(m):
            th = 2 * pi * (k + r % 2 * .5) / m; o = V((sin(th) * rx, -cos(th) * ry, 0)); n = V((sin(th), -cos(th), .1)).normalized(); a = c + o + n * .02 + V((0, 0, L * .25)); e = a + V((-sin(th) * .1, cos(th) * .08, -L)) + n * .06
            feather("Body", a, a.lerp(e, .5) + n * .07, e, n, w, tips=False, prof=SHORT, t=.07, both=False, tones=("char", "charL") if (k + r) % 3 else ("black", "char"))
            if (k * 3 + r * 4) % 13 == 0: cube("Body", "stud", a.lerp(e, .5) + n * .08, V((0, 0, -1)), V((cos(th), sin(th), 0)), n, .05, .05)
    # shin: rings that get a little smaller, like scales
    x = s * .8
    for q in range(5):
        z = 1.8 - q * .27; w = .24 - q * .012
        tube("Body", "leg" if q % 2 else "charL", [((x + s * q * .02, .2 - q * .015, z), w, w * 1.05), ((x + s * (q + 1) * .02, .185 - q * .015, z - .29), w * .84, w * .9)], 6, .5)
    f = V((s * .92, .1, .42)); tube("Body", "leg", [(f + V((0, .2, .12)), .24, .2), (f + V((0, -.12, 0)), .32, .22), (f + V((0, -.4, -.12)), .26, .16)], 6, .5)
    for ang, L in ((-34, .62), (0, .74), (34, .62), (180, .5)):
        d = V((sin(radians(ang)) , -cos(radians(ang)), 0)); a = f + d * .2 + V((0, 0, .02)); m = a + d * L * .55 + V((0, 0, .06)); e = a + d * L + V((0, 0, -.2))
        tube("Body", "leg", [(a, .17, .17), (m, .165, .17), (e, .13, .14)], 5, .25)
        c0, c1, c2 = e + V((0, 0, .1)) - d * .05, e + d * .3 + V((0, 0, .08)), e + d * .55 + V((0, 0, -.215)); side = d.cross(V((0, 0, 1)))
        rings = [[c0 + V((0, 0, .15)), c0 + side * .14, c0 - V((0, 0, .14)), c0 - side * .14], [c1 + V((0, 0, .11)) + d * .05, c1 + side * .1, c1 - V((0, 0, .12)) - d * .08, c1 - side * .1]]
        for k in range(4):
            j = (k + 1) % 4; mid = (c0 + c1) / 2; F = [rings[0][k], rings[0][j], rings[1][j], rings[1][k]]; poly("Body", "claw", F, sum(F, V()) / 4 - mid); F = [rings[1][k], rings[1][j], c2]; poly("Body", "claw", F, sum(F, V()) / 3 - (c1 + c2) / 2)
        poly("Body", "claw", rings[0], -d)

# ---- head
H = V((0, -.72, 6.62))
P = lambda x, y, z: H + V((x, y, z))
for s in (-1, 1):
    o = lambda *k: V((s * k[0], k[1], k[2]))
    q = lambda x, y, z: P(s * x, y, z)
    top, brow, browO, back, backT = q(0, -.1, .42), q(0, -.42, .26), q(.34, -.24, .3), q(.3, .34, .1), q(0, .36, .34)
    nose, noseO, cheek, jaw, chin, low = q(0, -.52, .06), q(.17, -.44, .0), q(.36, -.12, -.06), q(.22, -.28, -.26), q(0, -.4, -.22), q(.26, .28, -.34)
    poly("Head", "charL", [top, brow, browO], o(.2, -.5, 1)); poly("Head", "char", [top, browO, back, backT], o(.5, .1, 1))
    poly("Head", "char", [browO, cheek, back], o(1, 0, .1)); poly("Head", "black", [cheek, low, back], o(1, .3, -.1)); poly("Head", "black", [cheek, jaw, low], o(1, -.3, -.5))
    poly("Head", "black", [brow, nose, noseO], o(.6, -1, .2)); poly("Head", "black", [brow, noseO, cheek, browO], o(.5, -1, 0)); poly("Head", "char", [noseO, jaw, cheek], o(.7, -1, -.4)); poly("Head", "black", [noseO, chin, jaw], o(.4, -1, -.6)); poly("Head", "black", [nose, chin, noseO], o(.4, -1, -.2)); poly("Head", "black", [chin, low, jaw], o(.2, -.2, -1)); poly("Head", "black", [backT, back, low, q(0, .4, -.3)], o(.2, 1, 0))
    # eye: a slanted sliver under a heavy brow
    e = [q(.13, -.49, .1), q(.32, -.33, .2), q(.33, -.3, .15), q(.21, -.42, .07)]; poly("Head", "eye", e, o(.6, -1, 0))
    poly("Head", "charL", [q(.03, -.56, .13), q(.4, -.33, .3), q(.36, -.16, .42), q(.03, -.38, .32)], o(.2, -.8, .8)); poly("Head", "black", [q(.03, -.56, .13), q(.4, -.33, .3), q(.33, -.3, .21), q(.12, -.47, .11)], o(.1, -.6, -1)); poly("Head", "char", [q(.4, -.33, .3), q(.36, -.16, .42), q(.32, -.1, .2)], o(1, 0, 0))
    # beak: strong and hooked
    b = [q(0, -.52, .16), q(.15, -.47, .02), q(.11, -.46, -.12)]; m = [q(0, -.8, .1), q(.1, -.76, -.04), q(.06, -.72, -.13)]; t = q(0, -1.0, -.3)
    poly("Head", "leg", [b[0], m[0], m[1], b[1]], o(1, -.2, .6)); poly("Head", "claw", [b[1], m[1], m[2], b[2]], o(1, -.1, -.4)); poly("Head", "leg", [m[0], t, m[1]], o(1, -.6, .3)); poly("Head", "claw", [m[1], t, m[2]], o(1, .2, -.4)); poly("Head", "claw", [b[2], m[2], q(0, -.72, -.14), q(0, -.46, -.14)], o(0, 0, -1)); poly("Head", "claw", [m[2], t, q(0, -.72, -.14)], o(0, .6, -1))
    # pointed cheek feathers
    for k in range(5):
        a = q(.3, -.2 + k * .13, .06 - k * .02); n = V((s, -.25 + k * .12, .1)); e = a + V((s * .27, .22 + k * .06, -.16 - .08 * (k % 2)))
        feather("Head", a, a.lerp(e, .5) + n * .05, e, n, .12, tips=False, prof=SHORT, t=.05, both=True, tones=("charL", "char"))
for k in range(9): # back of the head into the neck
    th = radians(-100 + k * 25); a = P(sin(th) * .3, .12 + cos(th) * .22, .16); n = V((sin(th), cos(th), .2)); e = a + V((sin(th) * .1, .1 + cos(th) * .08, -.6)); feather("Head", a, a.lerp(e, .5) + n * .08, e, n, .18, tips=False, prof=SHORT, t=.06, both=False, tones=("char", "charL") if k % 2 else ("black", "char"))
for k in range(7): # crest, like a small sunrise
    u = (k - 3) / 3; ang = u * radians(66); L = 1.2 - .12 * abs(u); a = P(u * .16, -.02 + .1 * abs(u), .36); d = V((sin(ang), .42, cos(ang))).normalized(); e = a + d * L + V((sin(ang) * .16, .12, -.34 * abs(u))); feather("Crest", a, a + d * L * .6 + V((-sin(ang) * .04, 0, .24)), e, V((-sin(ang) * .2, -1, .35)), .085, t=.06, tones=("char", "charL"))

# ---- wings. The points come from the sheet: where every long feather ends
TIPS = [(1.6, 7.62), (2.35, 8.4), (3.05, 8.72), (3.5, 8.5), (3.74, 8.02), (3.88, 7.46), (3.92, 6.86), (3.8, 6.24), (3.56, 5.58), (3.24, 4.98), (2.84, 4.45), (2.36, 4.03), (1.84, 3.72)]
ARM = [V((1.62, 0, 6.75)), V((1.5, 0, 6.1)), V((1.2, 0, 5.55)), V((.72, 0, 5.05))]
def lay(x, z): return .22 + .72 * (x - .7) + .1 * max(0, z - 5)
def arm(t): t *= 3; i = min(2, int(t)); return ARM[i].lerp(ARM[i + 1], t - i)
for s in (-1, 1):
    G = "WingL" if s > 0 else "WingR"
    def put(p, off=0):
        n = V((.58, -.81, 0)); q = V((p.x, lay(p.x, p.z), p.z)) + n * off; return V((q.x * s, q.y, q.z))
    N = V((.58 * s, -.81, .08)).normalized()
    m = len(TIPS)
    for i, (x, z) in enumerate(TIPS):
        t = i / (m - 1); a = arm(t); e = V((x, 0, z)); d = e - a; side = V((-d.z, 0, d.x)).normalized(); bend = side * d.length * (.09 if i > 2 else -.05)
        feather(G, put(a, -.05 - i % 2 * .05), put(a.lerp(e, .55) - bend, .02 - i % 2 * .05), put(e + bend * .5, -.06 - i % 2 * .05), N, .29 + .03 * sin(t * pi), t=.08, hook=-s * (.03 + .05 * (1 - abs(t - .4) * 1.4)), stud=1 if i % 3 == 1 else 0)
    for face in (1, -1): # both sides get the shorter layers
        n = N * face
        for i in range(12):
            t = (i + .5) / 12; j = min(m - 2, int(t * (m - 1))); k = t * (m - 1) - j; tip = V((TIPS[j][0], 0, TIPS[j][1])).lerp(V((TIPS[j + 1][0], 0, TIPS[j + 1][1])), k); a = arm(t); e = a.lerp(tip, .64)
            feather(G, put(a, .08 * face), put(a.lerp(e, .5), (.2 + i % 2 * .03) * face), put(e, .13 * face), n, .27, tips=False, prof=[(0, .3), (.3, .85), (.6, 1), (.85, .5), (1, 0)], t=.08, both=False, tones=("char", "charL") if i % 2 else ("char", "char"), stud=1 if i % 3 == 0 and face > 0 else 0)
        for row, (reach, w, cnt) in enumerate([(.42, .23, 12), (.25, .2, 12), (.1, .17, 11)]):
            for i in range(cnt):
                t = (i + (row % 2) * .5) / cnt; j = min(m - 2, int(t * (m - 1))); k = t * (m - 1) - j; tip = V((TIPS[j][0], 0, TIPS[j][1])).lerp(V((TIPS[j + 1][0], 0, TIPS[j + 1][1])), k); a0 = arm(min(1, t)); a = a0.lerp(tip, reach - .24); e = a0.lerp(tip, reach + .05)
                o = .17 + row * .05; feather(G, put(a, o * face), put(a.lerp(e, .5), (o + .08) * face), put(e, (o + .03) * face), n, w, tips=False, prof=SHORT, t=.07, both=False, tones=("charL", "char") if (i + row) % 2 else ("char", "black"))
    # the arm, so the wing has a thick front edge
    tube(G, "black", [(put(V((.45, 0, 4.85))), .3, .32), (put(ARM[2]), .27, .28), (put(ARM[1]), .22, .22), (put(ARM[0]), .13, .14), (put(V((1.72, 0, 7.15))), .04, .04)], 6)
    for i in range(9):
        t = 1 - i / 9; a = arm(t) + V((-.12, 0, .05)); e = a + (arm(max(0, t - .3)) - arm(t)) * 1.3 + V((-.14, 0, .16))
        for face in (1, -1): feather(G, put(a, .22 * face), put(a.lerp(e, .5), .34 * face), put(e, .2 * face), N * face, .15, tips=False, prof=SHORT, t=.07, both=True, tones=("charL", "char") if i % 2 else ("char", "black"))

# ---- tail: long and flowing, but the same pointed feathers as the wings
for k in range(7):
    u = (k - 3) / 3; au = abs(u); a = V((u * .22, 1.35, 3.5 - .05 * au))
    e = [V((0, 4.3, .5)), V((1.5, 4.2, .52)), V((2.65, 3.85, .75)), V((3.35, 3.3, 1.6))][abs(k - 3)]; e.x *= 1 if u >= 0 else -1
    b = V((e.x * .62, 2.35, 2.35 + .32 * abs(k - 3))); n = V((u * .25, .55, 1)).normalized()
    feather("Tail", a, b, e, n, .27, prof=[(0, .35), (.15, .7), (.36, .95), (.58, 1), (.66, .9), (.83, .54), (.92, .28), (1, 0)], t=.12, hook=(1 if u < 0 else -1) * .06 * (au > 0), tones=("char", "black"), stud=2)
for k in range(9): # short ones over the place where the tail joins
    u = (k - 4) / 4; a = V((u * .3, 1.2, 3.68 - .1 * abs(u))); e = a + V((u * .55, 1.05, -.62)); n = V((u * .4, .4, 1)); feather("Tail", a, a.lerp(e, .5) + n * .12, e, n, .2, tips=False, prof=SHORT, t=.07, both=True, tones=("charL", "char") if k % 2 else ("char", "black"))

SCALE = globals().get("SCALE", .9)
for (group, tone), (vs, fs) in mesh.items():
    if PART and group not in PART: continue
    me = bpy.data.meshes.new("m"); me.from_pydata([tuple(c * SCALE for c in v) for v in vs], [], fs); me.validate(); me.update()
    name = "%s_%s_%d_%d_%d" % (group, "Knob" if tone == "stud" else tone, *TONES[tone]); me.name = name
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
