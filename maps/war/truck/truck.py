# The army truck. Roblox directions: x right, y up, the front is -z. The ground is y = 0.
TONES.update({"olive": (92, 98, 70), "oliveD": (70, 76, 54), "canvas": (150, 136, 104), "tyre": (36, 35, 34), "brass": (150, 118, 62), "glass": (150, 170, 176), "lamp": (255, 226, 170), "seat": (92, 62, 44), "white": (200, 196, 182)})
def cyl(tone, a, b, r, n=14, r2=None): tube(tone, [a, b], [r, r2 or r], n)
def taper(tone, z0, z1, a, b):   # a, b: (half width bottom, half width top, y0, y1) in front and behind
    P = [V((s * (q[0] if h == 0 else q[1]), q[2 + h], z)) for z, q in ((z0, a), (z1, b)) for h in (0, 1) for s in (-1, 1)]
    faces(tone, P, outward(P, [f]) [0:1] if False else [outward(P, [f])[0] for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 2, 6, 4), (1, 5, 7, 3), (2, 3, 7, 6), (0, 4, 5, 1))])
W = 4.1   # half width
kind("TruckBody")
for s in (-1, 1): box("iron", (s * 1.7, 2.55, .2), (.45, .7, 19.4))
for z in (-9.2, -5, 0, 5, 9.6): box("iron", (0, 2.5, z), (3.6, .4, .4))
for z in (-6.2, 5.6): cyl("iron", (-3, 1.75, z), (3, 1.75, z), .22, 8); tube("iron", [(0, 1.75, z - .7), (0, 1.75, z), (0, 1.75, z + .7)], [.3, .65, .3], 8)
for s in (-1, 1):
    for z in (-6.2, 5.6): box("oliveD", (s * 1.7, 2.1, z), (.35, .22, 4.4)); box("oliveD", (s * 1.7, 1.95, z), (.33, .16, 3))
box("iron", (0, 2.7, -10.1), (7.2, .55, .35)); [box("iron", (s * 1.7, 2.7, -9.8), (.4, .4, .6)) for s in (-1, 1)]
cyl("iron", (0, 2.5, -10.2), (0, 2.5, -9.2), .12, 6); box("iron", (.35, 2.5, -10.4), (.9, .16, .16)); box("wood", (.75, 2.5, -10.7), (.2, .2, .6))
# bonnet and radiator
taper("olive", -9, -4.2, (1.75, 1.45, 2.8, 5.5), (2.25, 1.95, 2.8, 5.95)); box("oliveD", (0, 5.75, -6.6), (.18, .14, 4.9), (X, Matrix.Rotation(.094, 3, X) @ UP, Matrix.Rotation(.094, 3, X) @ Z))
for s in (-1, 1):
    for i in range(6): box("oliveD", (s * (1.83 + i * .05), 4.3, -7.9 + i * .55), (.12, 1.6, .2), (X, Matrix.Rotation(.0, 3, X) @ UP, Z))
box("brass", (0, 4.15, -9.1), (3.5, 2.9, .4)); box("tyre", (0, 4.1, -9.32), (2.9, 2.3, .1)); [box("iron", (-1.3 + i * .29, 4.1, -9.38), (.07, 2.3, .06)) for i in range(10)]; cyl("brass", (0, 5.6, -9.1), (0, 6, -9.1), .22, 8)
for s in (-1, 1):
    tube("brass", [(s * 2.75, 4.9, -8.5), (s * 2.75, 4.9, -8.8), (s * 2.75, 4.9, -9.3)], [.25, .55, .62], 12); cyl("lamp", (s * 2.75, 4.9, -9.28), (s * 2.75, 4.9, -9.34), .52, 12); box("iron", (s * 2.5, 4.2, -8.7), (.2, 1.1, .2)); box("iron", (s * 2.2, 3.7, -8.7), (.9, .2, .2))
# mudguards and running boards
for s in (-1, 1):
    pts = [(-8.6, 3.0), (-8.1, 3.75), (-7.1, 4.15), (-5.5, 4.15), (-4.6, 3.6), (-4.0, 2.9)]
    for (z0, y0), (z1, y1) in zip(pts, pts[1:]): d = V((0, y1 - y0, z1 - z0)); L = d.length; d /= L; box("olive", (s * 3.2, (y0 + y1) / 2, (z0 + z1) / 2), (1.9, .16, L + .12), (X, d.cross(X) * 1, d))
    box("woodD", (s * 3.55, 2.85, -1.4), (1.3, .2, 5.4)); [box("iron", (s * 2.6, 2.65, z), (1.6, .16, .25)) for z in (-3, 0)]
