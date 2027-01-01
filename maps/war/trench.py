# Nations of Warfare: The Trenches, from KatScriptx's Imagety sheet. Everything is written in Roblox directions (X along the
# trench, Y up, Z between the trenches) and turned for Blender at the end. Ground is y = 0. Player side +Z, enemy side -Z.
import bpy, random
from math import pi, sin, cos, sqrt, exp, atan2, hypot
from mathutils import Vector as V, Matrix, noise
from mathutils.geometry import delaunay_2d_cdt
rng = random.Random(7)
F, S, TOP = -6.6, -3.1, -1.3   # trench floor, fire step, top of the planks
W = 5.0                        # half width of a trench
TONES = {"mud": (84, 65, 49), "mudW": (62, 48, 37), "wood": (98, 80, 64), "woodD": (74, 58, 46), "woodL": (120, 101, 82), "bag": (112, 110, 88), "bagD": (94, 93, 75), "bagL": (132, 127, 102),
         "steel": (72, 79, 88), "rust": (96, 66, 50), "tree": (66, 54, 46), "rope": (112, 92, 66), "glass": (255, 172, 73), "cloth": (92, 84, 66)}
SMOOTH = {"bag", "bagD", "bagL", "mud", "mudW", "tree"}
mesh, coll, lights, water, spots, starts = {}, [], [], [], [], []
def faces(group, tone, pts, fs):
    vs, out = mesh.setdefault((group, tone), ([], [])); b = len(vs); vs.extend(tuple(p) for p in pts); out.extend(tuple(b + i for i in f) for f in fs)
