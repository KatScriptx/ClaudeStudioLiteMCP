import os, sys, json, random
import bpy
from math import *
os.chdir("/home/claude/war/town"); bpy.ops.wm.read_factory_settings(use_empty=True)
exec(compile(open("build.py").read(), "b", "exec"))
which, W_, H_, SAMP = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
TOWNK = dict(KINDS); TT = dict(TONES); obT = objects(); base = {}
for o in obT: base.setdefault(o.name.split("_")[0], []).append((o.name.split("_")[1], o.data)); bpy.data.objects.remove(o)
os.chdir("/home/claude/war/truck"); src = open("build.py").read(); KINDS.clear(); exec(compile(src, "t", "exec")); TR = {}
for o in objects(): TR.setdefault(o.name.split("_")[0], []).append((o.name.split("_")[1], o.data)); bpy.data.objects.remove(o)
TK = dict(TONES); s = bpy.context.scene; rnd = random.Random(5)
from math import *
lin = lambda c: ((c / 255 + .055) / 1.055) ** 2.4
FOG = (.10, .135, .19) if which == "thumb" else (.50, .17, .045)
def mat(n, c, rough=.8, e=0, fog=True, metal=0, noise=0):
    m = bpy.data.materials.new(n); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; b = N["Principled BSDF"]; col = tuple(lin(v) for v in c) + (1,); b.inputs["Base Color"].default_value = col; b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    if e: b.inputs["Emission Color"].default_value = col; b.inputs["Emission Strength"].default_value = e
    if noise:
        t = N.new("ShaderNodeTexNoise"); t.inputs["Scale"].default_value = noise; t.inputs["Detail"].default_value = 6; g = N.new("ShaderNodeTexCoord"); L.new(g.outputs["Object"], t.inputs["Vector"]); r = N.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = .3; r.color_ramp.elements[1].position = .7; r.color_ramp.elements[0].color = tuple(v * .62 for v in col[:3]) + (1,); r.color_ramp.elements[1].color = tuple(min(v * 1.25, 1) for v in col[:3]) + (1,); L.new(t.outputs["Fac"], r.inputs["Fac"]); L.new(r.outputs["Color"], b.inputs["Base Color"])
        bu = N.new("ShaderNodeBump"); bu.inputs["Strength"].default_value = .25; L.new(t.outputs["Fac"], bu.inputs["Height"]); L.new(bu.outputs["Normal"], b.inputs["Normal"])
    if fog:
        cd = N.new("ShaderNodeCameraData"); mr = N.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = 30 if which == "thumb" else 14; mr.inputs["From Max"].default_value = 260 if which == "thumb" else 130; mr.inputs["To Max"].default_value = .8; L.new(cd.outputs["View Distance"], mr.inputs["Value"]); em = N.new("ShaderNodeEmission"); em.inputs["Color"].default_value = FOG + (1,); mx = N.new("ShaderNodeMixShader"); L.new(mr.outputs["Result"], mx.inputs["Fac"]); L.new(b.outputs["BSDF"], mx.inputs[1]); L.new(em.outputs["Emission"], mx.inputs[2]); L.new(mx.outputs["Shader"], N["Material Output"].inputs["Surface"])
    return m
MT = {t: mat("T" + t, c, .85, 9 if t == "glow" else 0, noise=0 if t in ("glow", "pane", "iron") else 1.3) for t, c in {**TT, **TK}.items()}
MT["pane"] = mat("pane2", (255, 150, 60), .3, 1.3)
def place(src, k, x, y, z, turn, tint=1):
    out = []
    for t, me in src.get(k, []):
        if not me.materials: me.materials.append(MT[t])
        o = bpy.data.objects.new("o", me); o.location = (-x, z, y); o.rotation_euler = (0, 0, radians(turn)); s.collection.objects.link(o); out.append(o)
    return out
