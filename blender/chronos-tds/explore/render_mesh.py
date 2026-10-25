
import bpy, sys, math, mathutils, bmesh
argv=sys.argv[sys.argv.index("--")+1:]
inp, outp, mode = argv[0], argv[1], argv[2]
keep = argv[3] if len(argv)>3 else ""
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
ext=inp.lower().rsplit(".",1)[-1]
before=set(bpy.data.objects)
for _inp in inp.split(","):
    ext=_inp.lower().rsplit(".",1)[-1]
    if ext in ("glb","gltf","vrm"): bpy.ops.import_scene.gltf(filepath=_inp)
    elif ext=="fbx": bpy.ops.import_scene.fbx(filepath=_inp)
    elif ext=="obj": bpy.ops.wm.obj_import(filepath=_inp)
new=[o for o in bpy.data.objects if o not in before]
meshes=[o for o in new if o.type=="MESH"]
if keep:
    ks=[k.lower() for k in keep.split(",")]
    meshes2=[o for o in meshes if any(k in (o.name+" "+(o.data.name)).lower() for k in ks)]
    if meshes2: meshes=meshes2
# apply transforms / remove armature influence
for o in new:
    if o not in meshes: 
        if o.type!="MESH" and o.type!="EMPTY" and o.type!="ARMATURE": pass
dg=bpy.context.evaluated_depsgraph_get()
# bake evaluated meshes into new objects (drops armature/shape keys)
baked=[]
for o in meshes:
    oe=o.evaluated_get(dg); me=bpy.data.meshes.new_from_object(oe,depsgraph=dg)
    me.transform(o.matrix_world)
    no=bpy.data.objects.new(o.name+"_b",me); sc.collection.objects.link(no); baked.append(no)
for o in new: bpy.data.objects.remove(o,do_unlink=True)
# join
bpy.ops.object.select_all(action="DESELECT")
for o in baked: o.select_set(True)
bpy.context.view_layer.objects.active=baked[0]
if len(baked)>1: bpy.ops.object.join()
obj=bpy.context.view_layer.objects.active
me=obj.data
tris=sum(len(p.vertices)-2 for p in me.polygons)
# bbox
xs=[v.co.x for v in me.vertices]; ys=[v.co.y for v in me.vertices]; zs=[v.co.z for v in me.vertices]
mn=mathutils.Vector((min(xs),min(ys),min(zs))); mx=mathutils.Vector((max(xs),max(ys),max(zs)))
size=mx-mn; ctr=(mn+mx)/2
print("TRIS",tris,"SIZE",tuple(round(s,3) for s in size))
mat_white=bpy.data.materials.new("white"); mat_white.use_nodes=True
bs=mat_white.node_tree.nodes["Principled BSDF"]; bs.inputs["Base Color"].default_value=(1,1,1,1); bs.inputs["Roughness"].default_value=0.55
def mk(name,col,rough=0.6):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value=col; b.inputs["Roughness"].default_value=rough; return m
import os
HEAD=float(os.environ.get("HEADSZ","1.2"))
FIT=float(os.environ.get("FIT","1.3")); ZOFF=float(os.environ.get("ZOFF","0.18")); HS=os.environ.get("HS","0")=="1"
if mode=="hair":
    me.materials.clear(); me.materials.append(mat_white)
    for p in me.polygons: p.material_index=0
    _b=set(bpy.data.objects)
    bpy.ops.wm.obj_import(filepath="/home/user/tab/files/nguyen-R6-Dummy.obj")

    dummies=[o for o in bpy.data.objects if o not in _b]
    print("DUMMIES",len(dummies))
    for d_ in dummies:
        d_.location=(4.8,-3.35,-4.5) if False else d_.location
    dm=dummies[0]
    # obj import maps (x,y,z)->(x,-z,y); head centre (-4.8,4.5,3.35) -> (-4.8,-3.35,4.5)
    for d_ in dummies:
        d_.data.transform(d_.matrix_world); d_.matrix_world=mathutils.Matrix.Identity(4)
        d_.data.transform(mathutils.Matrix.Translation((4.8,3.35,-4.5)))
        d_.data.materials.clear(); d_.data.materials.append(mk("skin",(0.80,0.80,0.82,1),0.7))
        bpy.ops.object.select_all(action="DESELECT"); d_.select_set(True); bpy.context.view_layer.objects.active=d_; bpy.ops.object.shade_smooth()
    bpy.ops.mesh.primitive_cube_add(size=1.2,location=(0,0,0)); hd=bpy.context.object
    bm_=hd.modifiers.new("b","BEVEL"); bm_.width=0.32; bm_.segments=8; hd.scale=(1.0,1.0,1.0)
    hd.data.materials.append(mk("skin2",(0.93,0.74,0.60,1),0.6)); bpy.ops.object.shade_smooth()
    bpy.ops.object.modifier_apply(modifier="b")
    # fit: width of hair = 1.12*head; centre; top above head
    s=(HEAD*FIT)/max(size.x,1e-6)
    obj.location=(0,0,0); obj.scale=(s,s,s)
    # put hair bbox: x/y centred on head (y shifted slightly back), top at head top + 0.22*s*size.z? use top = HEAD/2 + 0.12*HEAD + fraction
    obj.location=(-ctr.x*s, -ctr.y*s+0.0, (HEAD/2+ZOFF) - mx.z*s)
    if HS: obj.scale=(1,1,1); obj.location=(0,0,0)
    tgt=(0,0,-0.2)
    tgt=(0,0,0.15); dist=8; frame_h=3.4