CUBE = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
def box(group, tone, c, ax, size, wob=0, skip=()):
    c = V(c); x, y, z = (V(a) for a in ax)
    if wob:
        q = Matrix.Rotation(rng.uniform(-wob, wob), 3, z) @ Matrix.Rotation(rng.uniform(-wob, wob), 3, y); x, y, z = q @ x, q @ y, q @ z
    pts = [c + x * (size[0] / 2 * i) + y * (size[1] / 2 * j) + z * (size[2] / 2 * k) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
    # the corners are ordered i,j,k; the faces look outside for a right-handed frame
    fl = x.cross(y).dot(z) < 0
    faces(group, tone, pts, [tuple(reversed(f)) if fl else f for n, f in enumerate(CUBE) if n not in skip])
UP = V((0, 1, 0))
def bag(group, c, t, L=2.0, H=.8, D=1.25, tone=None, tilt=0):
    t = V(t).normalized(); n = t.cross(UP).normalized(); u = UP
    if tilt: q = Matrix.Rotation(tilt, 3, n); t, u = q @ t, q @ u
    q = Matrix.Rotation(rng.uniform(-.12, .12), 3, UP); t, n = q @ t, q @ n
    L *= rng.uniform(.93, 1.08); H *= rng.uniform(.92, 1.06); sag = rng.uniform(.02, .1)
    rings = []
    for s, k in ((-1, .42), (-.62, 1), (.62, 1), (1, .42)):
        r = []
        for a in range(8):
            an = pi / 8 + a * pi / 4; ca, sa = cos(an), sin(an)
            ca, sa = (abs(ca) ** .7) * (1 if ca > 0 else -1), (abs(sa) ** .7) * (1 if sa > 0 else -1)
            r.append(V(c) + t * (s * L / 2) + n * (ca * D / 2 * k) + u * (sa * H / 2 * k - sag * (1 - abs(s)) * (1 if sa > 0 else 0)))
        rings.append(r)
    pts = [p for r in rings for p in r]; fs = []
    for i in range(3):
        for a in range(8): b = (a + 1) % 8; fs.append((i * 8 + a, i * 8 + b, i * 8 + 8 + b, i * 8 + 8 + a))
    fs.append(tuple(range(7, -1, -1))); fs.append(tuple(range(24, 32)))
    # outside check
    m = V(c); f = fs[1]; a, b, d = (pts[i] for i in f[:3])
    if (b - a).cross(d - a).dot((a + b + d) / 3 - m) < 0: fs = [tuple(reversed(f)) for f in fs]
    faces(group, tone or rng.choice(("bag", "bag", "bagD", "bagL")), pts, fs)
def tube(group, tone, pts, radii, n=6, cap=True):
    rings = []
    for i, p in enumerate(pts):
        p = V(p); d = (V(pts[min(i + 1, len(pts) - 1)]) - V(pts[max(i - 1, 0)])).normalized(); x = d.cross(V((.31, .2, .93))).normalized(); y = d.cross(x)
        rings.append([p + (x * cos(2 * pi * k / n) + y * sin(2 * pi * k / n)) * radii[i] for k in range(n)])
    fs = [(i * n + k, i * n + n + k, i * n + n + (k + 1) % n, i * n + (k + 1) % n) for i in range(len(pts) - 1) for k in range(n)]
    P = [p for r in rings for p in r]; a, b, d = (P[i] for i in fs[0][:3])
    if (b - a).cross(d - a).dot(a - V(pts[0])) < 0: fs = [tuple(reversed(f)) for f in fs]
    if cap: fs += [tuple(range(n)), tuple(range(len(P) - 1, len(P) - 1 - n, -1))]
    faces(group, tone, P, fs)
# invisible boxes the game uses for walking and bullets. ax: right, up, back
def solid(name, size, c, ax, **more): coll.append((name, size, tuple(c), [tuple(a) for a in ax], more))

# ---------------------------------------------------------------- the two trenches
def line(z, d): return [V((-72 + 24 * i, 0, z + (6 if i % 2 == 0 else -6) * d)) for i in range(7)]
class Seg: pass
def segments(pts, front):
    out = []
    for i in range(len(pts) - 1):
        s = Seg(); a, b = pts[i], pts[i + 1]; s.i, s.t, s.L, s.o = i, (b - a).normalized(), (b - a).length, (a + b) / 2
        n = V((-s.t.z, 0, s.t.x)); s.n = n if n.z * front > 0 else -n; s.a, s.b = a, b; out.append(s)
    for s in out:
        # where the walls of two neighbours meet
        def cut(o, at, s=s):
            if o is None: return lambda v: (at - s.o).dot(s.t)
            def f(v):
                # the lines (at + n v) of both segments
                d = (o.n - s.n) * v; den = s.t.x * o.t.z - s.t.z * o.t.x
                k = (d.x * o.t.z - d.z * o.t.x) / den
                return (at - s.o).dot(s.t) + k
            return f
        s.ua = cut(out[s.i - 1] if s.i else None, s.a); s.ub = cut(out[s.i + 1] if s.i < len(out) - 1 else None, s.b)
        s.P = lambda u, v, y, s=s: s.o + s.t * u + s.n * v + UP * y
    return out
def pieces(s, v, gaps):
    a, b = s.ua(v), s.ub(v); out = [(a, b)]
    for c, h in gaps:
        new = []
        for p, q in out:
            if c + h <= p or c - h >= q: new.append((p, q)); continue
            if c - h - p > .3: new.append((p, c - h))
            if q - c - h > .3: new.append((c + h, q))
        out = new
    return out
RUN, GAP = 11.0, 2.6
def chunk(side, x): return side + str(1 if x < -24 else 2 if x < 24 else 3)
def planks(s, side, v, u0, u1, y0, y1, face):
    q = [s.P(u0 - .1, v + face * .3, y0 - .3), s.P(u1 + .1, v + face * .3, y0 - .3), s.P(u1 + .1, v + face * .3, y1 + .2), s.P(u0 - .1, v + face * .3, y1 + .2)]
    back = (q[1] - q[0]).cross(q[3] - q[0]).dot(s.n) * face > 0
    faces(chunk(side, s.P((u0 + u1) / 2, 0, 0).x), "mudW", q, [(3, 2, 1, 0) if back else (0, 1, 2, 3)])
    # boards on a wall. face: 1 when you look at it from -n
    q = [s.P(u0, v - face * .05, y0 + .04), s.P(u1, v - face * .05, y0 + .04), s.P(u1, v + face * .4, y0 + .04), s.P(u0, v + face * .4, y0 + .04)]
    faces(chunk(side, s.P((u0 + u1) / 2, 0, 0).x), "mudW", q, [(0, 1, 2, 3) if (q[1] - q[0]).cross(q[3] - q[0]).y > 0 else (3, 2, 1, 0)])
    n = max(1, round((u1 - u0) / 6)); rows = max(1, round((y1 - y0) / .88)); h = (y1 - y0) / rows
    for k in range(n):
        a, b = u0 + (u1 - u0) * k / n, u0 + (u1 - u0) * (k + 1) / n; g = chunk(side, s.P((a + b) / 2, 0, 0).x)
        for r in range(rows):
            box(g, rng.choice(("wood", "wood", "woodD", "woodL")), s.P((a + b) / 2, v + face * (.16 + rng.uniform(-.05, .05)), y0 + h * (r + .5)), (s.t, UP, s.n), (b - a + rng.uniform(-.1, .25), h - rng.uniform(.03, .09), .26), .012)
        for u in ((a, b) if k == n - 1 else (a,)):
            box(g, "woodD", s.P(u + (.2 if u == u0 else -.2 if u == u1 else 0), v - face * .16, (y0 + y1) / 2 + .1), (s.t, UP, s.n), (.5, y1 - y0 + .5, .42), .015)
def trench(side, z, front, exits, dug, sniper, ladders):
    segs = segments(line(z, front), -front if False else (-1 if z > 0 else 1))
    for s in segs:
        gapsF = [(0, GAP)] if s.i in exits else []
        gapsB = [(0, 4.2)] if s.i == dug else []
        frame = (s.t, UP, s.n)
        # front wall with sandbags you can look over
        for a, b in pieces(s, W, gapsF):
            planks(s, side, W, a, b, F, TOP, 1)
            solid("Wall", (b - a, TOP - F + 1, 1), s.P((a + b) / 2, W + .5, (TOP + F - 1) / 2), frame)
            hole = s.i == sniper and a < 0 < b
            solid("Bags", (b - a, .72 - TOP, 2.1), s.P((a + b) / 2, W + 1.05, (TOP + .72) / 2), frame)
            for r in range(3):
                k = int((b - a) / 1.9); st = (b - a) / max(k, 1)
                for i in range(k):
                    u = a + st * (i + .5) + (st / 2 if r % 2 and i < k - 1 else 0); g = chunk(side, s.P(u, 0, 0).x)
                    bag(g, s.P(u, W + .55 + .1 * r + rng.uniform(-.06, .06), TOP + .36 + r * .68), s.t, L=st * 1.1)
                    if r == 2: bag(g, s.P(u + st * .4, W + 1.75 + rng.uniform(-.1, .1), .28 + rng.uniform(-.06, .1)), s.t, L=st * 1.12)
        # back wall, a bit higher
        for a, b in pieces(s, -W, gapsB):
            planks(s, side, -W, a, b, F, TOP, -1)
            solid("Wall", (b - a, TOP - F + 1, 1), s.P((a + b) / 2, -W - .5, (TOP + F - 1) / 2), frame)
            solid("Bags", (b - a, 1.4 - TOP, 1.5), s.P((a + b) / 2, -W - .75, (TOP + 1.4) / 2), frame)
            for r in range(4):
                k = int((b - a) / 2.0); st = (b - a) / max(k, 1)
                for i in range(k):
                    u = a + st * (i + .5) + (st / 2 if r % 2 and i < k - 1 else 0)
                    bag(chunk(side, s.P(u, 0, 0).x), s.P(u, -W - .55 - .1 * r + rng.uniform(-.06, .06), TOP + .36 + r * .68), s.t, L=st * 1.1)
        # floor and the walk boards
        mid = -2.3
        a, b = s.ua(0) - 2, s.ub(0) + 2
        solid("Floor", (b - a, 1, 2 * W + .6), s.P((a + b) / 2, 0, F - .5), frame, Mud=True)
        a, b = s.ua(mid), s.ub(mid); n = int((b - a) / .82)
        solid("Boards", (b - a, .3, 2.5), s.P((a + b) / 2, mid, F + .06), frame)
        for v in (mid - .8, mid + .8): box(chunk(side, s.o.x), "woodD", s.P((a + b) / 2, v, F + .06), frame, (b - a + .4, .2, .2))
        for i in range(n):
            if rng.random() < .06: continue
            u = a + (b - a) * (i + .5) / n; box(chunk(side, s.P(u, 0, 0).x), rng.choice(("wood", "woodL", "woodD")), s.P(u, mid + rng.uniform(-.08, .08), F + .2 + rng.uniform(-.02, .03)), frame, (.6, .11, 2.35 + rng.uniform(-.25, .2)), .03)
        # fire step: a wooden platform with one lower step
        # its solid shape is cut in strips, so that it meets in the corners without edges to trip over
        cut = [(c, h + .25) for c, h in gapsF]
        for v0, v1 in ((W - 2.3, W - 1.15), (W - 1.15, W)):
            for a, b in pieces(s, (v0 + v1) / 2, cut): solid("Step", (b - a, S - F, v1 - v0), s.P((a + b) / 2, (v0 + v1) / 2, (S + F) / 2), frame)
        for k in range(5):
            v0 = W - 2.3 - 3.9 * (1 - k / 5); v1 = v0 + .78; h0, h1 = (S - F) * k / 5, (S - F) * (k + 1) / 5
            for a, b in pieces(s, (v0 + v1) / 2, cut):
                if k: solid("StepRamp", (b - a, h0, .78), s.P((a + b) / 2, (v0 + v1) / 2, F + h0 / 2), frame)
                solid("StepRamp", (b - a, h1 - h0, .78), s.P((a + b) / 2, (v0 + v1) / 2, F + (h0 + h1) / 2), (UP.cross(s.n), UP, s.n), Wedge=True)
        for a, b in pieces(s, W - 1.2, [(c, h + .25) for c, h in gapsF]):
            n = max(1, round((b - a) / 5))
            for u, k in ((a, 1), (b, -1)):
                if abs(u) < 4: solid("Crate", (1.0, 2.5, 2.1), s.P(u + k * .5, -.35, F + 1.25), frame, Crate=True)
            for k in range(n):
                c, d = a + (b - a) * k / n, a + (b - a) * (k + 1) / n; g = chunk(side, s.P((c + d) / 2, 0, 0).x); m = (c + d) / 2
                for j in range(3): box(g, rng.choice(("wood", "woodL")), s.P(m, W - .45 - j * .77, S - .09 + rng.uniform(-.02, .02)), frame, (d - c - .04, .2, .72), .006)
                for j in range(3): box(g, rng.choice(("wood", "woodD")), s.P(m, W - 2.25, S - .65 - j * .98), frame, (d - c - .03, .9, .2), .01)
                box(g, "woodL", s.P(m, W - 2.95, (S + F) / 2 - .06), frame, (d - c - .1, .2, 1.3), .01); box(g, "woodD", s.P(m, W - 3.5, (S * .5 + F * 1.5) / 2 - .1), frame, (d - c - .1, 1.45, .18), .01)
            for u, k in ((a, 1), (b, -1)):
                g = chunk(side, s.P(u, 0, 0).x)
                box(g, "woodD", s.P(u + k * .1, W - 1.15, (S + F) / 2 - .1), frame, (.18, S - F - .2, 2.2)); box(g, "woodD", s.P(u + k * .1, W - 2.95, (S * .5 + F * 1.5) / 2 - .1), frame, (.18, (S - F) / 2 - .2, 1.3))
            for k in range(int((b - a) / 5.5)):
                u = a + (b - a) * (k + .5) / int((b - a) / 5.5)
                if not (s.i == sniper and abs(u) < 1.5): spots.append((side, tuple(s.P(u, W - 1.35, S)), tuple(s.t)))
            if s.i == sniper and a < 0 < b: spots.append((side, tuple(s.P(0, W - 1.35, S)), tuple(s.t)))
        if s.i == sniper: sniper_nest(s, side)
        if s.i in exits: exit_ramp(s, side)
        if s.i == dug: dugout(s, side)
        # lanterns on the posts of the back wall
        if s.i % 2 == (0 if z > 0 else 1): lantern(s.P(5.5, -W + .75, TOP - .9), chunk(side, s.P(5.5, 0, 0).x), small=True)
    # both ends are closed with sandbags
    for s, u in ((segs[0], segs[0].ua(0) + 1), (segs[-1], segs[-1].ub(0) - 1)):
        solid("End", (1.4, 9, 2 * W + 2), s.P(u, 0, F + 4.5), (s.t, UP, s.n))
        for r in range(11):
            for i in range(6): bag(chunk(side, s.o.x), s.P(u + rng.uniform(-.1, .1), -W + .95 + i * 1.75 + (.8 if r % 2 else 0), F + .36 + r * .7), s.n)
    for i, u, k in ladders: ladder(segs[i], side, u, k)
    return segs
def lantern(p, g, small=False):
    p = V(p); X, Z = V((1, 0, 0)), V((0, 0, 1)); k = .8 if small else 1
    box(g, "steel", p + UP * .42 * k, (X, UP, Z), (.3 * k, .1, .3 * k)); box(g, "steel", p - UP * .3 * k, (X, UP, Z), (.42 * k, .1, .42 * k)); box(g, "glass", p + UP * .04 * k, (X, UP, Z), (.3 * k, .56 * k, .3 * k))
    for a in (-1, 1):
        for b in (-1, 1): box(g, "steel", p + X * .17 * a * k + Z * .17 * b * k + UP * .04 * k, (X, UP, Z), (.05, .66 * k, .05))
    tube(g, "steel", [p + X * -.15 + UP * .45 * k, p + X * -.12 + UP * .75 * k, p + X * .12 + UP * .75 * k, p + X * .15 + UP * .45 * k], [.025] * 4, 4)
    lights.append((tuple(p), 15 if small else 20, 1.5 if small else 2.4))
def ladder(s, side, u, front):
    # leans on the wall. front: 1 from the fire step, -1 on the back wall from the floor
    g = chunk(side, s.P(u, 0, 0).x); y0, y1, v = (S, 2.2, W) if front > 0 else (F, 2.6, -W)
    lean = 1.0 if front > 0 else 1.9
    a, b = s.P(u, v - front * lean, y0), s.P(u, v + front * .25, y1); d = (b - a).normalized(); L = (b - a).length; n = s.t.cross(d)
    for k in (-.75, .75): box(g, "woodL", (a + b) / 2 + s.t * k, (s.t, d, n), (.2, L, .26))
    for i in range(int(L / 1.05)): box(g, "wood", a + d * (.6 + i * 1.05) - n * .05 * front, (s.t, d, n), (1.75, .2, .14), .02)
    h = 4 if front > 0 else 8; solid("Ladder", (2, h, 2), s.P(u, v - front * 1.0, y0 + h / 2), (s.t, UP, s.n), Truss=True)
def sniper_nest(s, side):
    g = chunk(side, s.P(0, 0, 0).x); fr = (s.t, UP, s.n)
    for k in (-1, 1):
        for r in range(2): bag(g, s.P(k * 2.15, W + .7, 1.06 + r * .66), s.t, 2.0); bag(g, s.P(k * 2.2, W + 1.8, 1.0 + r * .66), s.t, 2.0)
        bag(g, s.P(k * 4.0, W + .8, 1.0), s.t, 2.0)
        solid("Nest", (1.9, 1.2, 2), s.P(k * 2.2, W + 1.1, 1.3), fr)
    box(g, "woodL", s.P(0, W + 1.1, .84), fr, (3.0, .18, 2.2), .01); box(g, "woodD", s.P(0, W + .95, 1.98), fr, (5.6, .32, 2.3), .01)
    for i in range(3):
        bag(g, s.P(-1.9 + i * 1.9, W + .75, 2.5), s.t, 2.1); bag(g, s.P(-1.9 + i * 1.9, W + 1.8, 2.46), s.t, 2.1)
    for i in range(2): bag(g, s.P(-.95 + i * 1.9, W + 1.2, 3.1), s.t, 2.1)
    solid("Nest", (5.8, 1.5, 2.2), s.P(0, W + 1.1, 2.58), fr)
ramps = []
def exit_ramp(s, side):
    g = chunk(side, s.P(0, 0, 0).x); fr = (s.t, UP, s.n); ramps.append((s, side))
    d = (s.n * RUN - UP * F).normalized(); L = hypot(RUN, F); up = s.t.cross(d); up = up if up.y > 0 else -up
    solid("Ramp", (2 * GAP + .6, -F, RUN), s.P(0, W + RUN / 2, F / 2), (UP.cross(s.n), UP, s.n), Wedge=True)
    for i in range(11): box(g, rng.choice(("wood", "woodD", "woodL")), s.P(rng.uniform(-.1, .1), W + RUN * (i + .5) / 11, F * (1 - (i + .5) / 11)) + up * .08, (s.t, up, d), (3.1, .14, .62), .03)
    for k in (-1, 1):
        q = [s.P(k * (GAP + .03), W, F), s.P(k * (GAP + .03), W + RUN + .2, .05), s.P(k * (GAP + .03), W, .1)]
        faces(g, "mudW", q, [(0, 1, 2) if (q[1] - q[0]).cross(q[2] - q[0]).dot(s.t) * k < 0 else (2, 1, 0)])
        solid("RampWall", (.8, -F, RUN - .5), s.P(k * (GAP + .4), W + RUN / 2 + .3, F / 2), fr)
        for i in range(12):
            v = W + .5 + (RUN - 1.5) * (i + .5) / 12; y = F * (1 - (v - W) / RUN); box(g, rng.choice(("wood", "woodD", "woodL")), s.P(k * (GAP + .12), v, (y - .6 + .25) / 2 + rng.uniform(-.1, .12)), fr, (.24, .85 - y, .78), .02)
        for i in range(4): bag(g, s.P(k * (GAP + .75), W + 2.6 + i * 1.9, .34), s.n)
def dugout(s, side):
    g = chunk(side, s.P(0, 0, 0).x); fr = (s.t, UP, s.n); D, H, C = 8.0, 4.0, -.35
    at = lambda u, v, y: s.P(u, -W - v, y)
    solid("Floor", (2 * H + .6, 1, D + 1), at(0, D / 2, F - .5), fr); solid("Wall", (2 * H + 2, C - F + 1, 1), at(0, D + .5, (F + C) / 2), fr)
    for k in (-1, 1): solid("Wall", (1, C - F + 1, D), at(k * (H + .5), D / 2, (F + C) / 2), fr)
    solid("Roof", (2 * H + 2, 1.6, D + 1), at(0, D / 2, C + .8), fr)
    rows = 7; h = (C - F) / rows
    box(g, "mudW", at(0, D + .2, (F + C) / 2), fr, (2 * H + 1, C - F + .6, .2)); box(g, "mudW", at(0, D / 2, C + .25), fr, (2 * H + 1, .2, D))
    for k in (-1, 1): box(g, "mudW", at(k * (H + .2), D / 2 + .2, (F + C) / 2), fr, (.2, C - F + .6, D))
    for r in range(rows):
        y = F + h * (r + .5)
        box(g, rng.choice(("wood", "woodL", "woodD")), at(0, D, y), fr, (2 * H, h - .05, .24), .004)
        for k in (-1, 1): box(g, rng.choice(("wood", "woodL", "woodD")), at(k * H, D / 2, y), fr, (.24, h - .05, D), .004)
    for i in range(9): box(g, rng.choice(("wood", "woodD")), at(-H + .45 + i * .9, D / 2, C + .05), fr, (.86, .2, D), .004)
    for v in (.1, D / 2, D - .4):
        for k in (-1, 1): box(g, "woodD", at(k * (H - .3), v, (F + C) / 2), fr, (.55, C - F, .55))
        box(g, "woodD", at(0, v, C - .3), fr, (2 * H, .5, .5))
    for k in (-1, 1):  # slanted braces
        d = (s.t * -k + UP).normalized(); box(g, "woodD", at(k * (H - 1.0), .1, C - 1.1), (d.cross(s.n), d, s.n), (.3, 1.9, .3))
    box(g, "wood", at(0, -.2, C + .15), fr, (2 * H + 2.2, .7, .5), .004)
    for r in range(3):
        for i in range(6 - r % 2): bag(g, at(-4.7 + i * 1.88 + (.94 if r % 2 else 0), .35 + r * .12, C + .85 + r * .68), s.t, 2.1)
    solid("Bags", (2 * H + 2.4, 2.2, 1.4), at(0, .55, C + 1.5), fr)
    # bench, table with a map, bunk, crates
    box(g, "woodL", at(-.6, D - 1.0, F + 1.6), fr, (4.4, .2, 1.3)); box(g, "wood", at(-.6, D - .35, F + 2.5), fr, (4.4, .7, .14))
    for k in (-2.3, 1.1): box(g, "woodD", at(k, D - 1.0, F + .8), fr, (.25, 1.6, 1.1))
    solid("Bench", (4.5, 1.7, 1.4), at(-.6, D - .9, F + .85), fr)
    for y in (1.5, 4.0):
        box(g, "woodD", at(H - 1.1, D - 3.4, F + y), fr, (1.9, .22, 5.2)); box(g, "cloth", at(H - 1.1, D - 3.4, F + y + .22), fr, (1.7, .28, 5.0)); box(g, "bagL", at(H - 1.1, D - 1.5, F + y + .48), fr, (1.4, .3, .9))
    for v in (-2.5, 2.5): box(g, "woodD", at(H - 2.0, D - 3.4 + v, F + 2.3), fr, (.22, 4.6, .22))
    solid("Bunk", (2, 4.4, 5.3), at(H - 1.0, D - 3.4, F + 2.2), fr)
    for u, v, k in ((-H + 1.1, 3.6, 1.5), (-H + 1.0, 2.2, 1.1), (-H + 1.15, 3.5, 1.1)):
        y = F + k / 2 + (1.5 if v == 3.5 else 0); box(g, "wood", at(u, v, y), fr, (k, k, k), .05); box(g, "woodD", at(u, v, y + k * .32), fr, (k + .08, .14, k + .08), .05)
    solid("Crates", (1.7, 2.6, 3), at(-H + 1.0, 3.0, F + 1.3), fr)
    lantern(at(-.4, D / 2, C - 1.35), g); tube(g, "rope", [at(-.4, D / 2, C - .5), at(-.4, D / 2, C - .6)], [.04, .04], 4)
    return at
A = trench("A", 46, 1, (1, 4), 2, 3, ((3, -6.5, 1), (2, 7.2, -1), (5, -2, 1), (0, 4, 1)))
B = trench("B", -46, -1, (1, 3, 5), 2, 4, ((0, 3, 1), (4, -5, 1)))

# ---------------------------------------------------------------- no man's land
CR = [(-22, 4, 9, 3.6), (20, -7, 8.5, 3.4), (46, 9, 7.5, 3.1), (-50, -8, 8, 3.3), (3, 19, 6, 2.5), (-5, -20, 6.5, 2.7), (64, -11, 6, 2.7), (-66, 12, 5.5, 2.3), (33, 22, 4.5, 1.8), (-38, 23, 5, 2)]
CV = [(-38, 11, 8), (-6, 3, -7), (35, -2, 6), (38, -22, -8), (-32, -19, 7), (57, 2, 80), (10, -24, 5)]
def smooth(a, b, x): x = max(0, min(1, (x - a) / (b - a))); return x * x * (3 - 2 * x)
segsAB = A + B
def near_trench(p): # distance outside the walls
    best = 99
    for s in segsAB:
        d = p - s.o; u, v = d.dot(s.t), d.dot(s.n); u = max(0, abs(u) - s.L / 2 - 1); best = min(best, hypot(u, max(0, abs(v) - W)))
    for s, _ in ramps:
        d = p - s.o; u, v = d.dot(s.t), d.dot(s.n); best = min(best, hypot(max(0, abs(u) - GAP), max(0, v - W - RUN, W - v)))
    return best
def height(x, z):
    p = V((x, 0, z)); h = noise.noise(V((x * .07, z * .07, 3))) * .7 + noise.noise(V((x * .23, z * .23, 9))) * .28 - .3
    flat = smooth(.5, 7, near_trench(p))
    for cx, cz, _ in CV: flat *= smooth(3.5, 8, hypot(x - cx, z - cz))
    h *= flat
    for cx, cz, r, d in CR:
        q = hypot(x - cx, z - cz) * (1 + .1 * noise.noise(V((x * .3, z * .3, cx))))
        if q < r + 6: h += (-d * (1 - (q / r) ** 2) if q < r else 0) + .55 * exp(-((q - r) / 1.3) ** 2)
    # hills close the map, behind the trenches it goes up a little
    h += 9 * smooth(74, 100, abs(x)) + 6 * smooth(62, 84, abs(z))
    for T in (A, B):  # the roof of the dugout
        s = T[2]; d = p - s.o; u, v = d.dot(s.t), -d.dot(s.n) - W
        if v > -.5: h += 1.5 * (1 - smooth(4, 7.5, abs(u))) * (1 - smooth(8, 12, v))
    return h
outline = []
for T in (A, B):
    poly = [s.P(s.ua(W), W, 0) for s in T] + [T[-1].P(T[-1].ub(W), W, 0)] + [T[-1].P(T[-1].ub(-W), -W, 0)] + [s.P(s.ua(-W), -W, 0) for s in reversed(T)]
    outline.append(poly)
rects = [[s.P(-GAP, W, 0), s.P(-GAP, W + RUN, 0), s.P(GAP, W + RUN, 0), s.P(GAP, W, 0)] for s, _ in ramps]
pts, edges = [], []
for poly in outline + rects:
    b = len(pts); pts += [V((p.x, p.z)) for p in poly]; edges += [(b + i, b + (i + 1) % len(poly)) for i in range(len(poly))]
# the ground is cut along lines beside the trenches, so the solid shape of a piece never covers a trench
NEAR = RUN
def limits(s, v): return s.ua(v), s.ub(v)
for T in (A, B):
    for f in (1, -1):
        row = [s.P(s.ua(f * (W + NEAR)), f * (W + NEAR), 0) for s in T] + [T[-1].P(T[-1].ub(f * (W + NEAR)), f * (W + NEAR), 0)]
        wall = [s.P(s.ua(f * W), f * W, 0) for s in T] + [T[-1].P(T[-1].ub(f * W), f * W, 0)]
        for p, q in list(zip(row, row[1:])) + list(zip(row, wall)):
            m = max(1, round((q - p).length / 2.2)); b = len(pts); pts += [V((p.x + (q.x - p.x) * i / m, p.z + (q.z - p.z) * i / m)) for i in range(m + 1)]; edges += [(b + i, b + i + 1) for i in range(m)]
def strip(x, z):
    for j, s in enumerate(segsAB):
        d = V((x, 0, z)) - s.o; u, v = d.dot(s.t), d.dot(s.n)
        if W - .01 < abs(v) < W + NEAR + .01:
            a, b = limits(s, v)
            if a - .01 <= u <= b + .01:
                if any(r is s for r, _ in ramps) and v > 0: return "%d%s" % (j, "L" if u < 0 else "R")
                return "%d%s" % (j, "F" if v > 0 else "B")
def close(x, z):
    for s in segsAB:
        d = V((x, 0, z)) - s.o; u, v = d.dot(s.t), d.dot(s.n)
        if abs(u) < s.L / 2 + 2 and (abs(abs(v) - W) < .7 or abs(abs(v) - W - NEAR) < .5 or (abs(abs(u) - GAP) < .6 and W < v < W + RUN + .6)): return True
    return False
st = 2.3
for i in range(int(212 / st)):
    for j in range(int(176 / st)):
        x, z = -106 + st * (i + .5) + rng.uniform(-.7, .7), -88 + st * (j + .5) + rng.uniform(-.7, .7)
        if not close(x, z): pts.append(V((x, z)))
for cx, cz, r, _ in CR:
    for k in range(18): a = k * pi / 9; pts.append(V((cx + cos(a) * r, cz + sin(a) * r)))
vs, _, tris, *_ = delaunay_2d_cdt(pts, edges, [], 0, 1e-4)
def inside(poly, x, z):
    c = False; n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[(i + 1) % n]
        if (a.z > z) != (b.z > z) and x < (b.x - a.x) * (z - a.z) / (b.z - a.z) + a.x: c = not c
    return c
index = {}
def put(group, tone, key, p):
    l = mesh.setdefault((group, tone), ([], [])); k = (group, tone, key)
    if k not in index: index[k] = len(l[0]); l[0].append(tuple(p))
    return index[k]
for t in tris:
    c = sum((vs[i] for i in t), V((0, 0))) / 3
    kind = "floor" if any(inside(p, c.x, c.y) for p in outline) else "ground"; ramp = None
    for (s, side), q in zip(ramps, rects):
        if inside(q, c.x, c.y): kind, ramp = "ramp", s
    P = []
    for i in t:
        x, z = vs[i]
        if kind == "floor": y = F + .03 + noise.noise(V((x * .5, z * .5, 1))) * .14
        elif kind == "ramp": y = F * (1 - max(0, min(1, ((V((x, 0, z)) - ramp.o).dot(ramp.n) - W) / RUN)))
        else: y = height(x, z)
        P.append((x, y, z))
    a, b, d = (V(p) for p in P); order = (0, 1, 2) if (b - a).cross(d - a).y > 0 else (0, 2, 1)
    if kind == "ground": g, tone = "G" + (strip(c.x, c.y) or "%dx%d" % (int((c.x + 106) / 17.7), int((c.y + 88) / 17.6)) if abs(c.x) < 82 and abs(c.y) < 68 else "out%d%d" % (c.x > 0, c.y > 0)), "mud"
    else: g, tone = chunk("A" if c.y > 0 else "B", c.x), "mudW"
    mesh.setdefault((g, tone), ([], []))[1].append(tuple(put(g, tone, (kind, t[i]), P[i]) for i in order))
for s in (A[2], B[2]):  # mud floor of the dugouts
    faces(chunk("A" if s in A else "B", s.o.x), "mudW", [s.P(u, v, F + .07) for u, v in ((-4.2, -W + .4), (4.2, -W + .4), (4.2, -W - 8.2), (-4.2, -W - 8.2))], [(0, 1, 2, 3) if s.t.cross(-s.n).y < 0 else (3, 2, 1, 0)])
for cx, cz, r, d in CR:
    lv = -d * .52; water.append((cx, lv, cz, r * sqrt(max(.05, 1 + lv / d)) + .5))
for s in A + B:   # puddles beside the boards
    for k in range(4):
        u, v = rng.uniform(-10, 10), rng.choice((-4.0, -3.6, .1, -.4)); p = s.P(u, v, F + .08); water.append((p.x, p.y, p.z, rng.uniform(.8, 1.5)))

# sandbag walls to hide behind
for cx, cz, yaw in CV:
    a = yaw * pi / 180; t = V((cos(a), 0, -sin(a))); n = V((sin(a), 0, cos(a))); c = V((cx, 0, cz)); solid("Cover", (7, 4, 2), c + UP * 2, (t, UP, n), Cover=True)
    for r in range(6):
        for i in range(4 - r % 2 if r < 5 else 3): bag("N", c + t * (-2.7 + i * 1.8 + (.9 if r % 2 or r == 5 else 0)) + n * rng.uniform(-.08, .08) + UP * (.34 + r * .68), t, 2.05, D=1.9 - r * .07)
    for i in range(3): bag("N", c + t * rng.uniform(-4.4, 4.4) + n * rng.choice((-1.6, 1.6)) + UP * .25, (rng.uniform(-1, 1), 0, rng.uniform(-1, 1)), 1.9)
# barbed wire in front of both trenches, with openings at the ramps
def wire(s, v):
    for a, b in pieces(s, v, [(0, 5)] if any(r is s for r, _ in ramps) else [(rng.uniform(-6, 6), 1.6)] if s.i % 3 == 1 else []):
        n = max(1, round((b - a) / 6)); solid("Wire", (b - a, 3, 2.6), s.P((a + b) / 2, v, 1.3), (s.t, UP, s.n), Wire=True)
        for k in range(n + 1):
            u = a + (b - a) * k / n; p = s.P(u, v, 0); y = height(p.x, p.z)
            for d in (-1, 1): tube("N", "woodD", [p + s.n * d * 1.0 + UP * (y - .4), p - s.n * d * .45 + UP * (y + 2.9)], [.12, .09], 5)
        m = n * 22
        def W3(q, r, ph, yy): u = a + (b - a) * q; p = s.P(u, v, 0); return p + s.n * cos(ph) * r + UP * (height(p.x, p.z) + yy + sin(ph) * r)
        coil = [W3(i / m, 1.05 + .15 * sin(i * .7), i * 2 * pi / 8, 1.25) for i in range(m + 1)]
        tube("N", "rust", coil, [.035] * (m + 1), 3, False)
        for off in (.6, -.5): tube("N", "rust", [W3(i / (n * 3), abs(off), 0 if off > 0 else pi, 1.9 - .25 * (i % 3 > 0)) for i in range(n * 3 + 1)], [.032] * (n * 3 + 1), 3, False)
        for i in range(0, m, 3): p = coil[i]; q = V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized() * .16; r = q.cross(V((.3, .9, .2))).normalized() * .035; faces("N", "rust", [p - q + r, p - q - r, p + q], [(0, 1, 2), (2, 1, 0)])
for s in A: wire(s, W + 15.5)
for s in B: wire(s, W + 15.5)
for s in A:
    if s.i != 3: wire(s, -W - 4.2)
# dead trees
TR = [(-58, 4, 11), (-30, -8, 13), (-12, 14, 9), (12, 10, 12), (30, 8, 10), (52, -4, 13), (-44, 16, 8), (26, -20, 11), (-16, -14, 10), (68, 8, 12), (-70, -14, 12), (-60, 66, 13), (-20, 68, 11), (34, 66, 14), (70, 64, 10), (-50, -68, 12), (4, -68, 14), (48, -66, 11)]
for x, z, h in TR:
    y = height(x, z); b = V((rng.uniform(-.14, .14), 1, rng.uniform(-.14, .14))); k = [V((x, y - .8, z)) + b * (h * q) + V((sin(q * 5 + x) * .35 * q, 0, cos(q * 4 + z) * .35 * q)) for q in (0, .12, .35, .6, .85, 1)]
    tube("N", "tree", k, [.95, .66, .55, .44, .33, .2], 7)
    for d in range(3): a = rng.uniform(0, 6.3); tube("N", "tree", [k[5] - UP * .5, k[5] + V((cos(a) * .25, rng.uniform(.5, 1.4), sin(a) * .25))], [.2, .03], 4)
    for d in range(rng.randint(3, 5)):
        q = rng.uniform(.4, .92); a = rng.uniform(0, 6.3); o = k[0] + (k[5] - k[0]) * q; L = rng.uniform(1.4, 3.4); e = o + V((cos(a) * L, L * rng.uniform(.3, .9), sin(a) * L)); m = (o + e) / 2 + UP * -.2
        tube("N", "tree", [o, m, e], [.2, .13, .04], 5)
        if rng.random() < .6: tube("N", "tree", [m, m + V((cos(a + .9) * L * .4, L * .4, sin(a + .9) * L * .4))], [.09, .025], 4)
    solid("Tree", (1.3, h, 1.3), (x, y + h / 2, z), ((1, 0, 0), UP, (0, 0, 1)))
# broken planks, posts and shells in the mud
for i in range(70):
    x, z = rng.uniform(-70, 70), rng.uniform(-24, 24); y = height(x, z); d = V((rng.uniform(-1, 1), rng.uniform(-.25, .5), rng.uniform(-1, 1))).normalized(); n = d.cross(UP).normalized(); u = n.cross(d)
    if i % 5 == 0: tube("N", "woodD", [V((x, y - .5, z)), V((x + rng.uniform(-.5, .5), y + rng.uniform(1.2, 3), z + rng.uniform(-.5, .5)))], [.17, .12], 5)
    elif i % 5 == 1: tube("N", "rust", [V((x, y + .1, z)), V((x, y + .1, z)) + d * .9], [.17, .15], 7)
    else: box("N", rng.choice(("wood", "woodD")), (x, y + .12, z), (d, u, n), (rng.uniform(1.5, 4), .16, .6))
# lumps of mud
for i in range(160):
    if i < 90: x, z = rng.uniform(-72, 72), rng.uniform(-27, 27); y = height(x, z); g = "N"
    else: s = rng.choice(segsAB); v = rng.choice((-W + .35, -W + .35, -.2)); p = s.P(rng.uniform(-11, 11), v, F); x, y, z = p; g = chunk("A" if s in A else "B", x)
    r = rng.uniform(.18, .5); tube(g, "mudW", [V((x - r, y - .05, z)), V((x - r * .4, y + r * .35, z + .1)), V((x + r * .5, y + r * .3, z)), V((x + r, y - .05, z))], [r * .3, r * .8, r * .7, r * .2], 6)
for i in (0, 2, 4): s = B[i]; starts.append(tuple(s.P(4, -2.3, F + .2)))
for x in (-79, 79): solid("Edge", (2, 40, 140), (x, 12, 0), ((1, 0, 0), UP, (0, 0, 1)), Edge=True)
for z in (-65, 65): solid("Edge", (160, 40, 2), (0, 12, z), ((1, 0, 0), UP, (0, 0, 1)), Edge=True)
SPAWN = A[2].P(3, -2.3, F + .2); SPAWN_LOOK = A[2].t

KEEP = globals().get("PART")
for (group, tone), (vv, fs) in mesh.items():
    if KEEP and group not in KEEP: continue
    if not fs: continue
    me = bpy.data.meshes.new("m"); me.from_pydata([(-p[0], p[2], p[1]) for p in vv], [], fs); me.validate(); me.update()
    if group[0] == "G":
        # the same light on both sides of a cut
        e = .4; me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.normals_split_custom_set_from_vertices([V(((height(p[0] + e, p[2]) - height(p[0] - e, p[2])) / (2 * e), -(height(p[0], p[2] + e) - height(p[0], p[2] - e)) / (2 * e), 1)).normalized() for p in vv])
    elif tone in SMOOTH: me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    name = "%s_%s_%d_%d_%d" % (group, tone, *TONES[tone]); me.name = name
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, me))
