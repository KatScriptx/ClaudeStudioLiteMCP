# TownData.luau: meshes, boxes and lights of every kind, and the places
import sys, bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
exec(compile(open("build.py").read(), "b", "exec")); exec(compile(open("layout.py").read(), "l", "exec"))
sys.path.insert(0, "/home/claude/war/map"); sys.argv = ["x"]; import numpy as np, world as W
from scipy.ndimage import map_coordinates
S = W.SITES["Millbrook"]; cx, cz = S["x"], S["z"]
ground = lambda x, z: float(map_coordinates(W.h, [[(x + cx + 3000) / 4 - .5], [(z + cz + 3000) / 4 - .5]], order=1)[0])
n = lambda v: ("%.3f" % v).rstrip("0").rstrip(".") if abs(v) > 5e-4 else "0"
T = lambda p: "{" + ",".join(n(c) for c in p) + "}"
L = ["-- made by town/export.py, don't change by hand", "return {name = \"Millbrook\", at = {%g, 0, %g}," % (cx, cz), "kinds = {"]; foot = {}
for k, d in KINDS.items():
    L.append("%s = {meshes = {" % k); lo3, hi3 = [1e9] * 3, [-1e9] * 3
    for t, (vs, fs) in d["mesh"].items():
        lo = [min(p[i] for p in vs) for i in range(3)]; hi = [max(p[i] for p in vs) for i in range(3)]; lo3 = [min(a, b) for a, b in zip(lo, lo3)]; hi3 = [max(a, b) for a, b in zip(hi, hi3)]
        L.append('{"%s_%s_%d_%d_%d", %s, %s},' % (k, t, *TONES[t], T([(a + b) / 2 for a, b in zip(lo, hi)]), T([b - a for a, b in zip(lo, hi)])))
    foot[k] = (lo3, hi3); L.append("}, solids = {")
    for name, size, c, ax, more in d["solids"]: L.append('{"%s",%s,%s%s},' % (name, T(size), T(c), "" if not more and ax == ((1, 0, 0), (0, 1, 0)) else ",%s,%s%s" % (T(ax[0]), T(ax[1]), ",{%s}" % ",".join("%s=true" % m for m in more) if more else "")))
    L.append("}, posts = {%s}," % ",".join("{%s,%s,%d}" % (T(p), T(o), f) for p, o, f in d.get("posts", [])))
    L.append("lights = {%s}}," % ",".join("{%s,%s,%s}" % (T(p), n(r), n(b)) for p, r, b in d["lights"]))
L.append("},\nplaces = {"); big = {"Hall", "Inn", "Church", "Bakery", "HouseA", "HouseB", "HouseC", "Cottage", "RuinA", "RuinB", "Barn", "Mill"}; worst = 0; PL = []
for k, x, z, t, tint in P:
    if k in big:
        a = radians(t); ys = [ground(x + u * cos(a) + w * sin(a), z - u * sin(a) + w * cos(a)) for u in np.linspace(max(foot[k][0][0], -20), min(foot[k][1][0], 20), 5) for w in np.linspace(foot[k][0][2], foot[k][1][2], 6)]; y = sorted(ys)[int(len(ys) * .8)]; worst = max(worst, max(ys) - min(ys))
    elif k in ("Wall8", "Wall8B", "Fence8", "Barricade", "Blockade"): y = ground(x, z) - .1
    else: y = ground(x, z)
    PL.append((k, x, y, z, t, tint)); L.append('{"%s",%s,%s,%s,%s,%s},' % (k, n(x), n(y), n(z), n(t), n(tint)))
mill = next(p for p in PL if p[0] == "Mill"); a = radians(mill[4]); L.append('{"Sails",%s,%s,%s,%s,1},' % (n(mill[1] + sin(a) * 9), n(mill[2] + 36.5), n(mill[3] + cos(a) * 9), n(mill[4])))
L.append("},\nstreets = {%s},\n}" % ",".join(T(s) for s in STREETS)); open("/home/claude/war/TownData.luau", "w").write("\n".join(L))
import json; json.dump([list(p) for p in PL], open("/tmp/places.json", "w")); json.dump({"xs": list(range(-260, 261, 8)), "h": [[ground(x, z) for z in range(-260, 261, 8)] for x in range(-260, 261, 8)]}, open("/tmp/ground.json", "w"))
cnt = lambda f: sum(f(KINDS[p[0]]) for p in PL if p[0] in KINDS)
print("size", len("\n".join(L)) // 1024, "KB. slope under a house", round(worst, 2), "mesh parts", cnt(lambda k: len(k["mesh"])), "boxes", cnt(lambda k: len(k["solids"])), "lights", cnt(lambda k: len(k["lights"])), "tris", cnt(lambda k: sum(len(f) - 2 for m in k["mesh"].values() for f in m[1])), "unique", sum(sum(len(f) - 2 for m in k["mesh"].values() for f in m[1]) for k in KINDS.values()))
