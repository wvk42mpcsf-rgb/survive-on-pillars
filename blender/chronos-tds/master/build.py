
import bpy, bmesh, math, json, sys
from mathutils import Vector, Matrix
M="/home/user/tab/files/game/chronos-tds/master"
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
sc=bpy.context.scene
def lin(c): c=c/255; return c/12.92 if c<=0.04045 else ((c+0.055)/1.055)**2.4
MATS={}
def mat(n,hx):
    h=hx.lstrip('#'); col=[lin(int(h[i:i+2],16)) for i in (0,2,4)]+[1]
    m=bpy.data.materials.new(n); m.use_nodes=True; m.diffuse_color=col
    b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=col; b.inputs['Roughness'].default_value=0.45
    MATS[n]=m; return m
mat('navy','#1B263B'); mat('ivory','#F8F9FA'); mat('gold','#D4AF37'); mat('gold_dk','#B08A28'); mat('bronze','#5A3E10')
mat('white','#FFFFFF'); mat('skin','#F2C8A4'); mat('boot','#0F1522'); mat('ebony','#2A1C14'); mat('brass','#C29A3A'); mat('cyan','#00F0FF')
COLS={}
def comp(name):
    if name not in COLS:
        c=bpy.data.collections.new(name); sc.collection.children.link(c); COLS[name]=c
    return COLS[name]
OBJ=[]
def finish(bm,name,m,c,bevel=0.04,seg=2,angle=32):
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth=True
    ob=bpy.data.objects.new(name,me); comp(c).objects.link(ob); me.materials.append(MATS[m])
    dims=[max(v.co[i] for v in me.vertices)-min(v.co[i] for v in me.vertices) for i in range(3)]
    if min(dims)<0.2 and seg>1: seg=1
    if bevel>0:
        md=ob.modifiers.new('Bevel','BEVEL'); md.width=bevel; md.segments=seg; md.limit_method='ANGLE'
        md.angle_limit=math.radians(angle); md.harden_normals=True; md.use_clamp_overlap=True
    OBJ.append(ob); return ob
def hullbm(pts):
    bm=bmesh.new(); vs=[bm.verts.new(p) for p in pts]
    r=bmesh.ops.convex_hull(bm,input=vs)
    for g in r.get('geom_interior',[])+r.get('geom_unused',[]):
        if isinstance(g,bmesh.types.BMVert) and g.is_valid: bm.verts.remove(g)
    bmesh.ops.dissolve_limit(bm,angle_limit=math.radians(1),verts=bm.verts,edges=bm.edges)
    return bm
def hull(name,m,c,pts,**k): return finish(hullbm(pts),name,m,c,**k)
def box(name,m,c,lo,hi,rot=None,**k):
    x0,y0,z0=lo; x1,y1,z1=hi
    pts=[(x,y,z) for x in (x0,x1) for y in (y0,y1) for z in (z0,z1)]
    if rot:
        ctr=Vector(((x0+x1)/2,(y0+y1)/2,(z0+z1)/2)); R=rot
        pts=[tuple(ctr+R@(Vector(p)-ctr)) for p in pts]
    return hull(name,m,c,pts,**k)
def tbox(name,m,c,top,bot,**k):  # tapered box: top=(x0,x1,y0,y1,z) bot=...
    pts=[]
    for (x0,x1,y0,y1,z) in (top,bot):
        pts+= [(x,y,z) for x in (x0,x1) for y in (y0,y1)]
    return hull(name,m,c,pts,**k)
def prismXZ(name,m,c,poly,y0,y1,**k):
    return hull(name,m,c,[(x,y,z) for (x,z) in poly for y in (y0,y1)],**k)
def stripXZ(name,m,c,a,b,w,y0,y1,**k):
    ax,az=a; bx,bz=b; dx,dz=bx-ax,bz-az; L=math.hypot(dx,dz); nx,nz=-dz/L*w/2,dx/L*w/2
    return prismXZ(name,m,c,[(ax+nx,az+nz),(bx+nx,bz+nz),(bx-nx,bz-nz),(ax-nx,az-nz)],y0,y1,**k)
