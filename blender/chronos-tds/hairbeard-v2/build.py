
import bpy, bmesh, math, os, sys, json
from mathutils import Vector, Matrix
SRC="/home/user/tab/files/game/chronos-tds/hairbeard/chronos-hairbeard-on-r6head.blend"
OUT=os.environ["OUT"]
bpy.ops.wm.open_mainfile(filepath=SRC)
for o in list(bpy.data.objects):
    if o.name!="Head": bpy.data.objects.remove(o, do_unlink=True)
head=bpy.data.objects["Head"]; sc=bpy.context.scene

def cr(pts, n_per=12):
    P=[Vector(p) for p in pts]; P=[P[0]*2-P[1]]+P+[P[-1]*2-P[-2]]
    out=[]
    for i in range(1,len(P)-2):
        p0,p1,p2,p3=P[i-1],P[i],P[i+1],P[i+2]
        for k in range(n_per):
            t=k/n_per; t2=t*t; t3=t2*t
            out.append(0.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t2+(-p0+3*p1-3*p2+p3)*t3))
    out.append(P[-2]); return out
def resample(pl, n):
    L=[0]
    for a,b in zip(pl,pl[1:]): L.append(L[-1]+(b-a).length)
    tot=L[-1]; res=[]; j=0
    for i in range(n):
        d=tot*i/(n-1)
        while j<len(L)-2 and L[j+1]<d: j+=1
        f=(d-L[j])/max(1e-9,L[j+1]-L[j]); res.append(pl[j].lerp(pl[j+1],f))
    return res
def profile(w,t,top=0.62,bot=0.38,bev=0.2):
    C=[Vector((0.5*w,0)),Vector((0,top*t)),Vector((-0.5*w,0)),Vector((0,-bot*t))]
    out=[]
    for i,P in enumerate(C):
        Q=C[i-1]; N=C[(i+1)%4]
        r=bev*min((Q-P).length,(N-P).length)
        a=P+(Q-P).normalized()*r; b=P+(N-P).normalized()*r
        out+= [a, 0.25*a+0.5*P+0.25*b, b]
    return out
def wfun(s, root=0.82, peak=0.3, pw=0.9):
    if s<peak: return root+(1-root)*math.sin(0.5*math.pi*s/peak)
    return max(0.0,(1-(s-peak)/(1-peak)))**pw
def lock(name, pts, W, T, outc=(0,0,0), mode="hair", rings=10, top=0.62, bot=0.38, root=0.82, peak=0.3, pw=0.9, roll=0.0):
    path=resample(cr(pts),rings+1)
    bm=bmesh.new(); prev_side=None; ringsV=[]
    for i,p in enumerate(path[:-1]):
        s=i/rings
        tng=(path[i+1]-path[i-1]) if i>0 else (path[1]-path[0]); tng.normalize()
        if mode=="hair": out=(p-Vector(outc)).normalized()
        else:
            c=Vector((0,outc[1],p.z)); out=(p-c); out.z=0; out.normalize()
        side=tng.cross(out); 
        if side.length<1e-4: side=prev_side
        side.normalize()
        if prev_side is not None and side.dot(prev_side)<0: side=-side
        prev_side=side.copy(); up=side.cross(tng).normalized()
        if up.dot(out)<0: up=-up; side=-side
        if roll: 
            R=Matrix.Rotation(roll*s,3,tng); side=R@side; up=R@up
        f=wfun(s,root,peak,pw)
        ring=[bm.verts.new(p+side*q.x+up*q.y) for q in profile(W*f,T*max(f,0.05),top,bot)]
        ringsV.append(ring)
    tip=bm.verts.new(path[-1]); n=len(ringsV[0])
    for a,b in zip(ringsV,ringsV[1:]):
        for j in range(n): bm.faces.new((a[j],a[(j+1)%n],b[(j+1)%n],b[j]))
    for j in range(n): bm.faces.new((ringsV[-1][j],ringsV[-1][(j+1)%n],tip))
    bm.faces.new(list(reversed(ringsV[0])))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); return o


def cyl(phi,r,z):
    a=math.radians(phi); return (math.sin(a)*r,-math.cos(a)*r,z)
