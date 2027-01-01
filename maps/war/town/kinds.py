# all the buildings and props
G1, F2 = .5, 11.5   # ground floor, first floor
def shell(w, d, floors, tone, tone2=None, doors=((0, 4.4, 8),), fronts=None, sides=True, back=True, style=None, top=None, shut="green", winh=(3.4, 7.8), winw=3.2, jet=0, quoin=True, backdoor=None, leaf="wood"):
    """four walls for each floor. doors: (u from the middle, width, height). top: function(wall 0-3, u) height of a ruin"""
    hw, hd = w / 2, d / 2; fs = []
    both("stoneD", "Base", (0, -2.3, 0), (w + .7, 5.5, d + .7)); box("wood", (0, .42, 0), (w - 1.9, .2, d - 1.9))
    for fl in range(floors):
        y0 = G1 if fl == 0 else F2 + (fl - 1) * 10.5; y1 = F2 if fl == 0 else y0 + 10.5; j = jet if fl else 0; t = tone if fl == 0 or not tone2 else tone2
        a, b = hw + j, hd + j
        W = [((-a, b - .5), (a, b - .5)), ((a - .5, b - 1), (a - .5, -b + 1)), ((a, -b + .5), (-a, -b + .5)), ((-a + .5, -b + 1), (-a + .5, b - 1))]
        for i, (p, q) in enumerate(W):
            L = abs(p[0] - q[0]) + abs(p[1] - q[1]); holes, dr = [], []
            if fl == 0 and i == 0: dr = [(L / 2 + u, ww, hh) for u, ww, hh in doors]
            if fl == 0 and i == 2 and backdoor is not None: dr = [(L / 2 + backdoor, 4.2, 7.8)]
            n = max(1, int((L - 2) / 7))
            want = [L * (k + .5) / n for k in range(n)]
            if i in (1, 3): want = want if sides else []
            if i == 2 and not back: want = []
            if fl == 0 and i == 0 and fronts is not None: want = [L / 2 + u for u in fronts]
            holes = [(u, winw, y0 + winh[0] - .5, y0 + winh[1] - .5) for u in want if all(abs(u - m) > (ww + winw) / 2 + 1.1 for m, ww, _ in dr)]
            tp = (lambda u, i=i: top(i, u)) if top else None
            f = wall(t, p, q, y0, y1, holes + [(m, ww, y0, y0 + hh) for m, ww, hh in dr], top=tp); fs.append((fl, i, f))
            for m, ww, s, h in holes:
                if not top: cur.setdefault("posts", []).append((tuple(f[0] + f[1] * m - f[2] * 2.3 + UP * y0), tuple(f[2]), fl))
            for m, ww, s, h in holes: window(f, m, ww, s, h, tp, shut if i != 1 or rng.random() < .7 else None, "woodD" if style == "timber" and fl else "stone")
            for m, ww, hh in dr:
                if not tp or tp(m) > y0 + hh + .5: door(f, m, ww, hh, y0, leaf if rng.random() < .85 else None, steps=2)
            if style == "timber" and fl: timber(f, y0, y1, holes=[(m, ww, s, h) for m, ww, s, h in holes])
            if fl and not (style == "timber") and not top: box("stone", f[0] + f[1] * f[3] / 2 + UP * (y0 - .1) + f[2] * .12, (f[3] + .3, .6, 1.2), (f[1], UP, f[2]))
        if quoin and not (style == "timber" and fl):
            for sx in (-1, 1):
                for sz in (-1, 1):
                    h = y1
                    if top: h = min(top(0 if sz > 0 else 2, (0 if sx < 0 else w) if sz > 0 else (0 if sx > 0 else w)), y1)
                    if h > y0 + 1: quoins(sx * (a - 0), sz * (b - 0), y0, h)
    return fs
def jag(seed, hi, lo, amp=1.6):
    r = random.Random(seed); ph = [r.uniform(0, 6) for _ in range(3)]
    return lambda u, t: max(lo, hi + (lo - hi) * t) + amp * (sin(u * 1.3 + ph[0]) + .6 * sin(u * 2.9 + ph[1]))

# 1: brick house, two floors, you can walk upstairs
def brickhouse(name, tone, shut, rooftone):
    kind(name); w, d = 24, 20
    shell(w, d, 2, tone, doors=((-5, 4.4, 8),), fronts=(2.5, 8), shut=shut, backdoor=6)
    floor(F2, -11, 11, -9, 9, hole=(-8.2, 5, -8.8, -4.6)); stairs((-8.2, -6.8), "x+", G1, F2, 3.6, .92, rail=1)
    roof(rooftone, -12, 12, -10, 10, 22, 10, "x", gable=tone); floor(22, -11, 11, -9, 9, beams=None, t=.4, tone="woodD")
    chimney(9.2, -3, 21, 36); both("brickD", "Hearth", (10.2, 3.5, -1), (1.8, 6, 5)); box("woodD", (9.1, 4.3, -1), (.5, .5, 5.6)); box("earth", (9.4, 1.9, -1), (.4, 2.4, 2.6)); light((8, 2.2, -1), 11, .7); box("glow", (9.1, 1.1, -1), (.5, .5, 1.4))
    table(3, 4); chair(1.6, 2, 0); chair(4.2, 6.4, pi + .3); chair(7.2, 3, 1, fall=True); shelf(-10.3, 2, along="z"); crate(-9.3, 7, .5, 2.2, .3)
    bed(8.2, 4.5, F2); shelf(-10.3, 3, F2, along="z", h=5); table(-4, 6.8, 4, 2.2, F2); chair(-4, 4.9, 0, F2)
