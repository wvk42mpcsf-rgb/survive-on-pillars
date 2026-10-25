
import bpy
from mathutils.bvhtree import BVHTree
dg=bpy.context.evaluated_depsgraph_get(); T={}
for o in bpy.data.objects:
    if o.type!='MESH' or o.name=='FaceDecal': continue
    e=o.evaluated_get(dg); m=e.to_mesh(); m.transform(o.matrix_world)
    T[o.name]=(BVHTree.FromPolygons([v.co.copy() for v in m.vertices],[list(p.vertices) for p in m.polygons]),o.users_collection[0].name)
    e.to_mesh_clear()
names=sorted(T); out=[]
for i,a in enumerate(names):
    for b in names[i+1:]:
        if T[a][0].overlap(T[b][0]): out.append(a+' x '+b)
print('CLIP',len(out)); print('\n'.join(out))
