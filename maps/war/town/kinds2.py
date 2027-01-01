# the buildings of Port Ashford (harbour), Grauwald (forest) and Steinfels (mountain)
TONES.update({"white": (186, 184, 174), "redp": (132, 54, 44), "blueP": (58, 84, 104), "rope": (122, 104, 76)})
def ladder(x, z, y0, y1, side=1):
    solid("Ladder", (2, y1 - y0, 2), (x, (y0 + y1) / 2, z), Truss=True)
    for s in (-1, 1): box("wood", (x + s * .9, (y0 + y1) / 2, z + .7 * side), (.25, y1 - y0, .3))
    for k in range(int((y1 - y0) / 1.2)): box("woodL", (x, y0 + .8 + k * 1.2, z + .7 * side), (1.9, .2, .2))
def post(p, o, f=9): cur.setdefault("posts", []).append((tuple(p), tuple(o), f))
brickhouse("HouseD", "stone", "cloth", "slate"); brickhouse("HouseE", "white", "blueP", "roof")
# ---- harbour
kind("Warehouse"); w, d = 30, 44
both("stoneD", "Base", (0, -2.3, 0), (w + .7, 5.5, d + .7)); box("stoneD", (0, .42, 0), (w - 1, .2, d - 1))
for p, q, hs in (((-15, 21.5), (15, 21.5), [(15, 11, .5, 12)]), ((14.5, 21), (14.5, -21), [(8, 4, 11.5, 16), (21, 4, 11.5, 16), (34, 4, 11.5, 16)]), ((15, -21.5), (-15, -21.5), [(15, 11, .5, 12)]), ((-14.5, -21), (-14.5, 21), [(8, 4, 11.5, 16), (21, 4, 11.5, 16), (34, 4, 11.5, 16)])):
    f = wall("brickD", p, q, .5, 17, hs)
    for m, ww, s, h in hs:
        if s > 1: window(f, m, ww, s, h, None, None)
        else: box("stone", f[0] + f[1] * m + UP * 12.5 + f[2] * .1, (ww + 2, 1, 1.3), (f[1], UP, f[2]))
    if f[3] > 35:
        for u in (.5, 14.5, 27.5, 41.5): box("brick", f[0] + f[1] * u + UP * 8.7 + f[2] * .5, (1.8, 16.4, .7), (f[1], UP, f[2]))
for s in (-1, 1):
    for e in (-1, 1): box("green", (s * 9.4, 6, e * 22.3), (7.8, 11, .3)); box("woodD", (s * 9.4, 6, e * 22.5), (7.8, .6, .2))