brickhouse("HouseA", "brick", "green", "slate"); brickhouse("HouseB", "plaster", "cloth", "roof")
# 2: timber house, the upper floor hangs over the street
kind("HouseC"); w, d = 20, 20
shell(w, d, 2, "stone", "plaster", doors=((4, 4.4, 8),), fronts=(-4.5,), style="timber", jet=.9, shut=None, backdoor=-5)
floor(F2, -10, 10, -10, 10, hole=(-4.5, 8.6, -8.8, -4.6)); stairs((8.6, -6.8), "x-", G1, F2, 3.6, .92, rail=-1)
roof("roof", -10.9, 10.9, -10.9, 10.9, 22, 13, "z", gable="plaster", ridge="roof"); floor(22, -10, 10, -10, 10, beams=None, t=.4, tone="woodD")
for e in (1, -1):
    for x in (-5.4, 0, 5.4): h = 13 * (1 - abs(x) / 10.9); box("woodD", (x, 22 + h / 2, e * 10.95), (.6, h - .6, .36))
    box("woodD", (0, 27, e * 10.95), (11.6, .6, .4))
for x in (-9.6, -3.2, 3.2, 9.6): box("woodD", (x, F2 - .75, 10.2), (.7, .8, 2.2))
chimney(-7.5, -5, 21, 37, "stoneD"); table(-4.5, 1, 5, 2.8); chair(-6, -1.2, .2); chair(-3, 3.4, pi); barrel(8, 7.5, .5); barrel(8.2, 4.8, .5, .9, 2.6); shelf(-9.2, 5, along="z")
bed(-7, 5.5, F2); bed(0, 5.5, F2); shelf(9.3, 4, F2, along="z", h=5)
# 3: small stone cottage
kind("Cottage"); w, d = 22, 16
shell(w, d, 1, "stone", doors=((0, 4.2, 8),), fronts=(-6.5, 6.5), shut="cloth", quoin=False, backdoor=5)
roof("hay", -11, 11, -8, 8, 11.5, 9, "x", gable="stone", over=1.8, ridge="hay", rafters=True); chimney(-8.5, 0, 10, 24, "stone")
both("stoneD", "Hearth", (-9.5, 4, 0), (1.9, 7, 5)); box("earth", (-8.6, 2, 0), (.4, 2.6, 2.6)); table(3.5, -1); chair(1.8, -3, .4); chair(5.2, 1.2, pi); bed(8.2, -3.4); shelf(-4, -6.3); barrel(-8.5, 5.5, .5)
# 4: bakery with a shop window and an awning
kind("Bakery"); w, d = 22, 20
shell(w, d, 2, "brickD", "plaster", doors=((-7, 4.4, 8),), fronts=(), shut="green", style=None, backdoor=-6)
KINDS["Bakery"]  # the big window is a real hole: cut by building the front again would be costly, so it is a deep wooden front
box("green", (3, 5.2, 10.2), (11.5, 7.6, .5)); box("pane", (3, 5.4, 10.55), (10, 5.2, .1)); [box("green", (3 + x, 5.4, 10.65), (.3, 5.4, .3)) for x in (-5, -1.7, 1.7, 5)]; box("woodL", (3, 9.6, 10.6), (12.4, 1.5, .5))
for i in range(6): q = Matrix.Rotation(-.5, 3, X); box("cloth" if i % 2 else "clothL", (-2.2 + i * 2.08, 8.1, 12.4), (2.08, .16, 4.4), (X, q @ UP * 1, q @ Z))
for x in (-3, 9): box("woodD", (x, 4.2, 14.2), (.3, 8, .3))
floor(F2, -10, 10, -9, 9, hole=(-5.4, 7.8, -8.8, -4.6)); stairs((7.8, -6.8), "x-", G1, F2, 3.6, .92, rail=-1)
roof("slate", -11, 11, -10, 10, 22, 9, "x", gable="plaster"); floor(22, -10, 10, -9, 9, beams=None, t=.4, tone="woodD"); chimney(8, 2, 21, 34)
both("wood", "Counter", (2.5, 2.4, 3.2), (10, 3.8, 2)); box("woodL", (2.5, 4.4, 3.2), (10.5, .3, 2.5)); shelf(8.5, -1, along="z"); shelf(-9.3, 0, along="z")
for i in range(5): tube("hay", [(-1 + i * 1.7, 4.75, 3), (-.4 + i * 1.7, 4.95, 3.1), (.3 + i * 1.7, 4.75, 3.2)], [.2, .36, .2], 6)
for x, z in ((-3, 7), (-1.6, 6.2), (-2.2, 7.8)): tube("clothL", [(x, .5, z), (x, 1.2, z), (x, 2.3, z), (x, 2.7, z)], [.9, 1.05, .8, .3], 7)
bed(-7, 4.5, F2); table(5, 5, 4, 2.4, F2); chair(5, 3, 0, F2)
# 5: the inn
kind("Inn"); w, d = 34, 24
shell(w, d, 2, "stone", "plaster", doors=((0, 5, 8.4),), fronts=(-12, -6.5, 6.5, 12), style="timber", jet=.9, shut=None, backdoor=10, leaf="green")
floor(F2, -17, 17, -12, 12, hole=(-15.4, -2.4, -10.8, -6.6)); stairs((-15.4, -8.7), "x+", G1, F2, 3.8, .92, rail=1)
roof("roof", -17.9, 17.9, -12.9, 12.9, 22, 13, "x", gable="plaster"); floor(22, -17, 17, -12, 12, beams=None, t=.4, tone="woodD")
chimney(14, 0, 21, 39); chimney(-14, 4, 21, 38)
for x in (-9, 9):   # dormers
    both("plaster", "Dormer", (x, 26, 10.4), (5, 4.6, 5)); box("pane", (x, 26.2, 12.95), (2.6, 2.8, .1)); box("woodD", (x, 26.2, 12.98), (.2, 2.8, .16)); box("woodD", (x, 24.6, 13), (3.4, .3, .5))
    for s in (-1, 1): q = Matrix.Rotation(-.62 * s, 3, Z); box("roof", (x + s * 1.7, 29.4, 10.2), (4.2, .35, 6.6), (q @ X, q @ UP, Z))
