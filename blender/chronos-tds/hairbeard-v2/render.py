
import bpy, math, os
from mathutils import Vector
OUT=os.environ["OUT"]; LIGHT=os.environ.get("LIGHT","STUDIO"); TAG=os.environ.get("TAG","")
bpy.ops.wm.open_mainfile(filepath=OUT+"/chronos-hairbeard-v2.blend")
sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'
sh=sc.display.shading; sh.light=LIGHT; sh.color_type='MATERIAL'
if LIGHT=="MATCAP": sh.studio_light=os.environ.get("MC","basic_1.exr")
sh.show_cavity=False; sh.show_object_outline=True; sh.object_outline_color=(0.25,0.25,0.28)
sh.show_specular_highlight=True
sc.display.render_aa='8'
sc.view_settings.view_transform='Standard'; sc.view_settings.exposure=float(os.environ.get('EXP','0.45'))
world=sc.world or bpy.data.worlds.new("w"); sc.world=world; world.color=(0.40,0.41,0.43)
sh.background_type='VIEWPORT' if hasattr(sh,'background_type') else None
sc.render.film_transparent=False
try:
    sh.background_type='VIEWPORT'; sh.background_color=(0.42,0.43,0.45)
except Exception as e: print(e)
head=bpy.data.objects["Head"]
skin=head.data.materials[0]; skin.diffuse_color=(0.96,0.80,0.64,1)
t=bpy.data.objects["R6_Torso_check"]; t.data.materials[0].diffuse_color=(0.50,0.50,0.53,1)
for o in bpy.data.objects:
    if o.type=='MESH' and o.name.startswith("Chronos"): 
        for m in o.data.materials: m.diffuse_color=(1,1,1,1)
WIRE=os.environ.get("WIRE")=="1"
if WIRE:
    for nm in ("Chronos_Hair","Chronos_Beard"):
        o=bpy.data.objects[nm]; c=o.copy(); c.data=o.data.copy(); c.name=nm+"_wire"; sc.collection.objects.link(c); c.parent=o.parent; c.matrix_world=o.matrix_world
        md=c.modifiers.new("w","WIREFRAME"); md.thickness=0.006; md.use_replace=True; md.use_even_offset=True; md.offset=1
        wm=bpy.data.materials.new("wire"); wm.diffuse_color=(0.08,0.12,0.22,1); c.data.materials.clear(); c.data.materials.append(wm)
sc.render.resolution_x=900; sc.render.resolution_y=1050
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=float(os.environ.get("OS","2.5"))
tgt=Vector((0,0,-0.22))
views=os.environ.get("VIEWS","front:0,34:35,side:90,back:180").split(",")
for v in views:
    name,ang=v.split(":"); a=math.radians(float(ang))
    d=Vector((math.sin(a)*-1,-math.cos(a),0.0)); 
    if name.startswith("34"): d.z=0.22
    d.normalize(); cam.location=tgt+d*6
    cam.rotation_euler=(tgt-cam.location).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=OUT+"/renders/"+name+TAG+".png"; bpy.ops.render.render(write_still=True)
