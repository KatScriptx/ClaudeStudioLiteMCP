# writes the island as plain text: world/land<k>.txt (6 strips of 32 columns each) and world/things.txt
import os, sys; sys.argv = ["x"]
from world import *
out = "/home/claude/war/world"; os.makedirs(out, exist_ok=True)
for f in os.listdir(out): os.remove(out + "/" + f)
ch = lambda v: chr(33 + int(v))
H = np.round(h * 10).astype(int); W = np.round(water * 2).astype(int)          # tenths / halves of a stud
T = 32; strips = -(-N // T); per = 6; worst = 0
for f in range(0, strips, per):
    rows = []
    for i in range(f * T, min((f + per) * T, N)):
        s = []; last = 0
        for v in H[i]:
            d = v - last
            if -45 <= d <= 44: s.append(ch(d + 45))
            else: a = v + 4000; s.append(ch(92) + ch(a // 90) + ch(a % 90))
            last = v
        def runs(row, enc):
            r = []; j = 0
            while j < N:
                k = j
                while k < N and row[k] == row[j] and k - j < 89: k += 1
                r.append(enc(row[j]) + ch(k - j)); j = k
            return "".join(r)
        rows += ["".join(s), runs(m[i], ch), runs(W[i], lambda v: ch((v + 4000) // 90) + ch((v + 4000) % 90))]
    open(f"{out}/land{f // per}.txt", "w").write("\n".join(rows))
def ground(x, z): return float(map_coordinates(h, [[(x + 3000) / C - .5], [(z + 3000) / C - .5]], order=1, mode="nearest")[0])
L = ["%s %.1f %.1f %.1f %.2f %d" % (k, x, ground(x, z), z, s, y) for k, x, z, s, y in things]
open(out + "/things.txt", "w").write("\n".join(L))
S = ["return {size = %d, cell = 4, sea = %g, mats = {%s}, files = %d," % (N, SEA, ", ".join('"%s"' % q for q in MATS), -(-strips // per)), "sites = {"]
for n, s in SITES.items(): S.append('{name = "%s", kind = "%s", side = %d, x = %g, y = %g, z = %g, r = %g},' % (n, s["kind"], s["side"], s["x"], s["y"], s["z"], s["r"]))
S.append("},\ncheck = {" + ", ".join("{%.1f, %.1f, %.1f}" % (x, ground(x, z), z) for x, z in zip(rng.uniform(-2000, 2000, 80), rng.uniform(-2000, 2000, 80)) if not (abs(x) < 110 and abs(z) < 92)) + "},")
S.append("roads = {" + ",\n".join("{" + ", ".join("%.0f, %.0f" % (x, z) for x, z in P[::10]) + "}" for P in paths) + "},\n}")
open("/home/claude/war/WorldData.luau", "w").write("\n".join(S))
print({f: os.path.getsize(out + "/" + f) // 1024 for f in sorted(os.listdir(out))}, len(L))