hair=[]
# --- 3 swept-back fringe locks ---
for x,Wd in [(-0.31,0.50),(0.0,0.55),(0.31,0.50)]:
    def fyy(xx,off): return -math.sqrt(max(0.0,0.36-xx*xx))-off
    pts=[(x*0.85,fyy(x*0.85,-0.14),0.36),(x,fyy(x,0.05),0.53),(x*1.05,fyy(x*1.05,0.0),0.68),(x*1.12,-0.30,0.735),(x*1.22,0.12,0.72),(x*1.32,0.50,0.56),(x*1.4,0.70,0.36)]
    hair.append(lock(f"Fringe_{len(hair)}",pts,Wd,0.21,outc=(0,0,0.0),rings=10,peak=0.4,pw=0.85,top=0.66,bot=0.26,root=0.55))
# --- 2 side tufts framing the face ---
for sx in (-1,1):
    pts=[(sx*0.40,-0.22,0.52),(sx*0.62,-0.35,0.26),(sx*0.63,-0.42,-0.02),(sx*0.57,-0.53,-0.24)]
    hair.append(lock(f"SideTuft_{'L' if sx<0 else 'R'}",pts,0.40,0.22,outc=(0,0,0.1),rings=8,peak=0.3,pw=0.8))
# --- 4 big flowing back locks from the crown ---
for ph,Wd,tipz in [(-60,0.62,-0.40),(-20,0.62,-0.72),(20,0.62,-0.72),(60,0.62,-0.40)]:
    s=1 if ph>0 else -1
    zs=[0.70,0.62,0.32,-0.04,tipz*0.7,tipz]; rs=[0.40,0.60,0.70,0.71,0.71,0.76 if abs(ph)<40 else 0.72]; fs=[0.55,0.85,1.0,1.04,1.07,1.12]
    pts=[cyl(180+ph*f,r,z) for z,r,f in zip(zs,rs,fs)]
    hair.append(lock(f"BackLock_{len(hair)}",pts,Wd,0.28,outc=(0,0,0.0),rings=10,peak=0.32,pw=0.8))

# --- scalp cap ---
bm=bmesh.new(); bm.from_mesh(head.data)
bmesh.ops.scale(bm,vec=(1.05,1.05,1.05),verts=bm.verts)
p0=Vector((0,-0.63,0.30)); d=Vector((0,0.43,-0.96)); nrm=Vector((1,0,0)).cross(d).normalized()
if nrm.y<0: nrm=-nrm
geom=bm.verts[:]+bm.edges[:]+bm.faces[:]
bmesh.ops.bisect_plane(bm,geom=geom,plane_co=p0,plane_no=nrm,clear_inner=True)
geom=bm.verts[:]+bm.edges[:]+bm.faces[:]
bmesh.ops.bisect_plane(bm,geom=geom,plane_co=Vector((0,0,-0.44)),plane_no=Vector((0,0,1)),clear_inner=True)
bmesh.ops.dissolve_limit(bm,angle_limit=math.radians(4),verts=bm.verts[:],edges=bm.edges[:])
cap_me=bpy.data.meshes.new("Cap"); bm.to_mesh(cap_me); bm.free()
cap=bpy.data.objects.new("HairCap",cap_me); sc.collection.objects.link(cap)
m=cap.modifiers.new("s","SOLIDIFY"); m.thickness=0.04; m.offset=-1; m.use_even_offset=True
bpy.context.view_layer.objects.active=cap; cap.select_set(True)
bpy.ops.object.modifier_apply(modifier="s")

# --- beard: 5 connected wedge chunks + 2-piece moustache ---
beard=[]
bc=(0,0.0,0)
def fy(x,off): return -math.sqrt(max(0.0,0.36-x*x))-off
for sx in (-1,1):
    beard.append(lock(f"Beard_Jaw_{'L' if sx<0 else 'R'}",[(sx*0.46,-0.14,0.14),(sx*0.58,-0.36,-0.18),(sx*0.46,-0.64,-0.48),(sx*0.24,-0.84,-0.86)],0.54,0.27,outc=bc,mode="beard",rings=8,peak=0.35,root=0.7,pw=0.85))
    beard.append(lock(f"Beard_Cheek_{'L' if sx<0 else 'R'}",[(sx*0.27,fy(0.27,-0.10),-0.26),(sx*0.27,-0.70,-0.54),(sx*0.15,-0.81,-0.88),(sx*0.05,-0.85,-1.16)],0.48,0.28,outc=bc,mode="beard",rings=8,peak=0.3,root=0.8,pw=0.85))
