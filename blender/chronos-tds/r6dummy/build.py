
import bpy, bmesh, math, json, sys
from mathutils import Vector, Matrix
WD="/home/user/tab/files/game/chronos-tds/r6dummy"
OBJ="/home/user/tab/files/game/chronos-tds/ref-R6-Dummy.obj"
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
def lin(h):
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(((x+0.055)/1.055)**2.4 if x>0.04045 else x/12.92 for x in c)+(1,)
MATS={}
def mat(name,hexc,rough=0.6,metal=0.0,emit=0.0,alpha=1.0,trans=0.0):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=lin(hexc); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if emit: b.inputs['Emission Color'].default_value=lin(hexc); b.inputs['Emission Strength'].default_value=emit
    if trans: b.inputs['Transmission Weight'].default_value=trans; b.inputs['IOR'].default_value=1.2
    if alpha<1: b.inputs['Alpha'].default_value=alpha; m.blend_method='BLEND' if hasattr(m,'blend_method') else None
    MATS[name]=m; return m
mat('navy','#1B263B',0.62); mat('navy_dark','#151D2D',0.65); mat('ivory','#F8F9FA',0.55)
mat('gold','#D4AF37',0.32,0.75); mat('skin','#EBB892',0.55); mat('hair','#ECEEF1',0.6); mat('beard','#EEEBE4',0.62)
mat('stache','#F7F5F0',0.6); mat('wood','#5E3F26',0.7); mat('boot','#2B2220',0.55); mat('neon','#00F0FF',0.3,0,12.0)
mat('rune','#00F0FF',0.3,0,6.0); mat('glass','#DDF6FF',0.05,0,0,0.25,1.0); mat('sand','#00F0FF',0.4,0,8.0); mat('leather','#3A2A22',0.6)
# face material: texture on front-facing faces
fm=bpy.data.materials.new('face'); fm.use_nodes=True; nt=fm.node_tree; b=nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=0.55
tx=nt.nodes.new('ShaderNodeTexImage'); tx.image=bpy.data.images.load(WD+'/tex/face.png'); tx.extension='EXTEND'
tc=nt.nodes.new('ShaderNodeTexCoord'); sep=nt.nodes.new('ShaderNodeSeparateXYZ'); cmb=nt.nodes.new('ShaderNodeCombineXYZ')
# object coords: u=(x+0.6)/1.2 v=(z-0.9)/1.2  (head object origin at world 0)
mx=nt.nodes.new('ShaderNodeMath'); mx.operation='MULTIPLY_ADD'; mx.inputs[1].default_value=1/1.2; mx.inputs[2].default_value=0.5
mz=nt.nodes.new('ShaderNodeMath'); mz.operation='MULTIPLY_ADD'; mz.inputs[1].default_value=1/1.2; mz.inputs[2].default_value=-0.9/1.2
nt.links.new(tc.outputs['Object'],sep.inputs[0]); nt.links.new(sep.outputs[0],mx.inputs[0]); nt.links.new(sep.outputs[2],mz.inputs[0])
nt.links.new(mx.outputs[0],cmb.inputs[0]); nt.links.new(mz.outputs[0],cmb.inputs[1]); nt.links.new(cmb.outputs[0],tx.inputs[0])
geo=nt.nodes.new('ShaderNodeNewGeometry'); vt=nt.nodes.new('ShaderNodeVectorTransform'); vt.vector_type='NORMAL'; vt.convert_from='WORLD'; vt.convert_to='OBJECT'
nt.links.new(geo.outputs['Normal'],vt.inputs[0]); sn=nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(vt.outputs[0],sn.inputs[0])
mr=nt.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value=-0.2; mr.inputs[2].default_value=-0.55; nt.links.new(sn.outputs[1],mr.inputs[0])
mix=nt.nodes.new('ShaderNodeMix'); mix.data_type='RGBA'; mix.inputs['A'].default_value=lin('#EBB892')
nt.links.new(mr.outputs[0],mix.inputs['Factor']); nt.links.new(tx.outputs['Color'],mix.inputs['B']); nt.links.new(mix.outputs['Result'],b.inputs['Base Color'])
MATS['face']=fm

def finish(ob,m,bev=0.035,seg=2):
    ob.data.materials.append(MATS[m])
    if bev>0:
        md=ob.modifiers.new('bev','BEVEL'); md.width=bev; md.segments=seg; md.limit_method='ANGLE'; md.angle_limit=math.radians(35); md.harden_normals=True
    for p in ob.data.polygons: p.use_smooth=True
    return ob
