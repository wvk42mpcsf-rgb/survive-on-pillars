import bpy, math, os, sys
OUT="/home/user/tab/files/game/chronos-tds/tripo-new"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=OUT+"/chronos-new.glb")
objs=[o for o in bpy.data.objects if o.type=='MESH']
import mathutils
# bounds
mn=mathutils.Vector((1e9,)*3); mx=mathutils.Vector((-1e9,)*3)
for o in objs:
    for v in o.bound_box:
        w=o.matrix_world@mathutils.Vector(v); mn=mathutils.Vector(map(min,mn,w)); mx=mathutils.Vector(map(max,mx,w))
c=(mn+mx)/2; size=max(mx-mn); print("BOUNDS",tuple(mn),tuple(mx),"size",size)
tris=sum(len(p.vertices)-2 for o in objs for p in o.data.polygons); print("TRIS",tris, "VERTS", sum(len(o.data.vertices) for o in objs))
for m in bpy.data.materials:
    if m.use_nodes:
        print("MAT",m.name,[ (n.type, n.image.name if n.type=='TEX_IMAGE' and n.image else '') for n in m.node_tree.nodes])
sc=bpy.context.scene; sc.render.engine='BLENDER_EEVEE_NEXT'; sc.eevee.taa_render_samples=16
sc.render.resolution_x=700; sc.render.resolution_y=900; sc.render.film_transparent=False
w=bpy.data.worlds.new("W"); sc.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[0].default_value=(0.12,0.13,0.16,1); w.node_tree.nodes["Background"].inputs[1].default_value=1.0
def light(name,loc,energy,typ='SUN'):
    l=bpy.data.lights.new(name,typ); l.energy=energy; o=bpy.data.objects.new(name,l); sc.collection.objects.link(o); o.location=loc
    d=mathutils.Vector(c)-mathutils.Vector(loc); o.rotation_euler=d.to_track_quat('-Z','Y').to_euler(); return o
light("key",(c.x+3*size,c.y-3*size,c.z+3*size),3.0); light("fill",(c.x-3*size,c.y-2*size,c.z+size),1.2); light("rim",(c.x,c.y+3*size,c.z+2*size),2.0)
cam=bpy.data.cameras.new("C"); cam.lens=60; co=bpy.data.objects.new("Cam",cam); sc.collection.objects.link(co); sc.camera=co
dist=size*2.3
for name,ang in [("front",90),("34",45),("side",0),("back",270)]:
    a=math.radians(ang)
    # model faces -Y in blender after glTF import (glTF +Z forward -> Blender -Y)
    co.location=(c.x+dist*math.sin(a), c.y-dist*math.cos(a), c.z+size*0.15)
    d=mathutils.Vector(c)-co.location; co.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=OUT+"/r_"+name+".png"; bpy.ops.render.render(write_still=True); print("RENDERED",name)
