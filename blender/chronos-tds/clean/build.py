
import bpy, bmesh, math, sys, json
from mathutils import Vector, Matrix
OUT="/home/user/tab/files/game/chronos-tds/clean"
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
def hexc(h,a=1):
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return [((x/12.92) if x<=0.04045 else ((x+0.055)/1.055)**2.4) for x in c]+[a]
MATS={}
def mat(name,hx,rough=0.5,metal=0.0,emit=0.0,spec=0.3):
    m=bpy.data.materials.new(name); m.use_nodes=True
    b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=hexc(hx); b.inputs['Roughness'].default_value=rough
    b.inputs['Metallic'].default_value=metal
    b.inputs['Specular IOR Level'].default_value=spec
    if emit:
        b.inputs['Emission Color'].default_value=hexc(hx); b.inputs['Emission Strength'].default_value=emit
    m.diffuse_color=hexc(hx); MATS[name]=m; return m
mat('ivory','#F8F9FA',0.55); mat('gold','#D4AF37',0.35,0.15,spec=0.5); mat('navy','#1B263B',0.6)
mat('hair','#FFFFFF',0.35,spec=0.4); mat('skin','#F1C7A5',0.6); mat('boot','#2A2320',0.5)
mat('ebony','#2B1D18',0.4); mat('brass','#B8892E',0.35,0.2,spec=0.5); mat('cyan','#00F0FF',0.2,emit=2.5)
mat('dial','#1B263B',0.5); mat('watchface','#F8F9FA',0.4)
OBJS=[]
def finish(bm,name,m,bevel=0.03,seg=3,smooth=False,angle=35,parent=None,part=None):
    parent=parent or part
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
    o.data.materials.append(MATS[m] if isinstance(m,str) else m)
    for p in me.polygons: p.use_smooth=smooth
    if bevel:
        bv=o.modifiers.new('bev','BEVEL'); bv.width=bevel; bv.segments=seg
        bv.limit_method='ANGLE'; bv.angle_limit=math.radians(angle); bv.harden_normals=False
        bv.use_clamp_overlap=True
    o['part']=parent or ''
    OBJS.append(o); return o
def box(name,m,size,loc,rot=(0,0,0),bevel=0.04,seg=2,part=''):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
    bmesh.ops.scale(bm,vec=Vector(size),verts=bm.verts)
    R=Matrix.Rotation(rot[0],4,'X')@Matrix.Rotation(rot[1],4,'Y')@Matrix.Rotation(rot[2],4,'Z')
    bmesh.ops.transform(bm,matrix=Matrix.Translation(loc)@R,verts=bm.verts)
    return finish(bm,name,m,bevel,seg,parent=part)