def newob(name,bm):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); ob=bpy.data.objects.new(name,me); sc.collection.objects.link(ob); return ob
def box(name,m,x0,x1,y0,y1,z0,z1,bev=0.035,taper=None):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
    for v in bm.verts:
        v.co.x=(x0+x1)/2+v.co.x*(x1-x0); v.co.y=(y0+y1)/2+v.co.y*(y1-y0); v.co.z=(z0+z1)/2+v.co.z*(z1-z0)
        if taper and v.co.z<(z0+z1)/2:
            cx,cy,s=taper; v.co.x=cx+(v.co.x-cx)*s; v.co.y=cy+(v.co.y-cy)*s
    return finish(newob(name,bm),m,bev)
def hull(name,m,pts,bev=0.03,mirror=False):
    if mirror: pts=pts+[(-x,y,z) for (x,y,z) in pts if abs(x)>1e-6]
    bm=bmesh.new(); vs=[bm.verts.new(p) for p in pts]; r=bmesh.ops.convex_hull(bm,input=vs)
    dv=list({g for g in r['geom_interior']+r['geom_unused'] if isinstance(g,bmesh.types.BMVert)})
    if dv: bmesh.ops.delete(bm,geom=dv,context='VERTS')
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return finish(newob(name,bm),m,bev)
def cyl(name,m,r,z0,z1,seg=8,x=0,y=0,r1=None,bev=0.0,axis='Z'):
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,segments=seg,radius1=r,radius2=r1 if r1 is not None else r,depth=z1-z0)
    for v in bm.verts: v.co.z+=(z0+z1)/2
    if axis=='Y':
        for v in bm.verts: v.co.y,v.co.z=-v.co.z,v.co.y
    for v in bm.verts: v.co.x+=x; v.co.y+=y
    return finish(newob(name,bm),m,bev)
def lathe(name,m,prof,seg=12,cz=0,x=0,y=0,bev=0):
    bm=bmesh.new(); rings=[]
    for (r,z) in prof:
        rings.append([bm.verts.new((x+r*math.cos(2*math.pi*i/seg),y+r*math.sin(2*math.pi*i/seg),cz+z)) for i in range(seg)])
    for a,bb in zip(rings,rings[1:]):
        for i in range(seg): bm.faces.new([a[i],a[(i+1)%seg],bb[(i+1)%seg],bb[i]])
    bm.faces.new(list(reversed(rings[0]))); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return finish(newob(name,bm),m,bev)
def torus(name,m,R,r,center,rot,seg=16,mseg=6):
    bm=bmesh.new(); rings=[]
    for i in range(seg):
        a=2*math.pi*i/seg; c=Vector((R*math.cos(a),0,R*math.sin(a)))
        rings.append([bm.verts.new(c+Vector((math.cos(a),0,math.sin(a)))*r*math.cos(2*math.pi*j/mseg)+Vector((0,1,0))*r*math.sin(2*math.pi*j/mseg)) for j in range(mseg)])
    for i in range(seg):
        A=rings[i];B=rings[(i+1)%seg]
        for j in range(mseg): bm.faces.new([A[j],A[(j+1)%mseg],B[(j+1)%mseg],B[j]])
    M=Matrix.Translation(center)@rot
    for v in bm.verts: v.co=M@v.co
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return finish(newob(name,bm),m,0)
def dashes(name,segs,z0,z1,dash=0.11,gap=0.07,t=0.012):
    """segs: list of ((x0,y0),(x1,y1),(nx,ny)) lines on a surface; small proud emissive dashes"""
    bm=bmesh.new()
    for (a,bb,n) in segs:
        a=Vector((a[0],a[1],0)); bb=Vector((bb[0],bb[1],0)); L=(bb-a).length; dvec=(bb-a).normalized(); nv=Vector((n[0],n[1],0))
        s=0.04
        while s+dash<=L-0.03:
            p0=a+dvec*s; p1=a+dvec*(s+dash)
            q=[p0-nv*0.005,p1-nv*0.005,p1+nv*t,p0+nv*t]
            vs=[bm.verts.new((p.x,p.y,z0)) for p in q]+[bm.verts.new((p.x,p.y,z1)) for p in q]
            bmesh.ops.convex_hull(bm,input=vs)
            s+=dash+gap
    return finish(newob(name,bm),'rune',0)
