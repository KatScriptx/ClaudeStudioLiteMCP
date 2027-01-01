# the three towns. x, z from the middle of the place, turn in degrees (0 looks to +z, 90 to +x)
import random
from math import hypot, atan2, degrees, sin, cos, radians
import numpy as np
class Town:
    def __init__(s, name, seed): s.name, s.q, s.P, s.S, s.boxes, s.lanes = name, random.Random(seed), [], [], [], []; TOWNS[name] = s
    def rect(s, k, x, z, t, m=0):
        lo, hi = FOOT[k]; a = radians(t); hx, hz = (hi[0] - lo[0]) / 2 + m, (hi[2] - lo[2]) / 2 + m; ox, oz = (hi[0] + lo[0]) / 2, (hi[2] + lo[2]) / 2; cx, cz = x + ox * cos(a) + oz * sin(a), z - ox * sin(a) + oz * cos(a)
        return [(cx + u * hx * cos(a) + w * hz * sin(a), cz - u * hx * sin(a) + w * hz * cos(a)) for u, w in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    def hits(s, r):
        for o in s.boxes:
            sep = False
            for poly in (r, o):
                for i in range(4):
                    (x0, z0), (x1, z1) = poly[i], poly[(i + 1) % 4]; n = (z0 - z1, x1 - x0); a = [p[0] * n[0] + p[1] * n[1] for p in r]; b = [p[0] * n[0] + p[1] * n[1] for p in o]
                    if max(a) <= min(b) or max(b) <= min(a): sep = True; break
                if sep: break
            if not sep: return True
        return False
    def put(s, k, x, z, t=0, tint=1.0, y=None, m=.4, must=True, keep=True):
        if k[0] != "@":
            r = s.rect(k, x, z, t, m)
            if s.hits(r):
                if must: print("  overlap", s.name, k, round(x), round(z))
                else: return False
            if keep: s.boxes.append(r)
        s.P.append((k, x, z, t, tint, y)); return True
    def lane(s, pts, half=7, pave=True): # a street. Nothing may stand on it
        pts = [tuple(map(float, p)) for p in pts]; s.lanes.append(pts)
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            L = hypot(x1 - x0, z1 - z0); a, b = (x1 - x0) / L, (z1 - z0) / L; s.boxes.append([(x0 - b * half, z0 + a * half), (x1 - b * half, z1 + a * half), (x1 + b * half, z1 - a * half), (x0 + b * half, z0 - a * half)])
            if pave:
                for i in range(int(L / 6) + 1): x, z = x0 + a * i * 6, z0 + b * i * 6; s.S.append((x - 6, x + 6, z - 6, z + 6))
    def at(s, pts, u):
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            L = hypot(x1 - x0, z1 - z0)
            if u <= L: return x0 + (x1 - x0) * u / L, z0 + (z1 - z0) * u / L, (x1 - x0) / L, (z1 - z0) / L
            u -= L
    def line(s, pts, kinds, side, gap=9, step=5, space=1.5, start=0, end=None): # houses along a street, doors to the street. side 1: on the right when you walk along
        pts = [tuple(map(float, p)) for p in pts]; L = sum(hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(pts, pts[1:])); u = start; i = 0; end = end or L
        while u < end:
            k = kinds[i % len(kinds)]; lo, hi = FOOT[k]; w = hi[0] - lo[0]; x, z, a, b = s.at(pts, min(u + w / 2, L - .1)); nx, nz = -b * side, a * side; d = gap + hi[2]
            if u + w > end + 6: break
            if s.put(k, x + nx * d, z + nz * d, degrees(atan2(-nx, -nz)) + s.q.uniform(-2, 2), s.q.uniform(.88, 1.1), must=False, m=.6): u += w + space; i += 1
            else: u += step
    def barricades(s, pts, us, kind="Barricade"):
        for n, u in enumerate(us): x, z, a, b = s.at([tuple(map(float, p)) for p in pts], u); o = 5.5 if n % 2 else -5.5; s.P.append((kind, x - b * o, z + a * o, degrees(atan2(-a, -b)) + s.q.uniform(-7, 7), 1, None))
    def scatter(s, kinds, n, r0, r1, m=1.5, ok=lambda x, z: True):
        for _ in range(n * 14):
            if n <= 0: break
            a, r = s.q.uniform(0, 6.283), (s.q.uniform(r0 * r0, r1 * r1)) ** .5; x, z = r * cos(a), r * sin(a); k = s.q.choice(kinds)
            if not ok(x, z): continue
            if k[0] == "@":
                t = [(x - 3, z - 3), (x + 3, z - 3), (x + 3, z + 3), (x - 3, z + 3)]
                if s.hits(t): continue
                s.boxes.append(t); s.P.append((k, x, z, s.q.uniform(0, 360), s.q.uniform(.85, 1.25), None)); n -= 1
            elif s.put(k, x, z, s.q.uniform(0, 360), 1, must=False, m=m): n -= 1
    def circle(s, x, z, r):
        for i in range(-int(r // 6), int(r // 6) + 1): w = (r * r - (i * 6) ** 2) ** .5; s.S.append((x - w, x + w, z + i * 6 - 3, z + i * 6 + 3))
TOWNS = {}
SEA = -20
# ================================================================= Port Ashford
t = Town("Port Ashford", 3)
main = [(-157, -307), (-95, -187), (-30, -69), (-2, -16)]; t.lane(main); sq = (14, 20); t.circle(*sq, 46)
west = [(-32, 26), (-150, 30)]; east = [(58, 8), (150, -70)]; down = [(14, 62), (14, 104)]; front_ = [(-66, 96), (122, 96)]
t.lane(west); t.lane(east); t.lane(down, pave=True); t.lane(front_, 6)
t.boxes.append([(sq[0] - 30, sq[1] - 28), (sq[0] + 30, sq[1] - 28), (sq[0] + 30, sq[1] + 30), (sq[0] - 30, sq[1] + 30)])
# the quay, the piers and the boats: their height is fixed
for i in range(6): t.put("Quay", -20 + i * 24, 130, 0, y=-10.6, m=-.1)
for x in (4, 76):
    for j in range(4): t.put("Pier", x, 154 + j * 24, 0, y=-10.6, m=-.1)
for x, z, r in ((18, 190, 4), (-10, 214, 182), (90, 178, -3), (62, 212, 176), (40, 166, 86)): t.put("Boat", x, z, r, y=SEA + .3, m=0)
for x, z, r in ((-12, 160, 60), (57, 176, 20), (88, 220, 130)): t.put("RowBoat", x, z, r, y=SEA + .3, m=0)
t.put("Lighthouse", 138, 58, 250)
t.put("Hall", 18, -41, 0); t.put("Inn", 66, 44, 270); t.P += [("Crane", 30, 133, 0, 1, -10.6), ("Crane", 104, 133, 0, 1, -10.6)]
t.put("Warehouse", -42, 66, 0); t.put("Warehouse", 48, 73, 180, .94) if False else None
t.line(front_, ["Warehouse"], -1, gap=7, start=130, end=190)
t.line(main, ["HouseE", "HouseA", "Cottage", "HouseD"], 1, start=100); t.line(main, ["HouseB", "HouseC", "HouseE", "RuinA"], -1, start=108)
t.line(west, ["HouseE", "HouseC", "Cottage"], 1); t.line(west, ["HouseB", "RuinB", "HouseE", "Cottage"], -1, start=4); t.line(east, ["HouseA", "HouseE", "RuinB"], 1, start=4); t.line(east, ["HouseD", "Cottage", "HouseB"], -1, start=4)
t.P += [("Well", 6, 14, 20, 1, None), ("Stall", 34, 26, 250, 1, None), ("Stall", -8, 40, 150, 1, None), ("Cart", 34, 2, 120, 1, None)]
t.barricades(main, (130, 168, 212, 250, 292)); t.barricades(west, (16, 60)); t.barricades(east, (14, 56)); t.barricades(front_, (40, 84, 116, 160)); t.P += [("Barricade", 2, 2, 190, 1, None), ("Barricade", 24, 44, 10, 1, None), ("Barricade", 40, 14, 100, 1, None)]
for x, z, r in ((-22, 128, 20), (52, 126, 0), (-6, 124, 40), (70, 138, 10), (112, 124, 0), (54, 138, 60)): t.P.append((("Crates", "Barrels", "Crates")[int(x) % 3], x, z, r, 1, -10.6))
for x, z, r in ((-30, 122, 0), (88, 122, 4)): t.P.append(("NetRack", x, z, r, 1, -10.6))
for x, z in ((-20, -2), (50, -14), (-14, 52), (44, 56), (-50, 88), (72, 88)): t.P.append(("Lamp", x, z, 0, 1, None))
land = lambda x, z: z < 92 and x + z * .55 < 150 and z - x * .9 < 210
t.scatter(["Crates", "Barrels", "Cart", "Rubble"], 9, 40, 170, 0, land); t.scatter(["@oak1", "@birch", "@oak2"], 22, 70, 235, 2, land); t.P.append(("Sign", -116, -252, 205, 1, None))
t.start, t.look, t.truck = (-148, -291), (.47, .88), (-142, -250, 153); t.flag = (20, 6)
t.guards = [(-76, -154, "the north road"), (-48, -102, "the north road"), (-12, -14, "the square"), (34, 36, "the square"), (-20, 96, "the harbour"), (60, 97, "the harbour"), (100, 126, "the quay")]
t.shooters = [((-60, -130), (-105, -205), "a house on the north road"), ((20, 10), (-40, -80), "the houses at the square"), ((70, 0), (14, 20), "the houses at the square"), ((-42, 66), (20, 96), "the warehouse"), ("Lighthouse", (14, 30), "the lighthouse")]
# ================================================================= Grauwald
t = Town("Grauwald", 8)
main = [(285, 101), (208, 76), (109, 34), (36, 2)]; t.lane(main); t.circle(0, -4, 40); west = [(-36, -6), (-170, -24)]; north = [(4, -42), (14, -150)]; south = [(-6, 36), (-20, 150)]
for l in (west, north, south): t.lane(l, 6)
t.boxes.append([(-26, -30), (26, -30), (26, 22), (-26, 22)])
t.put("WatchTower", -44, 34, 45); t.put("Inn", -42, -42, 50); t.put("Sawmill", 62, -76, -72); t.put("Church", 44, 62, 200) if False else None; t.put("Barn", 62, 62, 200, .95)
t.line(main, ["HouseC", "Cottage", "RuinA", "HouseC"], 1, start=70); t.line(main, ["Cottage", "HouseC", "HouseC", "Cottage"], -1, start=64)
for l, a, b in ((west, ["HouseC", "Cottage", "RuinB"], ["Cottage", "HouseC", "HouseC"]), (north, ["Cottage", "HouseC"], ["HouseC", "RuinA", "Cottage"]), (south, ["HouseC", "Cottage"], ["Cottage", "HouseC"])): t.line(l, a, 1, start=6); t.line(l, b, -1, start=10)
for x, z, r in ((94, -48, 30), (100, -84, 10), (36, -104, 100), (80, -112, 60), (150, 20, 110), (-70, 60, 20)): t.put("LogPile", x, z, r, must=False)
t.P += [("Well", -2, 0, 40, 1, None), ("Stall", 18, -22, 340, 1, None), ("Cart", -16, 14, 70, 1, None), ("LogPile", 16, 16, 120, 1, None), ("Sign", 236, 102, 290, 1, None)]
t.barricades(main, (76, 112, 158, 196, 236)); t.barricades(west, (14, 64)); t.barricades(north, (12, 60)); t.barricades(south, (16, 60)); t.P += [("Barricade", 26, -12, 290, 1, None), ("Barricade", -24, -20, 60, 1, None), ("Barricade", 6, 26, 170, 1, None), ("Blockade", 60, -44, 20, 1, None), ("Barricade", 84, -62, 30, 1, None)]
for x, z in ((30, 24), (-30, 16), (20, -40), (90, 40), (-60, -24), (170, 50)): t.P.append(("Lamp", x, z, 0, 1, None))
t.scatter(["Crates", "Barrels", "LogPile", "Hay"], 12, 40, 190, 0); t.scatter(["@pine1", "@pine2", "@pine1", "@oak2"], 120, 48, 250, 2)
t.start, t.look, t.truck = (312, 107), (-.95, -.32), (266, 112, -72); t.flag = (8, -14)
t.guards = [(186, 66, "the forest road"), (140, 48, "the forest road"), (22, -2, "the square"), (-18, -16, "the square"), (0, 24, "the square"), (68, -48, "the sawmill"), (-80, -12, "the west street")]
t.shooters = [((130, 45), (215, 78), "a house on the forest road"), ((-42, -42), (20, 0), "the inn"), ((20, 50), (30, 0), "the houses at the square"), ("Sawmill", (30, -30), "the sawmill"), ("WatchTower", (60, 12), "the watchtower")]
# ================================================================= Steinfels
t = Town("Steinfels", 21)
main = [(-303, 57), (-197, 41), (-116, 33), (-63, 26), (-36, 18)]; t.lane(main); t.circle(0, 8, 44); east = [(42, 14), (160, 34)]; north = [(-4, -36), (-22, -150)]; south = [(-2, 50), (-10, 170)]
t.boxes.append([(-28, -20), (28, -20), (28, 36), (-28, 36)])
# the town wall: it stands across the road, with the gate in it
gx, gz, ga = -158, 37.2, degrees(atan2(-1, .1)); d = (sin(radians(ga)), cos(radians(ga))); r_ = (cos(radians(ga)), -sin(radians(ga)))
for l in (east, north, south): t.lane(l, 6)
t.P.append(("Gate", gx, gz, ga, 1, None)); t.boxes.append(t.rect("Gate", gx, gz, ga))
for s_ in (-1, 1):
    for i in range(7): u = s_ * (16.5 + 8 + i * 16); k = "CWallB" if (s_, i) in ((1, 2), (-1, 3)) else "CWall"; x, z = gx + r_[0] * u, gz + r_[1] * u; t.P.append((k, x, z, ga, 1, None)); t.boxes.append(t.rect(k, x, z, ga))
t.put("Keep", 84, -66, 312); t.put("Church", 70, 84, 250, .96); t.put("Hall", -46, -46, 40)
t.line(main, ["HouseD", "Cottage", "HouseD", "RuinB"], 1, start=168); t.line(main, ["HouseD", "HouseA", "RuinA", "HouseD"], -1, start=170)
for l, a, b in ((east, ["HouseD", "Cottage", "HouseA"], ["HouseD", "HouseD", "Cottage"]), (north, ["HouseD", "Cottage", "HouseD"], ["Cottage", "RuinB", "HouseD"]), (south, ["HouseA", "HouseD", "Cottage"], ["HouseD", "Cottage", "RuinA"])): t.line(l, a, 1, start=4); t.line(l, b, -1, start=8)
t.P += [("Well", 0, 8, 10, 1, None), ("Stall", 22, 28, 220, 1, None), ("Stall", -24, 32, 140, 1, None), ("Cart", 24, -10, 30, 1, None), ("Sign", -244, 62, 95, 1, None)]
t.barricades(main, (96, 132, 172, 206, 240)); t.barricades(east, (14, 60)); t.barricades(north, (14, 60)); t.barricades(south, (18, 66)); t.P += [("Barricade", 14, -12, 200, 1, None), ("Barricade", -14, 26, 30, 1, None), ("Barricade", 30, 10, 90, 1, None), ("Barricade", 58, -40, 130, 1, None), ("Barricade", 46, -60, 100, 1, None)]
for x, z in ((-30, -14), (36, -18), (34, 40), (-84, 44), (-34, 44), (-142, 26)): t.P.append(("Lamp", x, z, 0, 1, None))
t.scatter(["Crates", "Barrels", "Rubble", "Cart"], 10, 40, 150, 0); t.scatter(["@pine1", "@pine2", "@rock1", "@rock2", "@birch"], 46, 60, 215, 2, lambda x, z: x > -140)
t.start, t.look, t.truck = (-312, 60), (1, -.12), (-262, 70, 98); t.flag = (-10, -6)
t.guards = [(-143, 29, "the gate"), (-122, 41, "the gate"), (-92, 30, "the west street"), (-16, 16, "the square"), (22, 2, "the square"), (4, 30, "the square"), (52, -50, "the castle"), (66, 18, "the east street")]
t.shooters = [((-100, 30), (-165, 38), "a house behind the gate"), ((-46, -46), (-20, 20), "the town hall"), ((20, 60), (0, 10), "the houses at the square"), ("Keep", (40, -20), "the castle", 1), ("Keep", (0, 0), "the top of the castle", 9)]
