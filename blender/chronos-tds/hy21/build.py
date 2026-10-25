
import bpy, bmesh, sys, math, numpy as np, os, json
from mathutils import Vector, Matrix
argv=sys.argv[sys.argv.index("--")+1:]
SRC,PART,FLAT,OUTBLEND=argv[0],argv[1],argv[2],argv[3]
CFG=json.loads(argv[4]) if len(argv)>4 else {}
W="/home/user/tab/files/game/chronos-tds/hy21/"
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
def C(h):
    h=h.lstrip('#'); r,g,b=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    f=lambda c: c/12.92 if c<=0.04045 else ((c+0.055)/1.055)**2.4
    return (f(r),f(g),f(b),1)
def mat_flat(name,hexc,rough=0.55,emit=0.0,metal=0.0):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=C(hexc); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if emit>0: b.inputs['Emission Color'].default_value=C(hexc); b.inputs['Emission Strength'].default_value=emit
    return m
def mat_tex(name,path,rough=0.6):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
    t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(path); t.interpolation='Closest'
    nt.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough
    # cyan texels glow: emission = color * mask(cyan)
    sep=nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(t.outputs[0],sep.inputs[0])
    sub=nt.nodes.new('ShaderNodeMath'); sub.operation='SUBTRACT'; nt.links.new(sep.outputs[2],sub.inputs[0]); nt.links.new(sep.outputs[0],sub.inputs[1])
    mul=nt.nodes.new('ShaderNodeMath'); mul.operation='MULTIPLY'; mul.use_clamp=True; nt.links.new(sub.outputs[0],mul.inputs[0]); mul.inputs[1].default_value=3.0
    nt.links.new(t.outputs[0],b.inputs['Emission Color']); nt.links.new(mul.outputs[0],b.inputs['Emission Strength'])
    return m
M={'white':mat_flat('Hair','#FFFFFF',0.5),'ivory':mat_flat('Ivory','#F8F9FA',0.55),'navy':mat_flat('Navy','#1B263B',0.6),
   'gold':mat_flat('Gold','#D4AF37',0.35,metal=0.35),'cyan':mat_flat('Cyan','#00F0FF',0.3,emit=6.0),'skin':mat_flat('Skin','#ECC4A4',0.6),
   'ebony':mat_flat('Ebony','#2A1E1A',0.45),'boot':mat_flat('Boot','#3A2A22',0.5)}
M['robe']=mat_tex('RobeTex',FLAT)
bpy.ops.import_scene.gltf(filepath=SRC)
src=[o for o in bpy.data.objects if o.type=='MESH'][0]
src.data.transform(src.matrix_world); src.matrix_world=Matrix.Identity(4)
part=np.load(PART)
TRIS={}
def extract(name,pid,mapping,target,mat,flat=False,min_island=25):
    bm=bmesh.new(); bm.from_mesh(src.data); bm.faces.ensure_lookup_table()
    dele=[f for f in bm.faces if part[f.index]!=pid]
    bmesh.ops.delete(bm,geom=dele,context='FACES')
    # drop tiny islands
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
    for v in bm.verts:
        v.co=Vector(((v.co.x-cx)*sx+tx,(v.co.y-cy)*sy+ty,(v.co.z-cz)*sz+tz))
    if name.startswith('Acc_Hair') and CFG.get('push',True):
        HC=Vector((0,0,1.6)); hs=CFG.get('headsize',(1.2,1.2,1.2)); pp=CFG.get('pp',3.2); mg=CFG.get('margin',0.035)
        for v in bm.verts:
            d=v.co-HC; a=(hs[0]/2+mg,hs[1]/2+mg,hs[2]/2+mg)
            f=(abs(d.x)/a[0])**pp+(abs(d.y)/a[1])**pp+(abs(d.z)/a[2])**pp
            if f<1.0 and d.length>1e-4: v.co=HC+d*(f**(-1.0/pp))
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    me.materials.append(mat)
    n0=len(me.polygons)
    if target and n0>target:
        d=o.modifiers.new('dec','DECIMATE'); d.decimate_type='COLLAPSE'; d.ratio=target/n0; d.use_collapse_triangulate=True
        bpy.context.view_layer.objects.active=o; o.select_set(True)
        bpy.ops.object.modifier_apply(modifier='dec'); o.select_set(False)
    bpy.context.view_layer.objects.active=o; o.select_set(True)
    if flat: bpy.ops.object.shade_flat()
    else: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(CFG.get('ang',32)))
    o.select_set(False)
    TRIS[name]=(n0,sum(len(p.vertices)-2 for p in o.data.polygons))
    return o
