# runs kit + kinds, and makes the Blender objects: Kind_tone_R_G_B. ONLY: a list of kinds, or nothing for all
import re
exec(compile(open("kit.py").read(), "kit", "exec")); exec(compile(open("kinds.py").read(), "kinds", "exec"))
import os
if os.path.exists("kinds2.py"): exec(compile(open("kinds2.py").read(), "kinds2", "exec"))
def objects(only=None, off=None):
    out = []
    for k, d in KINDS.items():
        if only and k not in only: continue
        o = off(k) if off else (0, 0, 0)
        for t, (vs, fs) in d["mesh"].items():
            me = bpy.data.meshes.new("m"); me.from_pydata([(-(p[0] + o[0]), p[2] + o[2], p[1] + o[1]) for p in vs], [], fs); me.update()
            n = "%s_%s_%d_%d_%d" % (k, t, *TONES[t]); me.name = n; q = bpy.data.objects.new(n, me); bpy.context.scene.collection.objects.link(q); out.append(q)
    return out