roof("slate", -15, 15, -22, 22, 17, 9, "z", gable="brickD", rafters=True)
floor(10, -14, 14, -21, -8, hole=(9, 13, -19.5, -15.5), beams="x"); ladder(11, -17.8, .5, 12)
for a in ((-9, 3, .5), (-9, 6, .5), (-6.2, 4.4, .5), (-9, 4.5, 3.2), (8, -4, .5), (9, 10, .5), (11, 7.5, .5), (-4, -14, 10.1), (-7, -12, 10.1)): crate(a[0], a[1], a[2], 2.7, rng.uniform(-.2, .2))
for a in ((-11, 14), (-9, 15.5), (11, 15), (3, 8)): barrel(a[0], a[1], .5)
for x, z, o in ((8, -12, 1), (8, -12, -1)): pass
lantern((0, 13, 4), 26, .8); lantern((0, 13, -14), 24, .7)
for s in (-1, 1): post((s * 12.2, 10, -13), (s, 0, 0), 1)
kind("Quay")   # 24 x 24, the top is y = 0
both("stone", "Quay", (0, -8, 0), (24, 16, 24)); 
for i in range(4): box("stoneD", (-9 + i * 6, .05, 0), (.25, .14, 24)); box("stoneD", (0, .05, -9 + i * 6), (24, .14, .25))
box("stoneD", (0, .2, 11.4), (24, .6, 1.3)); [both("iron", "Bollard", (x, .9, 10), (1, 1.8, 1)) for x in (-7, 7)]
kind("Pier")   # 12 wide, 24 long
for i in range(16): box(rng.choice(("wood", "wood", "woodL")), (0, -.2, -11.3 + i * 1.5), (12, .4, 1.4), None, .004)
solid("Pier", (12, 1, 24), (0, -.5, 0))
for x in (-5.4, 5.4): box("woodD", (x, -.8, 0), (.7, .9, 24)); [tube("woodD", [(x, -16, z), (x, 1.6, z)], [.6, .55], 7) for z in (-9, 0, 9)]
kind("Boat")   # a fishing boat, the water is y = 0
H = [(-13, .3, 3.2), (-9, 2.9, 2.5), (-3, 3.9, 2.0), (4, 3.9, 2.0), (10, 3.1, 2.3), (12.5, 2.3, 2.6)]
for (z0, w0, y0), (z1, w1, y1) in zip(H, H[1:]):
    for s in (-1, 1):
        for lo, hi, t, k0, k1 in ((-1.8, .6, "redp", .55, .9), (.6, 1, "blueP", .9, 1)):
            A = [V((s * w0 * k0, -1.8 if lo < 0 else .4, z0)), V((s * w1 * k0, -1.8 if lo < 0 else .4, z1)), V((s * w1 * k1, .4 if lo < 0 else y1, z1)), V((s * w0 * k1, .4 if lo < 0 else y0, z0))]
            n = (A[1] - A[0]).cross(A[3] - A[0]).normalized(); prism(t, A, n, .3)
    box("wood", (0, .9, (z0 + z1) / 2), ((w0 + w1) * .92, .25, z1 - z0)); solid("Boat", ((w0 + w1), 2.6, z1 - z0), (0, -.3, (z0 + z1) / 2))
    for s in (-1, 1): box("white", (s * (w0 + w1) / 2, (y0 + y1) / 2 + .1, (z0 + z1) / 2), (.5, .3, hypot(z1 - z0, w1 - w0) + .1), (X if w0 == w1 else V((z1 - z0, 0, -s * (w1 - w0))).normalized(), UP, Z if w0 == w1 else V((s * (w1 - w0), 0, z1 - z0)).normalized()))