def frame(name,m,ow,od,iw,idp,z0,z1,cx=0,cy=0,bevel=0.025,part='',taper=1.0):
    bm=bmesh.new()
    def ring(w,d,z,s=1.0):
        return [bm.verts.new((cx+x*w/2*s,cy+y*d/2*s,z)) for x,y in ((-1,-1),(1,-1),(1,1),(-1,1))]
    ob=ring(ow,od,z0,taper); ot=ring(ow,od,z1); ib=ring(iw,idp,z0,taper); it=ring(iw,idp,z1)
    for i in range(4):
        j=(i+1)%4
        bm.faces.new((ob[i],ob[j],ot[j],ot[i])); bm.faces.new((it[i],it[j],ib[j],ib[i]))
        bm.faces.new((ot[i],ot[j],it[j],it[i])); bm.faces.new((ib[i],ib[j],ob[j],ob[i]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return finish(bm,name,m,bevel if bevel>0.007 else 0,1 if bevel<=0.015 else 2,parent=part)
def cyl(name,m,r,h,loc,axis='Z',seg=16,bevel=0.015,r2=None,part=''):
    bm=bmesh.new()
    bmesh.ops.create_cone(bm,cap_ends=True,segments=seg,radius1=r,radius2=(r if r2 is None else r2),depth=h)
    R={'Z':Matrix(),'X':Matrix.Rotation(math.pi/2,4,'Y'),'Y':Matrix.Rotation(math.pi/2,4,'X')}[axis]
    bmesh.ops.transform(bm,matrix=Matrix.Translation(loc)@R,verts=bm.verts)
    return finish(bm,name,m,bevel,1,smooth=False,angle=40,parent=part)
def spike(name,m,base,u,v,w,dpt,tip,mid_off=(0,0,0),part='',bevel=0.012):
    """faceted 4-sided spike: base quad at base (axes u,v), mid ring, tip"""
    base=Vector(base); u=Vector(u).normalized(); tip=Vector(tip)
    dirv=(tip-base).normalized(); v=dirv.cross(u).normalized(); u=v.cross(dirv).normalized()
    bm=bmesh.new()
    q=[bm.verts.new(base+u*su*w/2+v*sv*dpt/2) for su,sv in ((-1,-1),(1,-1),(1,1),(-1,1))]
    mid=base.lerp(tip,0.5)+Vector(mid_off)
    mq=[bm.verts.new(mid+(q[i].co-base)*0.62) for i in range(4)]
    t=bm.verts.new(tip)
    bm.faces.new(q[::-1])
    for i in range(4):
        j=(i+1)%4
        bm.faces.new((q[i],q[j],mq[j],mq[i])); bm.faces.new((mq[i],mq[j],t))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return finish(bm,name,m,bevel,1,angle=25,parent=part)

# ---------------- R6 body (z up, faces -Y) ----------------
box('Torso','ivory',(2,1,2),(0,0,3),bevel=0.05,part='Torso')
# navy inner vest panel down the front, gold piping both sides
box('VestPanel','navy',(0.62,0.04,1.86),(0,-0.515,3.0),bevel=0.012,part='Torso')
for sx in (-1,1):
    box('Piping','gold',(0.07,0.06,1.9),(sx*0.345,-0.52,3.0),bevel=0.015,seg=2,part='Torso')
# gold buttons on vest
for z in (3.55,3.15,2.75):
    cyl('Button','gold',0.055,0.04,(0,-0.545,z),axis='Y',seg=8,bevel=0,part='Torso')
# belt: gold band around the waist with navy center line + buckle
frame('Belt','gold',2.08,1.08,1.98,0.98,2.04,2.26,bevel=0.015,part='Torso')
frame('BeltLine','navy',2.1,1.1,2.0,1.0,2.12,2.18,bevel=0.006,part='Torso')
box('Buckle','gold',(0.34,0.06,0.3),(0,-0.56,2.15),bevel=0.02,part='Torso')
box('BuckleGem','cyan',(0.14,0.04,0.12),(0,-0.595,2.15),bevel=0.01,seg=2,part='Torso')
# mantle / collar yoke over shoulders (frame, offset 0.05 above torso)
frame('Yoke','ivory',2.14,1.14,1.0,0.66,3.86,4.06,bevel=0.035,part='Torso')
frame('YokeTrim','gold',2.17,1.17,2.03,1.03,3.83,3.9,bevel=0.012,part='Torso')
# standing collar: U shape around back/sides of neck, flared, ivory with gold top rim
def collar():
    bm=bmesh.new(); pts=[]
    N=9
    for i in range(N):
        a=math.radians(25+ (130/(N-1))*i)  # from front-right around back to front-left
        pts.append(a)
    rows=[]
    for (r,z,fl) in ((0.70,4.0,0),(0.88,4.5,0.0)):
        row=[]
        for a in pts:
            x=r*math.cos(a)*1.08; y=r*math.sin(a)*0.95
            row.append(bm.verts.new((x,y+0.03,z)))
        rows.append(row)
    for i in range(N-1):
        bm.faces.new((rows[0][i],rows[0][i+1],rows[1][i+1],rows[1][i]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new('Collar'); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new('Collar',me); bpy.context.collection.objects.link(o)
    o.data.materials.append(MATS['ivory'])
    s=o.modifiers.new('sol','SOLIDIFY'); s.thickness=0.06; s.offset=1
    bv=o.modifiers.new('bev','BEVEL'); bv.width=0.015; bv.segments=2; bv.limit_method='ANGLE'
    o['part']='Torso'; OBJS.append(o)
    # gold rim along top
    bm=bmesh.new(); prev=None; vs=[]
    for a in pts:
        x=0.815*math.cos(a+math.pi/2)*1.08; y=0.815*math.sin(a+math.pi/2)*0.95
        vs.append((x,y+0.03))
    for (x0,y0),(x1,y1) in zip(vs[:-1],vs[1:]):
        pass
    me2=bpy.data.meshes.new('CollarRim'); bm2=bmesh.new()
    rowsb=[]
    for (r,z) in ((0.855,4.46),(0.915,4.46),(0.915,4.55),(0.855,4.55)):
        rowsb.append([bm2.verts.new((r*math.cos(a)*1.08, r*math.sin(a)*0.95+0.03, z)) for a in pts])
    for k in range(4):
        A=rowsb[k];B=rowsb[(k+1)%4]
        for i in range(N-1): bm2.faces.new((A[i],A[i+1],B[i+1],B[i]))
    bm2.faces.new([rowsb[k][0] for k in range(4)]); bm2.faces.new([rowsb[k][-1] for k in range(4)][::-1])
    bmesh.ops.recalc_face_normals(bm2,faces=bm2.faces)
    finish(bm2,'CollarRim','gold',0.0,1,part='Torso')
# collar() removed: read as a shelf behind the head from side/back
# shoulder pauldrons: layered over the arm tops, clean offsets, gold trim band
for sx,nm in ((-1,'Right'),(1,'Left')):
    box(nm+'Pauldron','ivory',(1.16,1.14,0.3),(sx*1.53,0,3.97),rot=(0,sx*math.radians(-8),0),bevel=0.11,seg=3,part=nm+' Arm')
    box(nm+'PauldronTop','gold',(0.86,0.9,0.08),(sx*1.5,0,4.13),rot=(0,sx*math.radians(-8),0),bevel=0.03,seg=2,part=nm+' Arm')
    frame(nm+'PauldronTrim','gold',1.2,1.18,1.08,1.06,3.80,3.88,cx=sx*1.52,bevel=0.012,part=nm+' Arm')
    box(nm+'PauldronGem','cyan',(0.04,0.22,0.1),(sx*2.12,0,3.92),bevel=0.012,seg=2,part=nm+' Arm')
    # arm: sleeve ivory, gold cuff, skin hand
    box(nm+' Arm','ivory',(1,1,1.62),(sx*1.5,0,3.19),bevel=0.05,part=nm+' Arm')
    box(nm+'Hand','skin',(0.96,0.96,0.4),(sx*1.5,0,2.2),bevel=0.05,part=nm+' Arm')
    frame(nm+'Cuff','gold',1.08,1.08,0.98,0.98,2.36,2.6,cx=sx*1.5,bevel=0.015,part=nm+' Arm')
    frame(nm+'CuffNavy','navy',1.1,1.1,1.0,1.0,2.45,2.51,cx=sx*1.5,bevel=0.006,part=nm+' Arm')
    # legs: navy pants, dark boots with gold top band
    box(nm+' Leg','navy',(1,1,1.4),(sx*0.5,0,1.3),bevel=0.04,part=nm+' Leg')
    box(nm+'Boot','boot',(1.02,1.04,0.62),(sx*0.5,-0.01,0.31),bevel=0.05,part=nm+' Leg')
    frame(nm+'BootBand','gold',1.06,1.08,0.98,1.0,0.56,0.64,cx=sx*0.5,cy=-0.01,bevel=0.01,part=nm+' Leg')
# coat skirt: flared panels, open at front center, gold hem + front edges
def skirt():
    def path(hw,hd,gap):
        # around from front-right gap edge, counterclockwise viewed from top, to front-left gap edge
        c=0.12
        pts=[(gap,-hd),(hw-c,-hd),(hw,-hd+c),(hw,hd-c),(hw-c,hd),(-hw+c,hd),(-hw,hd-c),(-hw,-hd+c),(-hw+c,-hd),(-gap,-hd)]
        out=[]
        for (a,b) in zip(pts[:-1],pts[1:]):
            for t in (0,):
                out.append((a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t))
        out.append(pts[-1]); return out
    top=path(1.07,0.57,0.18); bot=path(1.24,0.68,0.42)
    def strip(name,m,z0,z1,p0,p1,thick,part,bevel):
        bm=bmesh.new()
        r0=[bm.verts.new((x,y,z0)) for x,y in p0]; r1=[bm.verts.new((x,y,z1)) for x,y in p1]
        for i in range(len(r0)-1): bm.faces.new((r0[i],r0[i+1],r1[i+1],r1[i]))
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
        o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
        o.data.materials.append(MATS[m])
        s=o.modifiers.new('sol','SOLIDIFY'); s.thickness=abs(thick); s.offset=0
        bv=o.modifiers.new('bev','BEVEL'); bv.width=bevel; bv.segments=1; bv.limit_method='ANGLE'; bv.use_clamp_overlap=True
        o['part']=part; OBJS.append(o); return o
    def lerp(pa,pb,t): return [(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t) for a,b in zip(pa,pb)]
    zt,zb=2.08,0.62
    strip('CoatSkirt','ivory',zb+0.12,zt,lerp(top,bot,1-0.12/(zt-zb)),top,0.05,'Torso',0.015)
    # hem band: gold, slightly proud
    hb0=lerp(top,bot,1.0); hb1=lerp(top,bot,(1-(0.14)/(zt-zb)))
    sc=lambda P,s:[(x*s,y*s) for x,y in P]
    strip('CoatHem','gold',zb,zb+0.14,sc(hb0,1.012),sc(hb1,1.012),-0.08,'Torso',0.012)
    # front edge gold bands (vertical) along each gap edge
    for side in (0,-1):
        a=top[side]; b=bot[side]
        bm=bmesh.new()
        sgn=1 if side==0 else -1
        w=0.08
        pa=Vector((a[0]+sgn*w/2,a[1]-0.005,zt)); pb=Vector((b[0]+sgn*w/2,b[1]-0.005,zb+0.12))
        d=(pa-pb); L=d.length
        bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=(w,0.07,L),verts=bm.verts)
        ang=math.atan2(d.x,d.z)
        bmesh.ops.transform(bm,matrix=Matrix.Translation((pa+pb)/2)@Matrix.Rotation(ang,4,'Y'),verts=bm.verts)
        finish(bm,'CoatEdge','gold',0.012,2,part='Torso')
skirt()
# sash: diagonal gold band from his right shoulder (-x) to his left hip (+x)
p0=Vector((-0.78,-0.6,3.82)); p1=Vector((0.82,-0.6,2.32)); d=p1-p0
bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=(d.length+0.1,0.05,0.3),verts=bm.verts)
bmesh.ops.transform(bm,matrix=Matrix.Translation((p0+p1)/2)@Matrix.Rotation(math.atan2(-d.z,d.x),4,'Y'),verts=bm.verts)
finish(bm,'Sash','gold',0.012,2,part='Torso')
bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=(d.length+0.12,0.055,0.06),verts=bm.verts)
bmesh.ops.transform(bm,matrix=Matrix.Translation((p0+p1)/2+Vector((0,-0.005,0)))@Matrix.Rotation(math.atan2(-d.z,d.x),4,'Y'),verts=bm.verts)
finish(bm,'SashLine','navy',0.008,2,part='Torso')
c=(p0+p1)/2
cyl('SashClasp','gold',0.17,0.07,(c.x,-0.64,c.z),axis='Y',seg=8,bevel=0.015,part='Torso')
cyl('SashGem','cyan',0.09,0.06,(c.x,-0.68,c.z),axis='Y',seg=8,bevel=0.012,part='Torso')
# pocket watch hanging at his left hip (viewer right)
wx,wz=0.62,1.72
cyl('Watch','gold',0.2,0.08,(wx,-0.74,wz),axis='Y',seg=20,bevel=0.015,part='Torso')
cyl('WatchFace','watchface',0.16,0.04,(wx,-0.78,wz),axis='Y',seg=20,bevel=0.0,part='Torso')
box('WatchHandA','cyan',(0.022,0.02,0.12),(wx,-0.805,wz+0.05),bevel=0,part='Torso')
box('WatchHandB','cyan',(0.09,0.02,0.022),(wx+0.04,-0.805,wz),bevel=0,part='Torso')
box('WatchCrown','gold',(0.06,0.06,0.07),(wx,-0.74,wz+0.24),bevel=0.01,seg=2,part='Torso')
box('WatchChain','gold',(0.03,0.03,0.38),(wx+0.08,-0.69,wz+0.44),rot=(0,math.radians(-12),0),bevel=0.008,seg=1,part='Torso')
# hourglass at his right hip (viewer left)
hx,hz=-0.66,1.7
for zz in (hz+0.24,hz-0.24):
    cyl('HGCap','gold',0.15,0.05,(hx,-0.75,zz),seg=8,bevel=0.012,part='Torso')
cyl('HGTop','cyan',0.11,0.21,(hx,-0.75,hz+0.115),seg=8,bevel=0.01,r2=0.02,part='Torso')
cyl('HGBot','cyan',0.02,0.21,(hx,-0.75,hz-0.115),seg=8,bevel=0.01,r2=0.11,part='Torso')
for a in (45,135,225,315):
    ax=math.radians(a); cyl('HGPost','gold',0.018,0.46,(hx+0.12*math.cos(ax),-0.75+0.12*math.sin(ax),hz),seg=6,bevel=0,part='Torso')
box('HGStrap','gold',(0.05,0.04,0.3),(hx,-0.66,hz+0.42),bevel=0.008,seg=1,part='Torso')

# ---------------- Head (rounded R6 head) + decal ----------------
bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=(1.25,1.2,1.2),verts=bm.verts)
bmesh.ops.translate(bm,vec=(0,0,4.62),verts=bm.verts)
me=bpy.data.meshes.new('Head'); bm.to_mesh(me); bm.free()
head=bpy.data.objects.new('Head',me); bpy.context.collection.objects.link(head)
bv=head.modifiers.new('bev','BEVEL'); bv.width=0.3; bv.segments=3; bv.limit_method='NONE'
for p in me.polygons: p.use_smooth=True
hm=bpy.data.materials.new('headmat'); hm.use_nodes=True; nt=hm.node_tree; N=nt.nodes; L=nt.links
bs=N['Principled BSDF']; bs.inputs['Roughness'].default_value=0.6; bs.inputs['Specular IOR Level'].default_value=0.25
tc=N.new('ShaderNodeTexCoord'); sep=N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Object'],sep.inputs[0])
# u = x+0.5 (viewer left->right), v = (z-4.12)/1.0
mu=N.new('ShaderNodeMath'); mu.operation='MULTIPLY_ADD'; mu.inputs[1].default_value=0.78; mu.inputs[2].default_value=0.5; L.new(sep.outputs['X'],mu.inputs[0])
mv=N.new('ShaderNodeMath'); mv.operation='MULTIPLY_ADD'; mv.inputs[1].default_value=0.78; mv.inputs[2].default_value=-3.048
L.new(sep.outputs['Z'],mv.inputs[0])
cmb=N.new('ShaderNodeCombineXYZ'); L.new(mu.outputs[0],cmb.inputs[0]); L.new(mv.outputs[0],cmb.inputs[1])
img=N.new('ShaderNodeTexImage'); img.image=bpy.data.images.load(OUT+'/face.png'); img.extension='CLIP'; img.interpolation='Cubic'
L.new(cmb.outputs[0],img.inputs[0])
geo=N.new('ShaderNodeNewGeometry'); sn=N.new('ShaderNodeSeparateXYZ'); L.new(geo.outputs['Normal'],sn.inputs[0])
gate=N.new('ShaderNodeMapRange'); gate.inputs['From Min'].default_value=-0.45; gate.inputs['From Max'].default_value=-0.7
L.new(sn.outputs['Y'],gate.inputs['Value'])
fm=N.new('ShaderNodeMath'); fm.operation='MULTIPLY'; L.new(img.outputs['Alpha'],fm.inputs[0]); L.new(gate.outputs[0],fm.inputs[1])
mix=N.new('ShaderNodeMix'); mix.data_type='RGBA'; mix.inputs[6].default_value=hexc('#F1C7A5')
L.new(fm.outputs[0],mix.inputs[0]); L.new(img.outputs['Color'],mix.inputs[7]); L.new(mix.outputs[2],bs.inputs['Base Color'])
# glowing cyan iris: emission where decal is cyan
em=N.new('ShaderNodeSeparateColor'); L.new(img.outputs['Color'],em.inputs[0])
cy1=N.new('ShaderNodeMath'); cy1.operation='SUBTRACT'; L.new(em.outputs[1],cy1.inputs[0]); L.new(em.outputs[0],cy1.inputs[1])
cy2=N.new('ShaderNodeMath'); cy2.operation='MULTIPLY'; L.new(cy1.outputs[0],cy2.inputs[0]); L.new(fm.outputs[0],cy2.inputs[1])
cy3=N.new('ShaderNodeMath'); cy3.operation='MULTIPLY'; cy3.inputs[1].default_value=1.2; cy3.use_clamp=True; L.new(cy2.outputs[0],cy3.inputs[0])
bs.inputs['Emission Color'].default_value=hexc('#00F0FF'); L.new(cy3.outputs[0],bs.inputs['Emission Strength'])
head.data.materials.append(hm); head['part']='Head'; OBJS.append(head)

