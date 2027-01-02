import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
for f in ("kit.py", "mills.py"): exec(compile(open(f).read(), f, "exec"))
L = ["-- made by data.py: every piece of every treadmill with its middle and size", "return {"]
n = lambda v: ("%.3f" % v).rstrip("0").rstrip(".")
for k in ORDER:
    L.append("%s = {" % k)
    for t, (vs, fs) in KINDS[k]["mesh"].items():
        lo = [min(p[i] for p in vs) for i in range(3)]; hi = [max(p[i] for p in vs) for i in range(3)]
        L.append('{"%s_%s_%d_%d_%d", Vector3.new(%s), Vector3.new(%s), %s},' % (k, t, *TONES[t], ",".join(n((a + b) / 2) for a, b in zip(lo, hi)), ",".join(n(b - a) for a, b in zip(lo, hi)), "true" if t in ("b3", "r3", "e3", "s3", "s4") else "false"))
    L.append("},")
L.append("}"); open("MillPieces.luau", "w").write("\n".join(L))