both("wood", "Counter", (11.5, 2.5, 2), (2, 4, 11)); box("woodL", (11.5, 4.6, 2), (2.6, .3, 11.6)); shelf(15.3, 2, along="z", w=8)
for x, z in ((-8, 4), (0, 6), (-11, -2), (3, -3)): table(x, z, 4, 4); [chair(x + sx, z + sz, r) for sx, sz, r in ((-2.9, 0, -pi / 2), (2.9, .3, pi / 2), (.2, 2.9, pi))]
chair(5, 1, .8, fall=True); barrel(14, 9.4, .5); barrel(11.5, 9.8, .5, .9); lantern((0, 9.2, 2), 20, 1); lantern((-9, 9.2, 0), 18, .8)
lantern((8.5, 20.4, 7), 20, .7); lantern((-10, 20.4, 0), 20, .7)
both("plaster", "Inside", (0, 16.8, 2.2), (.6, 9.6, 17)); both("plaster", "Inside", (-5.6, 16.8, -5.9), (10.6, 9.6, .6)); both("plaster", "Inside", (9.5, 16.8, -3), (13, 9.6, .6))
for x in (-13, 6, 13): bed(x, 6.5, F2)
table(-5, 1, 3.4, 2.2, F2); chair(-5, 3.2, pi, F2); crate(14, -8, F2, 2.6, .2)
box("iron", (7.5, 14, 14.6), (.25, .25, 4)); box("woodD", (7.5, 11.8, 15.2), (.3, 3, 3.6)); box("gold", (7.5, 11.9, 15.2), (.36, 1.2, 2)); lantern((3.6, 9.4, 13.4), 20, 1.1); lantern((-3.6, 9.4, 13.4), 20, 1.1)
# 6: town hall with a clock
kind("Hall"); w, d = 36, 26
shell(w, d, 2, "brick", doors=((0, 6, 9.4),), fronts=(-13.5, -8, 8, 13.5), shut=None, backdoor=-10, leaf="green", winh=(3, 8.4))
for y in (11.4, 20.9): [box("stone", (0, y, s * 13.1), (37.2, .8, .9)) for s in (-1, 1)]; [box("stone", (s * 18.1, y, 0), (.9, .8, 27)) for s in (-1, 1)]
floor(F2, -17, 17, -12, 12, hole=(2.6, 15.6, -11.8, -7.4)); stairs((2.6, -9.6), "x+", G1, F2, 4, .92, rail=1)
roof("slate", -18, 18, -13, 13, 22, 12, "x", gable="brick"); floor(22, -17, 17, -12, 12, beams=None, t=.4, tone="woodD")
both("stone", "Porch", (0, .1, 15.6), (13, .8, 5)); both("stoneD", "Porch", (0, -.35, 17), (16, .8, 6))
for x in (-5, 5): tube("stone", [(x, .5, 16.6), (x, 1.2, 16.6), (x, 1.3, 16.6), (x, 9.8, 16.6), (x, 10, 16.6), (x, 10.6, 16.6)], [1.1, 1.1, .8, .68, 1, 1], 8); solid("Column", (1.5, 10, 1.5), (x, 5.5, 16.6))
both("stone", "PorchRoof", (0, 11.1, 15.6), (13, 1, 5)); prism("stone", [(-6.8, 11.6, 15.6), (6.8, 11.6, 15.6), (0, 14.6, 15.6)], Z, 5)
both("brick", "ClockTower", (0, 32, 7), (9, 20, 9)); [box("stone", (0, y, 7), (9.9, .8, 9.9)) for y in (29, 42)]
for n, c in ((Z, (0, 37, 11.6)), (Z, (0, 37, 2.4)), (X, (4.6, 37, 7)), (X, (-4.6, 37, 7))): 
    s = X if n == Z else Z; tube("clothL", [V(c) - V(n) * .12, V(c) + V(n) * .12], [2.7, 2.7], 12); sg = 1 if V(c).dot(n) > (7 if n == Z else 0) else -1
    for a, l, t in ((.9, 1.5, .3), (2.5, 2.1, .2)): e = s * cos(a) + UP * sin(a); box("iron", V(c) + e * l / 2 + V(n) * sg * .2, (l, t, .1), (e, V(n).cross(e), n))
    for k in range(12): a = k * pi / 6; e = s * cos(a) + UP * sin(a); box("iron", V(c) + e * 2.3 + V(n) * sg * .16, (.4, .16, .1), (e, V(n).cross(e), n))
tube("slate", [(0, 42.3, 7), (0, 44.5, 7), (0, 52, 7)], [7.2, 5.6, .15], 4); solid("Spire", (6, 8, 6), (0, 46, 7)); box("gold", (0, 53, 7), (.2, 3, .2))
both("woodD", "Desk", (-9, 2.4, -6), (7, 3.8, 3)); chair(-9, -9, 0); shelf(-16.3, -4, along="z", w=7); shelf(16.3, 3, along="z", w=7); lantern((0, 9.2, 0), 20, .9); lantern((-10, 20.4, 4), 22, .7)
for z in (1, 4, 7):
    for x in (-11, 9): both("wood", "Bench", (x, 1.9, z), (7, .3, 1.3)); box("wood", (x, 2.9, z + .6), (7, 1.2, .2)); [box("woodD", (x + s * 3, 1.2, z), (.25, 1.4, 1.2)) for s in (-1, 1)]