# ---------------- Hair: cap + 8 faceted spikes (all on Head) ----------------
# cap = faceted shell over top/back of head, front hairline high, back low
bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=(1.36,1.32,0.7),verts=bm.verts)
bmesh.ops.translate(bm,vec=(0,0.05,5.02),verts=bm.verts)
# slope: lower the back-bottom verts, raise front-bottom
for vtx in bm.verts:
    if vtx.co.z<5.0:
        vtx.co.z = 4.92 if vtx.co.y<0 else 4.28
    elif vtx.co.y>0: vtx.co.z-=0.02
finish(bm,'HairCap','hair',0.16,3,angle=20,parent='Head')
H=[]
# front sweep spikes (start at hairline top, swept back+up)
H.append(spike('Spike1','hair',(0.0,-0.42,5.30),(1,0,0),(0,1,0.6),0.62,0.42,(0.05,0.8,5.8),(0,0,0.2),'Head'))
H.append(spike('Spike2','hair',(-0.42,-0.30,5.22),(0.8,0.3,0),(0,1,0.6),0.5,0.4,(-0.74,0.78,5.62),(-0.1,0,0.16),'Head'))
H.append(spike('Spike3','hair',(0.42,-0.30,5.22),(0.8,-0.3,0),(0,1,0.6),0.5,0.4,(0.76,0.78,5.6),(0.1,0,0.16),'Head'))
# side spikes swept back past the ears
H.append(spike('Spike4','hair',(-0.66,0.0,4.95),(0,1,0.3),(0,0,1),0.55,0.42,(-0.95,0.78,5.25),(-0.08,0,0.08),'Head'))
H.append(spike('Spike5','hair',(0.66,0.0,4.95),(0,1,0.3),(0,0,1),0.55,0.42,(0.95,0.78,5.25),(0.08,0,0.08),'Head'))
# back spikes, swept back/down
H.append(spike('Spike6','hair',(0.0,0.55,5.15),(1,0,0),(0,0.4,1),0.62,0.42,(0.0,0.92,4.55),(0,0.1,0.1),'Head'))
H.append(spike('Spike7','hair',(-0.40,0.50,4.80),(0.9,-0.3,0),(0,0.4,1),0.5,0.36,(-0.58,0.9,4.25),(-0.05,0.08,0.08),'Head'))
H.append(spike('Spike8','hair',(0.40,0.50,4.80),(0.9,0.3,0),(0,0.4,1),0.5,0.36,(0.58,0.9,4.25),(0.05,0.08,0.08),'Head'))
# sideburns
for sx in (-1,1):
    box('Sideburn','hair',(0.12,0.32,0.5),(sx*0.645,0.02,4.55),bevel=0.025,seg=1,part='Head')
