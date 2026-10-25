
import bpy, bmesh, math, json, sys
from mathutils import Vector
SW='/home/user/tab/files/game/infinity-tds/singularity/w'
OUT='/home/user/tab/files/game/infinity-tds/sym'
bpy.ops.wm.open_mainfile(filepath=SW+'/in3-build.blend')
def lem(cx,cz,a,y,n):
    pts=[]
    for k in range(n):
        t=2*math.pi*k/n; d=1+math.sin(t)**2
        pts.append(Vector((cx+a*math.cos(t)/d, y, cz+a*math.sin(t)*math.cos(t)/d)))
    return pts
def tube(path,r,nprof,fixed):
    n=len(path); out=[]
    for i,p in enumerate(path):
        T=(path[(i+1)%n]-path[(i-1)%n]).normalized()
        if fixed:
            S=Vector((0,-1,0)); N=S.cross(T).normalized()
        else:
            up=Vector((0,0,1)); S=T.cross(up).normalized(); N=S.cross(T).normalized()
        for j in range(nprof):
            a=2*math.pi*j/nprof; out.append(p+S*math.cos(a)*r+N*math.sin(a)*r)
    return out
rep={}
def fix(objname,path,r,nprof):
    ob=bpy.data.objects[objname]; mw=ob.matrix_world; inv=mw.inverted()
    old=tube(path,r,nprof,False); new=tube(path,r,nprof,True)
    V=[mw@v.co for v in ob.data.vertices]; L=len(old)
    hit=None
    for i0 in range(0,len(V)-L+1):
        if (V[i0]-old[0]).length<1e-4 and all((V[i0+k]-old[k]).length<1e-4 for k in range(L)):
            hit=i0; break
    if hit is None:
        best=min(range(len(V)),key=lambda i:(V[i]-old[0]).length); print('NOMATCH',objname,(V[best]-old[0]).length); return
    for k in range(L): ob.data.vertices[hit+k].co=inv@new[k]
    ob.data.update(); rep[objname+':'+str(round(path[0].y,3))]={'start':hit,'n':L,'total':len(V)}
for n in ('Glow_Head','Core_Head','Glow_Torso'):
    o=bpy.data.objects[n]; print(n,len(o.data.vertices),len(o.data.polygons),[round(x,3) for x in o.matrix_world.translation], o.parent)
mode=sys.argv[-1]
if mode=='fix':
    fix('Glow_Head',lem(0,1.66,0.44,-0.89,64),0.042,8)
    fix('Core_Head',lem(0,1.66,0.44,-0.92,64),0.018,6)
    fix('Glow_Torso',lem(0,0.10,0.30,-0.535,64),0.035,8)
    # back: remove the broken arcs + shards (everything behind y>0.75), add one closed loop, same lemniscate/radius/place
    ob=bpy.data.objects['Glow_Torso']; mw=ob.matrix_world; inv=mw.inverted()
    bm=bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
    dv=[v for v in bm.verts if (mw@v.co).y>0.75]
    ys=[(mw@v.co).y for v in dv]
    rep['back_removed']={'verts':len(dv),'ymin':min(ys),'ymax':max(ys)}
    bmesh.ops.delete(bm,geom=dv,context='VERTS')
    path=lem(0,0.08,0.74,0.92,96); pts=tube(path,0.058,8,True); n=len(path)
    vs=[bm.verts.new(inv@p) for p in pts]; bm.verts.ensure_lookup_table()
    nf=[]
    for i in range(n):
        for j in range(8):
            a=i*8+j; b=i*8+(j+1)%8; c=((i+1)%n)*8+(j+1)%8; d=((i+1)%n)*8+j
            nf.append(bm.faces.new((vs[a],vs[b],vs[c],vs[d])))
    bmesh.ops.recalc_face_normals(bm,faces=nf)
    for f in nf: f.smooth=True; f.material_index=0
    bmesh.ops.triangulate(bm,faces=nf)
    bm.to_mesh(ob.data); bm.free(); ob.data.update()
    rep['back_added_verts']=len(pts)
    print('REP',json.dumps(rep))
    bpy.ops.wm.save_as_mainfile(filepath=OUT+'/in3-fix464.blend')
