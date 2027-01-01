# Nations of Warfare: the big island. Everything comes from one seed: coast, mountains, lakes, flat places for towns and
# bases, roads that find their own way, the muddy front line with craters, and where every tree and rock stands.
# Roblox directions: X across, Z from the enemy (-) to you (+). Local 0,0 is the middle of the trench. One cell = 4 studs.
import numpy as np, heapq, json, sys
from scipy.ndimage import gaussian_filter, distance_transform_edt, map_coordinates, zoom
SEED, N, C = 1917, 1500, 4.0
SEA = -20.0
rng = np.random.default_rng(SEED)
ax = (np.arange(N) + .5) * C - N * C / 2
X, Z = np.meshgrid(ax, ax, indexing="ij")     # [x, z]
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def noise(size, octaves=5, gain=.5, seed=0):
    r = np.random.default_rng(SEED * 31 + seed); out = np.zeros((N, N)); amp, tot = 1, 0
    for o in range(octaves):
        k = max(2, int(N * C / (size / 2 ** o))) + 4; g = r.normal(size=(k, k)); f = (k - 4) / N
        i = np.arange(N) * f + 1.5; I, J = np.meshgrid(i, i, indexing="ij")
        out += amp * map_coordinates(g, [I, J], order=3, mode="nearest"); tot += amp * amp; amp *= gain
    return out / np.sqrt(tot) / .75
# --------------------------------------------------------------- places. x, z, radius, height (None = what the land has)
SITES = {
    "Millbrook":    dict(kind="town", x=-900, z=1150, r=230, side=1),
    "Port Ashford": dict(kind="town", x=1250, z=1900, r=230, side=1, coast=True),
    "Fort Harrow":  dict(kind="base", x=500, z=1050, r=310, side=1),
    "Grauwald":     dict(kind="town", x=-1150, z=-1250, r=230, side=-1),
    "Steinfels":    dict(kind="town", x=950, z=-1750, r=210, side=-1),
    "Fort Eisen":   dict(kind="base", x=-150, z=-1150, r=310, side=-1),
}
# --------------------------------------------------------------- the land
R = np.hypot(X / 1.04, Z); ang = np.arctan2(Z, X)
coast = 2280 + 300 * noise(1500, 5, .5, 1) + 120 * np.sin(3 * ang + 1)
inland = coast - R                                  # studs from the shore, more or less
inland = np.minimum(inland, (2900 - np.maximum(np.abs(X), np.abs(Z))) * .9)
front = np.abs(Z + 90 * np.sin(X / 620) * smooth(300, 900, np.abs(X)) )   # distance from the middle of no man's land
big, mid, small = noise(1700, 4, .5, 2), noise(620, 4, .5, 3), noise(140, 4, .55, 4)
ridge = gaussian_filter(1 - np.abs(noise(900, 5, .5, 5)) / 1.5, 3)
mount = smooth(.0, 1, smooth(900, 1900, X * .82 - Z * .62) + smooth(1100, 2000, -X * .9 + Z * .1) * .75)   # north-east and west
land = 14 + 20 * big + 15 * mid + 3.2 * small + mount * (70 + 190 * np.clip(ridge, 0, 1) ** 2.2 + 11 * small)
land = np.where(land < 3, 3 + (land - 3) * .25, land)
quiet = smooth(150, 620, front)                     # flat near the front line
land = land * quiet + (0.0 + 1.1 * small) * (1 - quiet)
shore = smooth(-40, 330, inland)
h = SEA - 30 + (30 + 5) * smooth(-300, 60, inland) + (land - SEA - 5) * shore
# lakes
LAKES = [(-420, 1900, 190, 130), (-1750, 620, 150, 210), (1500, -700, 170, 120), (-560, -1950, 210, 130)]
water = np.full((N, N), SEA)
for x, z, a, b in LAKES:
    d = np.hypot((X - x) / a, (Z - z) / b) * (1 + .13 * mid); ring = (d > 1.0) & (d < 1.3); lv = float(np.percentile(h[ring], 12)) - 1.5
    h = np.where(d < 1.7, h * smooth(1.05, 1.7, d) + np.maximum(np.minimum(h, lv + 9), lv + 1.5) * (1 - smooth(1.05, 1.7, d)), h)
    h = np.where(d < 1.06, np.minimum(h, lv + 1.5 - 19 * (1 - np.clip(d / 1.06, 0, 1) ** 2)), h); water = np.where(d < 1.12, lv, water)
