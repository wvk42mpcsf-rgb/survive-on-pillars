
import bpy, math, sys
from mathutils import Vector
OUT="/home/user/tab/files/game/chronos-tds/clean"
args=sys.argv[sys.argv.index('--')+1:]
views=args[0].split(','); tag=args[1] if len(args)>1 else ''
sc=bpy.context.scene
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=int(args[2]) if len(args)>2 else 24
sc.cycles.use_denoising=True; sc.render.film_transparent=True
sc.render.resolution_x=1000; sc.render.resolution_y=1400; sc.render.resolution_percentage=100
sc.view_settings.view_transform='Standard'; sc.view_settings.look='None'
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=0.75
for o in [o for o in bpy.data.objects if o.type in('LIGHT','CAMERA')]: bpy.data.objects.remove(o)
def light(name,rot,en):
    l=bpy.data.lights.new(name,'SUN'); l.energy=en; l.angle=math.radians(25)
    o=bpy.data.objects.new(name,l); sc.collection.objects.link(o); o.rotation_euler=rot; return o
cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=float(args[3]) if len(args)>3 else 7.6
co=bpy.data.objects.new('cam',cam); sc.collection.objects.link(co); sc.camera=co
CZ=float(args[4]) if len(args)>4 else 3.25
CX=float(args[5]) if len(args)>5 else 0.0
for v in views:
    for o in [o for o in bpy.data.objects if o.type=='LIGHT']: bpy.data.objects.remove(o)
    yaw={'front':0,'side':90,'back':180,'q34':35}[v]
    a=math.radians(yaw)
    d=Vector((math.sin(a),-math.cos(a),0))  # camera position dir (front = -y)
    co.location=Vector((CX,0,CZ))+d*30; co.rotation_euler=(math.radians(90),0,math.radians(yaw))
    # key light from camera side, upper-left; soft
    light('key',(math.radians(50),0,math.radians(yaw-30)),2.0)
    light('fill',(math.radians(70),0,math.radians(yaw+40)),0.6)
    sc.render.filepath=f"{OUT}/renders/_{tag}{v}.png"
    bpy.ops.render.render(write_still=True); print('WROTE',sc.render.filepath)
