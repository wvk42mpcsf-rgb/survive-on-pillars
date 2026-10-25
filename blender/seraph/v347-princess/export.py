
import bpy,bmesh,sys,os,json,numpy as np,mathutils
WD=os.environ['WD']; OUTF=sys.argv[sys.argv.index('--')+1]
bpy.ops.wm.open_mainfile(filepath=WD+'/princess.blend')
sc=bpy.context.scene
G={'S347_Head':['Head'],'S347_Hair':['Hair'],'S347_Tiara':['Tiara']+['TiaraBead%d'%k for k in range(5)],'S347_TiaraGem':['TiaraGem'],'S347_Halo':['Halo'],
   'S347_Torso':['Torso','Neck'],'S347_Dress':['Dress'],'S347_DressGold':['DressGold','ChestFrame','BowKnot'],'S347_ChestGem':['ChestGem'],
   'S347_RightArm':['Right Arm'],'S347_LeftArm':['Left Arm'],'S347_SleeveR':['SleeveR'],'S347_SleeveL':['SleeveL'],'S347_RightLeg':['Right Leg'],'S347_LeftLeg':['Left Leg'],
   'S347_WingR':['WingR'],'S347_WingL':['WingL']}
info={}
for o in sc.objects:
    if o.type=='MESH': o.data.transform(o.matrix_world.copy()); o.matrix_world=mathutils.Matrix()
for gname,members in G.items():
    objs=[bpy.data.objects[m] for m in members]
    part=objs[0].get('part'); tex=objs[0].data.materials[0].get('tex','')
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    if len(objs)>1: bpy.ops.object.join()
    o=bpy.context.view_layer.objects.active; o.name=gname
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm,faces=bm.faces[:]); bm.to_mesh(o.data); 
    co=np.array([v.co[:] for v in o.data.vertices])
    info[gname]={'part':part,'texture':tex,'tris':len(bm.faces),'min_blender':co.min(0).round(4).tolist(),'max_blender':co.max(0).round(4).tolist()}
    bm.free()
for o in list(sc.objects):
    if o.name not in G: bpy.data.objects.remove(o)
bpy.ops.wm.save_as_mainfile(filepath=WD+'/princess_export.blend')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=OUTF,use_selection=True,object_types={'MESH'},axis_forward='Z',axis_up='Y',bake_space_transform=True,apply_unit_scale=True,
    apply_scale_options='FBX_SCALE_ALL',use_mesh_modifiers=True,mesh_smooth_type='FACE',add_leaf_bones=False,path_mode='STRIP',embed_textures=False,bake_anim=False,use_custom_props=False)
info['_total_tris']=sum(v['tris'] for k,v in info.items() if not k.startswith('_'))
json.dump(info,open(OUTF+'.info.json','w'),indent=1); print('EXPORT_OK',info['_total_tris'])