# the cab
box("wood", (0, 2.95, -1.7), (7.4, .25, 5.1)); box("olive", (0, 4.6, -4.15), (7.6, 3.2, .25)); box("oliveD", (0, 6.1, -3.85), (7.6, .25, .7))
for x, t in ((.9, "white"), (1.7, "white"), (-.1, "brass")): cyl(t, (x, 5.6, -3.98), (x, 5.6, -3.9), .28, 10)
for s in (-1, 1):
    box("olive", (s * 3.75, 4.2, -1.2), (.22, 2.5, 3.1)); box("oliveD", (s * 3.86, 4.2, -1.2), (.06, 1.9, 2.5)); box("oliveD", (s * 3.75, 5.5, -1.2), (.34, .2, 3.2)); box("iron", (s * 3.95, 4.9, -2.3), (.12, .14, .5))
    box("oliveD", (s * 3.7, 7.9, -4.1), (.26, 3.6, .26)); box("oliveD", (s * 3.7, 6.3, .75), (.3, 6.6, .3))
box("oliveD", (0, 9.6, -4.1), (7.6, .26, .26)); box("oliveD", (0, 6.35, -4.1), (7.5, .22, .26)); box("oliveD", (0, 7.95, -4.1), (.14, 3.2, .14))
for s in (-1, 1): box("glass", (s * 1.85, 7.95, -4.1), (3.4, 3, .06))
box("olive", (0, 4.9, .85), (7.5, 4, .25)); box("olive", (0, 9.2, .85), (7.5, .8, .25)); [box("olive", (s * 2.75, 7.9, .85), (2, 2.2, .25)) for s in (-1, 1)]
# canvas roof, a bit round
for i, (x, y, a) in enumerate(((-3.05, 9.72, .16), (-1.05, 9.95, .05), (1.05, 9.95, -.05), (3.05, 9.72, -.16))): q = Matrix.Rotation(a, 3, Z); box("canvas", (x, y, -1.7), (2.15, .16, 6.1), (q @ X, q @ UP, Z))
box("canvas", (0, 9.7, -4.75), (7.8, .5, .12)); box("canvas", (0, 9.65, 1.3), (7.8, .6, .12))
for x in (-2, 2): box("seat", (x, 4.1, -.55), (3.5, .7, 2.2)); box("seat", (x, 5.7, .5), (3.5, 2.6, .4), (X, Matrix.Rotation(.12, 3, X) @ UP, Matrix.Rotation(.12, 3, X) @ Z))
box("oliveD", (0, 3.5, -.5), (7.3, .9, 2))
tube("iron", [(-2, 3.4, -4), (-2, 5.95, -2.95)], [.1, .1], 6); box("iron", (.1, 4.2, -2.4), (.12, 2.4, .12), (X, Matrix.Rotation(-.2, 3, X) @ UP, Matrix.Rotation(-.2, 3, X) @ Z)); cyl("tyre", (.1, 5.35, -2.2), (.1, 5.6, -2.15), .17, 7)
cyl("brass", (-3.95, 6.5, -4.2), (-3.95, 6.5, -4.9), .12, 8, .42); box("tyre", (-3.95, 6.5, -3.9), (.4, .4, .5))
# the bed
for i in range(9): box("wood" if i % 3 else "woodL", (-3.75 + i * .9375, 3.75, 5.75), (.9, .25, 9.2))
for z in (1.6, 4.4, 7.2, 10): box("woodD", (0, 3.35, z), (8.3, .55, .4))
for s in (-1, 1):
    for i in range(3): box(("wood", "woodL", "wood")[i], (s * 4.15, 4.35 + i * .88, 5.75), (.2, .8, 9.2), None, .004)
    for z in (1.5, 4.3, 7.2, 10): box("iron", (s * 4.32, 5.1, z), (.14, 2.9, .3)); box("woodD", (s * 4.15, 8.1, z), (.2, 3.4, .22))
    box("woodD", (s * 3.3, 5, 5.9), (1.5, .22, 8)); [box("woodD", (s * 2.75, 4.4, z), (.2, 1.1, .2)) for z in (2.2, 5.9, 9.6)]
for z in (1.5, 4.3, 7.2, 10):  # the bows that carry the canvas
    P = [(-4.15, 9.7), (-3.5, 10.6), (-1.6, 11.05), (1.6, 11.05), (3.5, 10.6), (4.15, 9.7)]
    for (x0, y0), (x1, y1) in zip(P, P[1:]): d = V((x1 - x0, y1 - y0, 0)); L = d.length; d /= L; box("woodD", ((x0 + x1) / 2, (y0 + y1) / 2, z), (L + .12, .2, .22), (d, Z.cross(d), Z))