def ring_segs(x0,x1,y0,y1,front=True,back=True,sides=True):
    s=[]
    if front: s.append(((x0,y0),(x1,y0),(0,-1)))
    if back: s.append(((x1,y1),(x0,y1),(0,1)))
    if sides: s+= [((x1,y0),(x1,y1),(1,0)),((x0,y1),(x0,y0),(-1,0))]
    return s

# ---------- R6 dummy parts (exact) ----------
L=open(OBJ).read().splitlines(); V=[]; G={}; g=None
for l in L:
    if l.startswith('g '): g=l[2:].strip(); G[g]=[]
    elif l.startswith('v '): x,y,z=map(float,l.split()[1:4]); V.append((-(x+4.8),z-3.35,y-3.0))
    elif l.startswith('f '): G[g].append([int(t.split('/')[0])-1 for t in l.split()[1:]])
def dummy_part(gname,name):
    fs=G[gname]; idx=sorted({i for f in fs for i in f}); rm={o:n for n,o in enumerate(idx)}
    me=bpy.data.meshes.new(name); me.from_pydata([V[i] for i in idx],[],[[rm[i] for i in f] for f in fs]); me.update()
    ob=bpy.data.objects.new(name,me); sc.collection.objects.link(ob); return ob
names={'Dummy1':'Head','Dummy6':'Torso','Dummy2':'Right Arm','Dummy3':'Left Arm','Dummy4':'Right Leg','Dummy5':'Left Leg','Humanoidrootpart1':'HumanoidRootPart'}
report={}
for gname,n in names.items():
    ob=dummy_part(gname,'DUMMY_'+n); bb=[ob.matrix_world@Vector(c) for c in ob.bound_box]
    mn=[min(c[i] for c in bb) for i in range(3)]; mxx=[max(c[i] for c in bb) for i in range(3)]
    report[n]={'size_xyz':[round(mxx[i]-mn[i],3) for i in range(3)],'center':[round((mxx[i]+mn[i])/2,3) for i in range(3)]}
json.dump(report,open(WD+'/dummy_parts.json','w'),indent=1)
dcol=bpy.data.collections.new('DUMMY'); sc.collection.children.link(dcol)
for ob in [o for o in sc.collection.objects if o.name.startswith('DUMMY_')]:
    sc.collection.objects.unlink(ob); dcol.objects.link(ob)
dcol.hide_render=True

PARTS={k:[] for k in ['Head','Torso','Left Arm','Right Arm','Left Leg','Right Leg','Hair','Beard','Neon_Head','Cowl','Cane','Neon_Cane','Halo','HaloGlass','HaloHands']}
def add(part,ob): PARTS[part].append(ob); return ob
# ---------- HEAD (exact dummy head mesh) ----------
h=dummy_part('Dummy1','head_base'); finish(h,'face',0); add('Head',h)
ez=1.64
add('Neon_Head',cyl('eye','neon',0.07,0,0.035,seg=12,x=0.22,y=-0.6,axis='Y'))
bpy.data.objects['eye'].location.z=ez+0.005
# ---------- HAIR (chunky white tufts, receding top, swept back) ----------
add('Hair',hull('hair_top','hair',[(0.6,-0.3,2.02),(0.58,-0.34,2.2),(0.36,-0.38,2.28),(0.0,-0.4,2.3),(0.64,0.7,1.9),(0.63,0.7,2.2),(0.42,0.64,2.34),(0.0,0.3,2.4),(0.6,0.2,2.3)],mirror=True))
for i,x in enumerate((-0.36,0.0,0.36)):
    add('Hair',hull(f'hair_strand{i}','hair',[(x-0.17,-0.38,2.22),(x+0.17,-0.38,2.22),(x-0.15,-0.34,2.36),(x+0.15,-0.34,2.36),(x-0.15,0.15,2.43),(x+0.15,0.15,2.43),(x-0.14,0.7,2.22),(x+0.14,0.7,2.22),(x,0.8,2.18)]))
