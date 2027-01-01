# puts the wheels on for a picture
import sys, bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
exec(compile(open("build.py").read(), "b", "exec"))
lin = lambda c: ((c / 255 + .055) / 1.055) ** 2.4
M = {}
for t, c in TONES.items():
    m = bpy.data.materials.new(t); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = tuple(lin(v) for v in c) + (1,); b.inputs["Roughness"].default_value = .8; M[t] = m
M["glass"].node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = .25
obs = objects(["TruckBody"]) ; s = bpy.context.scene
for k, x, y, z in (("WheelF", -3.35, 1.75, -6.2), ("WheelF", 3.35, 1.75, -6.2), ("WheelB", -3.3, 1.75, 5.6), ("WheelB", 3.3, 1.75, 5.6)): obs += objects([k], lambda q: (x, y, z))
w = objects(["SteerW"])
for o in w: o.location = (2, -2.85, 6.05); o.rotation_euler = (-1.0, 0, 0)
obs += w
# a soldier for the size
for c, sz in (((-2, 5.95, -.8), (2, 2, 1)), ((-2, 7.45, -.8), (1.2, 1.2, 1.2)), ((3.3, 6.6, 6), (1, 2, 2)), ((3.3, 8.1, 6), (1.2, 1.2, 1.2))): bpy.ops.mesh.primitive_cube_add(size=1, location=(-c[0], c[2], c[1])); o = bpy.context.object; o.scale = (sz[0], sz[2], sz[1]); o.data.materials.append(M["cloth"])
print("tris", sum(len(f) - 2 for k in KINDS.values() for v in k["mesh"].values() for f in v[1]), "meshes", {k: len(v["mesh"]) for k, v in KINDS.items()})
for o in obs: o.data.materials.append(M[o.name.split("_")[1]])
bpy.ops.mesh.primitive_plane_add(size=300); bpy.context.object.data.materials.append(M["earth"])
w = s.world = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.6, .68, .8, 1)
l = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); l.data.energy = 3.4; l.rotation_euler = (.8, .5, .6); s.collection.objects.link(l)
c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(c); s.camera = c; c.data.lens_unit = "FOV"
B = lambda p: V((-p[0], p[2], p[1]))
for n, p, a, f in (("a", (-19, 11, -22), (0, 5, 0), 42), ("b", (20, 13, 24), (0, 5, 1), 42), ("c", (0, 12, 26), (0, 6, 0), 45), ("d", (-26, 6, 0), (0, 5.5, 0), 45)):
    c.location = B(p); c.rotation_euler = (B(a) - B(p)).to_track_quat("-Z", "Y").to_euler(); c.data.angle = radians(f); s.render.engine = "CYCLES"; s.cycles.samples = 16; s.cycles.use_denoising = False; s.view_settings.view_transform = "Standard"; s.render.resolution_x, s.render.resolution_y = 900, 620; s.render.filepath = "/tmp/k_%s.png" % n; bpy.ops.render.render(write_still=True)
