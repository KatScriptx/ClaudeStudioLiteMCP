# where everything stands in Millbrook. x, z from the middle of the square, turn in degrees (0 looks to +z, 90 to +x)
import random
from math import hypot, atan2, degrees
q = random.Random(11); P = []
def put(k, x, z, t=0, tint=1.0): P.append((k, x, z, t, tint))
def row(kinds, x0, z0, x1, z1, L=8, skip=()):
    d = hypot(x1 - x0, z1 - z0); n = max(1, round(d / L)); t = degrees(atan2(-(z1 - z0), x1 - x0))
    for i in range(n):
        if i not in skip: u = (i + .5) / n; put(q.choice(kinds), x0 + (x1 - x0) * u, z0 + (z1 - z0) * u, t)
BUILD = [("Hall", -26, -68, 0), ("Inn", 30, -64, 0), ("Church", -92, 16, 90), ("Bakery", -58, -34, 90), ("HouseA", -32, 58, 180), ("HouseC", -6, 58, 180), ("HouseB", 34, 58, 180), ("HouseC", 58, -32, 270, .92), ("RuinA", 58, 14, 270), ("HouseA", 60, 42, 270, .9),
    ("Cottage", 98, -30, 1), ("HouseA", 100, 13, 180, 1.1), ("HouseB", 134, -34, -2, .92), ("RuinB", 134, 11, 181), ("Cottage", 166, 9, 183, .93), ("Barn", 174, -50, 4),
    ("HouseC", -17, -104, 90, 1.05), ("RuinB", 23, -101, 270, .9), ("HouseA", 25, -131, 268, .86), ("RuinA", -18, -135, 92, 1.1),
    ("HouseB", -85, -35, 0), ("HouseC", -113, -37, 1, .95), ("Mill", -170, -42, 0), ("Cottage", -152, 10, 178),
    ("Cottage", -3, 92, 91, 1.05), ("HouseA", 34, 97, 270), ("RuinB", -4, 123, 88, 1.1), ("HouseC", 33, 127, 269, .9)]
for b in BUILD: put(*b)
put("Well", -2, 4, 15); put("Stall", -24, -14, 12); put("Stall", 20, 24, 196); put("Stall", -22, 24, 170, .9); put("Cart", 28, -14, 60); put("Cart", 3, -128, 20); put("Cart", 118, -24, 95)
for x, z in ((-40, -42), (10, -43), (42, -20), (-42, 38), (22, 40), (82, -18), (-76, -4)): put("Lamp", x, z, 0)
for x, z, t in ((44, 34, 40), (-6, -92, 100), (150, -18, 10), (7, 84, 200), (-132, -4, 0)): put("LampOff", x, z, t)
# barricades: the enemy would come from the north and along the road
for x, z, t in ((-3, -86, 180), (9, -84, 176), (78, -14, 90), (77, -4, 94), (-50, -9, 270), (14, 44, 8), (2, -42, 184), (-120, -12, 268), (16, -26, 200), (38, 4, 84), (146, -14, 92), (170, -4, 86), (204, -13, 90), (132, -3, 88), (-72, -17, 94)): put("Barricade", x, z, t)
for x, z, t in ((8, -148, 180), (110, -9, 88), (-98, -15, 92), (20, 150, 4), (-36, -38, 10)): put("Blockade", x, z, t)
for x, z, t in ((40, -46, 0), (-45, -47, 30), (-44, -22, 10), (47, 28, 90), (-20, 45, 0), (88, -20, 0), (186, -28, 50), (-154, -30, 20), (8, -60, 90), (44, 84, 0), (10, -118, 20), (-102, -22, 0)): put("Crates", x, z, t)
for x, z, t in ((12, -50, 0), (-46, -33, 80), (46, -43, 0), (-44, 47, 60), (48, 52, 10), (160, -34, 0), (8, 104, 0), (122, 1, 0), (-4, -118, 0)): put("Barrels", x, z, t)
for x, z, t in ((192, -60, 90), (158, -62, 10), (190, -38, 30), (-190, -30, 60), (-142, -50, 0), (150, 24, 20)): put("Hay", x, z, t)
for x, z, t in ((46, 6, 0), (16, -98, 0), (118, 16, 0), (-10, 128, 0), (-64, 36, 0), (4, -140, 40)): put("Rubble", x, z, t, 1)
put("Trough", -14, 8, 80); put("Trough", 160, -30, 5); put("Sign", 204, -20, 275); put("Sign", 12, -172, 180)
for i in range(4): put("Pole", 92 + i * 38, -21, 90)
# the churchyard behind a low wall
S = ["Wall8", "Wall8", "Wall8", "Wall8B"]
row(S, -124, 40, -124, 82); row(S, -124, 82, -60, 82); row(S, -60, 82, -60, 42, skip=(2,))
for i in range(7):
    for j in range(3):
        if q.random() < .84: put(q.choice(("Grave", "Grave", "GraveX")), -117 + i * 8.2 + q.uniform(-.6, .6), 47 + j * 11 + q.uniform(-.6, .6), q.uniform(-6, 6), q.uniform(.85, 1.1))
# gardens and fields
F = ["Fence8"]
row(S, 88, -40, 112, -40); row(S, 112, -40, 112, -24, skip=(1,)); row(F, 120, -52, 152, -52); row(F, 152, -52, 152, -24, skip=(2,)); row(F, 152, 22, 184, 22); row(F, 184, 22, 184, 0)
row(F, 88, 26, 88, 58); row(F, 88, 58, 144, 58, skip=(3,)); row(F, 144, 58, 144, 26); row(F, -192, -62, -128, -62); row(F, -192, -62, -192, -22); row(F, -172, 24, -132, 24); row(F, -172, 24, -172, 0)
row(S, 46, 80, 74, 80); row(S, 74, 80, 74, 140, skip=(4,)); row(F, -16, 82, -48, 82); row(F, -48, 82, -48, 140, skip=(3,)); row(F, -48, 140, -12, 140); row(S, 38, -92, 66, -92, skip=(2,)); row(S, 66, -92, 66, -146); row(F, -30, -92, -60, -92); row(F, -60, -92, -60, -148, skip=(2,))
for k, x, z, s in (("oak1", -66, 62, 1.1), ("oak2", -98, 74, 1), ("birch", 62, 96, 1), ("oak1", 58, 122, 1.2), ("oak2", -34, 104, 1.1), ("birch", -40, 126, 1), ("oak1", 104, 42, 1), ("birch", 128, 46, .9), ("oak2", 168, 34, 1.1), ("oak1", 54, -112, 1.1), ("dead1", 48, -138, 1), ("dead2", -46, -120, 1), ("dead1", -40, -142, 1.1), ("oak2", -184, 6, 1.1), ("birch", -136, 34, 1), ("oak1", -208, -50, 1.2), ("oak2", 206, -58, 1), ("oak1", 106, -62, 1.1), ("birch", 138, -66, 1), ("dead2", 84, -66, 1), ("oak2", -70, -66, 1), ("birch", -98, -64, 1), ("oak1", 12, 14, .8)): P.append(("@" + k, x, z, q.uniform(0, 360), s))
# streets: x0, x1, z0, z1 of cobbles
STREETS = [(-4, 8, -176, -50), (-196, -46, -18, -6), (8, 20, 46, 176), (48, 232, -17, -3)]
