# TruckData.luau: where every mesh belongs, and the boxes you bump into
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
exec(compile(open("build.py").read(), "b", "exec"))
n = lambda v: ("%.3f" % v).rstrip("0").rstrip(".") if abs(v) > 5e-4 else "0"
T = lambda p: "{" + ",".join(n(c) for c in p) + "}"
L = ["-- made by truck/export.py, don't change by hand", "return {"]
for k, d in KINDS.items():
    L.append("%s = {meshes = {" % k)
    for t, (vs, fs) in d["mesh"].items():
        lo = [min(p[i] for p in vs) for i in range(3)]; hi = [max(p[i] for p in vs) for i in range(3)]
        L.append('["%s_%s_%d_%d_%d"] = {%s, %s},' % (k, t, *TONES[t], T([(a + b) / 2 for a, b in zip(lo, hi)]), T([b - a for a, b in zip(lo, hi)])))
    L.append("}, solids = {%s}}," % ",".join('{"%s",%s,%s}' % (s[0], T(s[1]), T(s[2])) for s in d["solids"]))
L.append("}"); open("/home/claude/war/TruckData.luau", "w").write("\n".join(L))
