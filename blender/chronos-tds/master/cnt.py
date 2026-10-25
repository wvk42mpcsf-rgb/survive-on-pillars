
import bpy
dg=bpy.context.evaluated_depsgraph_get(); L=[]
for o in bpy.data.objects:
    if o.type!='MESH': continue
    e=o.evaluated_get(dg); m=e.to_mesh(); m.calc_loop_triangles(); L.append((len(m.loop_triangles),o.name,len(o.data.polygons))); e.to_mesh_clear()
L.sort(reverse=True); print('CNT',L[:30]); print('NUM', sum(t for t,n,p in L if n.startswith('Numeral')))