box("blueP", (0, 2.2, 12.5), (4.6, 2.8, .4)); both("white", "Cabin", (0, 4, 5.5), (5, 6, 5)); box("blueP", (0, 7.2, 5.5), (5.8, .4, 6)); box("pane", (0, 5.2, 2.95), (3.8, 1.8, .1)); [box("pane", (s * 2.55, 5.2, 5.5), (.1, 1.8, 3)) for s in (-1, 1)]
tube("woodD", [(0, .9, -3.5), (0, 19, -3.5)], [.35, .2], 7); solid("Mast", (.7, 18, .7), (0, 10, -3.5)); box("woodD", (0, 6, .6), (.3, .3, 8), (X, Matrix.Rotation(-.25, 3, X) @ UP, Matrix.Rotation(-.25, 3, X) @ Z)); tube("clothL", [(0, 6.3, -3), (0, 6.9, 0), (0, 7.3, 4)], [.4, .6, .3], 6)
crate(1.6, -6.6, 1, 1.7, .2); barrel(-1.8, -7, 1, .8, 2.2)
kind("RowBoat")
for s in (-1, 1): box("wood", (s * 1.5, .5, .6), (.2, 1.6, 6), None); box("wood", (s * .8, .6, -3.4), (.2, 1.5, 2.6), (Matrix.Rotation(-s * .55, 3, UP) @ X, UP, Matrix.Rotation(-s * .55, 3, UP) @ Z))
box("woodD", (0, -.2, .2), (3, .2, 6.8)); box("wood", (0, .5, 3.6), (3.1, 1.6, .2)); [box("woodL", (0, .8, z), (3, .15, .8)) for z in (-1, 1.6)]; solid("Boat", (3.2, 1.4, 8), (0, .3, 0))
kind("Crane"); both("stoneD", "Crane", (0, .8, 0), (8, 1.8, 8)); both("green", "Crane", (0, 6, 0), (5, 8.6, 5)); box("slate", (0, 10.6, 0), (6, .6, 6)); [box("pane", (s * 2.55, 7, 0), (.1, 2.4, 3)) for s in (-1, 1)]
q = Matrix.Rotation(-.75, 3, X)
for s in (-1, 1): box("iron", (s * 1, 17, 8.2), (.4, .5, 24), (X, q.transposed() @ UP if False else Matrix.Rotation(-.75, 3, X) @ UP, Matrix.Rotation(-.75, 3, X) @ Z))
for i in range(9): box("iron", V((0, 17, 8.2)) + (q @ Z) * (-10 + i * 2.5), (2.2, .3, .3), (X, q @ UP, q @ Z))
e = V((0, 17, 8.2)) + (q @ Z) * 12; box("iron", e - UP * 6, (.12, 12, .12)); box("iron", e - UP * 12, (.8, 1, .5)); solid("Jib", (2.4, 1, 24), (0, 17, 8.2), (X, q @ UP, q @ Z)); crate(e.x, e.z, e.y - 15.6, 2.8, .3)
kind("NetRack"); [box("woodD", (x, 3, 0), (.35, 7, .35)) for x in (-5, 0, 5)]; box("woodD", (0, 6.2, 0), (10.6, .3, .3)); [box("rope", (-4.6 + i * .8, 3.9, .1 * (i % 2)), (.08, 4.6, .08)) for i in range(12)]; [box("rope", (0, 1.8 + i * .8, .05), (9.4, .08, .08)) for i in range(6)]; solid("Net", (10.6, 6, .5), (0, 3, 0), Wire=True)
kind("Lighthouse"); R = lambda y: 9 - 4.2 * y / 52
both("stoneD", "Base", (0, -3.3, 0), (21, 7.5, 21)); ringN = 10
for k in range(ringN):
    a = 2 * pi * k / ringN; n = V((sin(a), 0, cos(a))); s = V((cos(a), 0, -sin(a)))
    for i, (y0, y1) in enumerate(((.5, 10.5), (10.5, 21), (21, 32), (32, 42), (42, 51))):
        r0, r1 = R(y0) * cos(pi / ringN), R(y1) * cos(pi / ringN); h0, h1 = R(y0) * sin(pi / ringN), R(y1) * sin(pi / ringN); t = "redp" if i % 2 else "white"
        P = lambda u, y: n * ((r0 + (r1 - r0) * (y - y0) / (y1 - y0)) - .5) + s * (u * (h0 + (h1 - h0) * (y - y0) / (y1 - y0))) + UP * y
        def panel(u0, u1, ya, yb): prism(t, [P(u0, ya), P(u1, ya), P(u1, yb), P(u0, yb)], n, 1); up = (P(0, yb) - P(0, ya)).normalized(); solid("Wall", ((P(u1, ya) - P(u0, ya)).length, yb - ya + .2, 1), (P(u0, ya) + P(u1, ya) + P(u1, yb) + P(u0, yb)) / 4, (s, up, s.cross(up)))
        if k == 0 and i == 0: panel(-1, -.8, y0, y1); panel(.8, 1, y0, y1); panel(-.8, .8, 8.2, y1)
        elif k in (2, 7) and i in (1, 2, 3): m = (y0 + y1) / 2; panel(-1, -.45, y0, y1); panel(.45, 1, y0, y1); panel(-.45, .45, y0, m - 1.5); panel(-.45, .45, m + 1.5, y1)
        else: panel(-1, 1, y0, y1)
both("stoneD", "Steps", (0, -.2, 9.4), (6, .8, 2.4)); both("stoneD", "Steps", (0, -.7, 10.6), (7, .8, 3))
for y, hole in ((18, (1.6, 5.2, -3.6, 0)), (34, (-4.9, -1.3, -3.6, 0))): r = R(y) - 1.7; floor(y, -r, r, -r * .8, r * .8, hole=hole, beams=None)
floor(51.5, -8.2, 8.2, -8.2, 8.2, hole=(.6, 4.2, -5.6, -2), beams=None, tone="woodD"); tube("iron", [(0, 51, 0), (0, 51.6, 0)], [9.3, 9.3], 10, False)
ladder(3.4, -2.6, .5, 20.5); ladder(-3.1, -2.4, 18, 36.5); ladder(2.4, -3.6, 34, 54)
for s in (-1, 1):
    for y in (52.6, 54): box("iron", (s * 8.1, y, 0), (.16, .16, 16.4)); box("iron", (0, y, s * 8.1), (16.4, .16, .16))
    for t in range(-4, 5): box("iron", (s * 8.1, 52.8, t * 2), (.16, 2.6, .16)); box("iron", (t * 2, 52.8, s * 8.1), (.16, 2.6, .16))
    solid("Rail", (.3, 2.6, 16.4), (s * 8.1, 52.8, 0), Wire=True); solid("Rail", (16.4, 2.6, .3), (0, 52.8, s * 8.1), Wire=True)
