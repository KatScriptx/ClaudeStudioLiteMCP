import bpy, sys
bpy.ops.wm.read_factory_settings(use_empty=True)
for f in ("kit.py", "mills.py"): exec(compile(open(f).read(), f, "exec"))
objects(); s = bpy.context.scene; lin = lambda c: ((c / 255 + .055) / 1.055) ** 2.4
for o in s.objects:
    t = o.name.split("_")[1]; m = bpy.data.materials.new("m"); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; c = [lin(v) for v in TONES[t]] + [1]; b.inputs["Base Color"].default_value = c; b.inputs["Roughness"].default_value = .6
    if t in ("b3", "r3", "e3", "s3", "s4"): b.inputs["Emission Color"].default_value = c; b.inputs["Emission Strength"].default_value = .7
    o.data.materials.append(m)
bpy.ops.mesh.primitive_plane_add(size=400); g = bpy.data.materials.new("g"); g.use_nodes = True; g.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.1, .5, .05, 1); bpy.context.object.data.materials.append(g)
s.world = bpy.data.worlds.new("w"); s.world.use_nodes = True; s.world.node_tree.nodes["Background"].inputs[0].default_value = (.6, .8, 1, 1); s.world.node_tree.nodes["Background"].inputs[1].default_value = .8
l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); l.data.energy = 3; l.rotation_euler = (.7, .3, .5); s.collection.objects.link(l)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.lens = 40
s.render.engine = "CYCLES"; s.cycles.samples = 16; s.cycles.use_denoising = True; s.view_settings.view_transform = "Standard"; s.render.resolution_x, s.render.resolution_y = 1500, 560
for i, (p, t) in enumerate((((14, -88, 32), (32, 0, 3.6)), ((48, 84, 26), (32, 0, 3.6)))):
    cam.location = p; cam.rotation_euler = (V(t) - V(p)).to_track_quat("-Z", "Y").to_euler(); s.render.filepath = "/tmp/mill%d.png" % i; bpy.ops.render.render(write_still=True)
print("TRIS", {k: sum(len(f) - 2 for m in d["mesh"].values() for f in m[1]) for k, d in KINDS.items()})
