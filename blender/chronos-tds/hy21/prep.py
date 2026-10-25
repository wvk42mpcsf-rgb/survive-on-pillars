
import bpy, bmesh, sys, math, numpy as np, os, json, time
from mathutils import Vector, Matrix
argv=sys.argv[sys.argv.index("--")+1:]
SRC,PART,FLAT,OUTBLEND,WHICH=argv[0],argv[1],argv[2],argv[3],argv[4]
CFG=json.loads(open(argv[5]).read())
W="/home/user/tab/files/game/chronos-tds/hy21/"
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=1
bpy.ops.import_scene.gltf(filepath=SRC)
src=[o for o in bpy.data.objects if o.type=='MESH'][0]
src.data.transform(src.matrix_world); src.matrix_world=Matrix.Identity(4)
# source material -> flat palette texture (emission-free diffuse)
sm=bpy.data.materials.new('SrcFlat'); sm.use_nodes=True; nt=sm.node_tree; b=nt.nodes['Principled BSDF']
t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(FLAT); t.interpolation='Closest'; nt.links.new(t.outputs[0],b.inputs['Base Color'])
src.data.materials.clear(); src.data.materials.append(sm)
part=np.load(PART)
TR={}
def act(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
def extract(name,pid,mapping,min_island=25):
    bm=bmesh.new(); bm.from_mesh(src.data); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if part[f.index]!=pid],context='FACES')
    bm.faces.ensure_lookup_table(); seen=set(); kill=[]
    for f in bm.faces:
        if f in seen: continue
        stack=[f]; isl=[]; seen.add(f)
        while stack:
            g=stack.pop(); isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in seen: seen.add(h); stack.append(h)
        if len(isl)<min_island: kill+=isl
    bmesh.ops.delete(bm,geom=kill,context='FACES')
    (cx,cy,cz),(sx,sy,sz),(tx,ty,tz)=mapping
    origs={v.index:v.co.copy() for v in bm.verts}
    bm.verts.index_update()
    ORIG=[v.co.copy() for v in bm.verts]
    for v in bm.verts: v.co=Vector(((v.co.x-cx)*sx+tx,(v.co.y-cy)*sy+ty,(v.co.z-cz)*sz+tz))
    if name.startswith('Acc_Hair'):
        HC=Vector((0,0,1.6)); hs=CFG.get('headsize',(1.2,1.2,1.2)); pp=CFG.get('pp',3.2); mg=CFG.get('margin',0.05)
        for v in bm.verts:
            d=v.co-HC; a=(hs[0]/2+mg,hs[1]/2+mg,hs[2]/2+mg)
            f=(abs(d.x)/a[0])**pp+(abs(d.y)/a[1])**pp+(abs(d.z)/a[2])**pp
            if f<1.0 and d.length>1e-4: v.co=HC+d*(f**(-1.0/pp))
        G_=CFG.get('grooves')
        if G_:
            N,amp,tip=G_['n'],G_['amp'],G_['tip']
            for v in bm.verts:
                d=v.co-HC; th=math.atan2(d.x,d.y)  # 0 = straight back
                if abs(th)>math.radians(G_.get('span',115)) or d.z<-0.75: continue
                w=1.0-max(0.0,(abs(th)-math.radians(G_.get('span',115)-25))/math.radians(25))
                g=abs(math.sin(N*th/2.0))   # 0 at groove, 1 at clump centre
                hz=max(0.0,min(1.0,(d.z+0.75)/0.5))*max(0.0,min(1.0,(0.95-d.z)/0.4))
                rad=Vector((d.x,d.y,0)); 
                if rad.length<1e-4: continue
                rad.normalize()
                v.co+=rad*(amp*(g-0.6)*w*hz)
                if d.z<G_.get('tipz',-0.05):
                    low=min(1.0,(G_.get('tipz',-0.05)-d.z)/0.35)
                    v.co.z-=tip*(g**3)*low*w
    if name=='Acc_Robe' and CFG.get('flare',0)>0:
        z0=CFG.get('flarez',-0.9); k=CFG['flare']; st=CFG.get('stretch',1.0)
        for v in bm.verts:
            if v.co.z<z0:
                v.co.z=z0-(z0-v.co.z)*st
                f=1+k*(z0-v.co.z); v.co.x*=f; v.co.y=(v.co.y-0.0)*(1+CFG.get('yflare',1.0)*(f-1))
    me=bpy.data.meshes.new(name+'_src'); bm.to_mesh(me); bm.free()
    at=me.attributes.new('orig','FLOAT_VECTOR','POINT')
    for i,cv in enumerate(ORIG): at.data[i].vector=cv
    o=bpy.data.objects.new(name+'_src',me); sc.collection.objects.link(o); me.materials.append(sm)
    return o