tube("iron", [(0, 51.5, 1), (0, 54, 1)], [2.5, 2.5], 8); tube("glow", [(0, 54.2, 1), (0, 57.5, 1)], [1.4, 1.4], 8); [box("iron", (2.3 * cos(k * pi / 4), 56.5, 1 + 2.3 * sin(k * pi / 4)), (.2, 5.4, .2)) for k in range(8)]; tube("redp", [(0, 59, 1), (0, 59.4, 1), (0, 62.5, 1)], [3.6, 3.5, .2], 10); solid("Lamp", (4, 8, 4), (0, 55.5, 1)); light((0, 56, 1), 50, 2)
for o, p in (((0, 0, 1), (0, 51.5, 6.2)), ((0, 0, -1), (0, 51.5, -6.6)), ((1, 0, 0), (6.4, 51.5, 1)), ((-1, 0, 0), (-6.4, 51.5, 0))): post(p, o)
# ---- forest
kind("Sawmill"); w, d = 26, 40
both("stoneD", "Base", (0, -2.3, 0), (w + .6, 5.4, d + .6)); box("wood", (0, .42, 0), (w - .6, .2, d - .6))
for x in (-12, 0, 12):
    for z in (-19, -6.5, 6.5, 19):
        if x or abs(z) > 10: both("woodD", "Post", (x, 7, z), (1, 13, 1))
for s in (-1, 1): box("woodD", (s * 12, 13.2, 0), (.9, 1, 40)); box("woodD", (0, 13.2, s * 19), (25, 1, .9))
for i in range(23): box(rng.choice(("wood", "woodD", "woodL")), (-12.6, 7 + rng.uniform(-.2, .2), -18.7 + i * 1.7), (.3, 13, 1.6))
solid("Wall", (.5, 13, 39), (-12.6, 7, 0))
for i in range(11): box(rng.choice(("wood", "woodD", "woodL")), (-11.5 + i * 2.3, 7, -19.6), (2.2, 13, .3))
solid("Wall", (25, 13, .5), (0, 7, -19.6)); solid("LowWall", (.5, 3.6, 12), (12.6, 2.3, 12), Cover=True)
for i in range(3): box("wood", (12.6, 1.2 + i * 1.3, 12), (.3, 1.1, 12.6))
roof("woodD", -13, 13, -20, 20, 13.7, 9, "z", over=2, gable="wood", gt=.5, rafters=True, ridge="woodD")
both("woodL", "Bench", (1, 2.6, 0), (4, .5, 24)); [box("woodD", (1 + s * 1.5, 1.5, z), (.5, 2.2, .5)) for s in (-1, 1) for z in (-10, 0, 10)]; tube("iron", [(1, 3.6, 2), (1.2, 3.6, 2)], [3.2, 3.2], 16); tube("wood", [(1, 4.1, -11), (1, 4.1, -1.6)], [1.2, 1.1], 9); solid("Log", (2.2, 2.2, 9), (1, 4, -6))
for i in range(6): box("woodL", (-8, .8 + i * .5, 6 + rng.uniform(-.3, .3)), (4, .35, 11))
solid("Planks", (4, 3, 11), (-8, 2, 6), Cover=True); crate(-8, -13, .5); lantern((0, 11, 8), 24, .8); lantern((0, 11, -10), 22, .7); post((11, .5, 12), (1, 0, 0), 0); post((11, .5, 9), (1, 0, 0), 0)
kind("LogPile")
for r, n in ((0, 4), (1, 3), (2, 2)):
    for i in range(n): x = (i - (n - 1) / 2) * 2.3; y = 1.1 + r * 2; e = rng.uniform(-.5, .5); tube("wood", [(x, y, -7 + e), (x, y, 7 + e)], [1.15, 1.05], 9); [tube("hay", [(x, y, s * 7 + e - .03), (x, y, s * 7 + e + .03)], [.95, .95], 9) for s in (-1, 1)]
solid("Logs", (9, 2.2, 14), (0, 1.1, 0)); solid("Logs", (6, 2.4, 14), (0, 3.2, 0), Cover=True); [box("woodD", (s * 4.9, 1.6, z), (.5, 4, .5)) for s in (-1, 1) for z in (-4, 4)]
kind("WatchTower"); TY = 34
for sx in (-1, 1):
    for sz in (-1, 1): tube("woodD", [(sx * 6.5, -2, sz * 6.5), (sx * 5, TY + 9, sz * 5)], [.7, .55], 7); solid("Leg", (1.2, TY, 1.2), (sx * 5.8, TY / 2, sz * 5.8))