HM=CFG['head']; RM=CFG['robe']; LA=CFG['larm']; RA=CFG['rarm']
if CFG.get('prepped'):
    bpy.data.objects.remove(src,do_unlink=True)
    for bf,names in CFG['prepped']:
        with bpy.data.libraries.load(bf,link=False) as (df,dt): dt.objects=[n for n in df.objects if n in names]
        for o in dt.objects:
            sc.collection.objects.link(o)
            bpy.context.view_layer.objects.active=o; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
            if o.name.startswith('Acc_Hair'):
                o.data.materials.clear(); o.data.materials.append(M['white'])
                if CFG.get('hairflat',True): bpy.ops.object.shade_flat()
                else: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(CFG.get('ang',30)))
            else:
                m=o.data.materials[0]; nt=m.node_tree; b=nt.nodes['Principled BSDF']; tn=[n for n in nt.nodes if n.type=='TEX_IMAGE'][0]
                tn.image=bpy.data.images.load(W+'tex/'+o.name+'.png',check_existing=False); tn.interpolation='Closest'
                nt.links.new(tn.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=0.55
                sep=nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(tn.outputs[0],sep.inputs[0])
                sub=nt.nodes.new('ShaderNodeMath'); sub.operation='SUBTRACT'; nt.links.new(sep.outputs[2],sub.inputs[0]); nt.links.new(sep.outputs[0],sub.inputs[1])
                mul=nt.nodes.new('ShaderNodeMath'); mul.operation='MULTIPLY'; mul.use_clamp=True; nt.links.new(sub.outputs[0],mul.inputs[0]); mul.inputs[1].default_value=4.0
                nt.links.new(tn.outputs[0],b.inputs['Emission Color']); nt.links.new(mul.outputs[0],b.inputs['Emission Strength'])
                bpy.ops.object.shade_smooth_by_angle(angle=math.radians(CFG.get('ang',30)))
            TRIS[o.name]=(0,sum(len(p.vertices)-2 for p in o.data.polygons))
else:
    hair=extract('Acc_HairBeard',1,HM,CFG.get('t_hair',2400),M['white'],flat=CFG.get('hairflat',False))
    robe=extract('Acc_Robe',2,RM,CFG.get('t_robe',2400),M['robe'])
    la=extract('Skin_LeftArm',3,LA,CFG.get('t_arm',450),M['robe'])
    ra=extract('Skin_RightArm',4,RA,CFG.get('t_arm',450),M['robe'])
    bpy.data.objects.remove(src,do_unlink=True)

# ---------- chunky wedge locks on the back of the hair (TDS style) ----------
def wedge_lock(name,root,tip,out,w,t,bulge=0.08):
    root=Vector(root); tip=Vector(tip); out=Vector(out).normalized()
    axis=(tip-root); L=axis.length; ax=axis.normalized(); side=ax.cross(out).normalized(); out2=side.cross(ax).normalized()
    mid=root+axis*0.45+out2*bulge
    secs=[(root,w,t),(mid,w*0.85,t*0.9)]
    bm=bmesh.new(); rings=[]
    for c,ww,tt in secs:
        rings.append([bm.verts.new(c+side*sx_*ww/2+out2*so*tt/2) for sx_,so in ((-1,-1),(1,-1),(1,1),(-1,1))])
    # pointed tip, slight ridge on the outside
    tv=bm.verts.new(tip+out2*0.01)
    for i in range(4):
        j=(i+1)%4
        bm.faces.new((rings[0][i],rings[0][j],rings[1][j],rings[1][i]))
        bm.faces.new((rings[1][i],rings[1][j],tv))
    bm.faces.new(rings[0][::-1])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    o.data.materials.append(M['white']); return o
locks=[]
HC=Vector((0,0,1.6))
LK=CFG.get('locks')
if LK:
    for row in LK['rows']:
        n=row['n']; a0,a1=math.radians(row['a0']),math.radians(row['a1'])
        for k in range(n):
            a=a0+(a1-a0)*k/max(1,n-1)
            d=Vector((math.sin(a),math.cos(a),0))
            root=HC+d*row['r0']+Vector((0,0,row['z0']))
            tip=HC+d*row['r1']+Vector((0,0,row['z1']+(0.06 if k%2 else 0)))
            locks.append(wedge_lock('lock',root,tip,d,row['w'],row['t'],row.get('bulge',0.08)))
    hairo=bpy.data.objects.get('Acc_HairBeard')
    bpy.ops.object.select_all(action='DESELECT')
    for o in locks: o.select_set(True)
    hairo.select_set(True); bpy.context.view_layer.objects.active=hairo; bpy.ops.object.join(); bpy.ops.object.shade_flat()
    TRIS['Acc_HairBeard']=(0,sum(len(p.vertices)-2 for p in hairo.data.polygons))

# ---------- base R6 rig ----------
def rbox(name,size,center,mat,bev=0.08,seg=2):
    bpy.ops.mesh.primitive_cube_add(size=1,location=center); o=bpy.context.active_object; o.name=name
    o.scale=size; bpy.ops.object.transform_apply(scale=True)
    b=o.modifiers.new('bv','BEVEL'); b.width=bev; b.segments=seg; b.limit_method='ANGLE'
    bpy.ops.object.modifier_apply(modifier='bv'); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
    o.data.materials.append(mat); return o
head=rbox('Head',tuple(CFG.get('headsize',(1.2,1.2,1.2))),(0,0,1.6),M['skin'],bev=CFG.get('headbev',0.32),seg=5)
torso=rbox('Torso',(1.8,0.8,1.9),(0,0.05,0),M['navy']) if CFG.get('torsobox') else None
for nm,sx in (('LeftLeg',1),('RightLeg',-1)):
    lg=rbox(nm,(0.9,0.74,2),(0.5*sx,-0.04,-2),M['navy'])
    bt=rbox(nm+'_Boot',(0.96,0.98,0.5),(0.5*sx,-0.05,-2.76),M['boot'],bev=0.06)
# face decal plane
bpy.ops.mesh.primitive_plane_add(size=1.0,location=(0,-0.603,CFG.get('facez',1.62)),rotation=(math.pi/2,0,0))
fp=bpy.context.active_object; fp.name='FaceDecal'; fp.scale=(1.02,1.02,1)
fm=bpy.data.materials.new('Face'); fm.use_nodes=True; nt=fm.node_tree; b=nt.nodes['Principled BSDF']
t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(W+'face.png'); t.extension='CLIP'
te=nt.nodes.new('ShaderNodeTexImage'); te.image=bpy.data.images.load(W+'face_emit.png'); te.image.colorspace_settings.name='Non-Color'
nt.links.new(t.outputs[0],b.inputs['Base Color']); nt.links.new(t.outputs[1],b.inputs['Alpha'])
nt.links.new(t.outputs[0],b.inputs['Emission Color'])
mu=nt.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=5.0; nt.links.new(te.outputs[0],mu.inputs[0]); nt.links.new(mu.outputs[0],b.inputs['Emission Strength'])
b.inputs['Roughness'].default_value=0.6
fm.blend_method='HASHED' if hasattr(fm,'blend_method') else None
fp.data.materials.append(fm)
# ---------- clock ring (hand modelled) ----------
RZ=CFG.get('ringz',1.25); RY=0.5+0.5+0.02; R0,R1,TH=1.02,1.32,0.12
ring_parts=[]
def ring(name,r_in,r_out,th,mat,seg=36,yoff=0.0,bev=0.025):
    bm=bmesh.new()
    for i in range(seg):
        a=2*math.pi*i/seg
        for r in (r_in,r_out):
            for yy in (-th/2,th/2): bm.verts.new((r*math.cos(a),yy+yoff,r*math.sin(a)))
    bm.verts.ensure_lookup_table(); V=bm.verts
    for i in range(seg):
        j=(i+1)%seg; a=lambda k,q: V[k*4+q]
        # q: 0 in-front,1 in-back,2 out-front,3 out-back
        for (p,q) in ((0,2),(3,1),(2,3),(1,0)):
            bm.faces.new((a(i,p),a(j,p),a(j,q),a(i,q)))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    bpy.context.view_layer.objects.active=o; o.select_set(True)
    
    if bev>0:
        bv=o.modifiers.new('bv','BEVEL'); bv.width=bev; bv.segments=1; bv.limit_method='ANGLE'; bpy.ops.object.modifier_apply(modifier='bv')
    
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(30)); o.select_set(False)
    o.data.materials.append(mat); ring_parts.append(o); return o
