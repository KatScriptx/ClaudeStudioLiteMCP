# several pets in one upload: every part is called Pet~Part_stud_R_G_B
def pack(names, off=0):
    import bpy
    for n in names: globals()["ALLF"][n]()
    for p in list(PETS.values()): p.build(line=.085)
    for o in bpy.context.scene.objects: o.name = o["pet"].replace(" ", "") + "~" + o.name.split(".")[0]; o.data.name = o.name
ALLF = {f.__name__: f for f in ALL}