table(0, -2, 9, 4, F2); [chair(x, -5 if s < 0 else 1, 0 if s < 0 else pi, F2) for x in (-3, 0, 3) for s in (-1, 1)]; shelf(-16.3, 0, F2, along="z", w=8); crate(14, 8, F2); crate(11, 9, F2, 2.2, .4)
# 7: the church. The door looks to +z. A shell went through the roof
kind("Church"); w, d, H = 28, 54, 22
both("stoneD", "Base", (0, -2.3, 0), (w + 1, 5.5, d + 1)); box("stone", (0, .42, 0), (w - 1.9, .2, d - 1.9))
def pointed(f, m, w2, s, h): # a tall window with a pointed top
    a, dd, n, L = f; P = lambda u, y, o: a + dd * u + UP * y + n * o
    for k in (-1, 1): box("stoneD", P(m + k * (w2 / 2 + .2), (s + h) / 2, .15), (.5, h - s, 1.2), (dd, UP, n))
    box("stoneD", P(m, s - .3, .3), (w2 + 1.2, .5, 1.4), (dd, UP, n))
    for k in (-1, 1): e = (dd * -k * (w2 / 2) + UP * 2.2).normalized(); box("stoneD", P(m + k * (w2 / 4 + .1), h + 1.0, .15), (V((w2 / 2, 2.2)).length + .5, .5, 1.2), (e, n.cross(e), n))
    faces("stone", [P(m - w2 / 2, h, .4), P(m, h + 2.2, .4), P(m - w2 / 2, h + 2.2, .4), P(m + w2 / 2, h, .4), P(m + w2 / 2, h + 2.2, .4)], [(0, 1, 2), (2, 1, 0), (3, 1, 4), (4, 1, 3)])
    box("iron", P(m, (s + h) / 2 + .8, 0), (.16, h - s + 1.6, .2), (dd, UP, n)); [box("iron", P(m, s + (h - s) * q, 0), (w2, .14, .2), (dd, UP, n)) for q in (.25, .5, .75, 1)]
    for q in range(4):
        for k in (-1, 1):
            if rng.random() < .6: box(rng.choice(("pane", "pane", "cloth", "green", "gold")), P(m + k * w2 / 4, s + (h - s) * (q + .5) / 4, 0), (w2 / 2 - .1, (h - s) / 4 - .1, .06), (dd, UP, n))
side = [(5 + i * 8.6, 3.4, 5.5, 15) for i in range(6)]
for x0, x1, zz in ((13.5, 13.5, (26, -26)), (-13.5, -13.5, (-26, 26))):
    hs = [(m, ww, s, h + 2.2) for m, ww, s, h in side]; f = wall("stone", (x0, zz[0]), (x1, zz[1]), .5, H, hs, t=1.2)
    for m, ww, s, h in side: pointed(f, m, ww, s, h)
    for i in range(7): u = .8 + i * 8.6; c = f[0] + f[1] * u + f[2] * 1.5; both("stoneD", "Buttress", c + UP * 7, (1.9, 14, 2.4), (f[1], UP, f[2])); box("stoneD", c + UP * 14.6 - f[2] * .4, (1.9, 2.2, 1.6), (f[1], UP, f[2]))
f = wall("stone", (14, -26.5), (-14, -26.5), .5, H, [(14, 7, 7, 18.2)], t=1.2); pointed(f, 14, 7, 7, 16)
f = wall("stone", (-14, 26.5), (14, 26.5), .5, H, [(14, 6.4, .5, 10.5)], t=1.2)
roof("slate", -14, 14, -27, 27, H, 17, "z", over=1.2, rows=7, holes=[(1, .22, .46, .12, .86), (-1, .5, .6, .5, .8)], gable="stone", keep=(-1,))
# its tower, in front. You climb ladders to the bells
T, TH = 8.5, 62; tz = 34.5
both("stoneD", "Base", (0, -2.3, tz), (19, 5.5, 19)); box("stone", (0, .42, tz), (15, .2, 15))
for y0, y1, hs in ((.5, 20, {0: [(8.5, 6, .5, 10.5)], 2: [(8.5, 6.4, .5, 10.5)]}), (20, 40, {k: [(8.5, 2.4, 26, 33)] for k in range(4)}), (40, TH, {k: [(5, 3.6, 46, 56), (12, 3.6, 46, 56)] for k in range(4)})):
    for i, (p, q) in enumerate((((-T, tz + T - .6), (T, tz + T - .6)), ((T - .6, tz + T - 1.2), (T - .6, tz - T + 1.2)), ((T, tz - T + .6), (-T, tz - T + .6)), ((-T + .6, tz - T + 1.2), (-T + .6, tz + T - 1.2)))):
        L = abs(p[0] - q[0]) + abs(p[1] - q[1]); h2 = [(m - (8.5 - L / 2), ww, s, h) for m, ww, s, h in hs.get(i, [])]
        a = V((p[0], 0, p[1])); dd = (V((q[0], 0, q[1])) - a).normalized(); nn = V(((p[0] + q[0]) / 2, 0, (p[1] + q[1]) / 2 - tz)).normalized()
        wall("stone", p, q, y0, y1, h2, t=1.2); f = (a, dd, nn, L)
        for m, ww, s, h in h2:
            if y0 == 40: [box("woodD", a + dd * m + UP * (s + .6 + 1.25 * k), (ww, .2, 1.1), (dd, Matrix.Rotation(.7, 3, dd) @ UP, Matrix.Rotation(.7, 3, dd) @ nn)) for k in (0, 7)]; box("stoneD", a + dd * m + UP * (s - .2) + nn * .3, (ww + 1, .5, 1.5), (dd, UP, nn)); box("stoneD", a + dd * m + UP * (h + .4) + nn * .15, (ww + 1.2, .8, 1.5), (dd, UP, nn))
            elif y0 == 20: box("stoneD", a + dd * m + UP * (s - .2) + nn * .3, (ww + 1, .5, 1.5), (dd, UP, nn)); box("stoneD", a + dd * m + UP * (h + .3) + nn * .15, (ww + 1, .6, 1.5), (dd, UP, nn))
for y in (20, 40, TH): [box("stoneD", (sx * 8.6, y, tz), (.9, .9, 18.1)) for sx in (-1, 1)]; [box("stoneD", (0, y, tz + sz * 8.6), (18.1, .9, .9)) for sz in (-1, 1)]
for sx in (-1, 1):
    for sz in (-1, 1): quoins(sx * 8.5, tz + sz * 8.5 if False else 0, 0, 0); both("stoneD", "Corner", (sx * 8.7, 15, tz + sz * 8.7), (2.6, 31, 2.6)); box("stoneD", (sx * 8.6, 32, tz + sz * 8.6), (2, 4, 2))