for sgn in (-1,1):
    # big swept side tufts flaring out and back (3 spikes)
    add('Hair',hull(f'hair_side{sgn}','hair',[(sgn*0.56,-0.32,2.1),(sgn*0.74,-0.3,2.02),(sgn*0.56,0.68,2.12),(sgn*0.76,0.6,2.0),(sgn*0.56,-0.36,1.5),(sgn*0.74,-0.3,1.55),(sgn*0.56,0.66,1.35),(sgn*0.76,0.55,1.4)]))
    for j,(z,yb) in enumerate(((1.9,0.2),(1.56,0.25))):
        add('Hair',hull(f'hair_spk{sgn}{j}','hair',[(sgn*0.6,-0.2+yb*0.3,z+0.12),(sgn*0.6,-0.2+yb*0.3,z-0.14),(sgn*0.6,0.5,z+0.12),(sgn*0.6,0.5,z-0.14),(sgn*0.76,0.05+yb,z+0.08),(sgn*0.79,0.4,z-0.04),(sgn*0.77,0.7,z-0.12)]))
add('Hair',hull('hair_back','hair',[(0.62,0.56,2.24),(0.6,0.8,2.16),(0.62,0.56,1.4),(0.6,0.82,1.42),(0.3,0.86,1.8),(0.3,0.86,1.36),(0.0,0.84,1.3),(0.0,0.6,1.28)],mirror=True,bev=0.05))
# ---------- BEARD + MOUSTACHE ----------
add('Beard',hull('beard','beard',[(0.6,-0.42,1.46),(0.56,-0.66,1.43),(0.3,-0.7,1.4),(0.6,-0.5,1.0),(0.5,-0.84,1.02),(0.36,-0.8,0.6),(0.3,-0.56,0.62),(0.0,-0.82,0.22),(0.0,-0.6,0.28),(0.58,-0.2,1.3),(0.0,-0.72,1.4)],mirror=True,bev=0.035))
for sgn in (-1,1):
    add('Beard',hull(f'burn{sgn}','beard',[(sgn*0.56,-0.5,1.3),(sgn*0.7,-0.45,1.32),(sgn*0.56,-0.05,1.85),(sgn*0.72,-0.05,1.85),(sgn*0.56,-0.45,1.85),(sgn*0.7,-0.4,1.8),(sgn*0.56,0.0,1.35),(sgn*0.7,0.0,1.4)]))
    add('Beard',hull(f'lobe{sgn}','beard',[(sgn*0.5,-0.82,0.98),(sgn*0.62,-0.6,0.95),(sgn*0.42,-0.86,0.66),(sgn*0.5,-0.6,0.6),(sgn*0.26,-0.84,0.42),(sgn*0.3,-0.62,0.42),(sgn*0.6,-0.7,1.2)]))
    add('Beard',hull(f'stache{sgn}','stache',[(0.0,-0.7,1.52),(0.0,-0.78,1.47),(sgn*0.2,-0.76,1.5),(sgn*0.42,-0.74,1.34),(sgn*0.47,-0.7,1.26),(sgn*0.4,-0.66,1.38),(0.0,-0.68,1.42),(sgn*0.2,-0.8,1.42)],bev=0.025))
# ---------- TORSO (exact 2x2x1 block) + costume layers ----------
add('Torso',box('torso','navy',-1,1,-0.5,0.5,-1,1,0.04))
add('Torso',box('tabard','ivory',-0.32,0.32,-0.54,-0.45,-1.0,0.98,0.02))
for sgn in (-1,1): add('Torso',box(f'tabedge{sgn}','gold',sgn*0.32-0.05,sgn*0.32+0.05,-0.565,-0.45,-1.0,0.98,0.02))
add('Torso',box('belt','leather',-1.04,1.04,-0.56,0.54,-0.66,-0.44,0.025))
add('Torso',box('belt_t','gold',-1.05,1.05,-0.575,0.555,-0.47,-0.42,0.012)); add('Torso',box('belt_b','gold',-1.05,1.05,-0.575,0.555,-0.68,-0.63,0.012))
add('Torso',box('buckle','gold',-0.17,0.17,-0.64,-0.5,-0.72,-0.38,0.03))
add('Torso',box('buckle_gem','rune',-0.07,0.07,-0.665,-0.6,-0.62,-0.48,0.015))
add('Torso',box('torso_hem_back','gold',-1.03,1.03,0.44,0.53,-1.0,-0.88,0.012))
# ---------- COWL (navy collar ring, rises toward the back) ----------
add('Cowl',hull('cowl_back','navy',[(0.86,0.6,0.92),(0.86,0.9,0.92),(0.84,0.6,1.42),(0.84,0.86,1.5),(0.6,0.62,1.5)],mirror=True,bev=0.05))
for sgn in (-1,1):
    add('Cowl',hull(f'cowl_side{sgn}','navy',[(sgn*0.61,-0.5,0.92),(sgn*0.86,-0.52,0.92),(sgn*0.61,-0.5,1.1),(sgn*0.84,-0.5,1.06),(sgn*0.61,0.9,0.92),(sgn*0.86,0.9,0.92),(sgn*0.61,0.8,1.42),(sgn*0.84,0.8,1.38)],bev=0.05))
