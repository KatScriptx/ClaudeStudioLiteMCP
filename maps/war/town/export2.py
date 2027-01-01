# TownsData.luau: the new kinds, and the three towns with their battles. Also the log road over the front line
import sys, bpy, json
bpy.ops.wm.read_factory_settings(use_empty=True)
exec(compile(open("build.py").read(), "b", "exec"))
import numpy as np
from scipy.ndimage import map_coordinates, maximum_filter1d, gaussian_filter1d
FOOT = {}
for k, d in KINDS.items(): v = [p for vs, _ in d["mesh"].values() for p in vs]; FOOT[k] = ([min(p[i] for p in v) for i in range(3)], [max(p[i] for p in v) for i in range(3)])
for k in KINDS:  # doors that stand open don't count
    if k.startswith(("House", "Ruin", "Cott", "Inn", "Bak")): b = next(s for s in KINDS[k]["solids"] if s[0] == "Base"); lo, hi = FOOT[k]; FOOT[k] = ([-b[1][0] / 2 - .4, lo[1], -b[1][2] / 2 - .4], [b[1][0] / 2 + .4, hi[1], b[1][2] / 2 + 2.6])
exec(compile(open("layout2.py").read(), "l2", "exec"))
H = np.load("/tmp/land.npz")["h"]; SITE = {"Port Ashford": (1250, 1900), "Grauwald": (-1150, -1250), "Steinfels": (950, -1750)}
n = lambda v: ("%.3f" % v).rstrip("0").rstrip(".") if abs(v) > 5e-4 else "0"
T = lambda p: "{" + ",".join(n(c) for c in p) + "}"
L = ["-- made by town/export2.py, don't change by hand", "return {kinds = {"]
for k in NEW2:
    d = KINDS[k]; L.append("%s = {meshes = {" % k)
    for t_, (vs, fs) in d["mesh"].items():
        lo = [min(p[i] for p in vs) for i in range(3)]; hi = [max(p[i] for p in vs) for i in range(3)]; L.append('{"%s_%s_%d_%d_%d",%s,%s},' % (k, t_, *TONES[t_], T([(a + b) / 2 for a, b in zip(lo, hi)]), T([b - a for a, b in zip(lo, hi)])))
    L.append("}, solids = {")
    for name, size, c, ax, more in d["solids"]: L.append('{"%s",%s,%s%s},' % (name, T(size), T(c), "" if not more and ax == ((1, 0, 0), (0, 1, 0)) else ",%s,%s%s" % (T(ax[0]), T(ax[1]), ",{%s}" % ",".join("%s=true" % m for m in more) if more else "")))
    L.append("}, posts = {%s}," % ",".join("{%s,%s,%d}" % (T(p), T(o), f) for p, o, f in d.get("posts", [])))
    L.append("lights = {%s}}," % ",".join("{%s,%s,%s}" % (T(p), n(r), n(b)) for p, r, b in d["lights"]))
