
import bpy,sys,os,math,json,numpy as np,mathutils
argv=sys.argv[sys.argv.index('--')+1:]; outp=argv[0]
WD=os.environ['WD']
bpy.ops.wm.open_mainfile(filepath=WD+'/princess.blend')
sc=bpy.context.scene; O=bpy.data.objects
seq=json.load(open('/home/user/tab/tasks/4992c67d-75d2-4949-92c8-059c7f1354c3/w/seq.json'))
B=mathutils.Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1))); Bi=B.inverted()
PARTS=['Head','Torso','Right Arm','Left Arm','Right Leg','Left Leg']
PIV=json.loads(os.environ.get('PIV','[0.55,-0.92,3.55]'))
PV={'WingR':mathutils.Vector(PIV),'WingL':mathutils.Vector((-PIV[0],PIV[1],PIV[2]))}
# render setup
sc.render.engine='BLENDER_EEVEE_NEXT'
try: sc.eevee.taa_render_samples=int(os.environ.get('SAMP','32'))
except Exception: pass
try:
    sc.eevee.use_shadows=True; sc.eevee.use_gtao=True
except Exception: pass
sc.view_settings.view_transform='Standard'; sc.view_settings.exposure=float(os.environ.get('EXPO','0'))
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; nt=w.node_tree
bg=nt.nodes['Background']; bg.inputs[0].default_value=(0.75,0.85,1.0,1); bg.inputs[1].default_value=float(os.environ.get('AMB','0.75'))
bg2=nt.nodes.new('ShaderNodeBackground'); bg2.inputs[1].default_value=1.0
grad=nt.nodes.new('ShaderNodeTexCoord'); sep=nt.nodes.new('ShaderNodeSeparateXYZ'); ramp=nt.nodes.new('ShaderNodeValToRGB')
nt.links.new(grad.outputs['Window'],sep.inputs[0]); nt.links.new(sep.outputs[1],ramp.inputs[0])
ramp.color_ramp.elements[0].color=(0.62,0.80,1.0,1); ramp.color_ramp.elements[1].color=(0.30,0.58,0.98,1)
nt.links.new(ramp.outputs[0],bg2.inputs[0])
lp=nt.nodes.new('ShaderNodeLightPath'); mix=nt.nodes.new('ShaderNodeMixShader')
nt.links.new(lp.outputs['Is Camera Ray'],mix.inputs[0]); nt.links.new(bg.outputs[0],mix.inputs[1]); nt.links.new(bg2.outputs[0],mix.inputs[2]); nt.links.new(mix.outputs[0],nt.nodes['World Output'].inputs[0])
sun=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); sc.collection.objects.link(sun); sun.data.energy=float(os.environ.get('SUN','2.6')); sun.data.color=(1.0,0.97,0.92)
sun.rotation_euler=(math.radians(35),0,math.radians(float(os.environ.get('SUNZ','155')))); sun.data.angle=math.radians(10)
fill=bpy.data.objects.new('fill',bpy.data.lights.new('fill','SUN')); sc.collection.objects.link(fill); fill.data.energy=float(os.environ.get('FILL','0.8')); fill.data.color=(0.9,0.94,1.0)
fill.rotation_euler=(math.radians(60),0,math.radians(-30)); fill.data.use_shadow=False
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.clip_end=500
# compositor glow
sc.use_nodes=True; ct=sc.node_tree
for n in list(ct.nodes): ct.nodes.remove(n)
rl=ct.nodes.new('CompositorNodeRLayers'); gl=ct.nodes.new('CompositorNodeGlare'); co=ct.nodes.new('CompositorNodeComposite')
gl.glare_type='FOG_GLOW'; gl.threshold=float(os.environ.get('GTH','1.3')); gl.size=8; gl.quality='HIGH'; gl.mix=float(os.environ.get('GMIX','-0.55'))
ct.links.new(rl.outputs[0],gl.inputs[0]); ct.links.new(gl.outputs[0],co.inputs[0])
# sparkles (render mock of the in-game ParticleEmitter)
sm=bpy.data.materials.new('Spark'); sm.use_nodes=True; p=sm.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value=(1,0.75,0.25,1); p.inputs['Emission Color'].default_value=(1,0.68,0.18,1); p.inputs['Emission Strength'].default_value=2.2
rng=np.random.default_rng(5); sparks=[]
NSP=int(os.environ.get('NSPARK','90'))
import bmesh
spm=bpy.data.meshes.new('sparkmesh'); bm=bmesh.new()
for ax in range(3):
    L=[0.0,0.0,0.0]; 
    pts=[]
    for sgn in (1,-1):
        p=[0,0,0]; p[ax]=sgn*1.0; pts.append(p)
    o=[(ax+1)%3,(ax+2)%3]
    ring=[]
    for k in range(4):
        p=[0,0,0]; a=k*math.pi/2; p[o[0]]=0.16*math.cos(a); p[o[1]]=0.16*math.sin(a); ring.append(bm.verts.new(p))
    t=bm.verts.new(pts[0]); bt=bm.verts.new(pts[1])
    for k in range(4):
        bm.faces.new([ring[k],ring[(k+1)%4],t]); bm.faces.new([ring[(k+1)%4],ring[k],bt])