def clean(o,name,target,voxel,thick,smooth_it=0):
    n=o.copy(); n.data=o.data.copy(); n.name=name; sc.collection.objects.link(n); act(n)
    s=n.modifiers.new('so','SOLIDIFY'); s.thickness=thick; s.offset=-1; bpy.ops.object.modifier_apply(modifier='so')
    r=n.modifiers.new('rm','REMESH'); r.mode='VOXEL'; r.voxel_size=voxel; r.adaptivity=0; bpy.ops.object.modifier_apply(modifier='rm')
    if smooth_it:
        sm_=n.modifiers.new('sm','SMOOTH'); sm_.iterations=smooth_it; sm_.factor=0.5; bpy.ops.object.modifier_apply(modifier='sm')
    n0=sum(len(p.vertices)-2 for p in n.data.polygons)
    d=n.modifiers.new('dec','DECIMATE'); d.decimate_type='COLLAPSE'; d.ratio=min(1,target/max(1,n0)); d.use_collapse_triangulate=True
    bpy.ops.object.modifier_apply(modifier='dec')
    bm=bmesh.new(); bm.from_mesh(n.data); seen=set(); kill=[]
    for f in bm.faces:
        if f in seen: continue
        stack=[f]; isl=[]; seen.add(f)
        while stack:
            g=stack.pop(); isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in seen: seen.add(h); stack.append(h)
        if len(isl)<CFG.get('minloose',40): kill+=isl
    bmesh.ops.delete(bm,geom=kill,context='FACES'); bm.to_mesh(n.data); bm.free()
    TR[name]=(n0,sum(len(p.vertices)-2 for p in n.data.polygons))
    return n
def proj_material(srco):
    m=bpy.data.materials.new('ProjMix'); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; L=nt.links.new
    side=nt.nodes.new('ShaderNodeTexImage'); side.image=bpy.data.images.load(FLAT); side.interpolation='Closest'
    tc=nt.nodes.new('ShaderNodeAttribute'); tc.attribute_name='orig'; sx=nt.nodes.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Vector'],sx.inputs[0])
    def lin(sock,a,c):  # a*sock+c
        mm=nt.nodes.new('ShaderNodeMath'); mm.operation='MULTIPLY_ADD'; L(sock,mm.inputs[0]); mm.inputs[1].default_value=a; mm.inputs[2].default_value=c; return mm.outputs[0]
    def projimg(path,cx,ppx,top,sgn,z0):
        # SOURCE coords: u_px = cx + sgn*x*ppx ; v_px = top + (z0-z)*ppx ; blender v = 1 - v_px/1024
        u=lin(sx.outputs[0],sgn*ppx/1024.0,cx/1024.0)
        v=lin(sx.outputs[2],ppx/1024.0,1-(top+z0*ppx)/1024.0)
        cc=nt.nodes.new('ShaderNodeCombineXYZ'); L(u,cc.inputs[0]); L(v,cc.inputs[1])
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(path); t.interpolation='Closest'; t.extension='EXTEND'; L(cc.outputs[0],t.inputs[0]); return t.outputs[0]
    P=CFG['proj']
    fr=projimg(P['front'],P['fcx'],P['fppx'],P['ftop'],+1,P['fz0'])
    bk=projimg(P['back'],P['bcx'],P['bppx'],P['btop'],-1,P['bz0'])
    geo=nt.nodes.new('ShaderNodeNewGeometry'); sn=nt.nodes.new('ShaderNodeSeparateXYZ'); L(geo.outputs['Normal'],sn.inputs[0])
    ff=lin(sn.outputs[1],-CFG.get('pk',6.0),-CFG.get('pc',0.3)); fb=lin(sn.outputs[1],CFG.get('pk',6.0),-CFG.get('pc',0.3))
    cl1=nt.nodes.new('ShaderNodeClamp'); L(ff,cl1.inputs[0]); cl2=nt.nodes.new('ShaderNodeClamp'); L(fb,cl2.inputs[0])
    m1=nt.nodes.new('ShaderNodeMix'); m1.data_type='RGBA'; L(cl1.outputs[0],m1.inputs[0]); L(side.outputs[0],m1.inputs[6]); L(fr,m1.inputs[7])
    m2=nt.nodes.new('ShaderNodeMix'); m2.data_type='RGBA'; L(cl2.outputs[0],m2.inputs[0]); L(m1.outputs[2],m2.inputs[6]); L(bk,m2.inputs[7])
    L(m2.outputs[2],b.inputs['Base Color'])
    srco.data.materials.clear(); srco.data.materials.append(m)