else:
    # full model: normalise to 5 studs tall (R6 body + head) standing on z=0
    s=5.0/max(size.z,1e-6); obj.scale=(s,s,s); obj.location=(-ctr.x*s,-ctr.y*s,-mn.z*s)
    tgt=(0,0,2.5); dist=13; frame_h=5.8
    if os.environ.get("CLOSE")=="1": tgt=(0,0,4.0); frame_h=2.2
    if mode=="flat":
        me.materials.clear(); me.materials.append(mk("clay",(0.75,0.75,0.75,1),0.8))
bpy.ops.object.select_all(action="DESELECT"); obj.select_set(True); bpy.context.view_layer.objects.active=obj
bpy.ops.object.shade_flat()
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
if mode=="hair" and HS:
    for o in list(bpy.data.objects):
        if o.type=="MESH": o.data.transform(mathutils.Matrix.Rotation(math.pi,4,"Z"))
# world + lights
w=bpy.data.worlds.new("w"); sc.world=w; w.use_nodes=True; w.node_tree.nodes["Background"].inputs[0].default_value=(0.32,0.34,0.38,1); w.node_tree.nodes["Background"].inputs[1].default_value=0.8
for loc,e in [((4,-6,6),900),((-5,-3,3),300),((0,6,5),500)]:
    L=bpy.data.lights.new("l","AREA"); L.energy=e; L.size=5; lo=bpy.data.objects.new("l",L); lo.location=loc; sc.collection.objects.link(lo)
    lo.rotation_euler=(mathutils.Vector(tgt)-mathutils.Vector(loc)).to_track_quat("-Z","Y").to_euler()
cam=bpy.data.cameras.new("c"); cam.type="ORTHO"; cam.ortho_scale=frame_h; co=bpy.data.objects.new("c",cam); sc.collection.objects.link(co); sc.camera=co
sc.render.engine="BLENDER_EEVEE_NEXT"; sc.render.resolution_x=640; sc.render.resolution_y=640
sc.eevee.taa_render_samples=16
sc.view_settings.view_transform="Standard"
views={"front":(0,-1,0.05),"side":(-1,0,0.05),"back":(0,1,0.05),"q34":(-0.7,-0.7,0.25)}
for nm,d in views.items():
    v=mathutils.Vector(d).normalized()*dist; co.location=mathutils.Vector(tgt)+v
    co.rotation_euler=(mathutils.Vector(tgt)-co.location).to_track_quat("-Z","Y").to_euler()
    sc.render.filepath=f"{outp}-{nm}.png"; bpy.ops.render.render(write_still=True)
# wireframe view (cycles wireframe shader on the generated mesh only)
sc.render.engine="CYCLES"; sc.cycles.samples=12; sc.cycles.device="CPU"
wmat=bpy.data.materials.new("wf"); wmat.use_nodes=True; nt=wmat.node_tree
bsd=nt.nodes["Principled BSDF"]; bsd.inputs["Base Color"].default_value=(0.85,0.85,0.85,1); bsd.inputs["Roughness"].default_value=0.8
wf=nt.nodes.new("ShaderNodeWireframe"); wf.use_pixel_size=True; wf.inputs[0].default_value=0.6
mix=nt.nodes.new("ShaderNodeMixRGB"); mix.inputs[1].default_value=(0.85,0.85,0.85,1); mix.inputs[2].default_value=(0.02,0.02,0.05,1)
nt.links.new(wf.outputs[0],mix.inputs[0]); nt.links.new(mix.outputs[0],bsd.inputs["Base Color"])
me.materials.clear(); me.materials.append(wmat)
for p in me.polygons: p.material_index=0
d=views["q34"]; v=mathutils.Vector(d).normalized()*dist; co.location=mathutils.Vector(tgt)+v
co.rotation_euler=(mathutils.Vector(tgt)-co.location).to_track_quat("-Z","Y").to_euler()
sc.render.filepath=f"{outp}-wire.png"; bpy.ops.render.render(write_still=True)
print("DONE")