# ---------------- Beard: 4 wedge clumps + 2 moustache wedges ----------------
fy=-0.62
spike('BeardJawR','hair',(-0.5,-0.38,4.24),(0.4,-1,0),(0,0.3,1),0.42,0.3,(-0.42,-0.62,3.72),(-0.06,-0.04,0),'Head',0.01)
spike('BeardJawL','hair',(0.5,-0.38,4.24),(0.4,1,0),(0,0.3,1),0.42,0.3,(0.42,-0.62,3.72),(0.06,-0.04,0),'Head',0.01)
spike('BeardChinR','hair',(-0.2,-0.6,4.16),(1,0,0),(0,1,0.4),0.42,0.26,(-0.15,-0.84,3.52),(0,-0.06,0),'Head',0.01)
spike('BeardChinL','hair',(0.2,-0.6,4.16),(1,0,0),(0,1,0.4),0.42,0.26,(0.15,-0.84,3.52),(0,-0.06,0),'Head',0.01)
spike('MoustR','hair',(-0.1,-0.635,4.42),(0,0,1),(0,1,0),0.09,0.06,(-0.36,-0.66,4.33),(0,-0.02,0.0),'Head',0.006)
spike('MoustL','hair',(0.1,-0.635,4.42),(0,0,1),(0,1,0),0.09,0.06,(0.36,-0.66,4.33),(0,-0.02,0.0),'Head',0.006)