door((V((-T, 0, tz + T)), X, Z, 17), 8.5, 6, 10, .5, "wood", "stoneD", 1, 1.9, 3)
floor(20, -7.3, 7.3, tz - 7.3, tz + 7.3, hole=(3.2, 6.8, tz - 6.8, tz - 3.2), beams=None); floor(40, -7.3, 7.3, tz - 7.3, tz + 7.3, hole=(-6.8, -3.2, tz - 6.8, tz - 3.2), beams=None); floor(44.5, -7.3, 7.3, tz - 7.3, tz + 7.3, hole=(-6.8, -3.2, tz - 6.8, tz - 3.2), beams=None)
for x, y0, y1 in ((5, .5, 22.5), (-5, 20, 47)):
    solid("Ladder", (2, y1 - y0, 2), (x, (y0 + y1) / 2, tz - 6.4), Truss=True)
    for s in (-1, 1): box("wood", (x + s * .9, (y0 + y1) / 2, tz - 5.7), (.25, y1 - y0, .3))
    for k in range(int((y1 - y0) / 1.2)): box("woodL", (x, y0 + .8 + k * 1.2, tz - 5.7), (1.9, .2, .2))
tube("gold", [(0, 51, tz), (0, 51.6, tz), (0, 53.5, tz), (0, 55, tz), (0, 55.6, tz)], [2.3, 1.9, 1.5, 1.1, .3], 10); box("woodD", (0, 56, tz), (15, .8, .8)); solid("Bell", (3.2, 4, 3.2), (0, 53.5, tz))
tube("slate", [(0, TH + .3, tz), (0, TH + 4, tz), (0, TH + 32, tz)], [13, 9.5, .2], 4); solid("Spire", (12, 12, 12), (0, TH + 6, tz)); box("iron", (0, TH + 34, tz), (.35, 5, .35)); box("iron", (0, TH + 35, tz), (2.6, .35, .35))
for i in range(6):
    for s in (-1, 1):
        z, x = 16 - i * 5.2, s * 7; fall = (i, s) in ((2, 1), (3, 1)); q = Matrix.Rotation(rng.uniform(-.5, .5) if fall else 0, 3, UP); ax = (q @ X, UP, q @ Z); o = V((x, .5, z))
        both("wood", "Pew", o + UP * 1.6, (9, .3, 1.5), ax); both("woodD", "Pew", o + UP * 2.4 + ax[2] * .8, (9, 3.2, .25), ax); [box("woodD", o + ax[0] * k * 4.4 + UP * 1.3, (.25, 2.6, 1.7), ax) for k in (-1, 1)]
both("stone", "Altar", (0, 1, -20), (22, 1, 11)); both("stoneD", "Altar", (0, 3.2, -21.5), (8, 3.4, 3)); box("clothL", (0, 5, -21.5), (8.6, .2, 3.4)); box("gold", (0, 7, -22.4), (.35, 3.6, .3)); box("gold", (0, 7.6, -22.4), (1.9, .35, .3))
for x in (-3, 3): tube("clothL", [(x, 5.1, -21.5), (x, 6.3, -21.5)], [.16, .16], 6); light((x, 6.8, -21), 14, .6); box("glow", (x, 6.5, -21.5), (.14, .35, .14))
rubble(7, 1, 6, 46, "stone", 2.6, .5); planks_fallen(6, 1, 7, 4, .8)
for sx, sz in ((0, 1), (0, -1), (1, 0), (-1, 0)):   # the bell windows, for the sniper
    for u in (-3.5, 3.5): cur.setdefault("posts", []).append(((sx * 6 + abs(sz) * u, 44.5, tz + sz * 6 + abs(sx) * u), (sx, 0, sz), 9))
# 8: two ruins
def ruin(name, tone, seed, w, d, spec, floors=2, roofpart=None):
    kind(name); g = {i: jag(seed * 7 + i, *spec[i]) for i in range(4)}; Ls = (w, d - 2, w, d - 2)
    tp = lambda i, u: g[i](u, min(1, max(0, u / Ls[i])))
    shell(w, d, floors, tone, doors=((-4, 4.4, 8),), fronts=(5,), shut="green", top=tp)
    return tp
ruin("RuinA", "brick", 3, 24, 20, {0: (20, 5), 1: (4, 7), 2: (9, 24), 3: (24, 21)})
floor(F2, -11, -3, -9, 9, beams="x"); planks_fallen(3, -1, 9, 5, 1); rubble(7, 3, 6.5, 70, "brick", 3.2, .3); rubble(13, 8, 5, 34, "brick", 1.6, -.3); rubble(-5, -4, 3.5, 20, "brickD", 1.4, .4); both("brickD", "Chimney", (-10, 15, -5), (2.6, 29, 2.4)); bed(-8, 5, F2); table(-6, 4)
ruin("RuinB", "plaster", 9, 22, 18, {0: (6, 11), 1: (13, 21), 2: (22, 12), 3: (10, 5)})
rubble(-5, 1, 7, 70, "plaster", 3, .3); planks_fallen(0, 0, 10, 6, 1.2); rubble(-12, 6, 5, 34, "stone", 1.7, -.3); floor(F2, 3, 10, -8, 0, beams="x"); crate(7, 5, .5); shelf(9.3, -4, along="z")
# 9: barn
kind("Barn"); w, d = 26, 34
both("stoneD", "Base", (0, -2.3, 0), (w + .6, 5.4, d + .6)); box("earth", (0, .36, 0), (w - 1, .2, d - 1))
for p, q, hs in (((-13, 16.5), (13, 16.5), [(13, 10, .4, 11)]), ((12.5, 16), (12.5, -16), [(8, 3, 5, 8), (24, 3, 5, 8)]), ((13, -16.5), (-13, -16.5), [(13, 10, .4, 11)]), ((-12.5, -16), (-12.5, 16), [(8, 3, 5, 8), (24, 3, 5, 8)])):
    f = wall("woodD", p, q, .4, 14, hs, t=.7); n = int(f[3] / 1.7)
    for i in range(n):
        u = f[3] * (i + .5) / n
        if any(abs(u - m) < ww / 2 and s < 1 for m, ww, s, h in hs): box(rng.choice(("cloth", "cloth", "wood")), f[0] + f[1] * u + UP * 12.6 + f[2] * .42, (f[3] / n - .1, 2.8, .2), (f[1], UP, f[2])); continue
        if any(abs(u - m) < ww / 2 for m, ww, s, h in hs): 
            for lo, hi in ((.4, 5), (8, 14)): box("cloth", f[0] + f[1] * u + UP * (lo + hi) / 2 + f[2] * .42, (f[3] / n - .1, hi - lo, .2), (f[1], UP, f[2]))
            continue
        box(rng.choice(("cloth", "cloth", "cloth", "wood")), f[0] + f[1] * u + UP * 7.2 + f[2] * .42, (f[3] / n - .1, 13.6, .2), (f[1], UP, f[2]))
