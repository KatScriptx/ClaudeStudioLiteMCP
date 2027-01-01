# Trap A Pet: animals in the Fluffy style. Boxes in Roblox directions: x right, y up from the ground, z back, face to -z. 1 unit = 1 stud.
# One mesh for every body part and color, called Part_stud_R_G_B, so a whole pet is only 15 to 30 light meshes and can still be animated.
import bpy
from math import radians
from mathutils import Matrix, Vector as V
INK, WHITE, BLUSH = (29,32,48), (255,255,255), (255,143,143)
PETS = {}
class Pet:
    def __init__(self, name, **tones): self.name, self.t, self.boxes, self.g = name, tones, [], "Body"; PETS[name] = self
    def on(s, g): s.g = g; return s
    def b(s, tone, x, y, z, w, h, d, sym=False, rot=None, piv=None, stud=True, g=None):
        c = s.t[tone] if isinstance(tone, str) else tone
        for k in ((1, -1) if sym else (1,)):
            r = tuple(rot) if rot else None
            if r and k < 0: r = (r[0], -r[1], -r[2])
            q = piv and (piv[0] * k, piv[1], piv[2]); n = g or s.g
            if sym and n in ("LegF", "LegB", "Ear", "Arm", "Fin"): n += "R" if k > 0 else "L"
            s.boxes.append((n, c, (x * k, y, z), (w, h, d), r, q, stud))
    def eyes(s, x, y, z, iris, w=.85, h=.95, lid=None, side=False):
        # like Fluffy: dark block, colored iris, two white shines
        for k in (1, -1):
            s.b(INK, x * k, y, z, w, h, .12, stud=False); s.b(iris, x * k, y - h * .2, z - .05, w * .55, h * .36, .1, stud=False)
            s.b(WHITE, x * k + .12, y + h * .22, z - .08, w * .36, h * .26, .1, stud=False); s.b(WHITE, x * k - .22, y - h * .22, z - .1, w * .15, h * .13, .1, stud=False)
            if lid: s.b(lid, x * k, y + h * .42, z - .1, w + .14, h * .34, .22, stud=False)
    def blush(s, x, y, z, w=.38): s.b(BLUSH, x, y, z, w, .3, .1, sym=True, stud=False)
    def build(s, off=(0, 0, 0), line=0):
        mesh = {}
        R = lambda v: (-v[0], v[2], v[1])                     # Roblox to Blender
        for i, (g, c, p, size, rot, piv, stud) in enumerate(s.boxes):
            vs, fs, uv = mesh.setdefault((g, c, stud), ([], [], []))
            e = .0015 * (i % 9); m = Matrix()
            if rot: q = V(piv or p); m = Matrix.Translation(q) @ Matrix.Rotation(radians(rot[1]), 4, "Y") @ Matrix.Rotation(radians(rot[0]), 4, "X") @ Matrix.Rotation(radians(rot[2]), 4, "Z") @ Matrix.Translation(-q)
            for ax in range(3):
                for sg in (-1, 1):
                    a, b = [k for k in range(3) if k != ax]; quad = []; b0 = len(vs)
                    for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                        o = [0, 0, 0]; o[ax] = sg * (size[ax] / 2 + e); o[a] = u * (size[a] / 2 + e); o[b] = v * (size[b] / 2 + e); l = V(p) + V(o); quad.append(l)
                        vs.append(R(V((m @ l)) + V(off))); uv.append((l[a] + .5, l[b] + .5) if ax != 0 else (l[b] + .5, l[a] + .5))
                    n = (quad[1] - quad[0]).cross(quad[2] - quad[0]); up = n[ax] * sg > 0
                    fs.append((b0, b0 + 3, b0 + 2, b0 + 1) if not up else (b0, b0 + 1, b0 + 2, b0 + 3))
                    if line and stud:                          # the black outline: the same box a bit bigger and inside out, so only its back shows
                        lv, lf, lu = mesh.setdefault((g, (0, 0, 0), "line"), ([], [], [])); b1 = len(lv)
                        for l in quad: lv.append(R(m @ (l + V([(1 if l[k] > p[k] else -1) * line for k in range(3)])) + V(off))); lu.append((0, 0))
                        lf.append((b1, b1 + 1, b1 + 2, b1 + 3) if not up else (b1, b1 + 3, b1 + 2, b1 + 1))
        for (g, c, stud), (vs, fs, uv) in mesh.items():
            # mirroring x turns the faces round once
            me = bpy.data.meshes.new("m"); me.from_pydata(vs, [], [f for f in fs]); lay = me.uv_layers.new(name="UVMap")
            for lp in me.loops: lay.data[lp.index].uv = uv[lp.vertex_index]
            n = "%s_%s%d_%d_%d" % (g, "line_" if stud == "line" else "stud_" if stud else "", *c); me.name = n; o = bpy.data.objects.new(n, me); o["pet"] = s.name; bpy.context.scene.collection.objects.link(o)