# canvas only over the front half, the back is open so the riders can shoot
P = [(-4.3, 8.9), (-4.25, 9.75), (-3.6, 10.72), (-1.65, 11.2), (1.65, 11.2), (3.6, 10.72), (4.25, 9.75), (4.3, 8.9)]
for (x0, y0), (x1, y1) in zip(P, P[1:]): d = V((x1 - x0, y1 - y0, 0)); L = d.length; d /= L; box("canvas", ((x0 + x1) / 2, (y0 + y1) / 2, 2.95), (L + .1, .12, 3.3), (d, Z.cross(d), Z))
tube("canvas", [(-4, 11, 4.7), (-1.6, 11.35, 4.75), (1.6, 11.35, 4.75), (4, 11, 4.7)], [.22, .32, .32, .22], 7)
for i in range(3): box(("wood", "woodL", "wood")[i], (0, 4.35 + i * .88, 1.25), (8.2, .8, .2))
box("wood", (0, 4.35, 10.4), (8.2, .85, .2)); [box("iron", (s * 2.5, 4.3, 10.53), (.25, 1, .08)) for s in (-1, 1)]
crate(-1, 2.9, 3.88, 1.7, .1); 
# spare wheel, cans, number
tube("tyre", [(4.05, 5.1, -.1), (4.25, 5.1, -.1), (4.75, 5.1, -.1), (4.95, 5.1, -.1)], [1.2, 1.45, 1.45, 1.2], 14); cyl("oliveD", (4.9, 5.1, -.1), (5.02, 5.1, -.1), .75, 10)
for z in (-2.9, -2.0): box("oliveD", (-4.05, 3.75, z + .1), (.55, 1.6, .75)); box("iron", (-4.05, 4.62, z + .1), (.2, .16, .5))
box("white", (0, 3.2, -9.62), (1.9, .5, .06)) if False else None
for s in (-1, 1): box("white", (s * 4.44, 5.25, 8.6), (.03, .5, 1.6)); box("lamp", (s * 3.4, 3.1, 10.6), (.35, .35, .12)) if False else box("cloth", (s * 3.6, 3.2, 10.5), (.4, .4, .14))
# what you bump into. The first one is the heavy body
solid("Frame", (7.6, 1.5, 19.6), (0, 3.15, .2)); solid("Hood", (4.2, 2.6, 5), (0, 4.5, -6.6)); solid("Dash", (7.6, 2.6, .4), (0, 4.9, -4)); solid("CabBack", (7.6, 5.6, .4), (0, 6.6, .9)); solid("CabRoof", (7.8, .5, 6), (0, 9.8, -1.7))
for s in (-1, 1): solid("Door", (.35, 2.6, 3.2), (s * 3.75, 4.3, -1.2)); solid("Side", (.35, 2.7, 9.2), (s * 4.2, 5.2, 5.75))
solid("Tail", (8.2, 1, .35), (0, 4.4, 10.4))
# wheels stand around their own middle, the axle is x. F: front, B: double at the back
def wheel(name, w, outs):
    kind(name); h = w / 2
    tube("tyre", [(-h, 0, 0), (-h + .12, 0, 0), (h - .12, 0, 0), (h, 0, 0)], [1.5, 1.75, 1.75, 1.5], 18)
    for o in outs:
        cyl("oliveD", (o * (h - .06), 0, 0), (o * (h + .05), 0, 0), 1.28, 16); cyl("olive", (o * h, 0, 0), (o * (h + .22), 0, 0), .42, 10)
        for k in range(8): a = k * pi / 4; e = V((0, sin(a), cos(a))); box("olive", V((o * (h + .09), 0, 0)) + e * .78, (.1, .9, .26), (X, e, X.cross(e)))
wheel("WheelF", .95, (-1, 1)); wheel("WheelB", 1.7, (-1, 1))
kind("SteerW")   # lies flat around y
n = 16
for k in range(n): a = 2 * pi * (k + .5) / n; e = V((cos(a), 0, sin(a))); t = V((-sin(a), 0, cos(a))); box("tyre", e * .95, (.17, .17, .42), (e, UP, t))
for k in range(4): a = k * pi / 2; e = V((cos(a), 0, sin(a))); box("iron", e * .47, (.95, .1, .13), (e, UP, e.cross(UP)))
cyl("brass", (0, -.1, 0), (0, .14, 0), .2, 8)
