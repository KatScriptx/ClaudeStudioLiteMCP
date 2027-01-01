# Nations of Warfare: building kit for the old towns. Roblox directions: x right, y up, z to the front (the door side).
# Every kind stands on y = 0 around its own middle. Each has meshes (one per tone), invisible boxes to walk on and lights.
import bpy, random
from math import pi, sin, cos, atan2, hypot, radians
from mathutils import Vector as V, Matrix
rng = random.Random(5)
TONES = {"brick": (124, 72, 56), "brickD": (98, 58, 47), "stone": (138, 132, 120), "stoneD": (108, 103, 95), "plaster": (186, 176, 152), "roof": (112, 62, 48), "slate": (74, 80, 88), "wood": (104, 82, 62), "woodD": (70, 54, 42), "woodL": (138, 112, 82),
         "green": (70, 92, 78), "pane": (52, 66, 76), "iron": (62, 64, 66), "hay": (150, 126, 80), "cloth": (116, 60, 50), "clothL": (190, 180, 156), "bag": (112, 110, 88), "bagD": (94, 93, 75), "glow": (255, 190, 104), "earth": (86, 70, 54), "gold": (168, 134, 66)}
UP, X, Z = V((0, 1, 0)), V((1, 0, 0)), V((0, 0, 1))
KINDS = {}
cur = None
def kind(name):
    global cur; cur = KINDS.setdefault(name, {"mesh": {}, "solids": [], "lights": []}); rng.seed(name); return cur
def faces(tone, pts, fs):
    vs, out = cur["mesh"].setdefault(tone, ([], [])); b = len(vs); vs.extend(tuple(p) for p in pts); out.extend(tuple(b + i for i in f) for f in fs)
CUBE = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
def outward(pts, fs):
    m = sum((V(p) for p in pts), V()) / len(pts); a, b, c = (V(pts[i]) for i in fs[0][:3])
    return fs if (b - a).cross(c - a).dot((a + b + c) / 3 - m) > 0 else [tuple(reversed(f)) for f in fs]