import numpy as np
h = np.load("/tmp/land.npz")["h"]; from scipy.ndimage import map_coordinates
G = lambda x, z: float(map_coordinates(h, [[(x + 950 + 3000) / 4 - .5], [(z - 1750 + 3000) / 4 - .5]], order=1)[0]) - 46
PL = json.load(open("/tmp/towns.json"))["Steinfels"]
CAM = {"icon": (4, 10), "thumb": (-4, 14)}[which]; KEEP = (84, -66); skip = {"Well", "Stall", "Cart", "Lamp", "Barricade", "Crates", "Barrels"}
for k, x, y, z, t, tint in PL:
    if k[0] == "@":
        if hypot(x, z) < 90: continue
        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=6 * tint, depth=26 * tint, location=(-x, z, y - 46 + 16)); bpy.context.object.data.materials.append(MT["green"]); continue
    # free view from the camera to the castle
    a = atan2(KEEP[1] - CAM[1], KEEP[0] - CAM[0]); dx, dz = x - CAM[0], z - CAM[1]; u, v = dx * cos(a) + dz * sin(a), -dx * sin(a) + dz * cos(a)
    if k in skip and -14 < u < 75 and abs(v) < 20: continue
    place(base, k, x, y - 46, z, t)
xs = list(range(-330, 331, 10)); n = len(xs); me = bpy.data.meshes.new("g"); me.from_pydata([(-x, z, G(x, z)) for x in xs for z in xs], [], [(i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j) for i in range(n - 1) for j in range(n - 1)]); me.materials.append(mat("mud", (74, 66, 50), .9, noise=.25)); s.collection.objects.link(bpy.data.objects.new("g", me))
# wet cobbles on the square
v, f = [], []
for i in range(-46, 47):
    for j in range(-40, 41):
        x, z = i * 1.05 + (j % 2) * .5, j * .95 + 2
        if hypot(x, z - 6) > 46: continue
        w, d, y = rnd.uniform(.44, .5), rnd.uniform(.4, .45), G(x, z) + .1 + rnd.uniform(0, .07); q = len(v)
        v += [(-x - w, z - d, y - .2), (-x + w, z - d, y - .2), (-x + w, z + d, y - .2), (-x - w, z + d, y - .2), (-x - w * .8, z - d * .8, y), (-x + w * .8, z - d * .8, y), (-x + w * .8, z + d * .8, y), (-x - w * .8, z + d * .8, y)]; f += [(q + 4, q + 5, q + 6, q + 7), (q, q + 1, q + 5, q + 4), (q + 1, q + 2, q + 6, q + 5), (q + 2, q + 3, q + 7, q + 6), (q + 3, q, q + 4, q + 7)]
me = bpy.data.meshes.new("c"); me.from_pydata(v, [], f); me.materials.append(mat("cob", (104, 102, 100), .38, noise=.9)); s.collection.objects.link(bpy.data.objects.new("c", me))
# ---- the soldier, exactly as in the game
C = dict(coat=(92, 102, 84), coat2=(74, 82, 69), skin=(234, 192, 134), lea=(92, 60, 40), steel=(84, 92, 90), brass=(190, 158, 84), pack=(112, 96, 70), roll=(98, 84, 62), boot=(46, 36, 30), wood=(112, 70, 42), wood2=(84, 52, 32), gun=(78, 82, 90), dark=(38, 40, 44), face=(26, 20, 18), white=(238, 236, 228), blade=(196, 200, 205))
SM_ = {k: mat("S" + k, c, {"steel": .42, "gun": .35, "dark": .4, "brass": .35, "blade": .25, "skin": .55, "wood": .5}.get(k, .85), 0, False, {"steel": .5, "gun": .8, "dark": .6, "brass": .8, "blade": .9}.get(k, 0), noise={"coat": 5, "coat2": 5, "wood": 6, "pack": 5, "steel": 3}.get(k, 0)) for k, c in C.items()}
Rt = lambda ax, d: Matrix.Rotation(radians(d), 4, ax); Tr = lambda *p: Matrix.Translation(p); X4, Y4, Z4 = "X", "Y", "Z"
FLIP = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
def mesh(M, tone, kind, size, bev=.05):
    if kind == "box": bpy.ops.mesh.primitive_cube_add(size=1)
    elif kind == "cyl": bpy.ops.mesh.primitive_cylinder_add(radius=.5, depth=1, vertices=40)   # along local z
    else: bpy.ops.mesh.primitive_uv_sphere_add(radius=.5, segments=40, ring_count=20)
    o = bpy.context.object; me = o.data; me.transform(Matrix.Diagonal((*size, 1))); me.materials.append(SM_[tone]); o.matrix_world = Matrix.Identity(4)
    if bev and kind != "ball": m = o.modifiers.new("b", "BEVEL"); m.width = bev; m.segments = 3; m.limit_method = "ANGLE"
    me.transform(FLIP @ M)
    if (FLIP @ M).determinant() < 0: me.flip_normals()
    if kind != "box": me.polygons.foreach_set("use_smooth", [len(p.vertices) < 5 for p in me.polygons])
    return o