beard.append(lock("Beard_Center",[(0,-0.48,-0.30),(0,-0.64,-0.40),(0,-0.74,-0.60),(0,-0.84,-0.96),(0,-0.88,-1.40)],0.48,0.30,outc=bc,mode="beard",rings=9,peak=0.3,root=0.85,pw=0.8))
for sx in (-1,1):
    xs=[-0.03,0.12,0.27,0.38]; zs=[-0.06,-0.11,-0.20,-0.34]; offs=[0.0,0.05,0.06,0.06]
    beard.append(lock(f"Mustache_{'L' if sx<0 else 'R'}",[(sx*x,fy(x,o),z) for x,z,o in zip(xs,zs,offs)],0.20,0.13,outc=bc,mode="beard",rings=7,peak=0.35,root=0.45,pw=0.9))
white=bpy.data.materials.new("Hair_White"); white.diffuse_color=(1,1,1,1); white.use_nodes=True
bsdf=white.node_tree.nodes["Principled BSDF"]; bsdf.inputs["Base Color"].default_value=(1,1,1,1); bsdf.inputs["Roughness"].default_value=0.5
def finish(objs,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join()
    o=bpy.context.active_object; o.name=name; o.data.name=name
    o.data.materials.clear(); o.data.materials.append(white)
    for p in o.data.polygons: p.use_smooth=True
    wn=o.modifiers.new("wn","WEIGHTED_NORMAL"); wn.keep_sharp=True; wn.weight=80
    bpy.ops.object.modifier_apply(modifier="wn")
    o.parent=head; return o
H=finish(hair+[cap],"Chronos_Hair"); Bd=finish(beard,"Chronos_Beard")
# R6 torso check (top at z=-0.5, 2x1x2)
bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,-1.5)); t=bpy.context.active_object; t.scale=(2,1,2); t.name="R6_Torso_check"
tm=bpy.data.materials.new("TorsoGrey"); tm.diffuse_color=(0.55,0.55,0.58,1); t.data.materials.append(tm)
clip=[v.co for v in Bd.data.vertices if (Bd.matrix_world@v.co).z<-0.5 and abs((Bd.matrix_world@v.co).x)<1 and abs((Bd.matrix_world@v.co).y)<0.5]
cliph=[v.co for v in H.data.vertices if (H.matrix_world@v.co).z<-0.5 and abs((H.matrix_world@v.co).x)<1 and abs((H.matrix_world@v.co).y)<0.5]
def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
info={"hair_tris":tris(H),"beard_tris":tris(Bd),"beard_verts_in_torso":len(clip),"hair_verts_in_torso":len(cliph),
 "beard_min_y_below_neck":min([(Bd.matrix_world@v.co).y for v in Bd.data.vertices if (Bd.matrix_world@v.co).z<-0.5] or [0]),
 "beard_max_y_below_neck":max([(Bd.matrix_world@v.co).y for v in Bd.data.vertices if (Bd.matrix_world@v.co).z<-0.5] or [0]),
 "hair_min_y_below_neck":min([(H.matrix_world@v.co).y for v in H.data.vertices if (H.matrix_world@v.co).z<-0.5] or [9])}
info["cap_tris"]=tris(bpy.data.objects["Chronos_Hair"]) if False else None
info["total"]=info["hair_tris"]+info["beard_tris"]; print("INFO",json.dumps(info))
json.dump(info,open(OUT+"/tris.json","w"),indent=1)
bpy.ops.wm.save_as_mainfile(filepath=OUT+"/chronos-hairbeard-v2.blend")
# OBJ export of hair+beard (head space)
bpy.ops.object.select_all(action='DESELECT'); H.select_set(True); Bd.select_set(True)
bpy.ops.wm.obj_export(filepath=OUT+"/Chronos_HairBeard_v2.obj",export_selected_objects=True,export_materials=True,apply_modifiers=True,forward_axis='NEGATIVE_Y',up_axis='Z')