L.append("}, towns = {"); B = ["-- who holds each town: made by town/export2.py (Millbrook is written in there too)", "return {"]
B.append('{name = "Millbrook", folder = "Town", at = {-500, 1150}, y = 0, guards = {{112, -12, "the east street"}, {88, -6, "the east street"}, {14, -20, "the square"}, {-14, 20, "the square"}, {-70, -12, "the church"}},')
B.append('shooters = {{{"HouseB 2", "HouseA 3"}, {170, -9}, "a house on the east street"}, {{"Inn 1", "HouseC 2"}, {50, -8}, "the houses at the square"}, {{"HouseA 1", "HouseB 1", "Hall 1", "Bakery 1"}, {20, -6}, "the houses at the square"}, {{"Church 1"}, {60, -8}, "the bell tower", sniper = true}}, bell = {-57, 62, 16}},')
big = ("Hall", "Inn", "Church", "Bakery", "House", "Cottage", "Ruin", "Barn", "Mill", "Warehouse", "Sawmill", "Keep", "Lighthouse")
G = {}
for name, t in TOWNS.items():
    cx, cz = SITE[name]; ground = lambda x, z: float(map_coordinates(H, [[(x + cx + 3000) / 4 - .5], [(z + cz + 3000) / 4 - .5]], order=1)[0]); cnt = {}; PL = []; worst = 0
    L.append('["%s"] = {at = {%g, 0, %g}, start = %s, look = %s, flag = %s, places = {' % (name, cx, cz, T(t.start), T(t.look), T(t.flag)))
    for k, x, z, r, tint, y in t.P:
        cnt[k] = cnt.get(k, 0) + 1; fixed = y is not None
        if y is None:
            y = ground(x, z)
            if k.startswith(big): c = [ground(*p) for p in t.rect(k, x, z, r)]; worst = max(worst, max(c) - min(c)); y = max(c) if max(c) - min(c) < 3 else y
            elif k.startswith(("Wall8", "Fence8", "Barricade", "Blockade")): y -= .1
        PL.append((k, x, y, z, r, tint, "%s %d" % (k, cnt[k]))); L.append('{"%s",%s,%s,%s,%s,%s%s},' % (k, n(x), n(y), n(z), n(r), n(tint), ",true" if fixed else ""))
    L.append("}, streets = {%s}}," % ",".join(T([round(v) for v in s]) for s in t.S))
    near = lambda x, z, r: [p[6] for p in sorted(PL, key=lambda p: hypot(p[1] - x, p[3] - z)) if p[0] in KINDS and KINDS[p[0]].get("posts") and hypot(p[1] - x, p[3] - z) < r][:4]
    bell = next(((p[1], p[2], p[3]) for p in PL if p[0] == "Church"), None); q = lambda h: "{%s}" % ", ".join('"%s"' % a for a in h)
    B.append('{name = "%s", folder = "%s", at = {%g, %g}, y = %g, guards = {%s},' % (name, name, 400 + cx, cz, round(ground(*t.start)) - 9, ", ".join('{%g, %g, "%s"}' % g for g in t.guards)))
    sh = []
    for s in t.shooters:
        h = [s[0] + " 1"] if isinstance(s[0], str) else near(*s[0], 52); assert h, (name, s)
        top = s[0] in ("Lighthouse", "WatchTower") or len(s) > 3 and s[3] == 9; sh.append('{%s, %s, "%s"%s%s}' % (q(h), T(s[1]), s[2], ", sniper = true" if top else "", ", floor = %d" % s[3] if len(s) > 3 else ""))
    B.append("shooters = {%s}%s}," % (", ".join(sh), ", bell = {%g, %g, %g}" % (bell[0], bell[1] + 53, bell[2]) if bell else "")); G[name] = [list(p[:6]) for p in PL]
    print(name, "places", len(PL), {k: c for k, c in cnt.items() if k.startswith(big)}, "slope", round(worst, 1), "boxes", sum(len(KINDS[p[0]]["solids"]) for p in PL if p[0] in KINDS), "meshes", sum(len(KINDS[p[0]]["mesh"]) for p in PL if p[0] in KINDS), [s[:60] for s in sh])
# the log road: as high as the highest ground under it
z = np.arange(-184, 185, 1.0); e = np.max([map_coordinates(H, [np.full(len(z), (136 + o + 3000) / 4 - .5), (z + 3000) / 4 - .5], order=1) for o in range(-7, 8, 2)], 0); e = gaussian_filter1d(maximum_filter1d(e, 13), 5) + .25
L.append("}, road = {%s}}" % ",".join("{136,%s,%s}" % (n(float(np.interp(c, z, e))), n(c)) for c in np.arange(-180, 181, 8.0))); B.append("}")
open("/home/claude/war/TownsData.luau", "w").write("\n".join(L)); open("/home/claude/war/Battles.luau", "w").write("\n".join(B)); json.dump(G, open("/tmp/towns.json", "w"))
from PIL import Image, ImageDraw
im = Image.new("RGB", (1980, 660), (70, 86, 56))
for i, (name, t) in enumerate(TOWNS.items()):
    D = ImageDraw.Draw(im); o = i * 660 + 330; f = lambda p: (o + p[0] * 1.05, 340 + p[1] * 1.05)
    for s in t.S: D.rectangle((*f((s[0], s[2])), *f((s[1], s[3]))), fill=(140, 134, 124))
    for p in G[name]:
        if p[0][0] == "@": a = f((p[1], p[3])); D.ellipse((a[0] - 4, a[1] - 4, a[0] + 4, a[1] + 4), fill=(40, 70, 36)); continue
        r = t.rect(p[0], p[1], p[3], p[4]); D.polygon([f(q_) for q_ in r], fill=(150, 84, 66) if p[0].startswith(big) else (206, 180, 120), outline=(0, 0, 0))
        if p[0].startswith(big): D.text(f((p[1] - 12, p[3] - 4)), p[0], fill="white")
    for g in t.guards: a = f(g[:2]); D.ellipse((a[0] - 4, a[1] - 4, a[0] + 4, a[1] + 4), fill=(255, 40, 40))
    a = f(t.start); D.ellipse((a[0] - 5, a[1] - 5, a[0] + 5, a[1] + 5), fill=(60, 140, 255))
im.save("/tmp/layouts.png")