def rifle(M, k=1.25, bay=False):
    Cy = lambda p, r, L, t: mesh(M @ Tr(p[0] * k, p[1] * k, p[2] * k), t, "cyl", (r * k, r * k, L * k), 0)
    Bx = lambda p, sz, t, rx=0: mesh(M @ Tr(p[0] * k, p[1] * k, p[2] * k) @ Rt(X4, rx), t, "box", tuple(q * k for q in sz), .015)
    Cy((0, -.13, -1.95), .1, 1.75, "gun"); Cy((0, -.13, -2.8), .13, .12, "gun"); Bx((0, -.23, -1.3), (.17, .16, 1.95), "wood"); Bx((0, -.11, -1.2), (.14, .1, 1.25), "wood2"); Bx((0, -.19, -1.45), (.2, .25, .07), "gun"); Bx((0, -.2, -2.24), (.19, .22, .09), "gun"); Bx((0, -.15, -.15), (.16, .14, .8), "gun"); Bx((0, -.27, -.12), (.18, .16, .85), "wood"); Bx((0, -.41, -.22), (.12, .16, .4), "dark"); Bx((0, -.47, .13), (.05, .03, .3), "dark"); Bx((0, -.3, .5), (.14, .18, .55), "wood", -14); Bx((0, -.45, 1.08), (.16, .34, .85), "wood", -7); Bx((0, -.5, 1.51), (.17, .37, .05), "gun", -7); Bx((0, -.075, -.68), (.13, .05, .24), "dark"); Bx((0, -.07, -2.68), (.07, .05, .12), "dark"); Bx((0, -.03, -2.68), (.034, .07, .03), "white"); Cy((0, -.11, .2), .09, .5, "blade"); Bx((.13, -.15, .24), (.2, .045, .045), "blade"); mesh(M @ Tr(.235 * k, -.19 * k, .24 * k), "blade", "ball", (.12, .12, .12))
    if bay: Bx((.0, -.16, -3.5), (.05, .1, 1.4), "blade")