# flat ground for towns and bases
flat = np.zeros((N, N))
for s in SITES.values():
    d = np.hypot(X - s["x"], Z - s["z"]); lv = float(np.median(h[d < s["r"]])); lv = max(lv, SEA + 9); lv = min(lv, 46)
    if s.get("coast"): lv = SEA + 9
    s["y"] = round(lv, 2); k = 1 - smooth(s["r"], s["r"] * 1.75, d); target = lv + .5 * small * (s["kind"] == "town")
    if s.get("coast"): k *= smooth(-10, 60, inland)
    h = h * (1 - k) + target * k; flat = np.maximum(flat, k)
# --------------------------------------------------------------- roads
G = 6; gh = gaussian_filter(h, 3)[G // 2::G, G // 2::G]; gw = (h <= water + 1.5)[G // 2::G, G // 2::G]; M = gh.shape[0]; cell = C * G
gf = front[G // 2::G, G // 2::G]; used = np.zeros((M, M), bool)
idx = lambda x, z: (int((x + N * C / 2) / cell), int((z + N * C / 2) / cell))
def route(a, b):
    a, b = idx(*a), idx(*b); dist = {a: 0}; prev = {}; heap = [(0, a)]
    while heap:
        f, u = heapq.heappop(heap)
        if u == b: break
        for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1), (2, 1), (1, 2), (-1, 2), (-2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1)):
            v = (u[0] + dx, u[1] + dz)
            if not (0 <= v[0] < M and 0 <= v[1] < M): continue
            L = np.hypot(dx, dz) * cell; slope = abs(gh[v] - gh[u]) / L
            c = L * (1 + (slope * 14) ** 2 + (60 if gw[v] else 0) + (0 if used[v] else .9))
            n = dist[u] + c
            if n < dist.get(v, 1e18): dist[v] = n; prev[v] = u; heapq.heappush(heap, (n + np.hypot(v[0] - b[0], v[1] - b[1]) * cell, v))
    p = [b]
    while p[-1] != a: p.append(prev[p[-1]])
    p = p[::-1]
    for q in p: used[q] = True
    P = np.array([((i + .5) * cell - N * C / 2, (j + .5) * cell - N * C / 2) for i, j in p], float)
    for _ in range(6): P[1:-1] = (P[:-2] + 2 * P[1:-1] + P[2:]) / 4
    seg = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; n = int(seg[-1] / 3) + 2; t = np.linspace(0, seg[-1], n)
    return np.c_[np.interp(t, seg, P[:, 0]), np.interp(t, seg, P[:, 1])]
at = lambda n: (SITES[n]["x"], SITES[n]["z"])
ROADS = [("Fort Harrow", "Millbrook"), ("Fort Harrow", "Port Ashford"), ("Millbrook", "Port Ashford"), ("Fort Eisen", "Grauwald"), ("Fort Eisen", "Steinfels"), ("Grauwald", "Steinfels")]
paths = [route(at(a), at(b)) for a, b in ROADS]
paths += [route(at("Fort Harrow"), (10, 190)), route(at("Fort Eisen"), (-20, -190))]     # supply roads to the trenches
paths += [route((10, 190), (-1500, 330)), route((10, 190), (1500, 330)), route((-20, -190), (-1500, -330)), route((-20, -190), (1500, -330))]  # behind the front
road = np.full((N, N), 1e9); level = np.zeros((N, N)); mask = np.ones((N, N), bool); src = np.zeros((N, N)); hs = gaussian_filter(h, 2)
for P in paths:
    i = (P[:, 0] + N * C / 2) / C - .5; j = (P[:, 1] + N * C / 2) / C - .5
    y = map_coordinates(hs, [i, j], order=1); y = np.maximum(gaussian_filter(y, 22, mode="nearest"), SEA + 5)
    a, b = np.round(i).astype(int).clip(0, N - 1), np.round(j).astype(int).clip(0, N - 1); mask[a, b] = False; src[a, b] = y
