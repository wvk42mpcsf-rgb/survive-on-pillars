
import bpy, bmesh, math, json, sys
from mathutils import Vector, Matrix
M="/home/user/tab/files/game/chronos-tds/master2"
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


def ringM(name,m,c,ctr,R,tw,td,Mrot,n=32,**k):
    """square-section torus in local XY plane, rotated by Mrot (3x3), centred at ctr"""
    bm=bmesh.new(); rings=[]
    for i in range(n):
        a=2*math.pi*i/n; rad=Vector((math.cos(a),math.sin(a),0)); q=[]
        for dr,dz in ((-tw/2,-td/2),(tw/2,-td/2),(tw/2,td/2),(-tw/2,td/2)):
            p=rad*(R+dr)+Vector((0,0,dz)); q.append(bm.verts.new(tuple(Vector(ctr)+Mrot@p)))
        rings.append(q)
    for i in range(n):
        A,B=rings[i],rings[(i+1)%n]
        for s in range(4):
            j=(s+1)%4; bm.faces.new((A[s],A[j],B[j],B[s]))
    return finish(bm,name,m,c,**k)
def helix(name,m,c,x,y,R,z0,z1,pitch,tw,td,per=20,**k):
    bm=bmesh.new(); turns=(z1-z0)/pitch; N=int(turns*per)+1; rings=[]
    for i in range(N+1):
        tt=i/N; a=2*math.pi*turns*tt; z=z0+(z1-z0)*tt
        rad=Vector((math.cos(a),math.sin(a),0)); q=[]
        for dr,dz in ((-tw/2,-td/2),(tw/2,-td/2),(tw/2,td/2),(-tw/2,td/2)):
            p=Vector((x,y,z))+rad*(R+dr)+Vector((0,0,dz)); q.append(bm.verts.new(tuple(p)))
        rings.append(q)
    for i in range(N):
        A,B=rings[i],rings[i+1]
        for s in range(4):
            j=(s+1)%4; bm.faces.new((A[s],A[j],B[j],B[s]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    return finish(bm,name,m,c,**k)
def glyph(txt,ang,ctr,R,H,sw,y0,y1,tag,m,c,back=False,face_axis='Y'):
    gw={'I':H*0.32,'V':H*0.68,'X':H*0.68}; gap=H*0.13
    tot=sum(gw[ch] for ch in txt)+gap*(len(txt)-1); u=-tot/2
    a=math.radians(ang); rad=Vector((math.sin(a),0,math.cos(a))); tg=Vector((math.cos(a),0,-math.sin(a)))
    if back: tg=-tg
    bars=[]
    for ch in txt:
        wch=gw[ch]; cxu=u+wch/2
        if ch=='I': bars.append(((cxu,-H/2),(cxu,H/2)))
        elif ch=='V': bars+= [((cxu-wch/2,H/2),(cxu,-H/2)),((cxu+wch/2,H/2),(cxu,-H/2))]
        else: bars+= [((cxu-wch/2,H/2),(cxu+wch/2,-H/2)),((cxu+wch/2,H/2),(cxu-wch/2,-H/2))]
        u+=wch+gap
    bm=bmesh.new()
    for (u0,v0),(u1,v1) in bars:
        p0=Vector(ctr)+rad*(R+v0)+tg*u0; p1=Vector(ctr)+rad*(R+v1)+tg*u1
        dn=(p1-p0).normalized(); nn=dn.cross(Vector((0,1,0))).normalized()*sw/2; ext=dn*sw*0.3
        vs=[]
        for pp in (p0-ext,p1+ext):
            for s in (1,-1):
                vs.append(bm.verts.new((pp.x+nn.x*s, y0, pp.z+nn.z*s)))
                vs.append(bm.verts.new((pp.x+nn.x*s*0.55, y1, pp.z+nn.z*s*0.55)))  # tapered = sharp raised
        bmesh.ops.convex_hull(bm,input=vs)
    return finish(bm,'Numeral_'+tag,m,c,bevel=0)
def loft2(name,m,c,ctrl,w0,h0,center=(0,0,1.45),samples=3,tipw=0.012,**k):
    P=[Vector(p) for p in ctrl]; P=[P[0]+(P[0]-P[1])]+P+[P[-1]+(P[-1]-P[-2])]
    pts=[]
    for s in range(1,len(P)-2):
        for tt in [i/samples for i in range(samples)]+([1.0] if s==len(P)-3 else []):
            p0,p1,p2,p3=P[s-1],P[s],P[s+1],P[s+2]
            pts.append(0.5*((2*p1)+(-p0+p2)*tt+(2*p0-5*p1+4*p2-p3)*tt*tt+(-p0+3*p1-3*p2+p3)*tt**3))
    n=len(pts); C=Vector(center); bm=bmesh.new(); rings=[]
    for i,p in enumerate(pts):
        tt=i/(n-1)
        tan=(pts[min(i+1,n-1)]-pts[max(i-1,0)]).normalized()
        up=(p-C); up=(up-tan*up.dot(tan)).normalized(); side=tan.cross(up).normalized()
        w=max(tipw, w0*(1-tt)**0.85); h=max(tipw, h0*min(1.0,0.45+tt*3.0)*(1-0.85*tt))
        q=[p+side*(w/2)+up*(h*0.15), p-up*0.05, p-side*(w/2)+up*(h*0.15), p+up*h]   # diamond: sharp ridge
        rings.append([bm.verts.new(tuple(v)) for v in q])
    for i in range(n-1):
        A,B=rings[i],rings[i+1]
        for s in range(4):
            j=(s+1)%4; bm.faces.new((A[s],A[j],B[j],B[s]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    return finish(bm,name,m,c,**k)

# ============ 2. ROBE & ARMOR (layered thick plates) ============
C2='C2_RobePauldrons'
# navy pectoral armor plates (layer 1 over the torso, 0.11 thick) + ab plates
for sx,nm in ((1,'L'),(-1,'R')):
    S=lambda pts:[(sx*x,z) for x,z in pts]
    prismXZ('PecPlate'+nm,'navy',C2,S([(0.04,0.975),(0.975,0.975),(0.975,0.16),(0.62,0.04),(0.04,0.08)]),-0.49,-0.60,bevel=0.035,seg=2)
    stripXZ('PecTrim'+nm,'gold',C2,(sx*0.30,0.07),(sx*0.62,0.035),0.075,-0.56,-0.645,bevel=0.02,seg=1)
    stripXZ('PecTrimB'+nm,'gold',C2,(sx*0.62,0.035),(sx*0.975,0.15),0.075,-0.56,-0.645,bevel=0.02,seg=1)
box('AbPlateU','navy',C2,(-0.93,-0.585,-0.18),(0.93,-0.49,0.0),bevel=0.03,seg=2)
box('AbPlateL','navy',C2,(-0.95,-0.585,-0.48),(0.95,-0.49,-0.22),bevel=0.03,seg=2)
# ivory V panel raised as its own thick plate (layer 2)
prismXZ('ChestPanel','ivory',C2,[(-0.6,0.985),(0.6,0.985),(0.27,0.25),(0.27,-0.52),(-0.27,-0.52),(-0.27,0.25)],-0.55,-0.68,bevel=0.03,seg=2)
# gold borders (layer 3)
for nm,a,b in (('TrimL',(0.63,0.99),(0.30,0.25)),('TrimR',(-0.63,0.99),(-0.30,0.25)),('TrimL2',(0.30,0.27),(0.30,-0.54)),('TrimR2',(-0.30,0.27),(-0.30,-0.54))):
    stripXZ(nm,'gold',C2,a,b,0.11,-0.6,-0.765,bevel=0.03,seg=2)
for nm,a,b in (('VcrossL',(0.35,0.93),(0.0,0.46)),('VcrossR',(-0.35,0.93),(0.0,0.46))):
    stripXZ(nm,'gold',C2,a,b,0.09,-0.64,-0.775,bevel=0.025,seg=1)
cyl('ChestGem','cyan',C2,0.07,-0.70,-0.8,x=0,y=0.42,n=12,axis='Y',bevel=0.012,seg=1)
cyl('ChestGemRim','gold',C2,0.11,-0.68,-0.765,x=0,y=0.42,n=16,axis='Y',bevel=0.02,seg=1)
# back armour
box('BackPlate','navy',C2,(-0.9,0.49,-0.46),(0.9,0.6,0.93),bevel=0.035,seg=2)
box('BackTrim','gold',C2,(-0.07,0.56,-0.5),(0.07,0.67,0.9),bevel=0.02,seg=1)
box('BackTrimTop','gold',C2,(-0.92,0.56,0.82),(0.92,0.66,0.95),bevel=0.02,seg=1)
# chunky sash belt with lips
box('Belt','gold',C2,(-0.997,-0.63,-0.88),(0.997,0.63,-0.52),bevel=0.04,seg=2)
box('BeltLipT','gold_dk',C2,(-0.997,-0.67,-0.56),(0.997,0.67,-0.48),bevel=0.025,seg=1)
box('BeltLipB','gold_dk',C2,(-0.997,-0.67,-0.92),(0.997,0.67,-0.84),bevel=0.025,seg=1)
# circular chronometer buckle, 0.2 thick, raised numerals
BZ=-0.70
cyl('Buckle','gold',C2,0.36,-0.62,-0.82,x=0,y=BZ,n=32,axis='Y',bevel=0.045,seg=2)
cyl('BuckleFace','ivory',C2,0.26,-0.80,-0.835,x=0,y=BZ,n=24,axis='Y',bevel=0.01,seg=1)
arch('BuckleRim','gold_dk',C2,'Y',(0,0,BZ),0.255,0.33,0,360,-0.79,-0.88,n=24,bevel=0.018,seg=1)
for i,tx in enumerate(('XII','III','VI','IX')):
    glyph(tx,i*90,(0,0,BZ),0.17,0.095,0.026,-0.835,-0.865,'B'+tx,'navy',C2)
box('BuckleHandH','navy',C2,(-0.016,-0.865,BZ-0.01),(0.016,-0.835,BZ+0.15),bevel=0)
box('BuckleHandM','navy',C2,(-0.01,-0.865,BZ-0.016),(0.12,-0.835,BZ+0.016),bevel=0)
cyl('BuckleGem','cyan',C2,0.035,-0.835,-0.885,x=0,y=BZ,n=10,axis='Y',bevel=0)
# tabard (thick plate) + raised trims
prismXZ('Tabard','ivory',C2,[(-0.27,-0.9),(0.27,-0.9),(0.27,-2.2),(0,-2.46),(-0.27,-2.2)],-0.66,-0.77,bevel=0.03,seg=2)
for nm,a,b in (('TabTrimL',(0.30,-0.9),(0.30,-2.22)),('TabTrimR',(-0.30,-0.9),(-0.30,-2.22)),('TabTrimBL',(0.32,-2.2),(-0.005,-2.5)),('TabTrimBR',(-0.32,-2.2),(0.005,-2.5))):
    stripXZ(nm,'gold',C2,a,b,0.09,-0.70,-0.84,bevel=0.025,seg=1)
cyl('TabMedal','gold',C2,0.13,-0.76,-0.86,x=0,y=-1.55,n=20,axis='Y',bevel=0.02,seg=1)
cyl('TabMedalGem','cyan',C2,0.06,-0.85,-0.885,x=0,y=-1.55,n=12,axis='Y',bevel=0)
# coat skirt per leg + layered tasset plates
for side,sx in (('Left',1),('Right',-1)):
    def X(a,b): return tuple(sorted((sx*a,sx*b)))
    xa=X(0.03,0.99); xb=X(0.03,1.10)
    tbox(side+'Skirt','navy',C2,(xa[0],xa[1],-0.565,0.565,-0.87),(xb[0],xb[1],-0.645,0.645,-2.25),bevel=0.035)
    xc=X(0.02,1.14)
    box(side+'SkirtHem','gold',C2,(xc[0],-0.69,-2.4),(xc[1],0.69,-2.2),bevel=0.035,seg=2)
    xg=X(0.36,1.1); xn=X(0.42,1.04)
    box(side+'SkirtTassetGold','gold',C2,(xg[0],-0.70,-1.95),(xg[1],-0.60,-0.95),bevel=0.03,seg=2)
    box(side+'SkirtTasset','navy',C2,(xn[0],-0.76,-1.89),(xn[1],-0.66,-1.0),bevel=0.03,seg=2)
# flared high standing collar
hull('CollarBack','navy',C2,[(x,y,0.98) for x in (-0.86,0.86) for y in (0.82,0.95)]+[(x,y,1.55) for x in (-1.1,1.1) for y in (0.83,0.96)],bevel=0.035,seg=2)
hull('CollarRimB','gold',C2,[(x,y,1.5) for x in (-1.12,1.12) for y in (0.81,0.975)]+[(x,y,1.6) for x in (-1.14,1.14) for y in (0.81,0.975)],bevel=0.02,seg=1)
for sx,nm in ((1,'L'),(-1,'R')):
    hull('CollarWing'+nm,'navy',C2,[(sx*x,y,0.98) for x in (0.82,0.94) for y in (0.0,0.95)]+[(sx*x,y,1.86) for x in (0.96,1.08) for y in (-0.05,0.95)],bevel=0.035,seg=2)
    hull('CollarWingRim'+nm,'gold',C2,[(sx*x,y,1.82) for x in (0.95,1.09) for y in (-0.07,0.97)]+[(sx*x,y,1.93) for x in (0.97,1.11) for y in (-0.07,0.97)],bevel=0.02,seg=1)
# dual-plate pauldrons floating 0.15 above the arm (arched about the shoulder pivot)
for side,sx in (('Left',1),('Right',-1)):
    L=lambda a,b: sorted((sx*a,sx*b))
    l0,l1=L(1.07,2.2); arch(side+'PauldronLow','navy',C2,'X',(0,0,0.5),0.86,1.04,-62,62,l0,l1,n=10,bevel=0.035,seg=2)
    for a0,a1,tg in ((-68,-60,'B'),(60,68,'F')):
        arch(side+'PauldronEdge'+tg,'gold',C2,'X',(0,0,0.5),0.84,1.06,a0,a1,l0,l1,n=2,bevel=0.025,seg=1)
    l0,l1=L(2.12,2.24); arch(side+'PauldronEndO','gold',C2,'X',(0,0,0.5),0.82,1.06,-66,66,l0,l1,n=10,bevel=0.025,seg=1)
    l0,l1=L(1.07,1.17); arch(side+'PauldronEndI','gold',C2,'X',(0,0,0.5),0.84,1.06,-66,66,l0,l1,n=10,bevel=0.025,seg=1)
    l0,l1=L(1.16,2.1); arch(side+'PauldronTop','gold',C2,'X',(0,0,0.5),1.11,1.27,-48,48,l0,l1,n=8,bevel=0.04,seg=2)
    l0,l1=L(1.22,2.04); arch(side+'PauldronTopRidge','gold_dk',C2,'X',(0,0,0.5),1.26,1.33,-10,10,l0,l1,n=2,bevel=0.015,seg=1)

# ============ 3. HAIR & BEARD (sharp chunky layers) ============
C3='C3_HairBeard'
hull('HairCap','white',C3,[(x,-0.63,1.9) for x in (-0.61,0.61)]+[(0,-0.65,1.95)]+[(x,y,2.18) for x in (-0.58,0.58) for y in (-0.5,0.5)]
     +[(x,0.0,1.62) for x in (-0.655,0.655)]+[(x,-0.42,1.78) for x in (-0.655,0.655)]+[(x,0.66,1.46) for x in (-0.57,0.57)]+[(x,0.68,1.9) for x in (-0.59,0.59)],bevel=0.05,seg=2,angle=25)
LOCK=[
 ('SpikeTopC',[(0,-0.64,1.96),(0,-0.47,2.3),(0,0.0,2.46),(0,0.42,2.44),(0,0.7,2.5)],0.56,0.32),
 ('SpikeTopR',[(-0.32,-0.62,1.94),(-0.4,-0.42,2.26),(-0.52,0.04,2.36),(-0.64,0.42,2.3),(-0.8,0.68,2.34)],0.5,0.28),
 ('SpikeTopL',[(0.32,-0.62,1.94),(0.4,-0.42,2.26),(0.52,0.04,2.36),(0.64,0.42,2.3),(0.8,0.68,2.34)],0.5,0.28),
 ('SpikeSideR',[(-0.6,-0.5,2.0),(-0.73,-0.18,1.97),(-0.84,0.24,1.86),(-1.02,0.58,1.84)],0.4,0.26),
 ('SpikeSideL',[(0.6,-0.5,2.0),(0.73,-0.18,1.97),(0.84,0.24,1.86),(1.02,0.58,1.84)],0.4,0.26),
 ('SpikeBackR',[(-0.26,0.28,2.36),(-0.36,0.6,2.12),(-0.46,0.71,1.86),(-0.62,0.71,1.62)],0.44,0.24),
 ('SpikeBackL',[(0.26,0.28,2.36),(0.36,0.6,2.12),(0.46,0.71,1.86),(0.62,0.71,1.62)],0.44,0.24),
 ('SpikeBackC',[(0,0.42,2.3),(0,0.66,2.02),(0,0.72,1.74),(0,0.72,1.56)],0.4,0.22),
]
for nm,ctrl,w,h in LOCK: loft2(nm,'white',C3,ctrl,w,h,bevel=0.022,seg=2,angle=28)
# beard layer 1: heavy jawline base
hull('BeardJaw','white',C3,[(sx*(0.56 if z<1.1 and y>-0.2 else 0.63),y,z) for sx in (1,-1) for (y,z) in ((0.06,1.62),(-0.2,1.6),(-0.66,1.18),(-0.05,1.04),(-0.5,1.02))]
     +[(sx*0.34,-0.71,1.15) for sx in (1,-1)]+[(0,-0.72,1.11)]+[(sx*0.44,-0.74,0.95) for sx in (1,-1)]+[(sx*0.3,-0.73,0.84) for sx in (1,-1)]+[(sx*0.3,-0.66,0.86) for sx in (1,-1)],bevel=0.04,seg=2,angle=25)
# beard layer 2: forward-jutting goatee wedge
hull('BeardGoatee','white',C3,[(sx*0.3,-0.74,1.17) for sx in (1,-1)]+[(0,-0.77,1.14)]+[(sx*0.32,-0.80,1.02) for sx in (1,-1)]
     +[(sx*0.2,-0.95,0.74) for sx in (1,-1)]+[(sx*0.2,-0.73,0.78) for sx in (1,-1)]+[(0,-1.1,0.4),(0,-0.86,0.42),(0,-0.88,1.05)],bevel=0.035,seg=2,angle=25)
# beard layer 3: sharp raised 2-piece moustache
for sx,nm in ((1,'MustacheL'),(-1,'MustacheR')):
    hull(nm,'white',C3,[(sx*0.02,-0.68,1.47),(sx*0.02,-0.82,1.45),(sx*0.02,-0.69,1.36),(sx*0.02,-0.80,1.365),
        (sx*0.26,-0.70,1.42),(sx*0.26,-0.83,1.40),(sx*0.26,-0.70,1.33),(sx*0.56,-0.74,1.17),(sx*0.54,-0.80,1.19)],bevel=0.02,seg=2,angle=25)

# ============ 4. CELESTIAL ============
C4='C4_Celestial'
HC=(0,0,1.82)
# hollow forged gear-ring halo: inner band | cyan glow groove | outer band | gear teeth
arch('HaloInner','gold',C4,'Y',HC,0.98,1.11,0,360,1.0,1.26,n=40,bevel=0.03,seg=1)
arch('HaloGlow','cyan',C4,'Y',HC,1.10,1.19,0,360,1.035,1.225,n=40,bevel=0)
arch('HaloOuter','gold',C4,'Y',HC,1.18,1.44,0,360,1.0,1.26,n=40,bevel=0.035,seg=1)
gear('HaloTeeth','gold_dk',C4,HC,1.40,1.45,1.62,20,1.04,1.22,bevel=0)
for i,tx in enumerate(('XII','III','VI','IX')):
    glyph(tx,i*90,HC,1.31,0.19,0.05,1.0,0.935,tx+'_f','navy',C4)
    glyph(tx,i*90,HC,1.31,0.19,0.05,1.26,1.325,tx+'_b','navy',C4,back=True)
for i in range(12):
    if i%3==0: continue
    a=math.radians(i*30); p=Vector(HC)+Vector((math.sin(a),0,math.cos(a)))*1.31; R=Matrix.Rotation(-a,3,'Y')
    box('HaloTick%d'%i,'navy',C4,(p.x-0.025,0.95,p.z-0.08),(p.x+0.025,1.005,p.z+0.08),rot=R,bevel=0)
    box('HaloTickB%d'%i,'navy',C4,(p.x-0.025,1.255,p.z-0.08),(p.x+0.025,1.31,p.z+0.08),rot=R,bevel=0)
# staff: ebony shaft + spiralling brass band + armillary cage + orb with orbiting rings
SX,SY=-1.5,-1.203
cyl('StaffShaft','ebony',C4,0.08,-3.0,2.1,x=SX,y=SY,n=12,bevel=0)
helix('StaffSpiral','brass',C4,SX,SY,0.083,-2.75,2.0,0.5,0.035,0.06,per=8,bevel=0)
for z0,z1 in ((-3.0,-2.86),(0.58,0.68),(1.95,2.05)):
    cyl('StaffRing%.2f'%z0,'gold',C4,0.112,z0,z1,x=SX,y=SY,n=14,bevel=0.015,seg=1)
cyl('StaffCollar','gold',C4,0.1,2.04,2.18,x=SX,y=SY,n=14,r2=0.17,bevel=0.02,seg=2)
cyl('StaffCup','gold',C4,0.18,2.18,2.26,x=SX,y=SY,n=16,bevel=0.02,seg=2)
OZ=2.6; OC=(SX,SY,OZ)
I3=Matrix.Identity(3)
ringM('CageEquator','gold',C4,OC,0.4,0.05,0.07,I3,n=18,bevel=0)
ringM('CageMeridianA','gold',C4,OC,0.4,0.05,0.05,Matrix.Rotation(math.radians(90),3,'X'),n=18,bevel=0)
ringM('CageMeridianB','gold',C4,OC,0.4,0.05,0.05,Matrix.Rotation(math.radians(90),3,'Y'),n=18,bevel=0)
ringM('CageEcliptic','gold_dk',C4,OC,0.4,0.04,0.045,Matrix.Rotation(math.radians(90),3,'X')@Matrix.Rotation(math.radians(45),3,'Y'),n=18,bevel=0)
ringM('CageOrbitA','gold',C4,OC,0.29,0.022,0.03,Matrix.Rotation(math.radians(62),3,'X')@Matrix.Rotation(math.radians(20),3,'Z'),n=24,bevel=0)
ringM('CageOrbitB','gold',C4,OC,0.26,0.022,0.03,Matrix.Rotation(math.radians(-55),3,'Y')@Matrix.Rotation(math.radians(30),3,'X'),n=24,bevel=0)
for i in range(4):
    a=math.radians(45+90*i)
    hull('CageProng%d'%i,'gold',C4,[(SX+0.16*math.cos(a)+dx,SY+0.16*math.sin(a)+dy,2.24) for dx,dy in ((0.025,0.025),(-0.025,-0.025),(0.025,-0.025),(-0.025,0.025))]
        +[(SX+0.36*math.cos(a)+dx,SY+0.36*math.sin(a)+dy,OZ-0.2) for dx,dy in ((0.025,0.025),(-0.025,-0.025),(0.025,-0.025),(-0.025,0.025))],bevel=0)
cyl('CageTop','gold',C4,0.07,OZ+0.38,OZ+0.48,x=SX,y=SY,n=12,r2=0.1,bevel=0.01,seg=1)
hull('CageFinial','gold',C4,[(SX+0.09*math.cos(2*math.pi*i/8),SY+0.09*math.sin(2*math.pi*i/8),OZ+0.48) for i in range(8)]+[(SX,SY,OZ+0.7)],bevel=0)
bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=16,v_segments=10,radius=0.2)
bmesh.ops.translate(bm,verts=bm.verts,vec=OC)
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
Sm=Matrix.Translation((0,0,1.0))@Matrix.Scale(HS,4)@Matrix.Translation((0,0,-0.9))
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
bpy.ops.wm.save_as_mainfile(filepath=M+'/chronos-master2.blend')
import os; os.makedirs(M+'/obj',exist_ok=True)
for cname in COLS:
    bpy.ops.object.select_all(action='DESELECT')
    for o in COLS[cname].objects: o.select_set(True)
    bpy.ops.wm.obj_export(filepath=f"{M}/obj/{cname}.obj",export_selected_objects=True,apply_modifiers=True,export_materials=True,path_mode='COPY')
print('BUILD OK')