roof("slate", -13, 13, -17, 17, 14, 12, "z", gable="woodD", gt=.7, rafters=True)
floor(10, -12, 12, -16, -4, hole=(7, 11, -15.5, -11.5), beams="x"); solid("Ladder", (2, 11, 2), (9, 5.9, -10.6), Truss=True); [box("wood", (9 + s * .9, 6, -10.2), (.25, 11.2, .3)) for s in (-1, 1)]; [box("woodL", (9, 1.2 + k * 1.2, -10.2), (1.9, .2, .2)) for k in range(9)]
for s in (-1, 1): box("cloth", (s * 9.4, 6, 18.1), (7.6, 10.4, .35)); box("clothL", (s * 9.4, 6, 18.35), (.5, 11.5, .15), (Matrix.Rotation(s * .6, 3, Z) @ X, Matrix.Rotation(s * .6, 3, Z) @ UP, Z))
def haybale(x, y, z, r=0): q = Matrix.Rotation(r, 3, UP); ax = (q @ X, UP, q @ Z); both("hay", "Hay", (x, y + 1.2, z), (4.4, 2.4, 2.4), ax); [box("woodD", V((x, y + 1.2, z)) + ax[0] * s, (.14, 2.5, 2.5), ax) for s in (-1, 1)]
for a in ((-9, .5, -12), (-9, .5, -9.3), (-9, 2.9, -11), (-9.5, .5, 10, .3), (-8, 10, -13), (-3, 10, -13.5), (-8, 12.4, -13), (9, .5, 9, 1.5)): haybale(*a)
crate(-4, -13, .5); barrel(10, 2, .5); lantern((0, 9, 1), 20, .8)
# 10: windmill. The sails are their own kind, so they can turn
kind("Mill")
ring = lambda r, y, n=8: [(r * cos(2 * pi * k / n + pi / n), y, r * sin(2 * pi * k / n + pi / n)) for k in range(n)]
both("stoneD", "Base", (0, -2.3, 0), (19, 5.5, 19)); R = lambda y: 9.5 - 3.6 * y / 34
for k in range(8):
    a = 2 * pi * (k + .5) / 8 + pi / 8 + pi / 2 - pi / 8 * 2; a = k * pi / 4; n = V((sin(a), 0, cos(a))); s = n.cross(UP) * -1
    for y0, y1, t in ((.5, 9, "stone"), (9, 21, "clothL"), (21, 34, "clothL")):
        r0, r1 = R(y0) * cos(pi / 8), R(y1) * cos(pi / 8); h0, h1 = R(y0) * sin(pi / 8), R(y1) * sin(pi / 8); gate = k == 0 and y0 < 1; win = k in (2, 4, 6) and y0 == 9 or k in (0, 3, 5) and y0 == 21
        P = lambda u, y, o=0: n * ((r0 + (r1 - r0) * (y - y0) / (y1 - y0)) + o) + s * (u * (h0 + (h1 - h0) * (y - y0) / (y1 - y0))) + UP * y
        def panel(u0, u1, ya, yb): prism(t, [P(u0, ya, -.45), P(u1, ya, -.45), P(u1, yb, -.45), P(u0, yb, -.45)], n, .9); c = (P(u0, ya, -.45) + P(u1, ya, -.45) + P(u1, yb, -.45) + P(u0, yb, -.45)) / 4; up = (P(0, yb) - P(0, ya)).normalized(); solid("Wall", ((P(u1, ya) - P(u0, ya)).length, yb - ya + .2, .9), c, (s, up, s.cross(up)))
        if gate: panel(-1, -.62, y0, y1); panel(.62, 1, y0, y1); panel(-.62, .62, 8.4, y1)
        elif win: m = (y0 + y1) / 2; panel(-1, -.4, y0, y1); panel(.4, 1, y0, y1); panel(-.4, .4, y0, m - 1.6); panel(-.4, .4, m + 1.6, y1); c = P(0, m); [box("woodD", c + UP * q + n * .05, (3.4, .3, .9), (s, UP, n)) for q in (-1.7, 1.7)]; box("woodD", c - n * .3, (.2, 3.2, .2), (s, UP, n))
        else: panel(-1, 1, y0, y1)
