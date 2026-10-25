
import bpy, math, json, mathutils, sys
D="/home/user/tab/files/game/chronos-v3/face/scratch/"
P="/home/user/tab/files/game/chronos-tds/tripo-new/split/"
pl=json.load(open(D+"plate.json"))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=P+"Head.obj", forward_axis='Y', up_axis='Z')
head=[o for o in bpy.data.objects if o.type=='MESH'][0]
mat=bpy.data.materials.new("M"); mat.use_nodes=True; nt=mat.node_tree
bsdf=nt.nodes["Principled BSDF"]; img=nt.nodes.new("ShaderNodeTexImage")
nt.links.new(img.outputs[0],bsdf.inputs["Base Color"]); bsdf.inputs["Roughness"].default_value=0.8
head.data.materials.clear(); head.data.materials.append(mat)
for poly in head.data.polygons: poly.use_smooth=False
old=bpy.data.images.load(P+"tex/Chronos_BaseColor_1024.png"); new=bpy.data.images.load("/home/user/tab/files/game/chronos-v3/face/Chronos_BaseColor_1024_v3.png")
# plate
ctr=mathutils.Vector(pl["ctr"]); cen=ctr+mathutils.Vector(pl["cen"])
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5,segments=32,ring_count=16); box=bpy.context.object; bpy.ops.object.shade_smooth()
M=mathutils.Matrix((pl["ax"],pl["ay"],pl["nf"])).transposed()
box.matrix_world=mathutils.Matrix.Translation(cen)@M.to_4x4()@mathutils.Matrix.Diagonal((pl["pw"],pl["ph"],pl["pd"],1))
bm=bpy.data.materials.new("cy"); bm.use_nodes=True; e=bm.node_tree.nodes["Principled BSDF"]
e.inputs["Base Color"].default_value=(0,0.87,1,1); e.inputs["Emission Color"].default_value=(0,0.87,1,1); e.inputs["Emission Strength"].default_value=1.0
box.data.materials.append(bm)
sc=bpy.context.scene; sc.render.engine='BLENDER_EEVEE_NEXT'; sc.eevee.taa_render_samples=16
sc.render.resolution_x=600; sc.render.resolution_y=600
sc.view_settings.view_transform='Standard'
wd=bpy.data.worlds.new("W"); sc.world=wd; wd.use_nodes=True; wd.node_tree.nodes["Background"].inputs[0].default_value=(0.15,0.16,0.2,1); wd.node_tree.nodes["Background"].inputs[1].default_value=1.4
c=ctr
def light(loc,en):
    l=bpy.data.lights.new("l",'SUN'); l.energy=en; o=bpy.data.objects.new("l",l); sc.collection.objects.link(o)
    o.rotation_euler=(c-mathutils.Vector(loc)).to_track_quat('-Z','Y').to_euler()
light((c.x+1,c.y+2,c.z-4),2.5); light((c.x-3,c.y+1,c.z-2),1.0)
cam=bpy.data.cameras.new("C"); cam.lens=70; co=bpy.data.objects.new("Cam",cam); sc.collection.objects.link(co); sc.camera=co
tgt=c+mathutils.Vector((0,-0.05,0))
views={"front":0,"34":-35}   # rotate around Y; negative = toward -X side (glow eye side)
for vn,ang in views.items():
    a=math.radians(ang); dist=4.6
    co.location=tgt+mathutils.Vector((dist*math.sin(a),0.25,-dist*math.cos(a)))
    f=(tgt-co.location).normalized(); r=f.cross(mathutils.Vector((0,1,0))).normalized(); u=r.cross(f)
    co.matrix_world=mathutils.Matrix.Translation(co.location)@mathutils.Matrix((r,u,-f)).transposed().to_4x4()
    for tn,im in (("old",old),("new",new)):
        img.image=im; box.hide_render=True
        sc.render.filepath=D+f"r_{tn}_{vn}.png"; bpy.ops.render.render(write_still=True)
    img.image=new; box.hide_render=False
    sc.render.filepath=D+f"r_plate_{vn}.png"; bpy.ops.render.render(write_still=True)
print("DONE")
