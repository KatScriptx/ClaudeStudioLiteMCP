import sys, bpy, json
bpy.ops.wm.read_factory_settings(use_empty=True)
exec(compile(open("build.py").read(), "b", "exec")); exec(compile(open("layout.py").read(), "l", "exec"))
PL = json.load(open("/tmp/places.json")); g = json.load(open("/tmp/ground.json"))
lin = lambda c: ((c / 255 + .055) / 1.055) ** 2.4
def mat(n, c, e=0): m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = tuple(lin(v) for v in c) + (1,); b.inputs["Roughness"].default_value = .85; b.inputs["Emission Color"].default_value = (1, .6, .2, 1); b.inputs["Emission Strength"].default_value = e; return m
M = {t: mat(t, c, 4 if t == "glow" else 0) for t, c in TONES.items()}; base = {}
for o in objects(): o.data.materials.append(M[o.name.split("_")[1]]); base.setdefault(o.name.split("_")[0], []).append(o.data); bpy.data.objects.remove(o)
s = bpy.context.scene
for k, x, y, z, t, tint in PL:
    for me in base.get(k, []):
        o = bpy.data.objects.new("o", me); o.location = (-x, z, y); o.rotation_euler = (0, 0, radians(t)); s.collection.objects.link(o)
    if k[0] == "@":
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=7 * tint, location=(-x, z, y + 15)); bpy.context.object.data.materials.append(M["green"]); bpy.ops.mesh.primitive_cylinder_add(radius=.8, depth=14, location=(-x, z, y + 6)); bpy.context.object.data.materials.append(M["woodD"])
mill = next(p for p in PL if p[0] == "Mill")
for me in base["Sails"]: o = bpy.data.objects.new("o", me); o.location = (-mill[1], mill[3] + 9, mill[2] + 36.5); s.collection.objects.link(o)
xs = g["xs"]; N = len(xs); gm = [mat("gr", (84, 96, 58)), mat("co", (118, 112, 104))]; vs = [(-x, z, g["h"][i][j]) for i, x in enumerate(xs) for j, z in enumerate(xs)]; fs = [(i * N + j, i * N + j + 1, (i + 1) * N + j + 1, (i + 1) * N + j) for i in range(N - 1) for j in range(N - 1)]
me = bpy.data.meshes.new("g"); me.from_pydata(vs, [], fs); [me.materials.append(m) for m in gm]
for p in me.polygons:
    x, z = -p.center[0], p.center[1]; p.material_index = 1 if hypot(x, z) < 52 or any(a <= x <= b and c <= z <= d for a, b, c, d in STREETS) else 0
s.collection.objects.link(bpy.data.objects.new("g", me))
w = s.world = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.55, .65, .8, 1)
l = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); l.data.energy = 3.4; l.data.angle = .1; l.rotation_euler = (.8, -.4, 2.6); s.collection.objects.link(l)
c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(c); s.camera = c; c.data.lens_unit = "FOV"; c.data.clip_end = 3000
B = lambda p: V((-p[0], p[2], p[1])); G = 10
for a in sys.argv[1:]:
    n, v = a.split("="); v = [float(q) for q in v.split(",")]; c.location = B(v[:3]); c.rotation_euler = (B(v[3:6]) - B(v[:3])).to_track_quat("-Z", "Y").to_euler(); c.data.angle = radians(v[6])
    s.render.engine = "CYCLES"; s.cycles.samples = 14; s.cycles.use_denoising = False; s.view_settings.view_transform = "Standard"; s.render.resolution_x, s.render.resolution_y = 1100, 720; s.render.filepath = "/tmp/w_%s.png" % n; bpy.ops.render.render(write_still=True)
