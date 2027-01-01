# the four cages, in the same kit as the pets: studs and built-in outline. Feet at y 0, inside about 10 x 7.6 x 10
CT = {"Wood": dict(f=(132,84,46), b=(166,112,64), a=(92,58,34), m=(96,102,114), g=(255,196,60)),
      "Iron": dict(f=(92,98,112), b=(158,164,178), a=(62,66,78), m=(214,166,58), g=(255,196,60)),
      "Gold": dict(f=(240,176,36), b=(255,214,84), a=(178,112,24), m=(210,52,70), g=(255,92,110)),
      "Crystal": dict(f=(74,86,156), b=(112,226,250), a=(48,54,110), m=(240,240,250), g=(176,246,255))}
def cage(name):
    p = Pet(name, **CT[name]); p.on("Cage")
    def B(t, x, y, z, w, h, d, rot=None, stud=True): p.b(t, x, y, z, w, h, d, rot=rot, stud=stud)
    for s in (-1, 1):
        for y, h in ((.5, 1.0), (8.1, .9)): B("f",0,y,s*5.5,10.6,h,1.0); B("f",s*5.5,y,0,1.0,h,10.6)
        for t in (-1, 1):
            B("f",s*5.5,4.4,t*5.5,1.5,8.8,1.5); B("a",s*5.5,.45,t*5.5,2.0,.9,2.0); B("a",s*5.5,8.7,t*5.5,2.0,.8,2.0)
            for y in (2.0, 6.9): B("m",s*5.5,y,t*5.5,1.72,.5,1.72,stud=False)
        for i in (-3, -1, 1, 3): B("b",i*1.18,4.3,s*5.5,.62,7.0,.62); B("b",s*5.5,4.3,i*1.18,.62,7.0,.62)
        B("a",0,4.5,s*5.5,9.6,.5,.5); B("a",s*5.5,4.5,0,.5,.5,9.6)
    B("f",0,8.95,0,10.4,.8,10.4); B("b",0,9.65,0,7.8,.7,7.8); B("f",0,10.25,0,5.0,.6,5.0); B("a",0,10.75,0,2.0,.6,2.0)
    for s in (-1, 1): B("m",s*.75,11.6,0,.4,1.5,.5,stud=False)
    B("m",0,12.3,0,1.9,.4,.5,stud=False)
    B("m",0,4.4,-6.15,2.3,2.1,.7); B("a",0,4.55,-6.55,.55,.55,.25,stud=False); B("a",0,4.0,-6.55,.28,.7,.25,stud=False)
    for s in (-1, 1): B("m",s*.68,5.8,-6.15,.36,1.1,.4,stud=False)
    B("m",0,6.35,-6.15,1.72,.36,.4,stud=False)
    if name == "Wood":
        for i in (-1, 1): B("a",i*2.6,9.42,0,.5,.3,10.6)
    if name == "Iron":
        for s in (-1, 1):
            for i in (-4, -2, 2, 4): B("m",i,8.1,s*6.05,.42,.42,.2,stud=False); B("m",s*6.05,8.1,i,.2,.42,.42,stud=False)
            for t in (-1, 1): B("b",s*5.5,9.5,t*5.5,.9,1.0,.9); B("b",s*5.5,10.2,t*5.5,.45,.7,.45)
    if name == "Gold":
        for s in (-1, 1):
            for t in (-1, 1): B("b",s*5.5,9.4,t*5.5,1.2,.8,1.2); B("g",s*5.5,10.3,t*5.5,.8,.8,.8,(45,45,0),False)
            for i in (-3, 0, 3): B("g",i,8.1,s*6.05,.7,.7,.3,(0,0,45),False); B("g",s*6.05,8.1,i,.3,.7,.7,(45,0,0),False)
    if name == "Crystal":
        for s in (-1, 1):
            for t in (-1, 1):
                for h, r, d in ((2.6, .9, 0), (1.7, .65, .8)): B("g",s*(5.5-d),9.1+h/2,t*(5.5+d*.2),r,h,r,(t*12,0,-s*12))
                B("g",s*6.1,1.4,t*6.1,.7,1.7,.7,(t*18,0,-s*18))
def packcages():
    import bpy
    for n in CT: cage(n); PETS[n].build(line=.1)
    for o in bpy.context.scene.objects: o.name = o["pet"] + "~" + o.name.split(".")[0]; o.data.name = o.name
