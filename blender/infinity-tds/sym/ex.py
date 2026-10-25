
import bpy, json, sys
from mathutils import Vector
OUT='/home/user/tab/files/game/infinity-tds/sym'
bpy.ops.wm.open_mainfile(filepath=OUT+'/in3-fix464.blend')
tag='464'; PARTS=['Glow_Head','Core_Head','Glow_Torso']
for o in list(bpy.data.objects):
    if o.name not in PARTS: bpy.data.objects.remove(o)
info={}
for n in PARTS:
    o=bpy.data.objects[n]
    if o.parent: mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=mw
    bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); o.select_set(False)
    vs=[o.matrix_world@v.co for v in o.data.vertices]
    mn=Vector([min(v[i] for v in vs) for i in range(3)]); mx=Vector([max(v[i] for v in vs) for i in range(3)])
    c=(mn+mx)/2
    for v in o.data.vertices: v.co=v.co-c
    o.location=c
    info[n]={'center':list(c),'size':list(mx-mn),'verts':len(vs),'tris':len(o.data.polygons)}
    o.name=f'P{tag}_{n}'; o.data.name=o.name
    o.data.materials.clear(); m=bpy.data.materials.new(o.name); o.data.materials.append(m)
for o in bpy.data.objects: o.select_set(True)
bpy.ops.export_scene.fbx(filepath=OUT+f'/infinity{tag}.fbx',use_selection=True,object_types={'MESH'},axis_forward='Z',axis_up='Y',
    apply_scale_options='FBX_SCALE_NONE',global_scale=1.0,mesh_smooth_type='FACE',use_mesh_modifiers=True,path_mode='STRIP',bake_space_transform=False)
json.dump(info,open(OUT+f'/export{tag}.json','w'),indent=1)
print('EXPORTED',json.dumps(info))