for y in (9, 21, 33.6): tube("woodD", [(0, y - .3, 0), (0, y + .3, 0)], [R(y) + .35, R(y) + .35], 8, False)
for k in (-1, 1): box("stoneD", (k * 2.7, 4.5, R(4) * cos(pi / 8) - .1), (.8, 8, 1.4))
box("stoneD", (0, 8.7, R(8) * cos(pi / 8) + .1), (6, .8, 1.4)); both("stoneD", "Steps", (0, -.2, 9.9), (6, .8, 2.4)); both("stoneD", "Steps", (0, -.7, 11), (7, .8, 3))
tube("roof", [(0, 33.8, 0), (0, 35.5, 0), (0, 39, 0), (0, 42, 0)], [6.9, 6.7, 4.4, .3], 8); solid("Cap", (8, 6, 8), (0, 37, 0))
tube("woodD", [(0, 36.5, 2), (0, 36.5, 8.6)], [.6, .6], 7)
for y, hole in ((9.3, (2, 5.6, -5.4, -1.8)), (21.3, (-5, -1.4, -4.6, -1))): r = R(y) * .9 - .6; floor(y, -r, r, -r * .8, r * .8, hole=hole, beams=None)
for x, z, y0, y1 in ((3.8, -4.4, .5, 11.5), (-3.2, -3.6, 9, 23.6)): solid("Ladder", (2, y1 - y0, 2), (x, (y0 + y1) / 2, z), Truss=True); [box("wood", (x + s * .9, (y0 + y1) / 2, z + .6), (.25, y1 - y0, .3)) for s in (-1, 1)]; [box("woodL", (x, y0 + .8 + k * 1.2, z + .6), (1.9, .2, .2)) for k in range(int((y1 - y0) / 1.2))]
tube("woodD", [(0, .5, 0), (0, 33, 0)], [.5, .5], 7); solid("Shaft", (.9, 33, .9), (0, 17, 0)); tube("stone", [(0, 9.3, 0), (0, 10.2, 0)], [2.3, 2.3], 12); solid("Stone", (3.6, .9, 3.6), (0, 9.8, 0)); tube("stoneD", [(0, 10.3, 0), (0, 11, 0)], [2.2, 2.2], 12)
for x, z in ((-4, 3), (-5, .6), (4.4, 3)): tube("clothL", [(x, .5, z), (x, 1.2, z), (x, 2.4, z), (x, 2.8, z)], [.9, 1.05, .8, .3], 7)
kind("Sails")   # its middle is the axle, it turns around z
tube("woodD", [(0, 0, -.5), (0, 0, .7)], [1.1, 1.1], 8)
for k in range(4):
    a = k * pi / 2 + .5; e = X * cos(a) + UP * sin(a); s = Z.cross(e); box("woodD", e * 11.5, (23, .6, .5), (e, s, Z))
    for i in range(9): box("wood", e * (5 + i * 2.15) + s * 1.9, (.2, 4.2, .2), (e, s, Z))
    for o in (1.9, 3.9): box("wood", e * 13.6 + s * o, (18, .2, .2), (e, s, Z))
    box("clothL", e * 11 + s * 2, (11.5, 3.7, .08), (e, s, Z))
# 11: props
kind("Well"); tube("stone", [(0, -2, 0), (0, 2.6, 0)], [2.9, 2.9], 10); tube("stoneD", [(0, 2.5, 0), (0, 3, 0)], [3.2, 3.2], 10); tube("pane", [(0, 2.9, 0), (0, 3.06, 0)], [2.3, 2.3], 10); solid("Well", (5, 5, 5), (0, .5, 0))
for s in (-1, 1): box("woodD", (s * 2.7, 5.5, 0), (.5, 6, .5)); q = Matrix.Rotation(-.7 * s, 3, X); box("roof", (0, 9, s * 1.3), (7.4, .3, 3.9), (X, q @ UP if False else Matrix.Rotation(.7 * s, 3, X) @ UP, Matrix.Rotation(.7 * s, 3, X) @ Z))
box("wood", (0, 6.6, 0), (5.6, .4, .4)); box("clothL", (0, 5, 0), (.1, 3, .1)); tube("wood", [(0, 3.2, 0), (0, 4.3, 0)], [.5, .6], 7)
kind("Lamp"); tube("iron", [(0, -1.5, 0), (0, .8, 0), (0, .9, 0), (0, 10.5, 0)], [.5, .45, .2, .15], 6); box("iron", (0, 10.4, 0), (1.3, .15, .15)); lantern((0, 11.3, 0), 30, 1.3, False); tube("iron", [(0, 11.8, 0), (0, 12.5, 0)], [.6, .05], 4); solid("Lamp", (.6, 11, .6), (0, 5.5, 0))
kind("LampOff"); tube("iron", [(0, -1.5, 0), (0, .8, 0), (0, .9, 0), (.5, 10.3, .3)], [.5, .45, .2, .15], 6); box("iron", (.5, 11.2, .3), (.7, 1, .7)); solid("Lamp", (.6, 11, .6), (.2, 5.5, .1))
kind("Cart"); both("wood", "Cart", (0, 3.1, 0), (5, .4, 9)); [box("woodL", (s * 2.5, 4.1, 0), (.25, 1.7, 9)) for s in (-1, 1)]; box("woodL", (0, 4.1, -4.4), (5, 1.7, .25)); [box("woodD", (s * 1.5, 2.9, 8), (.3, .35, 8), (X, Matrix.Rotation(.12, 3, X) @ UP, Matrix.Rotation(.12, 3, X) @ Z)) for s in (-1, 1)]; solid("Cart", (5.2, 1.7, 9), (0, 4.1, 0)); solid("Cart", (4, 2.6, 2), (0, 1.5, -.5))
for s in (-1, 1):
    for k in range(10): a = k * pi / 5; e = Z * cos(a) + UP * sin(a); t = Z * -sin(a) + UP * cos(a); box("woodD", V((s * 3, 2.3, -.5)) + e * 2.15, (.35, .35, 1.45), (X, e, X.cross(e))); box("wood", V((s * 3, 2.3, -.5)) + e * 1.1, (.2, 2.1, .25), (X, e, X.cross(e))) if k % 2 == 0 else None