def box(tone, c, size, ax=None, wob=0):
    x, y, z = ax or (X, UP, Z); x, y, z = V(x), V(y), V(z); c = V(c)
    if wob: q = Matrix.Rotation(rng.uniform(-wob, wob), 3, z) @ Matrix.Rotation(rng.uniform(-wob, wob), 3, y); x, y, z = q @ x, q @ y, q @ z
    pts = [c + x * (size[0] / 2 * i) + y * (size[1] / 2 * j) + z * (size[2] / 2 * k) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
    faces(tone, pts, outward(pts, CUBE))
def solid(name, size, c, ax=None, **more): x, y, z = ax or (X, UP, Z); cur["solids"].append((name, tuple(size), tuple(c), (tuple(x), tuple(y)), more))
def both(tone, name, c, size, ax=None, **more): box(tone, c, size, ax); solid(name, size, c, ax, **more)
def prism(tone, loop, n, t):   # a flat shape with thickness t along n
    a = [V(p) - V(n) * t / 2 for p in loop]; b = [V(p) + V(n) * t / 2 for p in loop]; k = len(loop)
    fs = [tuple(range(k)), tuple(range(2 * k - 1, k - 1, -1))] + [(i, i + k, (i + 1) % k + k, (i + 1) % k) for i in range(k)]
    faces(tone, a + b, outward(a + b, [fs[0]]) and [f if outward(a + b, [f]) == [f] else tuple(reversed(f)) for f in fs])
def tube(tone, pts, radii, n=6, cap=True):
    rings = []
    for i, p in enumerate(pts):
        p = V(p); d = (V(pts[min(i + 1, len(pts) - 1)]) - V(pts[max(i - 1, 0)])).normalized(); x = d.cross(V((.31, .2, .93)) if abs(d.y) < .99 else V((0, 0, 1))).normalized(); y = d.cross(x); o = pi / n
        rings.append([p + (x * cos(2 * pi * k / n + o) + y * sin(2 * pi * k / n + o)) * radii[i] for k in range(n)])
    P = [p for r in rings for p in r]; fs = [(i * n + k, i * n + n + k, i * n + n + (k + 1) % n, i * n + (k + 1) % n) for i in range(len(pts) - 1) for k in range(n)]
    if cap: fs += [tuple(range(n)), tuple(range(len(P) - n, len(P)))]
    m = sum(P, V()) / len(P); faces(tone, P, [f if (P[f[1]] - P[f[0]]).cross(P[f[2]] - P[f[0]]).dot(sum((P[i] for i in f), V()) / len(f) - m) > 0 else tuple(reversed(f)) for f in fs])
def light(p, r=16, b=1.0): cur["lights"].append((tuple(p), r, b))

# ---- walls. a, b: (x, z) of its ends, seen from outside from left to right. holes: (middle, width, bottom, top) along the wall.
# top: how high it still stands at u (ruins)
def wall(tone, a, b, y0, y1, holes=(), t=1.0, top=None, name="Wall"):
    a, b = V((a[0], 0, a[1])), V((b[0], 0, b[1])); L = (b - a).length; d = (b - a) / L; n = d.cross(UP) * -1; n = -n if n.dot((a + b) / 2) < 0 else n
    cuts = {0.0, L}
    for m, w, s, h in holes: cuts |= {max(0, m - w / 2), min(L, m + w / 2)}
    if top:
        k = int(L / 2.2); cuts |= {round(L * i / k, 3) for i in range(1, k) if all(abs(L * i / k - c) > .5 for c in cuts)}
    cuts = sorted(cuts)
    for u0, u1 in zip(cuts, cuts[1:]):
        m = (u0 + u1) / 2; hi = min(y1, top(m)) if top else y1; y = y0
        gaps = sorted((s, h) for q, w, s, h in holes if abs(q - m) < w / 2)
        for s, h in gaps + [(hi, hi)]:
            s = min(s, hi)
            if s - y > .05: both(tone, name, a + d * m + UP * (y + s) / 2, (u1 - u0, s - y, t), (d, UP, n if d.cross(UP).dot(n) > 0 else -n))
            y = max(y, h)
    if top: # loose bricks on the broken edge
        for u0, u1 in zip(cuts, cuts[1:]):
            m = (u0 + u1) / 2; hi = min(y1, top(m))
            if y0 + .5 < hi < y1 and not any(abs(q - m) < w / 2 and s < hi < h + .1 for q, w, s, h in holes):
                for _ in range(2): box(tone, a + d * (m + rng.uniform(-.7, .7)) + UP * (hi + .2), (rng.uniform(.7, 1.3), .7, t * .9), (d, UP, n), .1)
    return a, d, n, L
def window(f, m, w, s, h, top=None, shut="green", frame="stone", arch=False, glass=None):
    a, d, n, L = f
    if top and top(m) < h + .6: return
    ax = (d, UP, n); P = lambda u, y, o: a + d * u + UP * y + n * o
    box(frame, P(m, s - .2, .3), (w + 1, .45, 1.1), ax); box(frame, P(m, h + .3, .12), (w + .9, .7, 1.05), ax)
    for k in (-1, 1): box("clothL" if frame != "woodD" else "woodD", P(m + k * (w / 2 - .12), (s + h) / 2, .12), (.24, h - s, .3), ax)
    box("clothL" if frame != "woodD" else "woodD", P(m, (s + h) / 2, .12), (.18, h - s, .22), ax); box("clothL" if frame != "woodD" else "woodD", P(m, s + (h - s) * .6, .12), (w, .18, .22), ax)
    for i in (-1, 1):
        for lo, hi in ((s, s + (h - s) * .6), (s + (h - s) * .6, h)):
            if rng.random() < .55: box("pane", P(m + i * w / 4, (lo + hi) / 2, .1), (w / 2 - .2, hi - lo - .15, .06), ax)
    if shut:
        for k in (-1, 1):
            r = rng.random()
            if r < .12: continue
            tilt = rng.uniform(.12, .3) * k if r < .25 else 0; q = Matrix.Rotation(tilt, 3, n); c = P(m + k * (w * .75 + .25), (s + h) / 2 - (abs(tilt) * 1.2), .62)
            box(shut, c, (w / 2, h - s, .16), (q @ d, q @ UP, n))
            for y in (-.32, .32): box(shut, c + q @ UP * (h - s) * y + n * .1, (w / 2 - .1, .3, .12), (q @ d, q @ UP, n))
def door(f, m, w, h, y=.5, leaf="wood", frame="stone", swing=1, angle=1.75, steps=2):
    a, d, n, L = f; ax = (d, UP, n); P = lambda u, yy, o: a + d * u + UP * yy + n * o
    for k in (-1, 1): box(frame, P(m + k * (w / 2 + .3), y + h / 2, .1), (.6, h, 1.25), ax)
    box(frame, P(m, y + h + .35, .12), (w + 1.6, .8, 1.3), ax)
    if leaf:
        q = Matrix.Rotation(angle * swing, 3, UP); e = q @ d * -swing; hinge = P(m + swing * (w / 2 - .1), y + h / 2, -.5)
        box(leaf, hinge + e * (w / 2 - .1), (w - .2, h - .15, .22), (e, UP, e.cross(UP)))
        for yy in (-.3, .3): box("woodD", hinge + e * (w / 2 - .1) + UP * h * yy, (w - .3, .5, .34), (e, UP, e.cross(UP)))
    for i in range(steps): both("stoneD", "Steps", P(m, y - .25 - i * .5 - .4, .5 + .6 + i * 1.0), (w + 1.6 + i * .8, .8, 1.3 + .6), ax)
def quoins(x, z, y0, y1, tone="stone"):
    k = 0; y = y0
    while y < y1 - .5:
        h = 1.5; s = (2.0, 1.3) if k % 2 else (1.3, 2.0); sx, sz = (1 if x > 0 else -1), (1 if z > 0 else -1)
        box(tone, (x + sx * .12 - sx * s[0] / 2 + sx * .1, y + h / 2, z + sz * .12 - sz * s[1] / 2 + sz * .1), (s[0], h - .08, s[1])); y += h; k += 1
# ---- roof with two sides. axis "x": the ridge runs along x. holes: side(-1, 1), from, to along the ridge (0-1), from, to up the side (0-1)
def roof(tone, x0, x1, z0, z1, y, rise, axis="x", over=1.4, rows=6, holes=(), gable=None, gt=1.0, ridge="stoneD", keep=None, rafters=False):
    a, b, c0, c1 = (x0, x1, z0, z1) if axis == "x" else (z0, z1, x0, x1); mid, half = (c0 + c1) / 2, (c1 - c0) / 2
    A, C = (X, Z) if axis == "x" else (Z, X); L = b - a + 2 * over * .7; run = half + over; rise2 = rise * run / half; S = hypot(run, rise2); eave = y - (rise2 - rise)
    O = A * ((a + b) / 2) + UP * 0
    def seg(side, r0, r1): # the free pieces of one strip
        out = [(0.0, 1.0)]
        for s, p, q, u, v in holes:
            if s != side or v <= r0 + 1e-6 or u >= r1 - 1e-6: continue
            out = [x for m, n in out for x in ((m, min(n, p)), (max(m, q), n)) if x[1] - x[0] > .02]
        return out
    for side in (-1, 1):
        down = (C * side * run - UP * rise2).normalized(); nrm = A.cross(down); nrm = -nrm if nrm.y < 0 else nrm; top = O + C * mid + UP * (eave + rise2)
        mine = [h for h in holes if h[0] == side]
        for r in range(rows):
            r0, r1 = r / rows, (r + 1) / rows   # from the eave up
            for p, q in seg(side, r0, r1):
                n = max(1, round((q - p) * L / 7)) if mine else 1
                e = rng.uniform(-.25, .25) if mine else 0
                c = top + down * (S * (1 - (r0 + r1) / 2) + .25) + A * (L * ((p + q) / 2 - .5) + e) + nrm * (.3 + .06 * (r % 2))
                tilt = Matrix.Rotation(.055 * side * (1 if axis == "x" else -1), 3, A); box(tone, c, (L * (q - p), .34, S / rows + .7), (A, tilt @ nrm, tilt @ down))
        if not mine: solid("Roof", (L, .6, S), top + down * S / 2 + nrm * .15, (A, nrm, A.cross(nrm)))
        else:
            for r in range(3):
                for p, q in seg(side, r / 3, (r + 1) / 3): solid("Roof", (L * (q - p), .6, S / 3), top + down * S * (1 - (r + .5) / 3) + A * L * ((p + q) / 2 - .5) + nrm * .15, (A, nrm, A.cross(nrm)))
        if mine or rafters:
            k = int((b - a) / 3.4)
            for i in range(k + 1): 
                l = S * rng.uniform(.75, 1) if mine and rng.random() < .3 else S
                box("woodD", top + down * (S - l / 2) + A * ((b - a) * (i / k - .5)) - nrm * .35, (.45, .6, l), (A, nrm, down), .01)
        for e in (-1, 1): box("woodD", top + down * S / 2 + A * (e * (L / 2 - .1)) - nrm * .15 if not mine else top + down * S * .12 + A * (e * (L / 2 - .1)) - nrm * .15, (.35, .9, S if not mine else S * .24), (A, nrm, down))
    if ridge: box(ridge, O + C * mid + UP * (eave + rise2 + .42), (L + .2, .5, 1.0), (A, UP, A.cross(UP)))
    if gable:
        for e, at in ((-1, a + gt / 2), (1, b - gt / 2)):
            if keep and e not in keep: continue
            p = A * at + C * mid; prism(gable, [p + C * -half + UP * y, p + C * half + UP * y, p + UP * (y + rise)], A, gt)
            for s in (-1, 1): zx = C * -s; solid("Gable", (gt, rise, half), p + C * s * half / 2 + UP * (y + rise / 2), (UP.cross(zx), UP, zx), Wedge=True)
def floor(y, x0, x1, z0, z1, hole=None, tone="wood", beams="x", t=.5):
    R = [(x0, x1, z0, z1)]
    if hole:
        a, b, c, d = hole; R = [r for r in ((x0, a, z0, z1), (b, x1, z0, z1), (a, b, z0, c), (a, b, d, z1)) if r[1] - r[0] > .1 and r[3] - r[2] > .1]
    for a, b, c, d in R:
        solid("FloorUp", (b - a, t, d - c), ((a + b) / 2, y - t / 2, (c + d) / 2)); n = max(1, round((d - c) / 1.5))
        for i in range(n): box(tone, ((a + b) / 2, y - t / 2 + rng.uniform(-.02, .02), c + (d - c) * (i + .5) / n), (b - a, t, (d - c) / n - .07))
    if beams:
        k = max(1, int((x1 - x0) / 4.2))
        for i in range(1, k): 
            x = x0 + (x1 - x0) * i / k
            if hole and hole[0] - .3 < x < hole[1] + .3: 
                for c, d in ((z0, hole[2]), (hole[3], z1)):
                    if d - c > .5: box("woodD", (x, y - t - .35, (c + d) / 2), (.6, .7, d - c))
            else: box("woodD", (x, y - t - .35, (z0 + z1) / 2), (.6, .7, z1 - z0))
def stairs(p, d, y0, y1, w=3.6, slope=1.0, rail=1, tone="wood"):   # p: (x, z) of the middle of the first step, d: "x+", "x-", "z+", "z-"
    D = (X if d[0] == "x" else Z) * (1 if d[1] == "+" else -1); S = D.cross(UP); n = round((y1 - y0) / .95); rise = (y1 - y0) / n; run = rise / slope; o = V((p[0], 0, p[1]))
    for i in range(n - 1): box(tone, o + D * run * (i + .5) + UP * (y0 + rise * (i + 1) - .18), (run + .25, .36, w), (D, UP, D.cross(UP)))
    q = (D * run + UP * rise).normalized(); m = q.cross(D.cross(UP)) ; m = -m if m.y < 0 else m; L = hypot(run, rise) * n
    solid("Ramp", (L, .5, w), o + D * run * n / 2 + UP * (y0 + (y1 - y0) / 2) - m * .22, (q, m, q.cross(m)))
    for s in (-1, 1): box("woodD", o + D * run * n / 2 + UP * (y0 + (y1 - y0) / 2 - .35) + S * s * (w / 2 - .05), (L, .9, .3), (q, m, q.cross(m)))
    if rail:
        for i in range(0, n, 3): box("woodD", o + D * run * (i + .5) + UP * (y0 + rise * (i + 1) + 1.3) + S * rail * (w / 2 - .1), (.28, 2.8, .28))
        box("woodD", o + D * run * n / 2 + UP * (y0 + (y1 - y0) / 2 + 2.9) + S * rail * (w / 2 - .1), (L, .3, .34), (q, m, q.cross(m)))
    return n * run
def chimney(x, z, y0, y1, tone="brickD", s=2.4):
    both(tone, "Chimney", (x, (y0 + y1) / 2, z), (s, y1 - y0, s * .9)); box("stoneD", (x, y1 + .2, z), (s + .6, .5, s * .9 + .6))
    for k in (-1, 1): tube("brick", [(x + k * s * .22, y1 + .3, z), (x + k * s * .22, y1 + 1.5, z)], [.42, .36], 6)
def timber(f, y0, y1, L0=0, holes=(), step=5.2, tone="woodD"):
    a, d, n, L = f; ax = (d, UP, n); P = lambda u, y: a + d * u + UP * y + n * .55
    box(tone, P(L / 2, y0 + .3), (L + .3, .7, .4), ax); box(tone, P(L / 2, y1 - .3), (L + .3, .7, .4), ax)
    us = {.3, L - .3}
    for m, w, s, h in holes: us |= {m - w / 2 - .35, m + w / 2 + .35}
    us = sorted(us); more = []
    for p, q in zip(us, us[1:]):
        if q - p > step * 1.3 and not any(abs((p + q) / 2 - m) < w / 2 for m, w, _, _ in holes): more += [p + (q - p) * i / round((q - p) / step) for i in range(1, round((q - p) / step))]
    us = sorted(set(us) | set(more))
    for u in us: box(tone, P(u, (y0 + y1) / 2), (.6, y1 - y0, .38), ax)
    for i, (p, q) in enumerate(zip(us, us[1:])):
        if any(abs((p + q) / 2 - m) < w / 2 for m, w, _, _ in holes) or q - p < 1.6: continue
        v = V((q - p - .5, y1 - y0 - 1.3)); s = 1 if i % 2 else -1; e = (d * v.x * s + UP * v.y).normalized(); box(tone, P((p + q) / 2, (y0 + y1) / 2), (v.length, .5, .34), (e, n.cross(e), n))
# ---- furniture
def table(x, z, w=4.5, d=2.6, y=.5): both("wood", "Table", (x, y + 2.5, z), (w, .3, d)); [box("woodD", (x + i * (w / 2 - .3), y + 1.2, z + k * (d / 2 - .3)), (.3, 2.4, .3)) for i in (-1, 1) for k in (-1, 1)]
def chair(x, z, r=0, y=.5, fall=False):
    q = Matrix.Rotation(r, 3, UP)
    if fall: q = q @ Matrix.Rotation(pi / 2 * .96, 3, X)
    o = V((x, y + (.75 if fall else 0), z)); ax = (q @ X, q @ UP, q @ Z); B = lambda c, s, t="wood": box(t, o + q @ V(c), s, ax)
    B((0, 1.4, 0), (1.4, .2, 1.4)); B((0, 2.5, -.6), (1.4, 1.1, .16))
    for i in (-.58, .58): B((i, .7, .58), (.18, 1.4, .18), "woodD"); B((i, 1.5, -.6), (.18, 3, .18), "woodD")
def bed(x, z, y=.5, along="z"):
    a = (X, UP, Z) if along == "z" else (Z, UP, -X); o = V((x, y, z)); P = lambda u, v, w: o + a[0] * u + UP * v + a[2] * w
    both("woodD", "Bed", P(0, .8, 0), (3.4, .8, 6.4), a); box("clothL", P(0, 1.4, .1), (3.1, .6, 6), a); box("cloth", P(0, 1.55, 1), (3.3, .55, 4), a); box("clothL", P(0, 1.95, -2.3), (2.4, .45, 1.2), a, .05); box("woodD", P(0, 1.7, -3.1), (3.6, 2.4, .3), a)
def shelf(x, z, y=.5, w=4, along="x", h=6):
    a = (X, UP, Z) if along == "x" else (Z, UP, -X); o = V((x, y, z)); P = lambda u, v, q: o + a[0] * u + UP * v + a[2] * q
    solid("Shelf", (w, h, 1.1), P(0, h / 2, 0), a)
    for s in (-1, 1): box("woodD", P(s * (w / 2 - .12), h / 2, 0), (.25, h, 1.1), a)
    for i in range(4):
        v = .3 + i * (h - .5) / 3; box("wood", P(0, v, 0), (w - .3, .2, 1.1), a)
        if i < 3:
            for _ in range(3):
                if rng.random() < .7: t = rng.choice(("stone", "green", "cloth", "iron", "clothL")); hh = rng.uniform(.5, 1.1); box(t, P(rng.uniform(-w / 2 + .6, w / 2 - .6), v + .1 + hh / 2, 0), (rng.uniform(.4, .9), hh, .6), a)
def barrel(x, z, y=0, r=1.0, h=2.9, lie=False):
    if lie: o = [V((x + t * h - h / 2, y + r, z)) for t in (0, .15, .5, .85, 1)]
    else: o = [V((x, y + t * h, z)) for t in (0, .15, .5, .85, 1)]
    tube("wood", o, [r * .8, r * .92, r, r * .92, r * .8], 9); i = .3
    for t in (.2, .8): c = o[0] + (o[4] - o[0]) * t; e = (o[4] - o[0]).normalized() * .12; tube("iron", [c - e, c + e], [r * .97, r * .97], 9, False)
    solid("Barrel", (h, r * 1.7, r * 1.7) if lie else (r * 1.7, h, r * 1.7), (o[0] + o[4]) / 2)
def crate(x, z, y=0, s=2.6, r=0):
    q = Matrix.Rotation(r, 3, UP); ax = (q @ X, UP, q @ Z); c = V((x, y + s / 2, z)); both("woodL", "Crate", c, (s * .94, s * .94, s * .94), ax)
    for i in (-1, 1):
        for k in (-1, 1): box("wood", c + ax[0] * i * (s / 2 - .15) + ax[2] * k * (s / 2 - .15), (.34, s, .34), ax)
        for k in (-1, 1): box("wood", c + UP * i * (s / 2 - .15) + ax[2] * k * (s / 2 - .15), (s, .34, .34), ax); box("wood", c + UP * i * (s / 2 - .15) + ax[0] * k * (s / 2 - .15), (.34, .34, s), ax)
def lantern(p, r=15, b=1, hang=True):
    p = V(p); box("glow", p, (.5, .7, .5)); box("iron", p + UP * .45, (.75, .2, .75)); box("iron", p - UP * .42, (.7, .16, .7)); [box("iron", p + V((i * .28, 0, k * .28)), (.1, .8, .1)) for i in (-1, 1) for k in (-1, 1)]
    if hang: box("iron", p + UP * .8, (.08, .6, .08))
    light(p, r, b)
def rubble(x, z, r, n, tone="brick", h=1.8, y=0, solids=True):
    for i in range(n):
        a, q = rng.uniform(0, 2 * pi), rng.random() ** .7; yy = h * (1 - q) ** 1.1; s = rng.uniform(.6, 1.9) * (1.25 - q * .6)
        m = Matrix.Rotation(rng.uniform(0, 3), 3, UP) @ Matrix.Rotation(rng.uniform(-.6, .6), 3, X); box(rng.choice((tone, tone, tone, "stoneD", "earth")), (x + cos(a) * q * r, y + yy * .8 + s * .15, z + sin(a) * q * r), (s, s * .6, s * .8), (m @ X, m @ UP, m @ Z))
    if solids:
        solid("Rubble", (r * 1.5, h * .5, r * 1.5), (x, y + h * .2, z)); solid("Rubble", (r * .8, h * .45, r * .8), (x, y + h * .6, z))
def planks_fallen(x, z, n, r, y=0):
    for i in range(n): a = rng.uniform(0, pi); t = rng.uniform(-.1, .45); e = V((cos(a) * cos(t), sin(t), sin(a) * cos(t))); s = e.cross(UP).normalized(); l = rng.uniform(4, 8); box("woodD", V((x + rng.uniform(-r, r), y + .4 + abs(sin(t)) * l / 2, z + rng.uniform(-r, r))), (l, .5, .5), (e, s.cross(e), s))