def arch(name,m,c,axis,ctr,rin,rout,a0,a1,l0,l1,n=24,**k):
    """curved plate: axis 'X' (angle from +Z toward -Y), 'Z' (angle from +Y toward +X), 'Y' (angle from +Z toward +X); l0..l1 along axis"""
    bm=bmesh.new(); rings=[]
    full = abs((a1-a0)-360)<1e-6
    N=n if not full else n
    cnt = N if full else N+1
    for i in range(cnt):
        a=math.radians(a0+(a1-a0)*i/N); q=[]
        for r in (rin,rout):
            for l in (l0,l1):
                if axis=='X': p=(l, ctr[1]-r*math.sin(a), ctr[2]+r*math.cos(a))
                elif axis=='Z': p=(ctr[0]+r*math.sin(a), ctr[1]+r*math.cos(a), l)
                else: p=(ctr[0]+r*math.sin(a), l, ctr[2]+r*math.cos(a))
                q.append(bm.verts.new(p))
        rings.append(q)  # order: (rin,l0),(rin,l1),(rout,l0),(rout,l1)
    quad=[0,1,3,2]
    segs = range(cnt) if full else range(cnt-1)
    for i in segs:
        A=rings[i]; B=rings[(i+1)%cnt]
        for s in range(4):
            u,v=quad[s],quad[(s+1)%4]
            bm.faces.new((A[u],A[v],B[v],B[u]))
    if not full:
        bm.faces.new([rings[0][j] for j in quad]); bm.faces.new([rings[-1][j] for j in quad[::-1]])
    return finish(bm,name,m,c,**k)
def cyl(name,m,c,r,z0,z1,x=0,y=0,n=16,axis='Z',r2=None,**k):
    bm=bmesh.new(); r2=r if r2 is None else r2; A=[];B=[]
    for i in range(n):
        a=2*math.pi*i/n
        if axis=='Z': A.append(bm.verts.new((x+r*math.cos(a),y+r*math.sin(a),z0))); B.append(bm.verts.new((x+r2*math.cos(a),y+r2*math.sin(a),z1)))
        else: A.append(bm.verts.new((x+r*math.cos(a),z0,y+r*math.sin(a)))); B.append(bm.verts.new((x+r2*math.cos(a),z1,y+r2*math.sin(a))))
    for i in range(n):
        j=(i+1)%n; bm.faces.new((A[i],A[j],B[j],B[i]))
    bm.faces.new(A[::-1]); bm.faces.new(B)
    return finish(bm,name,m,c,**k)
def gear(name,m,c,ctr,rin,rroot,rtip,teeth,y0,y1,**k):
    bm=bmesh.new(); prof=[]
    for i in range(teeth*4):
        a=2*math.pi*(i+0.5)/(teeth*4); r=rtip if (i%4) in (1,2) else rroot; prof.append((a,r))
    def v(a,r,y): return bm.verts.new((ctr[0]+r*math.sin(a), y, ctr[2]+r*math.cos(a)))
    O0=[v(a,r,y0) for a,r in prof]; O1=[v(a,r,y1) for a,r in prof]
    I0=[v(a,rin,y0) for a,r in prof]; I1=[v(a,rin,y1) for a,r in prof]
    n=len(prof)
    for i in range(n):
        j=(i+1)%n
        bm.faces.new((O0[i],O0[j],O1[j],O1[i])); bm.faces.new((I1[i],I1[j],I0[j],I0[i]))
        bm.faces.new((O1[i],O1[j],I1[j],I1[i])); bm.faces.new((I0[i],I0[j],O0[j],O0[i]))
    return finish(bm,name,m,c,**k)