d, (ii, jj) = distance_transform_edt(mask, return_indices=True); road = d * C; level = gaussian_filter(src[ii, jj], 1.5)
k = 1 - smooth(9, 40, road); h = h * (1 - k) + level * k
# --------------------------------------------------------------- the front line: mud, craters
band = 210 + 55 * noise(500, 3, .5, 7); war = 1 - smooth(band * .75, band * 1.25, front); war *= smooth(60, 200, inland)
craters = []
for _ in range(1500):
    x, z = rng.uniform(-2300, 2300), rng.normal(0, 120); z -= 90 * np.sin(x / 620) * float(smooth(300, 900, abs(x)))
    i, j = int((x + 3000) / C), int((z + 3000) / C)
    if war[i, j] < .5 or road[i, j] < 26 or (abs(x) < 128 and abs(z) < 110): continue
    r = float(rng.choice([7, 9, 12, 16, 22], p=[.28, .3, .25, .12, .05]))
    if any((x - a) ** 2 + (z - b) ** 2 < (r + q) ** 2 * .8 for a, b, q, _ in craters): continue
    craters.append((x, z, r, 0))
for n, (x, z, r, _) in enumerate(craters):
    i0, i1, j0, j1 = (int((x - r * 2 + 3000) / C), int((x + r * 2 + 3000) / C) + 2, int((z - r * 2 + 3000) / C), int((z + r * 2 + 3000) / C) + 2); w = np.s_[max(i0, 0):i1, max(j0, 0):j1]
    q = np.hypot(X[w] - x, Z[w] - z) / r; base = float(np.median(h[w])); dep = r * .42
    h[w] += np.where(q < 1, -dep * (1 - q * q), 0) + r * .09 * np.exp(-((q - 1.05) / .22) ** 2)
    if r >= 9 and rng.random() < .75: water[w] = np.where(q < 1.0, base - dep * .55, water[w]); craters[n] = (x, z, r, 1)
# the hand made trench from Blender lies here: nothing above it, the land meets its edge
ex, ez = np.abs(X), np.abs(Z); near = 1 - smooth(0, 60, np.maximum(ex - 106, ez - 88)); h = h * (1 - near) + .1 * near
hole = (ex < 93) & (ez < 75); h = np.where(hole, -15, h)
# --------------------------------------------------------------- what the ground is made of
gx, gz = np.gradient(gaussian_filter(h, 1), C); steep = np.hypot(gx, gz)
MATS = ["Grass", "LeafyGrass", "Ground", "Mud", "Sand", "Rock", "Slate", "Snow", "Cobblestone", "Sandstone"]
m = np.zeros((N, N), np.uint8); m[(mid + .4 * small) > .55] = 1; m[(big * .5 + small * .5 > 1.5)] = 2
m[(h < SEA + 6.5 + 1.6 * small)] = 4; m[(steep > .62)] = 6; m[(steep > .85)] = 5; m[(h > 205 + 16 * small) & (steep < .95)] = 7
lakeside = (h < water + 2.2) & (water > SEA); m[lakeside] = 2
m[war + .12 * small > .5] = 3; m[(war + .2 * mid > .22) & (m < 2)] = 2
m[road < 10 + 1.5 * small] = 2
town = np.zeros((N, N), bool)
for s in SITES.values():
    d = np.hypot(X - s["x"], Z - s["z"])
    if s["kind"] == "town": m[(d < 52 + 4 * small)] = 8; m[(road < 10) & (d < s["r"])] = 8
    else: m[(d < 120 + 12 * small) & (m != 8)] = 2