for i in range(4):
    y0, y1 = 1 + i * 8, 9 + i * 8
    for n, s in ((Z, X), (X, Z)):
        for k in (-1, 1):
            r0, r1 = 6.5 - 1.5 * y0 / TY, 6.5 - 1.5 * y1 / TY; A, B = s * -r0 + n * k * r0 + UP * y0, s * r1 + n * k * r1 + UP * y1; dd = (B - A).normalized(); box("wood", (A + B) / 2, ((B - A).length, .5, .3), (dd, n.cross(dd), n)); box("wood", n * k * r1 + UP * y1, (2 * r1, .5, .4), (s, UP, n))
floor(TY, -7, 7, -7, 7, hole=(-1.9, 1.9, -5.8, -2.2), beams="x"); ladder(0, -4.2, 0, TY + 2.6)
for s in (-1, 1):
    for y in (TY + 1.1, TY + 2.2, TY + 3): box("wood", (s * 6.9, y, 0), (.3, .7, 14)); box("wood", (0, y, s * 6.9), (14, .7, .3))
    solid("Rail", (.4, 3.3, 14), (s * 6.9, TY + 1.7, 0)); solid("Rail", (14, 3.3, .4), (0, TY + 1.7, s * 6.9))
roof("woodD", -6, 6, -6, 6, TY + 9, 4, "x", over=2, rows=4, gable=None, ridge="woodD"); lantern((0, TY + 8, 2), 20, .7)
for o in ((0, 0, 1), (0, 0, -1), (1, 0, 0), (-1, 0, 0)): post((o[0] * 5, TY, o[2] * 5.4), o)
# ---- mountain
def merlons(x0, x1, z, y, along="x", out=1):
    n = max(1, round((x1 - x0) / 4.4))
    for i in range(n): u = x0 + (x1 - x0) * (i + .5) / n; c = (u, y + 2, z) if along == "x" else (z, y + 2, u); sz = (2.4, 4, 1.4) if along == "x" else (1.4, 4, 2.4); both("stone", "Merlon", c, sz)
    c = ((x0 + x1) / 2, y + .8, z) if along == "x" else (z, y + .8, (x0 + x1) / 2); both("stone", "Merlon", c, (x1 - x0, 1.6, 1.2) if along == "x" else (1.2, 1.6, x1 - x0))
kind("Keep"); K = 15
both("stoneD", "Base", (0, -3.3, 0), (34, 7.5, 34)); box("stoneD", (0, .42, 0), (28, .2, 28))
slit = lambda y: [(7, 1.6, y, y + 5), (15, 1.6, y, y + 5), (23, 1.6, y, y + 5)]
for y0, y1, hs in ((.5, 16, {0: [(15, 7, .5, 10.5)]}), (16, 31, {k: slit(20) for k in range(4)}), (31, 46, {k: slit(35) for k in range(4)})):
    for i, (p, q) in enumerate((((-K, K - 1), (K, K - 1)), ((K - 1, K - 2), (K - 1, -K + 2)), ((K, -K + 1), (-K, -K + 1)), ((-K + 1, -K + 2), (-K + 1, K - 2)))): wall("stone", p, q, y0, y1, [(m - (2 if i % 2 else 0), a, b, c) for m, a, b, c in hs.get(i, [])], t=2)
for sx in (-1, 1):
    for sz in (-1, 1): both("stoneD", "Corner", (sx * 15.2, 24, sz * 15.2), (5, 52, 5)); merlons(-3, 3, sz * 17.2, 50, "x") if False else both("stone", "Merlon", (sx * 15.2, 51, sz * 15.2), (5.8, 2, 5.8))
