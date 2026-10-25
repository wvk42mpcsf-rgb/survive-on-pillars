
import bpy, json, numpy as np, math, sys
from mathutils import Vector, Matrix, Euler
M="/home/user/tab/files/game/chronos-tds/master2"; W="/home/user/tab/files/game/blessing-refs/w"
args=sys.argv[sys.argv.index('--')+1:]; mode=args[0]; SAMP=int(args[2]) if len(args)>2 else 32
sc=bpy.context.scene
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=SAMP; sc.cycles.use_denoising=True
try: sc.cycles.denoiser='OPENIMAGEDENOISE'
except: pass
sc.cycles.max_bounces=4; sc.cycles.diffuse_bounces=2; sc.cycles.glossy_bounces=2; sc.cycles.transmission_bounces=0; sc.cycles.transparent_max_bounces=4
sc.cycles.use_adaptive_sampling=True; sc.cycles.adaptive_threshold=0.03
sc.render.threads_mode='FIXED'; sc.render.threads=int(args[3]) if len(args)>3 else 4
sc.view_settings.view_transform='Standard'; sc.view_settings.look='None'; sc.view_settings.exposure=0.0
sc.render.image_settings.file_format='PNG'
# world: grey backdrop for camera rays, dim cool ambient for lighting
w=bpy.data.worlds.new('W'); sc.world=w; w.use_nodes=True; nt=w.node_tree; nt.nodes.clear()
lp=nt.nodes.new('ShaderNodeLightPath'); bg1=nt.nodes.new('ShaderNodeBackground'); bg2=nt.nodes.new('ShaderNodeBackground')
bg1.inputs[0].default_value=(0.16,0.17,0.19,1); bg1.inputs[1].default_value=0.55
bg2.inputs[0].default_value=(0.19,0.19,0.2,1); bg2.inputs[1].default_value=1.0
mx=nt.nodes.new('ShaderNodeMixShader'); out=nt.nodes.new('ShaderNodeOutputWorld')
nt.links.new(lp.outputs['Is Camera Ray'],mx.inputs[0]); nt.links.new(bg1.outputs[0],mx.inputs[1]); nt.links.new(bg2.outputs[0],mx.inputs[2]); nt.links.new(mx.outputs[0],out.inputs[0])
NEON=set()
def upgrade(mat,neon=False):
    if not mat.use_nodes: return
    nt=mat.node_tree; b=nt.nodes.get('Principled BSDF')
    if not b: return
    nm=mat.name.lower()
    b.inputs['Roughness'].default_value=0.32
    try: b.inputs['Specular IOR Level'].default_value=0.55
    except: pass
    if nm.startswith('gold') or nm.startswith('brass'):
        b.inputs['Metallic'].default_value=0.55; b.inputs['Roughness'].default_value=0.3
    src=None
    for l in list(nt.links):
        if l.to_socket==b.inputs['Base Color']: src=l.from_socket; nt.links.remove(l)
    if neon or nm.startswith('cyan'):
        col=b.inputs['Base Color'].default_value
        if src is not None: nt.links.new(src,b.inputs['Emission Color'])
        else: b.inputs['Emission Color'].default_value=col
        b.inputs['Emission Strength'].default_value=7.0
        if src is not None: nt.links.new(src,b.inputs['Base Color'])
        return
    ao=nt.nodes.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value=0.18; ao.samples=8
    mixn=nt.nodes.new('ShaderNodeMix'); mixn.data_type='RGBA'; mixn.blend_type='MIX'; mixn.inputs['Factor'].default_value=0.7
    if src is not None: nt.links.new(src,ao.inputs['Color']); nt.links.new(src,mixn.inputs['A'])
    else:
        c=b.inputs['Base Color'].default_value; ao.inputs['Color'].default_value=c; mixn.inputs['A'].default_value=c
    nt.links.new(ao.outputs['Color'],mixn.inputs['B']); nt.links.new(mixn.outputs['Result'],b.inputs['Base Color'])
    if nm=='head_face' and src is not None:
        # make the cyan gear eye glow: mask = blue - red
        sep=nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(src,sep.inputs[0])
        sub=nt.nodes.new('ShaderNodeMath'); sub.operation='SUBTRACT'; nt.links.new(sep.outputs[2],sub.inputs[0]); nt.links.new(sep.outputs[0],sub.inputs[1])
        mr=nt.nodes.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value=0.35; mr.inputs['From Max'].default_value=0.6; mr.inputs['To Max'].default_value=9.0
        nt.links.new(sub.outputs[0],mr.inputs['Value']); nt.links.new(src,b.inputs['Emission Color']); nt.links.new(mr.outputs['Result'],b.inputs['Emission Strength'])