# ---------------- Clock halo: 0.5 studs behind torso ----------------
HY=1.06; HZ=4.25
def torus(name,m,R,r,y,z,ms=48,ns=6):
    bm=bmesh.new()
    rings=[]
    for i in range(ms):
        a=2*math.pi*i/ms; ring=[]
        for j in range(ns):
            b=2*math.pi*j/ns+math.pi/ns
            rr=R+r*math.cos(b)
            ring.append(bm.verts.new((rr*math.cos(a), y+r*math.sin(b)*0.8, z+rr*math.sin(a))))
        rings.append(ring)
    for i in range(ms):
        A=rings[i];B=rings[(i+1)%ms]
        for j in range(ns): bm.faces.new((A[j],A[(j+1)%ns],B[(j+1)%ns],B[j]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return finish(bm,name,m,0.0,1,smooth=False,parent='Halo')
torus('HaloOuter','gold',1.95,0.075,HY,HZ,ms=36,ns=5)
torus('HaloInner','gold',1.55,0.05,HY,HZ,ms=32,ns=4)
# numeral band backing (flat navy ring between rims), double sided thin
bm=bmesh.new(); ms=32; ri,ro=1.58,1.92
inn=[];out=[]
for i in range(ms):
    a=2*math.pi*i/ms
    inn.append(bm.verts.new((ri*math.cos(a),HY+0.02,HZ+ri*math.sin(a)))); out.append(bm.verts.new((ro*math.cos(a),HY+0.02,HZ+ro*math.sin(a))))
for i in range(ms):
    j=(i+1)%ms; bm.faces.new((inn[i],inn[j],out[j],out[i]))
me=bpy.data.meshes.new('HaloBand'); bm.to_mesh(me); bm.free()
o=bpy.data.objects.new('HaloBand',me); bpy.context.collection.objects.link(o); o.data.materials.append(MATS['dial'])
s=o.modifiers.new('sol','SOLIDIFY'); s.thickness=0.03; s.offset=0
o['part']='Halo'; OBJS.append(o)
NUM=['XII','I','II','III','IV','V','VI','VII','VIII','IX','X','XI']
for k,t in enumerate(NUM):
    a=math.pi/2 - 2*math.pi*k/12
    for side in (0,1):
        cu=bpy.data.curves.new('n','FONT'); cu.body=t; cu.size=0.3; cu.extrude=0.03; cu.align_x='CENTER'; cu.align_y='CENTER'
        cu.resolution_u=1; cu.fill_mode='BOTH'
        ob=bpy.data.objects.new('Num_'+t,cu); bpy.context.collection.objects.link(ob)
        r=1.75
        if side==0:
            ob.location=(r*math.cos(a), HY-0.04, HZ+r*math.sin(a)); ob.rotation_euler=(math.pi/2,0,0)
        else:
            ob.location=(-r*math.cos(a), HY+0.075, HZ+r*math.sin(a)); ob.rotation_euler=(math.pi/2,0,math.pi)
        ob.data.materials.append(MATS['gold']); ob['part']='Halo'; OBJS.append(ob)
# 4 diamond markers on inner rim + hub + cyan hands
cyl('HaloHub','gold',0.16,0.1,(0,HY,HZ),axis='Y',seg=12,bevel=0.02,part='Halo')
for (ln,ang,w) in ((1.55,math.radians(148),0.12),(1.15,math.radians(35),0.14)):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=(ln,0.05,w),verts=bm.verts)
    bmesh.ops.translate(bm,vec=(ln/2,0,0),verts=bm.verts)
    # pointed tip
    for vv in bm.verts:
        if vv.co.x>ln-0.01: vv.co.z*=0.15
    bmesh.ops.transform(bm,matrix=Matrix.Translation((0,HY-0.04,HZ))@Matrix.Rotation(-ang,4,'Y'),verts=bm.verts)
    finish(bm,'HaloHand','cyan',0.006,1,part='Halo')
cyl('HaloHubGem','cyan',0.07,0.06,(0,HY-0.08,HZ),axis='Y',seg=8,bevel=0.01,part='Halo')
cyl('HaloHubGemB','cyan',0.07,0.06,(0,HY+0.08,HZ),axis='Y',seg=8,bevel=0.01,part='Halo')
for (ln,ang,w) in ((1.55,math.radians(32),0.12),(1.15,math.radians(145),0.14)):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=(ln,0.05,w),verts=bm.verts)
    bmesh.ops.translate(bm,vec=(ln/2,0,0),verts=bm.verts)
    for vv in bm.verts:
        if vv.co.x>ln-0.01: vv.co.z*=0.15
    bmesh.ops.transform(bm,matrix=Matrix.Translation((0,HY+0.06,HZ))@Matrix.Rotation(-ang,4,'Y'),verts=bm.verts)
    finish(bm,'HaloHandB','cyan',0.006,1,part='Halo')