for y in (16, 31, 46): [box("stoneD", (0, y, s * 15.1), (26, .9, .7)) for s in (-1, 1)]; [box("stoneD", (s * 15.1, y, 0), (.7, .9, 26)) for s in (-1, 1)]
floor(16, -13, 13, -13, 13, hole=(7, 11, -12, -8), beams="x"); floor(31, -13, 13, -13, 13, hole=(-11, -7, -12, -8), beams="x"); floor(46, -14, 14, -14, 14, hole=(7, 11, -12, -8), beams="x", tone="stoneD")
ladder(9, -10.4, .5, 18.5); ladder(-9, -10.4, 16, 33.5); ladder(9, -10.4, 31, 48.5)
for s in (-1, 1): merlons(-12.5, 12.5, s * 14.3, 46, "x"); merlons(-12.5, 12.5, s * 14.3, 46, "z")
both("stoneD", "Steps", (0, -.3, 16.6), (9, 1, 3.4)); [box("stoneD", (s * 4.2, 5.6, 15.2), (1.4, 10.6, 1)) for s in (-1, 1)]; box("stoneD", (0, 11.2, 15.2), (10, 1.6, 1)); box("cloth", (0, 23, 15.4), (5, 12, .15)); box("gold", (0, 23, 15.5), (2, 2, .1), (Matrix.Rotation(pi / 4, 3, Z) @ X, Matrix.Rotation(pi / 4, 3, Z) @ UP, Z))
table(-4, 2, 9, 3.4); [chair(x, 4.6, pi) for x in (-7, -4, -1)]; shelf(12, 3, along="z", w=7); crate(-10, -5, .5); barrel(-10.5, 9, .5); barrel(-8.4, 10, .5); bed(-9, 4, 16); bed(-4, 4, 16); crate(9, 8, 16); table(3, 0, 5, 3, 31)
for p in ((0, 12, 4), (0, 27, 4), (0, 42, 4)): lantern(p, 26, .8)
for o in ((0, 0, 1), (0, 0, -1), (1, 0, 0), (-1, 0, 0)):
    for u in (-4.2, 4.2): post((o[0] * 12 + o[2] * u, 46, o[2] * 12 + o[0] * u), o)
post((8, 16, 11.4), (0, 0, 1), 1); post((-8, 16, 11.4), (0, 0, 1), 1); post((11.4, 16, 0), (1, 0, 0), 1); post((-11.4, 16, 0), (-1, 0, 0), 1)
kind("CWall")  # castle wall, 16 long, you can walk on it
both("stone", "CWall", (0, 4, 0), (16, 14, 5)); box("stoneD", (0, -2, 0), (16.1, 4, 6)); box("stoneD", (0, 11.1, 0), (16, .5, 5.4)); merlons(-8, 8, 2.1, 11.2, "x")
kind("CWallB")  # shot to pieces: you can climb through
for i, h in enumerate((11, 8.5, 4, 1.6, 2.4, 6, 9.5, 11)): both("stone", "CWall", (-7 + i * 2, (h - 3) / 2, 0), (2, h + 3, 5)); box("stoneD", (-7 + i * 2 + .2, h + .3, rng.uniform(-1, 1)), (1.6, .8, 3), None, .2)
rubble(0, 4, 5, 46, "stone", 2.2, -.2); rubble(0, -4, 4, 26, "stone", 1.6, -.2)
kind("Gate")
for s in (-1, 1): both("stone", "GateTower", (s * 12, 9, 0), (9, 24, 10)); box("stoneD", (s * 12, 21.3, 0), (9.8, .8, 10.8)); merlons(s * 12 - 4, s * 12 + 4, 4.4, 21.6, "x"); merlons(s * 12 - 4, s * 12 + 4, -4.4, 21.6, "x"); box("pane", (s * 12, 12, 5.05), (1.2, 4, .1)); lantern((s * 8, 8, 5.6), 20, 1)
both("stone", "GateTop", (0, 16.5, 0), (15, 5, 7)); box("stoneD", (0, 13.8, 3.6), (15, .8, .6)); merlons(-7.5, 7.5, 2.8, 19, "x"); [box("iron", (-6 + i * 1.5, 12.6, 0), (.3, 3.4, .3)) for i in range(9)]; box("cloth", (0, 16.4, 3.6), (4, 4.4, .15))
kind("LogRoad")
for i in range(8): tube("wood" if i % 3 else "woodD", [(-7, -.35, -3.5 + i), (7, -.35, -3.5 + i)], [.5, .48], 6)
solid("LogRoad", (14, 1.6, 8.1), (0, -.75, 0)); [box("woodD", (s * 5.5, -1.1, 0), (.8, .8, 8)) for s in (-1, 1)]
NEW2 = ["HouseD", "HouseE", "Warehouse", "Quay", "Pier", "Boat", "RowBoat", "Crane", "NetRack", "Lighthouse", "Sawmill", "LogPile", "WatchTower", "Keep", "CWall", "CWallB", "Gate", "LogRoad"]
