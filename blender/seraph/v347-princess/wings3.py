
import bpy,bmesh,sys,os,math,json,numpy as np,mathutils
a=sys.argv[sys.argv.index("--")+1:]
out=a[0]; P=json.loads(a[1]) if len(a)>1 else {}
px,py,pz=P['pivot']; SC=P.get('scale',1.0)
bpy.ops.wm.read_factory_settings(use_empty=True)
def bez(p0,p1,p2,p3,t):
    t=np.asarray(t)[...,None]; return (1-t)**3*p0+3*(1-t)**2*t*p1+3*(1-t)*t*t*p2+t**3*p3
LE=[np.array(p) for p in [(0.05,0.0),(0.75,0.55),(1.25,1.95),(2.05,2.05)]]
HAND=[np.array(p) for p in [(2.0,2.0),(2.25,1.85),(2.5,1.65),(2.75,1.40)]]
def le(t):
    t=float(t)
    return bez(*LE,min(1,t/0.7)) if t<0.7 else bez(*HAND,(t-0.7)/0.3)
def depth(x): return -0.40*(x/4.3)**2
V=[];F=[];UV=[]
RNG=np.random.default_rng(7)
ROWS=[0,0.30,0.58,0.80,0.94,1.0]
def feather(base,ang,L,Wd,ly,th=0.09,u0=0.0,bendk=0.10):
    ang=math.radians(ang+RNG.uniform(-2,2)); L*=RNG.uniform(0.96,1.04)
    d=np.array([math.cos(ang),math.sin(ang)]); s=np.array([-d[1],d[0]])
    NR=6; rings=[]
    for v in ROWS:
        c=base+d*L*v
        if v<0.6: w=Wd*0.5*(0.5+0.5*math.sin(math.pi*v/1.2))
        else: w=Wd*0.5*max(0.0,math.sqrt(max(0,1-((v-0.6)/0.4)**2)))
        t=th*(0.6+0.4*min(1,v/0.3))*(w/(Wd*0.5)+0.15)/1.15
        X,Z=c[0],c[1]; Yc=ly+depth(X)-bendk*math.sin(math.pi*v)*0.5
        ring=[]
        for r in range(NR):
            a_=2*math.pi*r/NR
            off=s*w*math.cos(a_)
            ring.append(len(V)); V.append((X+off[0],Yc+t*math.sin(a_),Z+off[1])); UV.append((u0+0.25*(0.5+0.5*math.cos(a_)),v))
        rings.append(ring)
    for i in range(len(ROWS)-1):
        for r in range(NR):
            r2=(r+1)%NR; F.append([rings[i][r],rings[i][r2],rings[i+1][r2],rings[i+1][r]])
    F.append(rings[0][::-1])
nP=8
for i in range(nP):
    f=i/(nP-1); b=le(0.70+0.30*f)+np.array([0,-0.08]); feather(b,-78+50*f,2.35+0.3*f,0.62,0.02+0.010*(nP-i),u0=0.0)
nS=8
for i in range(nS):
    f=i/(nS-1); b=le(0.12+0.56*f)+np.array([0,-0.12]); feather(b,-100+24*f,1.55+1.0*f**0.9,0.66,0.06+0.010*i,u0=0.0)
nG=10
for i in range(nG):
    f=i/(nG-1); t=0.10+0.88*f; b=le(t)+np.array([0,-0.04])
    ang=(-100+22*(t-0.1)/0.6) if t<0.7 else (-74+52*(t-0.7)/0.3)
    feather(b,ang,1.15-0.15*f,0.56,-0.07+0.006*i,th=0.10,u0=0.25)
nM=9
for i in range(nM):
    f=i/(nM-1); t=0.07+0.86*f; b=le(t)+np.array([0,0.03])
    ang=(-96+18*(t-0.07)/0.63) if t<0.7 else (-76+44*(t-0.7)/0.3)
    feather(b,ang,0.72-0.12*f,0.46,-0.15+0.006*i,th=0.10,u0=0.5)
NT=12; NS=6; ring=[]
for k in range(NT+1):
    t=k/NT; c=le(t); c2=le(min(1,t+0.01)); c1=le(max(0,t-0.01)); tg=c2-c1; tg/=np.linalg.norm(tg)+1e-9
    nrm=np.array([-tg[1],tg[0]]); r=0.19*(1-t)+0.06*t; rr=[]
    for m in range(NS):
        ph=2*math.pi*m/NS; off2=nrm*math.cos(ph)*r*0.8
        rr.append(len(V)); V.append((c[0]+off2[0],-0.10+depth(c[0])+math.sin(ph)*r,c[1]+off2[1]-0.03)); UV.append((0.8,0.5))
    ring.append(rr)
for k in range(NT):
    for m in range(NS): F.append([ring[k][m],ring[k][(m+1)%NS],ring[k+1][(m+1)%NS],ring[k+1][m]])
F.append(list(reversed(ring[0]))); F.append(ring[NT])
mat=bpy.data.materials.new('WingMtl'); mat.use_nodes=True; nt=mat.node_tree; b=nt.nodes['Principled BSDF']
tx=nt.nodes.new('ShaderNodeTexImage'); tx.image=bpy.data.images.load(P['tex']); nt.links.new(tx.outputs[0],b.inputs['Base Color'])
for nm,mi in (('WingR',False),('WingL',True)):
    me=bpy.data.meshes.new(nm)
    vv=[((-x if mi else x)*SC+(-px if mi else px), y*SC+py, z*SC+pz) for (x,y,z) in V]
    ff=[list(reversed(f)) if mi else f for f in F]
    me.from_pydata(vv,[],ff); me.update(); uvl=me.uv_layers.new(name='UVMap')
    for poly in me.polygons:
        for li in poly.loop_indices: uvl.data[li].uv=UV[me.loops[li].vertex_index]
    ob=bpy.data.objects.new(nm,me); bpy.context.scene.collection.objects.link(ob)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bmesh.ops.triangulate(bm,faces=bm.faces[:]); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth=True
    me.materials.append(mat)
    co=np.array([v.co[:] for v in me.vertices]); print('WING',nm,'tris',len(me.polygons),co.min(0).round(2),co.max(0).round(2))
bpy.ops.wm.save_as_mainfile(filepath=out); print('WINGS_OK')