haybale(0, 3.3, -2); haybale(.2, 3.3, 1, .1)
kind("Stall"); both("wood", "Stall", (0, 2.9, 1), (8, .4, 3)); box("woodD", (0, 1.4, 2.3), (8, 2.8, .25)); solid("Stall", (8, 2.8, .6), (0, 1.4, 2.3)); [box("woodD", (x, 4.2, z), (.35, 9 if z < 0 else 7.6, .35)) for x in (-4, 4) for z in (-2.2, 2.4)]
for i in range(5): q = Matrix.Rotation(.3, 3, X); box("cloth" if i % 2 else "clothL", (-3.6 + i * 1.8, 8.4, .4), (1.8, .14, 6.6), (X, q @ UP, q @ Z))
crate(-2.6, .8, 3.1, 1.5); crate(0, 1, 3.1, 1.4, .3); tube("hay", [(2, 3.1, 1), (2, 3.9, 1)], [.8, .9], 7); crate(5.6, .5, 0, 2.4, .2); barrel(-5.6, .5)
kind("Crates"); crate(0, 0, 0, 2.8, .1); crate(2.9, .4, 0, 2.6, -.2); crate(1.2, .2, 2.75, 2.4, .5); barrel(-2.3, .8)
kind("Barrels"); barrel(0, 0); barrel(2, .6, 0, .95); barrel(.8, 2.4, 1e-3, 1, 2.9, True)
kind("Hay"); haybale(0, 0, 0); haybale(4.6, 0, .4, .2); haybale(2.2, 2.4, .1, -.1)
kind("Wall8")
for r in range(4):
    x = -4 - (.9 if r % 2 else 0)
    while x < 4: l = rng.uniform(1.3, 2.4); x1 = min(4, x + l); x0 = max(-4, x); box(rng.choice(("stone", "stone", "stoneD")), ((x0 + x1) / 2, r * .95 + .2 + rng.uniform(-.04, .04), rng.uniform(-.08, .08)), (x1 - x0 - .06, .93, 1.3 + rng.uniform(-.1, .1)), None, .03); x += l
box("stoneD", (0, 4, 0), (8.1, .4, 1.7)); box("stoneD", (0, -1.1, 0), (8, 2, 1.3)); solid("LowWall", (8, 6.2, 1.5), (0, 1.1, 0))
kind("Wall8B")
for r in range(4):
    x = -4
    while x < 4: 
        l = rng.uniform(1.3, 2.4); x1 = min(4, x + l); m = (x + x1) / 2
        if r * .95 < 3.2 - 2.6 * max(0, 1 - abs(m - .6) / 2.6): box(rng.choice(("stone", "stone", "stoneD")), (m, r * .95 + .2, rng.uniform(-.08, .08)), (x1 - x - .06, .93, 1.3), None, .04)
        x += l
rubble(.6, 1.6, 2.4, 16, "stone", .8, 0, False); solid("LowWall", (2.4, 5.6, 1.5), (-2.8, .8, 0)); solid("LowWall", (1.6, 5.6, 1.5), (3.2, .8, 0)); solid("LowWall", (3.4, 2.4, 1.5), (.6, -.2, 0))
kind("Fence8"); [box("woodD", (x, 1.4, 0), (.5, 4.6, .5), None, .05) for x in (-4, 0, 4)]; [box("wood", (0, y, .25), (8.3, .55, .2), None, .015) for y in (1.5, 3)]; solid("Fence", (8, 3.8, .6), (0, 1.6, 0), Wire=True)
def sack(x, y, z, r, t=None): q = Matrix.Rotation(r, 3, UP); e = q @ X * .95; c = V((x, y, z)); tube(t or rng.choice(("bag", "bag", "bagD")), [c - e, c - e * .62, c + e * .62, c + e], [.28, .55, .55, .28], 7)
kind("Barricade")
for r in range(4):
    n = 6 - (r > 2); [sack((i - (n - 1) / 2) * 1.85 + (.9 if r % 2 and n == 6 else 0) * (1 if i < 5 else 0), .42 + r * .8, rng.uniform(-.1, .1), rng.uniform(-.1, .1)) for i in range(n)]
    if r < 2: [sack((i - 2.5) * 1.85 + .4, .42 + r * .8, -1.1, rng.uniform(-.12, .12)) for i in range(6)]
solid("Bags", (11.4, 3.3, 1.3), (0, 1.6, 0), Cover=True); solid("Bags", (11, 1.6, 1.2), (0, .8, -1.1))
kind("Blockade"); q = Matrix.Rotation(1.35, 3, Z); both("wood", "Junk", (-3, 2.2, 0), (4.5, .3, 3), (q @ X, q @ UP, Z)); crate(0, 0, 0, 2.8, .2); crate(3, .5, 0, 2.6, .6); barrel(5.4, 0); barrel(-5, -.6); planks_fallen(0, 0, 4, 3, 2); chair(1, 2.3, .5, 0, True); solid("Junk", (10, 3.1, 2), (0, 1.55, 0), Cover=True)
kind("Rubble"); rubble(0, 0, 6, 60, "brick", 2.6, -.2); planks_fallen(0, 0, 4, 3, .8)
kind("Grave"); both("stone", "Grave", (0, 1.4, 0), (2, 3.6, .5)); tube("stone", [(0, 3.1, -.25), (0, 3.1, .25)], [1.0, 1.0], 8); box("earth", (0, .1, 2.4), (2.2, .5, 4.6))
kind("GraveX"); both("stoneD", "Grave", (0, 2, 0), (.6, 5, .5)); box("stoneD", (0, 3.4, 0), (2.4, .6, .5)); box("stoneD", (0, .2, 0), (1.6, .8, 1.2)); box("earth", (0, .1, 2.4), (2.2, .5, 4.6))
kind("Sign"); both("woodD", "Sign", (0, 3, 0), (.6, 9, .6)); box("woodL", (1.2, 6.4, .35), (7, 1.9, .3)); box("woodD", (1.2, 6.4, .3), (7.5, 2.4, .2))
kind("Pole"); tube("woodD", [(0, -2, 0), (0, 22, 0)], [.42, .3], 6); [box("woodD", (0, y, 0), (5, .35, .35)) for y in (19, 21)]; [tube("clothL", [(x, y + .2, 0), (x, y + .7, 0)], [.14, .1], 5) for x in (-2.2, -1, 1, 2.2) for y in (19, 21)]; solid("Pole", (.8, 22, .8), (0, 11, 0))
kind("Trough"); both("wood", "Trough", (0, 1, 0), (7, 1.6, 2.4)); box("pane", (0, 1.85, 0), (6.5, .1, 1.9)); [box("woodD", (x, 1.1, 0), (.3, 2, 2.6)) for x in (-3.5, 3.5)]
