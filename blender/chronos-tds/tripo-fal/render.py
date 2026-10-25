
import bpy, sys, math, mathutils
argv=sys.argv[sys.argv.index("--")+1:]
glb,outdir=argv[0],argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
tris=0; mats=set(); imgs=[]
for o in meshes:
    m=o.data; m.calc_loop_triangles(); tris+=len(m.loop_triangles)
    for s in o.material_slots:
        if s.material:
            mats.add(s.material.name)
            if s.material.use_nodes:
                for n in s.material.node_tree.nodes:
                    if n.type=='TEX_IMAGE' and n.image: imgs.append((n.image.name,tuple(n.image.size)))
print("STATS tris",tris,"objs",len(meshes),"mats",list(mats),"imgs",imgs)
# bbox
pts=[o.matrix_world@mathutils.Vector(c) for o in meshes for c in o.bound_box]
mn=mathutils.Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts)))
mx=mathutils.Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)))
ctr=(mn+mx)/2; size=mx-mn
print("STATS bbox",tuple(mn),tuple(mx))
sc=bpy.context.scene
sc.render.engine='CYCLES'; sc.cycles.samples=48; sc.cycles.use_denoising=True; sc.cycles.device='CPU'
sc.render.resolution_x=700; sc.render.resolution_y=900
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True
w.node_tree.nodes['Background'].inputs[0].default_value=(0.42,0.43,0.45,1); w.node_tree.nodes['Background'].inputs[1].default_value=0.6
sc.view_settings.view_transform='Standard'
H=size.z
def light(name,typ,loc,energy,sz=None):
    l=bpy.data.lights.new(name,typ); l.energy=energy
    if sz: l.size=sz
    o=bpy.data.objects.new(name,l); sc.collection.objects.link(o); o.location=loc
    d=ctr-mathutils.Vector(loc); o.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
# up axis: gltf import gives Z up; front faces -Y
R=max(size.x,size.y,size.z)
light("key",'AREA',(ctr.x-R*1.2,ctr.y-R*1.6,ctr.z+R*1.2),900*R*R/4,R)
light("fill",'AREA',(ctr.x+R*1.6,ctr.y-R*1.0,ctr.z+R*0.2),300*R*R/4,R*1.5)
light("rim",'AREA',(ctr.x+R*0.5,ctr.y+R*1.8,ctr.z+R*1.0),700*R*R/4,R)
cam_d=bpy.data.cameras.new("c"); cam_d.type='ORTHO'; cam_d.ortho_scale=max(size.z, max(size.x,size.y)*900/700)*1.08
cam=bpy.data.objects.new("c",cam_d); sc.collection.objects.link(cam); sc.camera=cam
for name,ang in [("front",90),("34",55),("side",0),("back",270)]:
    a=math.radians(ang); dist=R*4
    cam.location=(ctr.x+dist*math.sin(a), ctr.y-dist*math.cos(a), ctr.z)
    cam.rotation_euler=(ctr-cam.location).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=f"{outdir}/{name}.png"; bpy.ops.render.render(write_still=True)

bpy.ops.export_scene.fbx(filepath=f"{outdir}/../chronos-tripo-h31.fbx", path_mode='COPY', embed_textures=True)