def bake(n,srco,res=1024):
    if CFG.get('proj'): proj_material(srco)
    act(n); n.data.materials.clear()
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(55),island_margin=0.004); bpy.ops.object.mode_set(mode='OBJECT')
    img=bpy.data.images.new(n.name+'_C',res,res); img.generated_color=(0.97,0.97,0.98,1)
    m=bpy.data.materials.new(n.name+'_M'); m.use_nodes=True; tn=m.node_tree.nodes.new('ShaderNodeTexImage'); tn.image=img; m.node_tree.nodes.active=tn
    n.data.materials.append(m)
    bpy.ops.object.select_all(action='DESELECT'); srco.select_set(True); n.select_set(True); bpy.context.view_layer.objects.active=n
    sc.render.bake.use_selected_to_active=True; sc.render.bake.cage_extrusion=0.12; sc.render.bake.max_ray_distance=0.3
    sc.render.bake.use_pass_direct=False; sc.render.bake.use_pass_indirect=False; sc.render.bake.use_pass_color=True; sc.render.bake.margin=6
    bpy.ops.object.bake(type='DIFFUSE')
    p=W+'tex/'+n.name+'.png'; os.makedirs(W+'tex',exist_ok=True); img.filepath_raw=p; img.file_format='PNG'; img.save()
    return p
t0=time.time()
H=CFG['head']; specs={'hair':('Acc_HairBeard',1,CFG['head'],CFG.get('t_hair',2300),CFG.get('vox_hair',0.025),0.05,CFG.get('sm_hair',0),False),
 'robe':('Acc_Robe',2,CFG['robe'],CFG.get('t_robe',2200),CFG.get('vox_robe',0.04),0.05,1,True),
 'larm':('Skin_LeftArm',3,CFG['larm'],CFG.get('t_arm',450),0.045,0.05,1,True),
 'rarm':('Skin_RightArm',4,CFG['rarm'],CFG.get('t_arm',450),0.045,0.05,1,True)}
for key in WHICH.split(','):
    name,pid,mp,tg,vx,th,smi,dobake=specs[key]
    so=extract(name,pid,mp); n=clean(so,name,tg,vx,th,smi)
    if dobake: print('BAKED',bake(n,so))
    bpy.data.objects.remove(so,do_unlink=True)
    print('PART',name,TR[name],round(time.time()-t0,1))
bpy.data.objects.remove(src,do_unlink=True)
json.dump(TR,open(OUTBLEND+'.tris.json','w'))
bpy.ops.wm.save_as_mainfile(filepath=OUTBLEND)
