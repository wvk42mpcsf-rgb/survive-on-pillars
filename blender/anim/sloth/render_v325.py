
import bpy, sys, json, math, mathutils, os, time
argv=sys.argv[sys.argv.index('--')+1:]
data=json.load(open(argv[0])); outdir=argv[1]; engine=argv[2] if len(argv)>2 else 'BLENDER_EEVEE_NEXT'
res=data.get('res',[720,960]); start=int(os.environ.get('START','0')); stop=int(os.environ.get('STOP','999999'))
PARTS=os.environ.get('PARTS','/home/user/tab/files/game/avatars3d/sloth/v3/parts')
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
names={'Head':'Head','Torso':'Torso','Right Arm':'RightArm','Left Arm':'LeftArm','Right Leg':'RightLeg','Left Leg':'LeftLeg','RightLegX':'RightLegX','TorsoOld':'TorsoOld'}
objs={}
for n,f in names.items():
    bpy.ops.wm.obj_import(filepath=os.path.join(PARTS,f+'.obj'),forward_axis='NEGATIVE_Z',up_axis='Y')
    o=bpy.context.selected_objects[0]; o.name=n; objs[n]=o
    bpy.context.view_layer.objects.active=o; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    for m in o.data.materials:
        if m and m.use_nodes:
            for nd in m.node_tree.nodes:
                if nd.type=='BSDF_PRINCIPLED':
                    nd.inputs['Roughness'].default_value=0.6
                    if 'Specular IOR Level' in nd.inputs: nd.inputs['Specular IOR Level'].default_value=0.25
    for p in o.data.polygons: p.use_smooth=True

# v325: held items (OBJ in Handle / HoldRoot space, per-part colours) + mask mode for the faint highlight
ITEMDIR=os.environ.get('ITEMDIR','')
items={}
for it in data.get('items',[]):
    bpy.ops.wm.obj_import(filepath=os.path.join(ITEMDIR,it+'.obj'),forward_axis='NEGATIVE_Z',up_axis='Y')
    sel=list(bpy.context.selected_objects)
    for o in sel:
        bpy.context.view_layer.objects.active=o; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        for m in o.data.materials:
            if m: m.diffuse_color=tuple(list(m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value)[:3])+(1,) if m.use_nodes else m.diffuse_color
    bpy.ops.object.select_all(action='DESELECT')
    for o in sel: o.select_set(True)
    bpy.context.view_layer.objects.active=sel[0]
    if len(sel)>1: bpy.ops.object.join()
    ob=bpy.context.view_layer.objects.active; ob.name='ITEM_'+it; items[it]=ob; ob.hide_render=True
MASK=os.environ.get('MASK')
SLOTH=set(['Head','Torso','Right Arm','Left Arm','Right Leg','Left Leg','RightLegX','TorsoOld'])

# ground
bpy.ops.mesh.primitive_plane_add(size=600,location=(0,0,0)); g=bpy.context.active_object
gm=bpy.data.materials.new('g'); gm.use_nodes=True; b=gm.node_tree.nodes['Principled BSDF']
b.inputs['Base Color'].default_value=(0.55,0.72,0.62,1); b.inputs['Roughness'].default_value=0.9; g.data.materials.append(gm)
# world + lights
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
bg=w.node_tree.nodes['Background']; bg.inputs[0].default_value=(0.80,0.88,0.95,1); bg.inputs[1].default_value=0.9
sun=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); sc.collection.objects.link(sun)
sun.data.energy=3.2; sun.rotation_euler=(math.radians(50),math.radians(-15),math.radians(150)); sun.data.angle=math.radians(8)
fill=bpy.data.objects.new('fill',bpy.data.lights.new('fill','SUN')); sc.collection.objects.link(fill)
fill.data.energy=1.0; fill.rotation_euler=(math.radians(60),0,math.radians(-40))
# camera (3/4 front; model faces CAMFACE)
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.lens=float(data.get('lens',50))
cp=data.get('cam',[5.5,13.0,4.2]); tgt=data.get('target',[0,0,2.4])
cam.location=cp
d=mathutils.Vector(tgt)-mathutils.Vector(cp); cam.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
sc.render.engine=engine; sc.render.resolution_x=res[0]; sc.render.resolution_y=res[1]
sc.render.image_settings.file_format='PNG'
if engine=='BLENDER_EEVEE_NEXT':
    sc.eevee.taa_render_samples=int(os.environ.get('SAMPLES','16'))
    try: sc.eevee.use_shadows=True
    except Exception: pass
