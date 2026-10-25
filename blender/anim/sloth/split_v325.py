
import bpy,bmesh,sys
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:]; SRC,OUTBLEND,OUTFBX,OBJDIR=A
bpy.ops.wm.open_mainfile(filepath=SRC)
sc=bpy.context.scene
T=bpy.data.objects['Torso']; RL=bpy.data.objects['Right Leg']
def wbbox(o):
    mw=o.matrix_world; ps=[mw@v.co for v in o.data.vertices]
    return Vector((min(p.x for p in ps),min(p.y for p in ps),min(p.z for p in ps))),Vector((max(p.x for p in ps),max(p.y for p in ps),max(p.z for p in ps)))
tmn,tmx=wbbox(T); print('TORSO BBOX before',tmn,tmx)
ZCUT=1.95
mw=T.matrix_world
bm=bmesh.new(); bm.from_mesh(T.data)
sel=[f for f in bm.faces if all((mw@v.co).z<ZCUT for v in f.verts) and sum((mw@v.co).x for v in f.verts)/len(f.verts)>0.2]
print('FACES moved',len(sel),'of',len(bm.faces))
# new object = copy of torso, keep only sel faces
X=T.copy(); X.data=T.data.copy(); X.name='RightLegX'; sc.collection.objects.link(X)
selidx=set(f.index for f in sel)
bm2=bmesh.new(); bm2.from_mesh(X.data)
bm2.faces.ensure_lookup_table()
bmesh.ops.delete(bm2,geom=[f for f in bm2.faces if f.index not in selidx],context='FACES')
bmesh.ops.delete(bm2,geom=[v for v in bm2.verts if not v.link_faces],context='VERTS')
bmesh.ops.delete(bm,geom=sel,context='FACES')
bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
uvl=bm.loops.layers.uv.active
def pad(bmx,obj,mn,mx,uvlayer):
    inv=obj.matrix_world.inverted(); e=0.002
    for cx in (mn.x,mx.x):
        for cy in (mn.y,mx.y):
            for cz in (mn.z,mx.z):
                sx=1 if cx==mn.x else -1; sy=1 if cy==mn.y else -1; sz=1 if cz==mn.z else -1
                p=[Vector((cx,cy,cz)),Vector((cx+sx*e,cy,cz)),Vector((cx,cy+sy*e,cz+sz*e))]
                vs=[bmx.verts.new(inv@q) for q in p]
                f=bmx.faces.new(vs)
                if uvlayer:
                    for l in f.loops: l[uvlayer].uv=(0.001,0.001)
pad(bm,T,tmn,tmx,uvl)
bm.to_mesh(T.data); bm.free()
# RightLegX: pad symmetric about the Right Leg's own bbox centre
rmn,rmx=wbbox(RL); c=(rmn+rmx)/2
bm2.to_mesh(X.data); xmn,xmx=wbbox(X)
h=Vector((max(c.x-min(xmn.x,rmn.x),max(xmx.x,rmx.x)-c.x),max(c.y-min(xmn.y,rmn.y),max(xmx.y,rmx.y)-c.y),max(c.z-min(xmn.z,rmn.z),max(xmx.z,rmx.z)-c.z)))
uv2=bm2.loops.layers.uv.active
pad(bm2,X,c-h,c+h,uv2)
bm2.to_mesh(X.data); bm2.free()
print('TORSO BBOX after',*wbbox(T)); print('RLX BBOX',*wbbox(X),'RL centre',c,'RL bbox',rmn,rmx)
print('TORSO verts',len(T.data.vertices),'RLX verts',len(X.data.vertices))
bpy.ops.wm.save_as_mainfile(filepath=OUTBLEND)
# OBJ for the renderer (same convention as parts/: forward -Z, up Y)
import os
os.makedirs(OBJDIR,exist_ok=True)
for o,nm in [(T,'Torso'),(X,'RightLegX')]:
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.wm.obj_export(filepath=f'{OBJDIR}/{nm}.obj',export_selected_objects=True,forward_axis='NEGATIVE_Z',up_axis='Y',export_materials=True,path_mode='STRIP')
# FBX for Roblox: only the 2 changed meshes
for o in list(sc.objects):
    if o.name not in ('Torso','RightLegX'): bpy.data.objects.remove(o)
T.name='Sv325_Torso'; X.name='Sv325_RightLegX'
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=OUTFBX,use_selection=True,object_types={'MESH'},axis_forward='Z',axis_up='Y',bake_space_transform=True,apply_unit_scale=True,
    apply_scale_options='FBX_SCALE_ALL',use_mesh_modifiers=True,mesh_smooth_type='OFF',add_leaf_bones=False,path_mode='STRIP',embed_textures=False,bake_anim=False,use_custom_props=False)
print('EXPORT OK')