ring('Ring_Outer',R1-0.10,R1,TH,M['gold'],seg=32)
ring('Ring_Inner',R0,R0+0.06,TH*0.8,M['gold'],seg=32,bev=0.0)
ring('Ring_Dial',R0+0.03,R1-0.06,0.05,M['navy'],seg=32,bev=0.0)
ring('Ring_Hub',0.0001,0.12,0.34,M['gold'],seg=12,yoff=0.0,bev=0.0)
# spikes (8 gold rays outside the ring, 4 long)
for i in range(8):
    a=2*math.pi*i/8+math.pi/2; L=0.42 if i%2==0 else 0.24; w=0.13 if i%2==0 else 0.09
    bm=bmesh.new(); ca,sa=math.cos(a),math.sin(a); px,pz=-sa,ca
    base=R1-0.02
    pts=[(base*ca+w*px,base*sa+w*pz),((base+L)*ca,(base+L)*sa),(base*ca-w*px,base*sa-w*pz)]
    vf=[bm.verts.new((p[0],-0.04,p[1])) for p in pts]; vb=[bm.verts.new((p[0],0.04,p[1])) for p in pts]
    bm.faces.new(vf); bm.faces.new(vb[::-1])
    for k in range(3): bm.faces.new((vf[k],vf[(k+1)%3],vb[(k+1)%3],vb[k]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new('Spike%d'%i); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new('Spike%d'%i,me); sc.collection.objects.link(o)
    o.data.materials.append(M['gold']); ring_parts.append(o)
# roman numerals
NUM=['XII','I','II','III','IIII','V','VI','VII','VIII','IX','X','XI']
for i,s in enumerate(NUM):
    a=math.pi/2-2*math.pi*i/12; r=(R0+0.06+R1-0.10)/2
    bpy.ops.object.text_add(location=(0,0,0)); t=bpy.context.active_object; t.data.body=s
    t.data.align_x='CENTER'; t.data.align_y='CENTER'; t.data.size=CFG.get('numsize',0.17); t.data.extrude=0.0; t.data.resolution_u=1
    t.data.font=bpy.data.fonts.load(CFG.get('font','<builtin>')) if CFG.get('font') else t.data.font
    t.rotation_euler=(math.pi/2,0,a-math.pi/2); t.location=(r*math.cos(a)*0.0,0,0)
    bpy.ops.object.convert(target='MESH'); t=bpy.context.active_object
    t.location=(r*math.cos(a),-TH/2-0.02,r*math.sin(a))
    t.data.materials.clear(); t.data.materials.append(M['gold']); ring_parts.append(t)
    # numerals face the BACK (+y) so they read from behind; front gets a gold tick
    t.location=(-r*math.cos(a),0.03,r*math.sin(a)); t.rotation_euler=(math.pi/2,0,math.pi-(a-math.pi/2))
    bpy.ops.mesh.primitive_cube_add(size=1,location=(r*math.cos(a),-TH/2-0.01,r*math.sin(a))); tk=bpy.context.active_object
    tk.scale=(0.05,0.03,0.12); tk.rotation_euler=(0,-(a-math.pi/2),0); tk.data.materials.append(M['gold']); ring_parts.append(tk)
# cyan hands
def hand(name,ang,L,w,yoff):
    bm=bmesh.new(); ca,sa=math.cos(ang),math.sin(ang); px,pz=-sa,ca
    pts=[(-0.12*ca+w*px,-0.12*sa+w*pz),(L*0.8*ca+w*px,L*0.8*sa+w*pz),(L*ca,L*sa),(L*0.8*ca-w*px,L*0.8*sa-w*pz),(-0.12*ca-w*px,-0.12*sa-w*pz)]
    vf=[bm.verts.new((p[0],yoff-0.02,p[1])) for p in pts]; vb=[bm.verts.new((p[0],yoff+0.02,p[1])) for p in pts]
    bm.faces.new(vf); bm.faces.new(vb[::-1])
    for k in range(5): bm.faces.new((vf[k],vf[(k+1)%5],vb[(k+1)%5],vb[k]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    o.data.materials.append(M['cyan']); ring_parts.append(o)
hand('Hand_Min',math.radians(CFG.get('hm',90)),0.90,0.06,0.10)
hand('Hand_Hour',math.radians(CFG.get('hh',-35)),0.62,0.08,0.13)
hand('Hand_Min_f',math.radians(CFG.get('hm',90)),0.90,0.06,-0.10)
hand('Hand_Hour_f',math.radians(CFG.get('hh',-35)),0.62,0.08,-0.13)
for o in ring_parts: o.location=(o.location.x,o.location.y+RY,o.location.z+RZ)
# join ring
bpy.ops.object.select_all(action='DESELECT')
for o in ring_parts: o.select_set(True)
bpy.context.view_layer.objects.active=ring_parts[0]; bpy.ops.object.join(); ringo=bpy.context.active_object; ringo.name='Acc_ClockRing'
TRIS['Acc_ClockRing']=(0,sum(len(p.vertices)-2 for p in ringo.data.polygons))
# ---------- cane ----------
cane=[]
CX,CY=CFG.get('canex',-1.62),CFG.get('caney',-0.55)
def cyl(name,r,z0,z1,mat,v=8):
    bpy.ops.mesh.primitive_cylinder_add(vertices=v,radius=r,depth=z1-z0,location=(CX,CY,(z0+z1)/2)); o=bpy.context.active_object; o.name=name
    b=o.modifiers.new('bv','BEVEL'); b.width=min(0.02,r*0.3); b.segments=1; bpy.ops.object.modifier_apply(modifier='bv'); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    o.data.materials.append(mat); cane.append(o); return o
cyl('shaft',0.075,-2.98,0.55,M['ebony'])
cyl('tip',0.09,-3.0,-2.8,M['gold'])
for zz in (-1.6,-0.35,0.25): cyl('band',0.095,zz,zz+0.08,M['gold'])
cyl('collar',0.13,0.5,0.62,M['gold'],v=12)
# gear crown
bm=bmesh.new(); T=10; pts=[]
for i in range(T*4):
    a=2*math.pi*i/(T*4); rr=0.25 if (i%4) in (1,2) else 0.20; pts.append((rr*math.cos(a),rr*math.sin(a)))
vf=[bm.verts.new((CX+p[0],CY-0.04,0.95+p[1])) for p in pts]; vb=[bm.verts.new((CX+p[0],CY+0.04,0.95+p[1])) for p in pts]
bm.faces.new(vf); bm.faces.new(vb[::-1])
for k in range(len(pts)): bm.faces.new((vf[k],vf[(k+1)%len(pts)],vb[(k+1)%len(pts)],vb[k]))
bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
me=bpy.data.meshes.new('gear'); bm.to_mesh(me); bm.free(); g=bpy.data.objects.new('gear',me); sc.collection.objects.link(g); g.data.materials.append(M['gold']); cane.append(g)
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=0.2,location=(CX,CY,0.95)); orb=bpy.context.active_object; bpy.ops.object.shade_flat(); orb.data.materials.append(M['cyan']); cane.append(orb)
bpy.ops.object.select_all(action='DESELECT')
for o in cane: o.select_set(True)
bpy.context.view_layer.objects.active=cane[0]; bpy.ops.object.join(); co=bpy.context.active_object; co.name='Prop_Cane'
TRIS['Prop_Cane']=(0,sum(len(p.vertices)-2 for p in co.data.polygons))
json.dump(TRIS,open(OUTBLEND+'.tris.json','w'),indent=1); print('TRIS',TRIS)
bpy.ops.wm.save_as_mainfile(filepath=OUTBLEND)