m[(war > .55) & (road < 11)] = 3
# --------------------------------------------------------------- trees and rocks
free = (road > 24) & (h > water + 3) & (flat < .55) & (steep < .6) & (war < .25) & ~((ex < 125) & (ez < 105))
forest = smooth(.1, .9, mid * .7 + noise(300, 3, .5, 9) * .75 + .1) * (1 - smooth(.15, .5, war)); forest *= smooth(40, 160, inland) * (h < 190)
things = []
def scatter(tries, prob, kinds, gap, lo, hi):
    grid = {}; n = 0
    for x, z, u, kd, sc, yaw in zip(rng.uniform(-2700, 2700, tries), rng.uniform(-2700, 2700, tries), rng.random(tries), rng.random(tries), rng.uniform(lo, hi, tries), rng.uniform(0, 360, tries)):
        i, j = int((x + 3000) / C), int((z + 3000) / C)
        if u > prob[i, j]: continue
        g = (int(x // gap), int(z // gap))
        if any((a, b) in grid for a in range(g[0] - 1, g[0] + 2) for b in range(g[1] - 1, g[1] + 2)): continue
        grid[g] = 1; k = kinds(i, j, kd); things.append((k, x, z, sc, yaw)); n += 1
    return n
def tree(i, j, k): high = h[i, j] > 75 + 20 * small[i, j]; return ("pine1" if k < .55 else "pine2") if high or k < .36 else ("oak1" if k < .6 else "oak2" if k < .84 else "birch")
nt = scatter(130000, np.where(free, .02 + .95 * forest ** 1.3, 0), tree, 14, .8, 1.4)
nd = scatter(60000, np.where((road > 14) & (h > water + 1) & ~((ex < 112) & (ez < 94)), .07 * np.clip(war * 1.2, 0, 1), 0), lambda i, j, k: "dead1" if k < .5 else "dead2", 17, .8, 1.3)
nr = scatter(30000, np.where((road > 20) & (flat < .3) & (war < .3) & (h > water + 1), .03 + .28 * (steep > .4), 0), lambda i, j, k: "rock1" if k < .6 else "rock2", 22, .6, 2.2)
if __name__ == "__main__":
    print("land %.0f%%  top %.0f  lowest %.0f  craters %d  trees %d dead %d rocks %d" % (100 * (h > SEA).mean(), h.max(), h.min(), len(craters), nt, nd, nr))
    print({n: (s["x"], s["y"], s["z"]) for n, s in SITES.items()}); print("roads %.1f km" % (sum(len(p) * 3 for p in paths) / 1000), "slope p99 on land %.2f" % np.percentile(steep[h > SEA], 99))
    print("materials", {MATS[i]: round(float((m == i).mean() * 100), 1) for i in range(len(MATS))})
    from PIL import Image, ImageDraw
    col = np.array([(96, 116, 62), (82, 102, 52), (116, 96, 70), (82, 64, 50), (196, 180, 138), (112, 108, 104), (96, 98, 102), (232, 236, 240), (140, 132, 122), (150, 130, 100)], float)[m]
    wet = h < water; dep = np.clip((water - h) / 60, 0, 1)[..., None]; col = np.where(wet[..., None], np.array([70, 116, 132]) * (1 - dep) + np.array([26, 54, 78]) * dep, col)
    sh = np.clip(1 + (gx * -.7 + gz * -.7) * .9, .45, 1.5)[..., None]; col = np.clip(col * np.where(wet[..., None], 1, sh), 0, 255)
    im = Image.fromarray(col.astype(np.uint8).transpose(1, 0, 2)); D = ImageDraw.Draw(im); px = lambda x, z: ((x + 3000) / C, (z + 3000) / C)
    for k, x, z, s, y in things: a, b = px(x, z); c = {"p": (38, 62, 42), "o": (58, 84, 38), "b": (92, 112, 58), "d": (44, 36, 30), "r": (150, 146, 140)}[k[0]]; w = 1.5 * s; D.ellipse((a - w, b - w, a + w, b + w), fill=c)
    im = im.resize((1500, 1500)); D = ImageDraw.Draw(im)
    from PIL import ImageFont
    F = ImageFont.load_default(26)
    for n, s in SITES.items(): a, b = px(s["x"], s["z"]); D.ellipse((a - s["r"] / C, b - s["r"] / C, a + s["r"] / C, b + s["r"] / C), outline=(80, 150, 255) if s["side"] > 0 else (255, 90, 70), width=3); D.text((a, b - 78), n, fill="white", font=F, anchor="mm", stroke_width=3, stroke_fill="black")
    a, b = px(-106, -88); c, d = px(106, 88); D.rectangle((a, b, c, d), outline=(255, 210, 60), width=3); D.text(px(0, -130), "Your trench", fill=(255, 220, 90), font=F, anchor="mm", stroke_width=3, stroke_fill="black")
    im.save("world_map.png")