def loft(name,m,c,ctrl,w0,h0,center=(0,0,1.45),samples=3,tipw=0.03,**k):
    # catmull-rom through ctrl
    P=[Vector(p) for p in ctrl]; P=[P[0]+(P[0]-P[1])]+P+[P[-1]+(P[-1]-P[-2])]
    pts=[]
    for s in range(1,len(P)-2):
        for t in [i/samples for i in range(samples)]+([1.0] if s==len(P)-3 else []):
            p0,p1,p2,p3=P[s-1],P[s],P[s+1],P[s+2]
            pts.append(0.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t**3))
    n=len(pts); C=Vector(center); bm=bmesh.new(); rings=[]
    for i,p in enumerate(pts):
        t=i/(n-1)
        tan=(pts[min(i+1,n-1)]-pts[max(i-1,0)]).normalized()
        up=(p-C); up=(up-tan*up.dot(tan)).normalized(); side=tan.cross(up).normalized()
        w=max(tipw, w0*(1-t)**0.75); h=max(tipw*0.7, h0*min(1.0,0.3+t*3.0)*(1-0.8*t))
        if i==0: w*=0.92
        q=[p+side*(w/2)+up*(-0.03), p-side*(w/2)+up*(-0.03), p-side*(w*0.3)+up*h, p+side*(w*0.3)+up*h]
        rings.append([bm.verts.new(tuple(v)) for v in q])
    for i in range(n-1):
        A,B=rings[i],rings[i+1]
        for s in range(4):
            j=(s+1)%4; bm.faces.new((A[s],A[j],B[j],B[s]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    return finish(bm,name,m,c,**k)

# ============ 1. BASE R6 RIG ============
C1='C1_BaseRig'
torso=box('Torso','navy',C1,(-1,-0.5,-1),(1,0.5,1),bevel=0.05)
head=box('Head','skin',C1,(-0.6,-0.6,0.9),(0.6,0.6,2.1),bevel=0.2,seg=3,angle=30)
arms={}
for side,sx in (('Left',1),('Right',-1)):
    x0,x1=sorted((sx*1.0,sx*2.0))
    a=box(side+' Arm','ivory',C1,(x0,-0.5,-0.42),(x1,0.5,1.0),bevel=0.05); arms[side]=a
    box(side+'Cuff','gold',C1,((x0-0.05) if sx<0 else 1.004,-0.55,-0.6),((x1+0.05) if sx>0 else -1.004,0.55,-0.36),bevel=0.035)
    box(side+'Hand','skin',C1,(x0+0.05,-0.45,-1.0),(x1-0.05,0.45,-0.55),bevel=0.06)
legs={}
for side,sx in (('Left',1),('Right',-1)):
    x0,x1=sorted((sx*0.004,sx*1.0))
    legs[side]=box(side+' Leg','navy',C1,(x0,-0.5,-3.0+0.62),(x1,0.5,-1.0),bevel=0.04)
    box(side+'Boot','boot',C1,(x0+0.0*sx,-0.53,-3.0),(x1,0.55,-2.36),bevel=0.05)
    box(side+'BootCuff','gold',C1,((x0-0.01) if sx<0 else x0,-0.56,-2.5),((x1+0.01) if sx>0 else x1,0.58,-2.4),bevel=0.025)
# face UV on head: front faces -> face texture, rest -> skin corner
me=head.data; uvl=me.uv_layers.new(name='UV')
for poly in me.polygons:
    for li in poly.loop_indices:
        v=me.vertices[me.loops[li].vertex_index].co
        if poly.normal.y<-0.35: uvl.data[li].uv=((v.x+0.6)/1.2,(v.z-0.9)/1.2)
        else: uvl.data[li].uv=(0.01,0.01)
hm=bpy.data.materials.new('head_face'); hm.use_nodes=True; nt=hm.node_tree
ti=nt.nodes.new('ShaderNodeTexImage'); ti.image=bpy.data.images.load(M+'/head_tex.png'); ti.interpolation='Cubic'
nt.links.new(ti.outputs[0],nt.nodes['Principled BSDF'].inputs['Base Color']); nt.nodes.active=ti
head.data.materials.clear(); head.data.materials.append(hm)

# ============ 2. ROBE & PAULDRONS ============
C2='C2_RobePauldrons'
Y0=-0.5
prismXZ('ChestPanel','ivory',C2,[(-0.6,0.985),(0.6,0.985),(0.27,0.25),(0.27,-0.56),(-0.27,-0.56),(-0.27,0.25)],-0.49,-0.56,bevel=0.015,seg=2)
for nm,a,b in (('TrimL',(0.62,0.99),(0.29,0.25)),('TrimR',(-0.62,0.99),(-0.29,0.25)),('TrimL2',(0.29,0.27),(0.29,-0.58)),('TrimR2',(-0.29,0.27),(-0.29,-0.58))):
    stripXZ(nm,'gold',C2,a,b,0.09,-0.49,-0.6,bevel=0.02,seg=2)
for nm,a,b in (('VcrossL',(0.36,0.99),(0.0,0.5)),('VcrossR',(-0.36,0.99),(0.0,0.5))):
    stripXZ(nm,'gold',C2,a,b,0.075,-0.52,-0.595,bevel=0.018,seg=2)
# back trim (vertical gold strip on coat back)
box('BackTrim','gold',C2,(-0.05,0.49,-0.55),(0.05,0.56,0.86),bevel=0.015,seg=2)
# belt + chronometer buckle
box('Belt','gold',C2,(-0.997,-0.585,-0.86),(0.997,0.585,-0.54),bevel=0.035)
box('Buckle','gold_dk',C2,(-0.27,-0.684,-0.92),(0.27,-0.57,-0.47),bevel=0.035)
cyl('BuckleFace','ivory',C2,0.17,-0.678,-0.712,x=0,y=-0.70,n=20,axis='Y',bevel=0.012,seg=2)
box('BuckleHandH','navy',C2,(-0.015,-0.728,-0.70),(0.015,-0.708,-0.57),bevel=0)
box('BuckleHandM','navy',C2,(0.0,-0.728,-0.715),(0.11,-0.708,-0.685),bevel=0)
cyl('BuckleGem','cyan',C2,0.03,-0.71,-0.735,x=0,y=-0.70,n=10,axis='Y',bevel=0)
# tabard (torso)
prismXZ('Tabard','ivory',C2,[(-0.27,-0.84),(0.27,-0.84),(0.27,-2.2),(0,-2.46),(-0.27,-2.2)],-0.692,-0.745,bevel=0.015,seg=2)
for nm,a,b in (('TabTrimL',(0.29,-0.84),(0.29,-2.22)),('TabTrimR',(-0.29,-0.84),(-0.29,-2.22)),('TabTrimBL',(0.31,-2.2),(-0.005,-2.5)),('TabTrimBR',(-0.31,-2.2),(0.005,-2.5))):
    stripXZ(nm,'gold',C2,a,b,0.08,-0.685,-0.77,bevel=0.018,seg=2)
box('TabHour','gold',C2,(-0.07,-0.785,-1.62),(0.07,-0.74,-1.42),bevel=0.015,seg=2)
# coat skirt panels per leg
skirts={}
for side,sx in (('Left',1),('Right',-1)):
    def X(a,b): return tuple(sorted((sx*a,sx*b)))
    xa=X(0.03,0.99); xb=X(0.03,1.10)
    skirts[side]=tbox(side+'Skirt','navy',C2,(xa[0],xa[1],-0.565,0.565,-0.87),(xb[0],xb[1],-0.645,0.645,-2.25),bevel=0.035)
    xc=X(0.02,1.13)
    box(side+'SkirtHem','gold',C2,(xc[0],-0.675,-2.37),(xc[1],0.675,-2.2),bevel=0.03)
# standing collar behind neck (U of plates)
box('CollarBack','navy',C2,(-0.96,0.82,0.98),(0.96,0.96,1.36),bevel=0.035)
for sx in (1,-1):
    x0,x1=sorted((sx*0.82,sx*0.96))
    box('CollarSide'+('L' if sx>0 else 'R'),'navy',C2,(x0,-0.15,0.98),(x1,0.96,1.32),bevel=0.035)
    box('CollarRimS'+('L' if sx>0 else 'R'),'gold',C2,(x0-0.01,-0.165,1.29),(x1+0.012,0.975,1.36),bevel=0.02,seg=2)
box('CollarRimB','gold',C2,(-0.972,0.81,1.33),(0.972,0.975,1.40),bevel=0.02,seg=2)
# pauldrons: arched plates around shoulder pivot axis (z=0.5) so arms swing clear
for side,sx in (('Left',1),('Right',-1)):
    l0,l1=sorted((sx*0.98,sx*2.14))
    arch(side+'Pauldron','gold',C2,'X',(0,0,0.5),0.725,0.93,-64,64,l0,l1,n=8,bevel=0.05)
    l0,l1=sorted((sx*1.1,sx*2.02))
    arch(side+'PauldronTop','gold_dk',C2,'X',(0,0,0.5),0.925,1.07,-44,44,l0,l1,n=6,bevel=0.04)
    pts=[]
    for i in range(11):
        a=math.radians(-72+144*i/10)
    l0,l1=sorted((sx*2.1,sx*2.22))
    arch(side+'PauldronCap','gold_dk',C2,'X',(0,0,0.5),0.6,1.0,-68,68,l0,l1,n=8,bevel=0.03)
    l0,l1=sorted((sx*2.125,sx*2.195))
    arch(side+'PauldronInset','gold',C2,'X',(0,0,0.5),0.04,0.62,-62,62,l0,l1,n=6,bevel=0)
# ============ 3. HAIR & BEARD ============
C3='C3_HairBeard'
hull('HairCap','white',C3,[(x,-0.64,1.9) for x in (-0.62,0.62)]+[(0,-0.66,1.96)]+[(x,y,2.24) for x in (-0.6,0.6) for y in (-0.52,0.52)]
     +[(x,0.0,1.62) for x in (-0.665,0.665)]+[(x,-0.42,1.78) for x in (-0.665,0.665)]+[(x,0.67,1.46) for x in (-0.58,0.58)]+[(x,0.69,1.9) for x in (-0.6,0.6)],bevel=0.06,seg=2,angle=25)
LOCK=[
 ('LockTopC',[(0,-0.64,1.94),(0,-0.45,2.27),(0,0.05,2.39),(0,0.52,2.16),(0,0.74,1.70)],0.58,0.26),
 ('LockTopR',[(-0.3,-0.64,1.92),(-0.36,-0.45,2.2),(-0.46,0.05,2.29),(-0.54,0.5,2.08),(-0.55,0.72,1.68)],0.5,0.22),
 ('LockTopL',[(0.3,-0.64,1.92),(0.36,-0.45,2.2),(0.46,0.05,2.29),(0.54,0.5,2.08),(0.55,0.72,1.68)],0.5,0.22),
 ('LockSideR',[(-0.6,-0.52,1.98),(-0.71,-0.18,1.96),(-0.75,0.3,1.8),(-0.66,0.7,1.58)],0.36,0.2),
 ('LockSideL',[(0.6,-0.52,1.98),(0.71,-0.18,1.96),(0.75,0.3,1.8),(0.66,0.7,1.58)],0.36,0.2),
 ('LockBackR',[(-0.22,0.3,2.34),(-0.27,0.62,2.06),(-0.3,0.72,1.78),(-0.26,0.7,1.5)],0.46,0.2),
 ('LockBackL',[(0.22,0.3,2.34),(0.27,0.62,2.06),(0.3,0.72,1.78),(0.26,0.7,1.5)],0.46,0.2),
]
for nm,ctrl,w,h in LOCK: loft(nm,'white',C3,ctrl,w,h,bevel=0.03,seg=2,angle=40)
hull('BeardJaw','white',C3,[(sx*(0.56 if z<1.1 and y>-0.2 else 0.62),y,z) for sx in (1,-1) for (y,z) in ((0.06,1.62),(-0.2,1.6),(-0.64,1.18),(-0.05,1.06),(-0.5,1.06))]
     +[(sx*0.33,-0.69,1.15) for sx in (1,-1)]+[(0,-0.70,1.11)]+[(sx*0.42,-0.72,1.03) for sx in (1,-1)],bevel=0.05,seg=2,angle=25)
hull('BeardChin','white',C3,[(sx*0.44,-0.68,1.15) for sx in (1,-1)]+[(0,-0.71,1.10)]+[(sx*0.46,-0.73,1.0) for sx in (1,-1)]
     +[(sx*0.3,-0.82,0.76) for sx in (1,-1)]+[(sx*0.3,-0.68,0.82) for sx in (1,-1)]+[(0,-0.9,0.42),(0,-0.75,0.44)],bevel=0.05,seg=2,angle=25)
for sx,nm in ((1,'MustacheL'),(-1,'MustacheR')):
    hull(nm,'white',C3,[(sx*0.015,-0.655,1.46),(sx*0.015,-0.745,1.44),(sx*0.015,-0.66,1.355),(sx*0.015,-0.73,1.365),
        (sx*0.25,-0.67,1.40),(sx*0.25,-0.735,1.385),(sx*0.25,-0.67,1.32),(sx*0.5,-0.665,1.19),(sx*0.49,-0.70,1.20)],bevel=0.025,seg=2,angle=25)

# ============ 4. CELESTIAL ============
C4='C4_Celestial'
HC=(0,0,1.72)
arch('HaloRing','gold',C4,'Y',HC,1.06,1.38,0,360,1.0,1.16,n=32,bevel=0.03,seg=1)
arch('HaloRimOut','gold_dk',C4,'Y',HC,1.36,1.47,0,360,1.03,1.13,n=32,bevel=0)
arch('HaloRimIn','gold_dk',C4,'Y',HC,0.99,1.08,0,360,1.03,1.13,n=32,bevel=0)
NUM=['XII','I','II','III','IIII','V','VI','VII','VIII','IX','X','XI']
NUM[4]='IV'
def glyphs(txt,ang,y0,y1,tag):
    R=1.22; H=0.19; sw=0.042; gw={'I':0.06,'V':0.13,'X':0.13}
    tot=sum(gw[ch] for ch in txt)+0.025*(len(txt)-1); u=-tot/2
    a=math.radians(ang); rad=Vector((math.sin(a),0,math.cos(a))); tg=Vector((math.cos(a),0,-math.sin(a)))
    if y0>1.05: tg=-tg  # back face reads correctly from behind
    bars=[]
    for ch in txt:
        wch=gw[ch]; cxu=u+wch/2
        if ch=='I': bars.append(((cxu,-H/2),(cxu,H/2)))
        elif ch=='V': bars+= [((cxu-wch/2,H/2),(cxu,-H/2)),((cxu+wch/2,H/2),(cxu,-H/2))]
        else: bars+= [((cxu-wch/2,H/2),(cxu+wch/2,-H/2)),((cxu+wch/2,H/2),(cxu-wch/2,-H/2))]
        u+=wch+0.025
    bm=bmesh.new()
    for (u0,v0),(u1,v1) in bars:
        p0=Vector(HC)+rad*(R+v0)+tg*u0; p1=Vector(HC)+rad*(R+v1)+tg*u1
        dvec=(p1-p0); L=dvec.length; dn=dvec.normalized(); nn=dn.cross(Vector((0,1,0))).normalized()*sw/2
        ext=dn*sw*0.3
        vs=[]
        for pp in (p0-ext,p1+ext):
            for s in (1,-1):
                for yy in (y0,y1): vs.append(bm.verts.new((pp.x+nn.x*s, yy, pp.z+nn.z*s)))
        r=bmesh.ops.convex_hull(bm,input=vs)
    return finish(bm,'Numeral_'+tag,'bronze',C4,bevel=0)
for i,t in enumerate(NUM):
    glyphs(t,i*30,0.965,1.005,t+'_f'); glyphs(t,i*30,1.155,1.195,t+'_b')
for i in range(12):
    a=math.radians(i*30+15); p=Vector(HC)+Vector((math.sin(a),0,math.cos(a)))*1.5
    R=Matrix.Rotation(-a,3,'Y')
    box('HaloNotch%d'%i,'gold',C4,(p.x-0.06,1.04,p.z-0.06),(p.x+0.06,1.12,p.z+0.06),rot=R,bevel=0)
gear('HaloGear','gold',C4,HC,0.16,0.46,0.58,10,1.16,1.28,bevel=0)
cyl('HaloHub','gold_dk',C4,0.17,1.13,1.31,x=0,y=1.45,n=16,axis='Y',bevel=0.02,seg=2)
for i in range(4):
    a=math.radians(45+90*i); R=Matrix.Rotation(-a,3,'Y')
    p0=Vector(HC)+Vector((math.sin(a),0,math.cos(a)))*0.5; p1=Vector(HC)+Vector((math.sin(a),0,math.cos(a)))*1.04
    mid=(p0+p1)/2; L=(p1-p0).length
    box('HaloSpoke%d'%i,'gold',C4,(mid.x-0.04,1.17,mid.z-L/2),(mid.x+0.04,1.24,mid.z+L/2),rot=R,bevel=0)
# staff (vertical, in front of the posed right fist)
SX,SY=-1.5,-1.203
cyl('StaffShaft','ebony',C4,0.075,-3.0,2.08,x=SX,y=SY,n=10,bevel=0)
for z0,z1 in ((-3.0,-2.88),(-1.75,-1.67),(0.55,0.63),(1.86,1.94)):
    cyl('StaffRing%.2f'%z0,'brass',C4,0.105,z0,z1,x=SX,y=SY,n=12,bevel=0)
cyl('StaffCollar','brass',C4,0.1,2.04,2.16,x=SX,y=SY,n=12,r2=0.16,bevel=0.02,seg=2)
cyl('StaffCup','brass',C4,0.17,2.16,2.24,x=SX,y=SY,n=16,bevel=0.02,seg=2)
OZ=2.52
arch('CageEquator','brass',C4,'Z',(SX,SY,0),0.3,0.37,0,360,OZ-0.04,OZ+0.04,n=16,bevel=0)
for i in range(4):
    a=math.radians(45+90*i); cx_,cy_=SX+0.32*math.cos(a),SY+0.32*math.sin(a)
    # prong: from cup to above orb, slight inward lean at top
    tx,ty=SX+0.12*math.cos(a),SY+0.12*math.sin(a)
    hull('CageProng%d'%i,'brass',C4,[(SX+0.18*math.cos(a)+dx,SY+0.18*math.sin(a)+dy,2.2) for dx,dy in ((0.03,0.03),(-0.03,-0.03),(0.03,-0.03),(-0.03,0.03))]
        +[(cx_+dx,cy_+dy,OZ) for dx,dy in ((0.035,0.035),(-0.035,-0.035),(0.035,-0.035),(-0.035,0.035))],bevel=0)
    hull('CageProngU%d'%i,'brass',C4,[(cx_+dx,cy_+dy,OZ) for dx,dy in ((0.035,0.035),(-0.035,-0.035),(0.035,-0.035),(-0.035,0.035))]
        +[(tx+dx,ty+dy,2.86) for dx,dy in ((0.03,0.03),(-0.03,-0.03),(0.03,-0.03),(-0.03,0.03))],bevel=0)
cyl('CageTop','brass',C4,0.15,2.84,2.92,x=SX,y=SY,n=12,r2=0.06,bevel=0.015,seg=2)
bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=12,v_segments=8,radius=0.25)
bmesh.ops.translate(bm,verts=bm.verts,vec=(SX,SY,OZ))
finish(bm,'ChronoOrb','cyan',C4,bevel=0)
# ============ 5. FACE DECAL ============
C5='C5_FaceDecal'
bm=bmesh.new(); vs=[bm.verts.new(p) for p in ((-0.6,-0.6025,0.9),(0.6,-0.6025,0.9),(0.6,-0.6025,2.1),(-0.6,-0.6025,2.1))]; f=bm.faces.new(vs)
uvl_=bm.loops.layers.uv.new('UV')
for l,uv in zip(f.loops,((0,0),(1,0),(1,1),(0,1))): l[uvl_].uv=uv
me=bpy.data.meshes.new('FaceDecal'); bm.to_mesh(me); bm.free()
fd=bpy.data.objects.new('FaceDecal',me); comp(C5).objects.link(fd)
dm=bpy.data.materials.new('face_decal'); dm.use_nodes=True; dm.blend_method='CLIP'; nt=dm.node_tree
ti=nt.nodes.new('ShaderNodeTexImage'); ti.image=bpy.data.images.load(M+'/face.png')
b=nt.nodes['Principled BSDF']; nt.links.new(ti.outputs[0],b.inputs['Base Color']); nt.links.new(ti.outputs[1],b.inputs['Alpha']); nt.nodes.active=ti
me.materials.append(dm); fd.hide_render=True

# ---- bigger stylised head like the live skins (Tank/Infinity ~1.7) ----
HS=1.3
Sm=Matrix.Translation((0,0,0.9))@Matrix.Scale(HS,4)@Matrix.Translation((0,0,-0.9))
for o in list(COLS[C3].objects)+list(COLS[C5].objects)+[head]: o.data.transform(Sm)
# ============ RIG: pivots + parenting ============
def set_origin(ob,piv):
    ob.data.transform(Matrix.Translation(-Vector(piv))); ob.location=piv
PIV={'Torso':(0,0,0),'Head':(0,0,1.0),'Left Arm':(1.5,0,0.5),'Right Arm':(-1.5,0,0.5),'Left Leg':(0.5,0,-1.0),'Right Leg':(-0.5,0,-1.0)}
parts={'Torso':torso,'Head':head,'Left Arm':arms['Left'],'Right Arm':arms['Right'],'Left Leg':legs['Left'],'Right Leg':legs['Right']}
for k,o in parts.items(): set_origin(o,PIV[k])
for k in ('Head','Left Arm','Right Arm','Left Leg','Right Leg'): parts[k].parent=torso
bpy.context.view_layer.update()
def owner(o):
    n=o.name
    if o.users_collection[0].name in (C3,C5) : return parts['Head']
    for side in ('Left','Right'):
        if n.startswith(side+'Cuff') or n.startswith(side+'Hand'): return parts[side+' Arm']
        if n.startswith(side+'Boot') or n.startswith(side+'Skirt'): return parts[side+' Leg']
    if n.startswith('Staff') or n.startswith('Cage') or n=='ChronoOrb': return parts['Right Arm']
    return torso
staff=[o for o in bpy.data.objects if o.name.startswith(('Staff','Cage')) or o.name=='ChronoOrb']
# pose right arm forward 40 deg (tool hold); children built in rest pose except staff (built in posed space)
rest_children=[o for o in bpy.data.objects if o.type=='MESH' and o not in parts.values() and o not in staff]
for o in rest_children:
    p=owner(o); mw=o.matrix_world.copy(); o.parent=p; o.matrix_parent_inverse=p.matrix_world.inverted()
parts['Right Arm'].rotation_euler.x=math.radians(-40)
bpy.context.view_layer.update()
for o in staff:
    p=parts['Right Arm']; o.parent=p; o.matrix_parent_inverse=p.matrix_world.inverted()
bpy.context.view_layer.update()
# ---- tri count + exports ----
dg=bpy.context.evaluated_depsgraph_get(); tris={}
for o in bpy.data.objects:
    if o.type!='MESH' or o.name=='FaceDecal': continue
    e=o.evaluated_get(dg); m_=e.to_mesh(); m_.calc_loop_triangles(); c=o.users_collection[0].name
    tris[c]=tris.get(c,0)+len(m_.loop_triangles); e.to_mesh_clear()
tris['total']=sum(tris.values()); print('TRIS',tris)
json.dump(tris,open(M+'/tris.json','w'),indent=1)
bpy.ops.wm.save_as_mainfile(filepath=M+'/chronos-master.blend')
import os; os.makedirs(M+'/obj',exist_ok=True)
for cname in COLS:
    bpy.ops.object.select_all(action='DESELECT')
    for o in COLS[cname].objects: o.select_set(True)
    bpy.ops.wm.obj_export(filepath=f"{M}/obj/{cname}.obj",export_selected_objects=True,apply_modifiers=True,export_materials=True,path_mode='COPY')
print('BUILD OK')
