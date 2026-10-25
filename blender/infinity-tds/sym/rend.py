
import bpy, math, sys
from mathutils import Vector
SW='/home/user/tab/files/game/infinity-tds/singularity/w'
blend,tag=sys.argv[-2],sys.argv[-1]
bpy.ops.wm.open_mainfile(filepath=blend)
keep=['Head','Torso','Glow_Head','Core_Head','Glow_Torso']
for o in list(bpy.data.objects):
    if o.name not in keep: bpy.data.objects.remove(o)
def emis(name,rgb,s):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear()
    e=nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=(*rgb,1); e.inputs[1].default_value=s
    o=nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(e.outputs[0],o.inputs[0]); return m
def texm(name,path):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree
    b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(path)
    nt.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=0.7; return m
srgb=lambda c:(c/255)**2.2
G=emis('g',(srgb(200),srgb(110),srgb(255)),3.0); Cm=emis('c',(srgb(246),srgb(226),srgb(255)),3.0)
for n,o in [(n,bpy.data.objects[n]) for n in keep]:
    o.data.materials.clear()
    o.data.materials.append(G if n.startswith('Glow') else Cm if n.startswith('Core') else texm(n,f'{SW}/C_{n}.png'))
    for p in o.data.polygons: p.material_index=0
sc=bpy.context.scene; sc.render.engine='BLENDER_EEVEE_NEXT'; sc.render.resolution_x=560; sc.render.resolution_y=420
sc.eevee.use_bloom=True if hasattr(sc.eevee,'use_bloom') else None
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0.35,0.37,0.42,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.0
L=bpy.data.lights.new('l','SUN'); L.energy=3; lo=bpy.data.objects.new('l',L); sc.collection.objects.link(lo); lo.rotation_euler=(math.radians(60),0,math.radians(20))
cd=bpy.data.cameras.new('c'); cd.type='ORTHO'; cam=bpy.data.objects.new('c',cd); sc.collection.objects.link(cam); sc.camera=cam
def shot(name,pos,target,scale):
    cam.location=Vector(pos); d=Vector(target)-cam.location
    cam.rotation_euler=d.to_track_quat('-Z','Y').to_euler(); cd.ortho_scale=scale
    sc.render.filepath=f'/home/user/tab/files/game/infinity-tds/sym/r_{tag}_{name}.png'; bpy.ops.render.render(write_still=True)
shot('visor',(0,-5,1.66),(0,0,1.66),1.25)
shot('chest',(0,-5,0.10),(0,0,0.10),1.0)
shot('back',(0,5,0.08),(0,0,0.08),2.0)
