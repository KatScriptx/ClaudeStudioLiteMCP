import sys
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
exec(compile(open("build.py").read(), "b", "exec"))
names = sys.argv[1].split(","); view = sys.argv[2]; gap = float(sys.argv[3]); res = (1100, 620)
obs = objects(names, lambda k: (-(names.index(k) - (len(names) - 1) / 2) * gap, 0, 0) if view != "x" else (0, 0, 0))
lin = lambda c: ((c / 255 + .055) / 1.055) ** 2.4
for t, c in TONES.items():
    m = bpy.data.materials.new(t); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = tuple(lin(v) for v in c) + (1,); b.inputs["Roughness"].default_value = .85
    if t == "glow": b.inputs["Emission Color"].default_value = (1, .6, .2, 1); b.inputs["Emission Strength"].default_value = 3
tot = {}
for o in obs: o.data.materials.append(bpy.data.materials[o.name.split("_")[1]]); o.data.calc_loop_triangles(); k = o.name.split("_")[0]; a = tot.setdefault(k, [0, 0, 0]); a[0] += len(o.data.loop_triangles); a[1] += 1; a[2] = max(a[2], len(o.data.loop_triangles))
print("tris, meshes, biggest, solids:", {k: v + [len(KINDS[k]["solids"])] for k, v in tot.items()})
bpy.ops.mesh.primitive_plane_add(size=600, location=(0, 0, -.3)); m = bpy.data.materials.new("g"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.1, .14, .06, 1); bpy.context.object.data.materials.append(m)
s = bpy.context.scene; w = s.world = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.55, .65, .8, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .9
l = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); l.data.energy = 3.6; l.data.angle = .1; l.rotation_euler = (.75, -.5, pi + .2 if False else 2.6); s.collection.objects.link(l)
c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(c); s.camera = c
W = max(30, len(names) * gap)
pos, at, fov = {"f": ((W * .35, W * .42, W * .95), (0, W * .12, 0), 50), "b": ((-W * .5, W * .5, -W * .9), (0, W * .1, 0), 50), "t": ((W * .1, W * 1.2, W * .5), (0, 0, 0), 50)}.get(view, ((0, 0, 0), (0, 0, 1), 60))
if view[0] in "if": 
    if view[0] == "i": a = [float(x) for x in sys.argv[4].split(",")]; pos, at, fov = a[:3], a[3:6], 85
B = lambda p: V((-p[0], p[2], p[1])); c.location = B(pos); c.rotation_euler = (B(at) - B(pos)).to_track_quat("-Z", "Y").to_euler(); c.data.lens_unit = "FOV"; c.data.angle = radians(fov); c.data.clip_end = 2000
s.render.engine = "CYCLES"; s.cycles.samples = 14; s.cycles.use_denoising = False; s.view_settings.view_transform = "Standard"; s.render.resolution_x, s.render.resolution_y = res; s.render.filepath = "/tmp/t_%s.png" % sys.argv[-1]; bpy.ops.render.render(write_still=True)