# back emblem: gold hourglass inlay on the torso back
for sgn in (1,-1):
    bm=bmesh.new()
    a=bm.verts.new((-0.32,0.52,3.05+sgn*0.42)); b_=bm.verts.new((0.32,0.52,3.05+sgn*0.42)); c_=bm.verts.new((0,0.52,3.05+sgn*0.04))
    a2=bm.verts.new((-0.32,0.56,3.05+sgn*0.42)); b2=bm.verts.new((0.32,0.56,3.05+sgn*0.42)); c2=bm.verts.new((0,0.56,3.05+sgn*0.04))
    bm.faces.new((a,b_,c_)); bm.faces.new((c2,b2,a2)); bm.faces.new((a,a2,b2,b_)); bm.faces.new((b_,b2,c2,c_)); bm.faces.new((c_,c2,a2,a))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    finish(bm,'BackEmblem','gold',0.01,1,part='Torso')
for z in (3.5,2.6):
    box('BackEmblemBar','gold',(0.8,0.05,0.07),(0,0.535,z),bevel=0.012,seg=1,part='Torso')
box('BackEmblemCore','cyan',(0.1,0.03,0.1),(0,0.56,3.05),rot=(0,math.radians(45),0),bevel=0,part='Torso')

# ---------------- Staff in his right hand (-x) ----------------
SX,SY=-1.5,-0.6
cyl('StaffShaft','ebony',0.075,3.3,(SX,SY,1.62),seg=12,bevel=0.01,part='Staff')
for z,h,r in ((0.03,0.08,0.095),(1.0,0.1,0.1),(2.62,0.12,0.105),(3.0,0.14,0.11),(3.22,0.08,0.13)):
    cyl('StaffRing','brass',r,h,(SX,SY,z),seg=8,bevel=0,part='Staff')