def soldier(at, turn, lean=0, gun=None, head=(0, 0), legs=(0, 0), mood="angry", bob=0, twist=0, shoulders=None):
    R = Tr(at[0], at[1] + bob, at[2]) @ Rt(Y4, turn); To = R @ Tr(0, 2, 0) @ Rt(X4, -lean) @ Rt(Y4, twist) @ Tr(0, 1, 0)
    b = lambda sz, p, t, bev=.05, M=To, k="box": mesh(M @ Tr(*p), t, k, sz, bev)
    b((2, 2, 1), (0, 0, 0), "coat", .07); b((1.3, .22, 1.12), (0, .95, 0), "coat2"); b((2.08, .24, 1.1), (0, -.62, 0), "lea", .03); b((.3, .26, .06), (0, -.62, -.57), "brass", .02)
    for x in (-.72, -.42, .42, .72): b((.26, .34, .2), (x, -.66, -.62), "lea", .03)
    for x in (-.55, .55): b((.16, 1.55, 1.06), (x, .25, 0), "lea", .02)
    for i in range(4): b((.1, .1, .06), (0, .62 - i * .32, -.52), "brass", .02)
    b((1.3, 1.15, .5), (0, .2, .76), "pack"); mesh(To @ Tr(0, .9, .78) @ Rt(Y4, 90), "roll", "cyl", (.4, .4, 1.6))
    Hd = To @ Tr(0, 1, 0) @ Rt(Y4, head[0]) @ Rt(X4, head[1] + lean * .8) @ Tr(0, .55, 0)
    mesh(Hd @ Rt(X4, 90), "skin", "cyl", (1.22, 1.22, 1.22), .22)
    # the face: bent around the round head
    def spot(ax, y, sx, sy, t, roll=0, dz=0): mesh(Hd @ Rt(Y4, -ax) @ Tr(0, y, -.605 - dz) @ Rt(Z4, roll), t, "ball", (sx, sy, .05), 0)
    def bar(ax, y, sx, sy, t, roll=0): mesh(Hd @ Rt(Y4, -ax) @ Tr(0, y, -.605) @ Rt(Z4, roll), t, "box", (sx, sy, .04), .015)
    for e in (-1, 1): spot(e * 22, .04, .15, .27, "face"); spot(e * 22 + 3, .1, .05, .08, "white", 0, .02)
    if mood == "angry":
        for e in (-1, 1): bar(e * 22, .24, .3, .07, "face", -e * 20 if False else e * 20)
        for a in (-16, -8, 0, 8, 16): bar(a, -.27, .09, .15, "white")
        for a in (-20, -12, -4, 4, 12, 20): bar(a, -.27, .018, .17, "face")
        for y in (-.18, -.36): [bar(a, y, .1, .03, "face") for a in (-16, -8, 0, 8, 16)]
    else:
        for e in (-1, 1): bar(e * 22, .24, .26, .06, "face", e * 10)
        for a, r in ((-10, 10), (-3, 2), (4, -4), (11, -12)): bar(a, -.28 - abs(a) * .002, .09, .05, "face", r)
    mesh(Hd @ Tr(0, .5, .05) @ Rt(X4, 90), "steel", "cyl", (1.98, 1.98, .1), .04); mesh(Hd @ Tr(0, .53, .05), "steel", "ball", (1.52, 1.15, 1.52)); mesh(Hd @ Tr(0, .58, .05) @ Rt(X4, 90), "lea", "cyl", (1.56, 1.56, .1), .02)
    for sx, l in ((1, legs[0]), (-1, legs[1])):
        Lg = R @ Tr(sx * .5, 2, 0) @ Rt(X4, l) @ Tr(0, -1, 0); mesh(Lg, "coat2", "box", (1, 2, 1), .06); mesh(Lg @ Tr(0, .6, 0), "coat", "box", (1.06, .85, 1.1), .06); mesh(Lg @ Tr(0, -.76, -.03), "boot", "box", (1.05, .5, 1.12), .07)
    if gun:
        Gn = To @ Tr(*gun[0]) @ Rt(Y4, gun[1]) @ Rt(X4, gun[2]) @ Rt(Z4, gun[3] if len(gun) > 3 else 0); rifle(Gn, 1.35, True)
        for sx, hz in ((1, .5), (-1, -1.25)):
            H_ = Gn @ V((0, -.3, hz * 1.35)); S_ = To @ V((sx * 1.46, .5, -.05)); d = (H_ - S_); L_ = d.length; d.normalize(); up = -d; z = To.to_3x3() @ V((0, 0, 1)); xx = up.cross(z).normalized(); zz = xx.cross(up); Q = Matrix((xx, up, zz)).transposed().to_4x4(); c = S_ + d * .72
            A = Matrix.Translation(c) @ Q; mesh(A, "coat", "box", (1, 2, 1), .07); mesh(A @ Tr(0, -.83, 0), "skin", "box", (1.02, .36, 1.02), .05); mesh(A @ Tr(0, -.56, 0), "coat2", "box", (1.05, .2, 1.05), .03)
def light(p, e, c, size=1, kind="AREA", to=None):
    l = bpy.data.lights.new("l", kind); l.energy = e; l.color = c; o = bpy.data.objects.new("l", l); s.collection.objects.link(o); o.location = B(p)
    if kind == "AREA": l.size = size; o.rotation_euler = (B(to) - B(p)).to_track_quat("-Z", "Y").to_euler()
    else: l.shadow_soft_size = size
B = lambda p: V((-p[0], p[2], p[1])); cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.lens_unit = "FOV"; cam.data.clip_end = 2000
a = atan2(KEEP[1] - CAM[1], KEEP[0] - CAM[0]); P = lambda u, v, y=0: (CAM[0] + u * cos(a) - v * sin(a), G(0, 0) + y, CAM[1] + u * sin(a) + v * cos(a))  # u: towards the castle, v: to the right
face = degrees(atan2(cos(a), sin(a)))  # turn so that he looks at the camera
w = s.world = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.13, .19, .3, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .8
fires = []
def fire(u, v, y, r): fires.append((P(u, v, y), r)); light(P(u - 2, v, y + 3), r * 2500, (1, .36, .08), 2, "POINT")
warm, cool = (1, .42, .14), (.5, .7, 1)
if which == "icon":
    soldier(P(13, .1), face - 16, 5, ((.12, -.1, -1.15), 52, 27, 0), (-2, 1), (12, -14), "angry")
    cp, ct, fov = P(4.4, -.9, 3.9), P(13, .12, 4.15), 32
    light(P(5, 6, 8), 900, (1, .86, .7), 3, to=P(13, 0, 4)); light(P(19, -6, 8), 5200, warm, 3, to=P(13, 0, 4)); light(P(19, 7, 7), 3200, warm, 3, to=P(13, 0, 4)); light(P(4, -8, 5), 420, cool, 5, to=P(13, 0, 4))
    for q in ((60, -18, 2, 7), (64, 16, 2, 7), (100, 3, 46, 9)): fire(*q)