add('Cowl',box('cowl_rim_b','gold',-0.85,0.85,0.6,0.92,1.46,1.53,0.015))
add('Cowl',dashes('cowl_runes',[((-0.72,0.92),(0.72,0.92),(0,1))],1.28,1.36))
# ---------- ARMS: exact 1x2x1 blocks (skin hands) + navy sleeve layer + gold cuff ----------
for side,x in (('Right Arm',-1.5),('Left Arm',1.5)):
    s='R' if x<0 else 'L'
    add(side,box(f'arm{s}','skin',x-0.5,x+0.5,-0.5,0.5,-1,1,0.04))
    add(side,box(f'sleeve{s}','navy',x-0.53,x+0.53,-0.53,0.53,-0.42,1.02,0.04))
    add(side,box(f'cuff{s}','gold',x-0.58,x+0.58,-0.58,0.58,-0.55,-0.36,0.03))
    add(side,dashes(f'cuffrune{s}',ring_segs(x-0.58,x+0.58,-0.58,0.58),-0.48,-0.43))
    # sleeve ivory inner stripe (front) for read
    add(side,box(f'sleevestripe{s}','ivory',x-0.13,x+0.13,-0.56,-0.5,-0.36,0.95,0.015))
# ---------- LEGS: exact 1x2x1 blocks + boots + per-leg robe skirt ----------
for side,x in (('Right Leg',-0.5),('Left Leg',0.5)):
    s='R' if x<0 else 'L'; sgn=-1 if x<0 else 1
    add(side,box(f'leg{s}','navy_dark',x-0.5,x+0.5,-0.5,0.5,-3,-1,0.04))
    add(side,box(f'boot{s}','boot',x-0.53,x+0.53,-0.6,0.53,-3,-2.45,0.04))
    add(side,box(f'bootcuff{s}','leather',x-0.55,x+0.55,-0.58,0.55,-2.52,-2.38,0.025))
    xi=0.0; xo=x+sgn*0.53
    x0,x1=(xo,xi) if sgn<0 else (xi,xo)
    add(side,box(f'skirt{s}','navy',x0,x1,-0.56,0.56,-2.3,-0.98,0.035,taper=(x,0,1.06)))
    px0,px1=(-0.31,0.0) if sgn<0 else (0.0,0.31)
    add(side,box(f'skirtpanel{s}','ivory',px0,px1,-0.62,-0.5,-2.24,-0.98,0.015))
    ex=sgn*0.31
    add(side,box(f'skirtedge{s}','gold',ex-0.05,ex+0.05,-0.635,-0.5,-2.24,-0.98,0.015))
    hx0,hx1=(x0-0.04,x1) if sgn<0 else (x0,x1+0.04)
    add(side,box(f'hem{s}','gold',hx0,hx1,-0.64,0.64,-2.38,-2.18,0.02))
    segs=[((hx0,-0.64),(hx1,-0.64),(0,-1)),((hx1,0.64),(hx0,0.64),(0,1))]
    segs.append(((hx1,-0.64),(hx1,0.64),(1,0)) if sgn>0 else ((hx0,0.64),(hx0,-0.64),(-1,0)))
    add(side,dashes(f'hemrune{s}',segs,-2.3,-2.26))
# ---------- STAFF (right hand) built in arm-local rest frame, posed later ----------
SX,SY=-1.5,0.0
add('Cane',cyl('shaft','wood',0.085,-2.6,1.0,seg=8,x=SX,y=SY,bev=0.0))
for (z0,z1) in ((-2.64,-2.48),(-1.12,-1.04),(-0.52,-0.44),(0.82,1.0)):
    add('Cane',cyl(f'band{z0}','gold',0.115,z0,z1,seg=8,x=SX,y=SY))
