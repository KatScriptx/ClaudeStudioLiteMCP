import bpy, sys, numpy as np, importlib
sys.path.insert(0,'.')
from mathutils import Matrix, Vector
import rig, poses
kinds=sys.argv[1].split(','); view=sys.argv[2]; 
bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene
Q=np.array([[-1,0,0,0],[0,0,1,0],[0,1,0,0],[0,0,0,1]],float); gap=34; lin=lambda c:((c/255+.055)/1.055)**2.4 if c>10 else c/3294
mats={}
def mat(c,glow):
    k=(c,glow)
    if k not in mats:
        m=bpy.data.materials.new(c); m.use_nodes=True; b=m.node_tree.nodes["Principled BSDF"]; v=tuple(lin(int(c[i:i+2],16)) for i in (0,2,4))+(1,); b.inputs["Base Color"].default_value=v; b.inputs["Roughness"].default_value=.7
        if glow: b.inputs["Emission Color"].default_value=v; b.inputs["Emission Strength"].default_value=1
        mats[k]=m
    return mats[k]
low={}
for i,k in enumerate(kinds):
    p,up=poses.SLEEP[k] if 'stand' not in sys.argv else (rig.REST.get(k,{}),0); off=(i-(len(kinds)-1)/2)*gap; lo=9; 
    by={}
    lid={"BrambleBear":"5e3b25","SunLion":"c08040","FrostMammoth":"4a78ad","EmberDragon":"4b4b58","Bull":"56291a","Gorilla":"2b2e37","Crocodile":"3f6a33"}[k]; P=rig.posed(k,p,up,0)
    raw=rig.parts(k,0)
    for (b,n,c,sz,m),q in zip(P,raw):
        x,y,z=q[5][:3,3]
        if b=="H" and n=="E" and "stand" not in sys.argv and any(r[0]=="H" and r[2]=="K" and abs(r[5][0,3]-x)<.4 and abs(r[5][1,3]-y)<.6 and abs(r[5][2,3]-z)<1 for r in raw) or b=="H" and n=="E" and k=="EmberDragon": c,n=lid,"lid"
        cs=[(m@np.array([x*sz[0]/2,y*sz[1]/2,z*sz[2]/2,1]))[:3] for x in (-1,1) for y in (-1,1) for z in (-1,1)]; by[b]=min(by.get(b,99),min(q[1] for q in cs))
        me=bpy.data.meshes.new("m"); pts=[(-(q[0]+off),q[2],q[1]) for q in cs]; me.from_pydata(pts,[],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]); o=bpy.data.objects.new("o",me); o.data.materials.append(mat(c,n in "EL" and k=="EmberDragon" or n=="E")); s.collection.objects.link(o)
    print("LOW",k,{b:round(v,1) for b,v in by.items()})
bpy.ops.mesh.primitive_plane_add(size=600); bpy.context.object.data.materials.append(mat("5cab34",False))
w=s.world=bpy.data.worlds.new("s"); w.use_nodes=True; w.node_tree.nodes["Background"].inputs[0].default_value=(.6,.75,.95,1)
l=bpy.data.objects.new("s",bpy.data.lights.new("s","SUN")); l.data.energy=2.4; l.rotation_euler=(.8,-.3,-.3); s.collection.objects.link(l)
c=bpy.data.objects.new("c",bpy.data.cameras.new("c")); s.collection.objects.link(c); s.camera=c; d={"front":(-.15,-1,.45),"side":(1,-.35,.5),"left":(-1,-.35,.5),"top":(0,-.25,1)}[view]; W=max(40,len(kinds)*gap); c.data.angle=.6; z=8 if 'stand' in sys.argv else 5
dv=Vector(d).normalized(); c.location=Vector((0,0,z))+dv*(W*1.5+14); c.rotation_euler=(-dv).to_track_quat("-Z","Y").to_euler()
s.render.engine="CYCLES"; s.cycles.samples=14; s.cycles.use_denoising=False; s.view_settings.view_transform="Standard"; s.render.resolution_x,s.render.resolution_y=(560*len(kinds)) if len(kinds)>1 else 800,620; s.render.filepath="/tmp/g_%s.png"%view; bpy.ops.render.render(write_still=True)