else:
    soldier(P(15, -2.6), face - 8, 16, ((.2, .1, -1.2), 20, 2, 0), (-2, -4), (38, -34), "angry", .25)
    soldier(P(20, 5.2), face + 10, 14, ((.1, 0, -1.2), 42, 22, 0), (2, 0), (-36, 32), "calm", .2); soldier(P(23, -8.4), face - 14, 14, ((.1, 0, -1.2), 32, 14, 0), (0, 0), (-30, 36), "angry", .2)
    soldier(P(32, 1), face, 12, ((.1, 0, -1.2), 40, 26, 0), (0, 0), (34, -30), "calm", .2); soldier(P(38, -6.5), face - 6, 14, ((.1, 0, -1.2), 36, 14, 0), (0, 0), (-32, 30), "angry", .2); soldier(P(36, 9.5), face + 6, 14, ((.1, 0, -1.2), 30, 10, 0), (0, 0), (30, -36), "angry", .2)
    tp = P(31, 15.5); tt = face - 16 + 0
    for k, x, y, z in (("TruckBody", 0, 0, 0), ("WheelF", -3.35, 1.75, -6.2), ("WheelF", 3.35, 1.75, -6.2), ("WheelB", -3.3, 1.75, 5.6), ("WheelB", 3.3, 1.75, 5.6)):
        r_ = radians(tt); place(TR, k, tp[0] + x * cos(r_) + z * sin(r_), tp[1] + y, tp[2] - x * sin(r_) + z * cos(r_), tt)
    cp, ct, fov = P(-.5, .5, 2.7), P(30, .8, 11.2), 62
    light(P(4, 9, 10), 1500, (1, .86, .7), 4, to=P(17, 0, 3)); light(P(3, -10, 7), 700, cool, 6, to=P(18, -2, 3)); light(P(30, -12, 12), 16000, warm, 4, to=P(18, 0, 3)); light(P(46, 6, 14), 26000, warm, 5, to=P(30, 2, 2))
    for q in ((62, -24, 3, 8), (66, 22, 2, 8), (100, 2, 46, 10)): fire(*q)
moon = bpy.data.objects.new("m", bpy.data.lights.new("m", "SUN")); moon.data.energy = .9; moon.data.color = (.62, .76, 1); moon.data.angle = .2; moon.rotation_euler = (.8, -.5, 2.6); s.collection.objects.link(moon)
cam.location = B(cp); cam.rotation_euler = (B(ct) - B(cp)).to_track_quat("-Z", "Y").to_euler(); cam.data.angle = radians(fov); cam.data.dof.use_dof = which == "icon"; cam.data.dof.focus_distance = 7.6; cam.data.dof.aperture_fstop = .8
s.render.engine = "CYCLES"; s.cycles.samples = SAMP; s.cycles.use_denoising = True; s.cycles.max_bounces = 4; s.view_settings.view_transform = "Standard"; s.render.resolution_x, s.render.resolution_y = W_, H_; s.render.film_transparent = True; s.render.image_settings.color_mode = "RGBA"
from bpy_extras.object_utils import world_to_camera_view as wv
bpy.context.view_layer.update(); json.dump([[wv(s, cam, B(p))[:], r] for p, r in [((p[0], p[1], p[2]), r) for p, r in fires]] if False else [[*wv(s, cam, B(p)), r] for p, r in fires], open("/tmp/fires_%s.json" % which, "w"))
s.render.filepath = "/tmp/art_%s.png" % which
try: bpy.ops.render.render(write_still=True)
except RuntimeError as e: print("no denoise", e); s.cycles.use_denoising = False; bpy.ops.render.render(write_still=True)