add('Cane',lathe('cup','gold',[(0.1,0.95),(0.16,1.05),(0.24,1.15),(0.2,1.21)],seg=10,x=SX,y=SY))
OZ=1.55
add('Cane',torus('cage1','gold',0.4,0.045,Vector((SX,SY,OZ)),Matrix.Identity(4),seg=16,mseg=6))
add('Cane',torus('cage2','gold',0.4,0.045,Vector((SX,SY,OZ)),Matrix.Rotation(math.radians(90),4,'Z'),seg=16,mseg=6))
add('Cane',lathe('finial','gold',[(0.09,1.93),(0.07,2.03),(0.0,2.17)],seg=8,x=SX,y=SY))
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=0.27,location=(SX,SY,OZ)); o=bpy.context.object; o.name='orb'; finish(o,'neon',0); add('Neon_Cane',o)
# ---------- HOURGLASS (back) ----------
HY,HZ=1.12,0.22; H=0.66
add('Halo',cyl('hg_top','gold',0.42,HZ+H-0.1,HZ+H,seg=8,x=0,y=HY,bev=0.02))
add('Halo',cyl('hg_bot','gold',0.42,HZ-H,HZ-H+0.1,seg=8,x=0,y=HY,bev=0.02))
add('Halo',cyl('hg_topk','gold',0.12,HZ+H,HZ+H+0.1,seg=8,x=0,y=HY,r1=0.04))
add('Halo',cyl('hg_botk','gold',0.04,HZ-H-0.1,HZ-H,seg=8,x=0,y=HY,r1=0.12))
for i in range(4):
    a=math.radians(45+90*i); add('Halo',cyl(f'hg_post{i}','gold',0.035,HZ-H+0.08,HZ+H-0.08,seg=6,x=0.34*math.cos(a),y=HY+0.34*math.sin(a)))
    add('Halo',cyl(f'hg_knob{i}','gold',0.055,HZ-0.04,HZ+0.04,seg=6,x=0.34*math.cos(a),y=HY+0.34*math.sin(a)))
add('HaloGlass',lathe('hg_glass','glass',[(0.27,-0.56),(0.28,-0.4),(0.18,-0.18),(0.045,0.0),(0.18,0.18),(0.28,0.4),(0.27,0.56)],seg=12,cz=HZ,x=0,y=HY))
add('HaloHands',lathe('hg_sand_b','sand',[(0.24,-0.54),(0.25,-0.42),(0.12,-0.3),(0.0,-0.22)],seg=12,cz=HZ,x=0,y=HY))
add('HaloHands',lathe('hg_sand_t','sand',[(0.0,0.03),(0.14,0.2),(0.2,0.3),(0.0,0.33)],seg=12,cz=HZ,x=0,y=HY))
add('HaloHands',cyl('hg_stream','sand',0.018,HZ-0.24,HZ+0.05,seg=6,x=0,y=HY))

# ---------- apply modifiers, join per part ----------
dg=bpy.context.evaluated_depsgraph_get()
out={}
for part,obs in PARTS.items():
    for o in obs:
        bpy.context.view_layer.objects.active=o
        for md in list(o.modifiers): bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]; bpy.ops.object.join()
    j=bpy.context.object; j.name=part; j.data.name=part
    tris=sum(len(p.vertices)-2 for p in j.data.polygons); out[part]=tris
json.dump(out,open(WD+'/tris.json','w'),indent=1)
# pivots (R6): shoulders/hips/neck
piv={'Head':(0,0,1),'Right Arm':(-1.5,0,0.5),'Left Arm':(1.5,0,0.5),'Right Leg':(-0.5,0,-1),'Left Leg':(0.5,0,-1),'Torso':(0,0,0)}
for k,p in piv.items():
    e=bpy.data.objects.new('J_'+k,None); e.location=p; sc.collection.objects.link(e); bpy.context.view_layer.update()
    o=bpy.data.objects[k]; o.parent=e; o.matrix_parent_inverse=e.matrix_world.inverted()
for acc,par in (('Hair','Head'),('Beard','Head'),('Neon_Head','Head'),('Cowl','Torso'),('Halo','Torso'),('HaloGlass','Torso'),('HaloHands','Torso'),('Cane','Right Arm'),('Neon_Cane','Right Arm')):
    o=bpy.data.objects[acc]; p=bpy.data.objects[par]; o.parent=p; o.matrix_parent_inverse=p.matrix_world.inverted()
for k in ['Head','Right Arm','Left Arm','Right Leg','Left Leg']: bpy.data.objects['J_'+k].parent=bpy.data.objects['J_Torso']
bpy.ops.wm.save_as_mainfile(filepath=WD+'/stage.blend')
print('TRIS',json.dumps(out)); print('DUMMY',json.dumps(report))