sc.view_settings.view_transform='Standard'
if engine=='BLENDER_WORKBENCH':
    sh=sc.display.shading; sh.light='STUDIO'; sh.color_type='TEXTURE'; sh.show_shadows=True; sh.shadow_intensity=0.45
    sh.show_cavity=True; sh.cavity_type='WORLD'; sh.show_specular_highlight=False
    try: sh.studio_light='paint.sl'
    except Exception as e: print('sl',e)
    sc.display.light_direction=(0.45,-0.35,0.82); sc.display.render_aa=os.environ.get('AA','5')
    sh.background_type='VIEWPORT'; sh.background_color=(0.80,0.88,0.95)
    gm.diffuse_color=(0.62,0.76,0.66,1); w.color=(0.80,0.88,0.95)

if MASK:
    sh=sc.display.shading; sh.light='FLAT'; sh.color_type='OBJECT'; sh.show_shadows=False; sh.show_cavity=False
    sh.background_type='VIEWPORT'; sh.background_color=(0,0,0); sc.display.render_aa='OFF'
    for o in sc.objects:
        if o.type=='MESH': o.color=(1,1,1,1) if o.name in SLOTH else (0,0,0,1)

B=mathutils.Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))  # roblox -> blender
# v324: the sleep pillow (ellipsoid, like the in-game Part + Sphere mesh)
bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=16,radius=0.5); pil=bpy.context.active_object; pil.name='Pillow'
ps=data.get('pillow_size',[3.4,0.55,2.0]); pil.scale=(ps[0],ps[2],ps[1])
pm=bpy.data.materials.new('pil'); pm.diffuse_color=(0.97,0.95,0.90,1); pm.use_nodes=True
pm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(0.97,0.95,0.90,1); pil.data.materials.append(pm)
for p in pil.data.polygons: p.use_smooth=True
Bi=B.inverted()
os.makedirs(outdir,exist_ok=True)
frames=data['frames']; t0=time.time()
for i,fr in enumerate(frames):
    if i<start or i>=stop: continue
    if fr is None: continue
    if os.environ.get('SKIPEXIST') and os.path.exists(os.path.join(outdir,'f%05d.png'%i)): continue
    old=bool(fr.get('old'))
    for n,o in objs.items():
        key=n if n!='TorsoOld' else 'Torso'
        M=mathutils.Matrix([fr[key][r*4:(r+1)*4] for r in range(4)])
        o.matrix_world=B@M@Bi
    objs['TorsoOld'].hide_render = not old
    objs['Torso'].hide_render = old
    objs['RightLegX'].hide_render = old
    it=fr.get('item')
    for nm,ob in items.items():
        ob.hide_render = (nm!=it)
        if nm==it:
            M=mathutils.Matrix([fr['ITEM'][r*4:(r+1)*4] for r in range(4)])
            ob.matrix_world=B@M@Bi
    if MASK and not fr.get('tint'): continue
    pp=fr.get('Pillow')
    pil.hide_render = pp is None
    if pp is not None: pil.location=(pp[0],-pp[2],pp[1])
    sc.render.filepath=os.path.join(outdir,'f%05d.png'%i)
    bpy.ops.render.render(write_still=True)
    if i%25==0: print('frame',i,round(time.time()-t0,1),flush=True)
print('DONE',len(frames),round(time.time()-t0,1))
