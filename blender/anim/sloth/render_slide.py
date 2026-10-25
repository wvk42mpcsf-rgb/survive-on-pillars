
import bpy, sys, json, math, mathutils, os, time
argv=sys.argv[sys.argv.index('--')+1:]
data=json.load(open(argv[0])); outdir=argv[1]; engine=argv[2] if len(argv)>2 else 'BLENDER_EEVEE_NEXT'
res=data.get('res',[720,960]); start=int(os.environ.get('START','0')); stop=int(os.environ.get('STOP','999999'))
PARTS=os.environ.get('PARTS','/home/user/tab/files/game/avatars3d/sloth/v3/parts')
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
names={'Head':'Head','Torso':'Torso','Right Arm':'RightArm','Left Arm':'LeftArm','Right Leg':'RightLeg','Left Leg':'LeftLeg'}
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
# ground
bpy.ops.mesh.primitive_plane_add(size=600,location=(0,0,-0.02)); g=bpy.context.active_object
gm=bpy.data.materials.new('g'); gm.use_nodes=True; b=gm.node_tree.nodes['Principled BSDF']
b.inputs['Base Color'].default_value=(0.55,0.72,0.62,1); g.data.materials.append(gm)
dm=bpy.data.materials.new('d'); dm.diffuse_color=(0.25,0.33,0.30,1); dm.use_nodes=True; dm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(0.25,0.33,0.30,1)
lm=bpy.data.materials.new('l'); lm.diffuse_color=(0.93,0.95,0.90,1); lm.use_nodes=True; lm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(0.93,0.95,0.90,1)
for k in range(-6,100):
    # roblox z from +12 down: stripe k spans z in [-2k-2, -2k]; blender y = -z
    yc=2*k+1
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,yc,-0.01)); s=bpy.context.active_object
    s.scale=(6,2,0.02); s.data.materials.append(dm if k%2==0 else lm)
    if k%5==0:
        bpy.ops.mesh.primitive_cube_add(size=1,location=(3.2,2*k,0.25)); p=bpy.context.active_object; p.scale=(0.25,0.25,0.5); p.data.materials.append(dm)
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
    gm.diffuse_color=(0.62,0.76,0.66,1); sh.color_type='TEXTURE'; w.color=(0.80,0.88,0.95)
B=mathutils.Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))  # roblox -> blender
Bi=B.inverted()
os.makedirs(outdir,exist_ok=True)
frames=data['frames']; t0=time.time()
for i,fr in enumerate(frames):
    if i<start or i>=stop: continue
    if fr is None: continue
    if os.environ.get('SKIPEXIST') and os.path.exists(os.path.join(outdir,'f%05d.png'%i)): continue
    for n,o in objs.items():
        M=mathutils.Matrix([fr[n][r*4:(r+1)*4] for r in range(4)])
        o.matrix_world=B@M@Bi
    cp=fr['cam']; tg=fr['tgt']
    cam.location=(cp[0],-cp[2],cp[1]); d=mathutils.Vector((tg[0],-tg[2],tg[1]))-cam.location; cam.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=os.path.join(outdir,'f%05d.png'%i)
    bpy.ops.render.render(write_still=True)
    if i%25==0: print('frame',i,round(time.time()-t0,1),flush=True)
print('DONE',len(frames),round(time.time()-t0,1))