for m in bpy.data.materials: upgrade(m)
for o in bpy.data.objects:
    if o.type=='MESH' and o.name=='FaceDecal': o.hide_render=True
# lights (rig rotates with the camera so every view gets key upper-front-left)
rig=bpy.data.objects.new('rig',None); sc.collection.objects.link(rig)
def sun(name,vec,strength,angle,col=(1,1,1)):
    L=bpy.data.lights.new(name,'SUN'); L.energy=strength; L.angle=math.radians(angle); L.color=col
    o=bpy.data.objects.new(name,L); sc.collection.objects.link(o)
    o.rotation_euler=Vector(vec).normalized().to_track_quat('Z','Y').to_euler(); o.parent=rig; return o
sun('Key',(-1.0,-1.25,1.35),4.2,4,(1.0,0.97,0.92))
sun('Fill',(1.2,-1.0,0.25),0.9,20,(0.85,0.9,1.0))
sun('RimR',(1.1,1.4,0.9),5.0,3,(0.9,0.95,1.0))
sun('RimL',(-1.2,1.2,0.5),3.0,3,(1.0,0.95,0.9))
sun('Top',(0.0,0.2,1.0),0.8,10)
# compositor bloom
sc.use_nodes=True; ct=sc.node_tree; ct.nodes.clear()
rl=ct.nodes.new('CompositorNodeRLayers'); gl=ct.nodes.new('CompositorNodeGlare'); co=ct.nodes.new('CompositorNodeComposite')
gl.glare_type='FOG_GLOW'; gl.quality='HIGH'; gl.threshold=1.0; gl.size=7; gl.mix=0.0
ct.links.new(rl.outputs['Image'],gl.inputs['Image']); ct.links.new(gl.outputs['Image'],co.inputs['Image'])
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.clip_end=200
def shoot(path,az,cz=0.1,cx=0.0,el=7):
    a=math.radians(az); d=30; e=math.radians(el)
    cam.location=(cx-d*math.cos(e)*math.sin(a),-d*math.cos(e)*math.cos(a),cz+d*math.sin(e))
    direction=Vector((cx,0,cz))-cam.location; cam.rotation_euler=direction.to_track_quat('-Z','Y').to_euler()
    rig.rotation_euler=(0,0,-a)
    sc.render.filepath=path; bpy.ops.render.render(write_still=True)
views={'front':0,'34':-40,'side':-90,'back':180}
def load_live(offs):
    scene=json.load(open(W+'/scene.json'))
    for k,dx in offs.items():
        for p in scene[k]:
            z=np.load(p['npz']); P=z['p'].copy(); P[:,0]+=dx; F=z['f']; UV=z['uv']
            me=bpy.data.meshes.new(p['name']); me.from_pydata(P.tolist(),[],F.tolist()); me.update()
            uvl=me.uv_layers.new(); loops=F.reshape(-1)
            uv=UV[loops].copy(); uv[:,1]=1-uv[:,1]; uvl.data.foreach_set('uv',uv.reshape(-1))
            for poly in me.polygons: poly.use_smooth=True
            ob=bpy.data.objects.new(k+p['name'],me); sc.collection.objects.link(ob)
            mat=bpy.data.materials.new('live_'+p['name']); mat.use_nodes=True
            bsdf=mat.node_tree.nodes['Principled BSDF']; col=p['color']+[1]
            if p['tex']:
                img=bpy.data.images.load(p['tex']); tn=mat.node_tree.nodes.new('ShaderNodeTexImage'); tn.image=img
                mat.node_tree.links.new(tn.outputs[0],bsdf.inputs['Base Color'])
            else: bsdf.inputs['Base Color'].default_value=col
            me.materials.append(mat); upgrade(mat,neon=p.get('neon',False))
if mode=='turn':
    sc.render.resolution_x=750; sc.render.resolution_y=1000; cam.data.ortho_scale=7.4
    for v in args[1].split(','): shoot(f"{M}/renders/_{v}.png",views[v])
elif mode=='close':
    sc.render.resolution_x=800; sc.render.resolution_y=800; cam.data.ortho_scale=3.4
    for v in args[1].split(','): shoot(f"{M}/renders/_close_{v}.png",views[v],cz=1.7)
else:
    load_live({'Infinity':-4.9,'Tank':4.9})
    sc.render.resolution_x=1650; sc.render.resolution_y=800; cam.data.ortho_scale=14.4
    for v in args[1].split(','):
        shoot(f"{M}/renders/_lineup_{v}.png",{'front':0,'34':-30}[v])
print('RENDER OK')