cyl('StaffCup','brass',0.11,0.16,(SX,SY,3.33),seg=8,bevel=0.012,r2=0.2,part='Staff')
bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=0.27)
bmesh.ops.translate(bm,vec=(SX,SY,3.66),verts=bm.verts)
finish(bm,'Chronosphere','cyan',0.025,1,angle=10,parent='Staff')
for a in (0,90,180,270):
    ax=math.radians(a+45)
    spike('Prong','brass',(SX+0.17*math.cos(ax),SY+0.17*math.sin(ax),3.42),(math.cos(ax+math.pi/2),math.sin(ax+math.pi/2),0),(math.cos(ax),math.sin(ax),0),0.06,0.05,(SX+0.2*math.cos(ax),SY+0.2*math.sin(ax),3.86),(0.06*math.cos(ax),0.06*math.sin(ax),0),'Staff',0)

# ---------------- report tri counts ----------------
dg=bpy.context.evaluated_depsgraph_get(); counts={}; tot=0; PER=[]
for o in OBJS:
    e=o.evaluated_get(dg); m=e.to_mesh(); m.calc_loop_triangles(); n=len(m.loop_triangles); e.to_mesh_clear()
    p=o['part'] or o.name; counts[p]=counts.get(p,0)+n; tot+=n; PER.append((n,o.name))
counts['TOTAL']=tot
json.dump(counts,open(OUT+'/tris.json','w'),indent=1); print('TRIS',counts); agg={}
for n,nm in PER: k=nm.split('.')[0]; agg[k]=agg.get(k,0)+n
print('TRIS top',sorted(agg.items(),key=lambda x:-x[1])[:22])
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/chronos-clean.blend')
