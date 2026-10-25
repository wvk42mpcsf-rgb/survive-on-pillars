
import bpy
from mathutils import Vector
with bpy.data.libraries.load("/home/user/tab/files/game/infinity-tds/infinity-tds.blend") as (a,b): b.objects=a.objects
objs=[o for o in b.objects if o]
for o in objs: bpy.context.collection.objects.link(o)
bpy.context.view_layer.update()
pts=[o.matrix_world@Vector(c) for o in objs for c in o.bound_box]
mn=Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts))); mx=Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)))
print("INFBBOX",mn,mx)
off=Vector((4.4-(mn.x+mx.x)/2, -(mn.y+mx.y)/2, -mn.z))
for o in objs:
    if o.parent is None: o.location+=off
bpy.ops.wm.save_as_mainfile(filepath="/home/user/tab/files/game/chronos-tds/clean/_cmp.blend")