bm.to_mesh(spm); bm.free(); spm.materials.append(sm)
def mkspark(loc,r,parent_name):
    s=bpy.data.objects.new('spark',spm); sc.collection.objects.link(s)
    e=mathutils.Euler(tuple(rng.uniform(0,6.28,3)))
    s.matrix_world=mathutils.Matrix.Translation(loc)@e.to_matrix().to_4x4()@mathutils.Matrix.Scale(r*2.2,4)
    sparks.append((s,parent_name,s.matrix_world.copy()))
for wn in ['WingR','WingL']:
    vs=[v.co.copy() for v in O[wn].data.vertices]
    for k in range(NSP):
        v=vs[rng.integers(len(vs))]; off=mathutils.Vector(rng.normal(0,0.18,3)); off.y-=abs(rng.normal(0,0.25))
        mkspark(v+off,float(rng.uniform(0.02,0.055)),wn)
for k in range(int(NSP*0.3)):
    a=rng.uniform(0,6.283); r=rng.uniform(1.6,2.2); z=rng.uniform(0.6,2.6)
    mkspark(mathutils.Vector((r*math.cos(a),r*math.sin(a),z)),float(rng.uniform(0.012,0.03)),'Torso')
def legth(Mt,Ml):
    R=(Mt.to_3x3().inverted()@Ml.to_3x3()); up=R.col[2]; return math.degrees(math.atan2(-up[1],up[2]))
rest={o.name:o.matrix_world.copy() for o in O}
V={}
for spec in argv[1:]:
    fi,views=spec.split(':'); fi=int(fi); fr=seq[fi]
    Ms={}
    for n in PARTS+['WingR','WingL']:
        Mx=mathutils.Matrix([fr['m'][n][r*4:(r+1)*4] for r in range(4)]); Ms[n]=B@Mx@Bi
    MT=Ms['Torso']; WM={}
    for n in ['WingR','WingL']:
        R=(MT.inverted()@Ms[n]).to_3x3().to_4x4()
        WM[n]=MT@mathutils.Matrix.Translation(PV[n])@R@mathutils.Matrix.Translation(-PV[n])
    for o in O:
        if o.type!='MESH' or 'part' not in o: continue
        if o.name in WM: o.matrix_world=WM[o.name]@rest[o.name]
        else: o.matrix_world=Ms[o['part']]@rest[o.name]
    for s,pn,m0 in sparks: s.matrix_world=(WM[pn] if pn in WM else Ms[pn])@m0
    for v in views.split(','):
        name,cx,cy,cz,tx,ty,tz,lens,rx,ry=v.split('/')
        L=MT@mathutils.Vector((float(cx),float(cy),float(cz))); A=MT@mathutils.Vector((float(tx),float(ty),float(tz)))
        cam.location=L; cam.rotation_euler=(A-L).to_track_quat('-Z','Y').to_euler(); cam.data.lens=float(lens)
        sc.render.resolution_x=int(rx); sc.render.resolution_y=int(ry)
        sc.render.filepath=f'{outp}_{fi}_{name}.png'; bpy.ops.render.render(write_still=True)
print('RENDERDONE')
