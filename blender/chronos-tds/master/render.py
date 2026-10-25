
import bpy, json, numpy as np, math, sys
from mathutils import Vector
M="/home/user/tab/files/game/chronos-tds/master"; W="/home/user/tab/files/game/blessing-refs/w"
args=sys.argv[sys.argv.index('--')+1:]; mode=args[0]
sc=bpy.context.scene
sc.render.engine='BLENDER_WORKBENCH'
sh=sc.display.shading
sh.light='STUDIO'; sh.color_type='TEXTURE'; sh.show_cavity=False; sh.show_shadows=False; sh.show_specular_highlight=False
try: sh.studio_light='paint.sl'
except Exception as ex: print('sl',ex)
sh.background_type='VIEWPORT'; sh.background_color=(0.42,0.42,0.43)
sc.display.render_aa='8'; sc.view_settings.view_transform='Standard'
sc.render.image_settings.file_format='PNG'
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'
def shoot(path,az,cz=0.1,cx=0.0):
    a=math.radians(az); d=30
    cam.location=(cx-d*math.sin(a),-d*math.cos(a),cz)
    direction=Vector((cx,0,cz))-cam.location; cam.rotation_euler=direction.to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=path; bpy.ops.render.render(write_still=True)
views={'front':0,'34':-45,'side':-90,'back':180}
if mode=='turn':
    sc.render.resolution_x=600; sc.render.resolution_y=800; cam.data.ortho_scale=7.0
    for v in args[1].split(','): shoot(f"{M}/renders/_{v}.png",views[v])
elif mode=='close':
    sc.render.resolution_x=800; sc.render.resolution_y=800; cam.data.ortho_scale=3.2
    for v in args[1].split(','): shoot(f"{M}/renders/_close_{v}.png",views[v],cz=1.62)
else:
    scene=json.load(open(W+'/scene.json'))
    # Chronos in the middle; Infinity at -X (viewer left), Tank at +X
    off={'Infinity':-4.9,'Tank':4.9}
    for k,dx in off.items():
        for p in scene[k]:
            z=np.load(p['npz']); P=z['p'].copy(); P[:,0]+=dx; F=z['f']; UV=z['uv']
            me=bpy.data.meshes.new(p['name']); me.from_pydata(P.tolist(),[],F.tolist()); me.update()
            uvl=me.uv_layers.new(); loops=F.reshape(-1)
            uv=UV[loops].copy(); uv[:,1]=1-uv[:,1]; uvl.data.foreach_set('uv',uv.reshape(-1))
            for poly in me.polygons: poly.use_smooth=True
            ob=bpy.data.objects.new(k+p['name'],me); sc.collection.objects.link(ob)
            mat=bpy.data.materials.new(p['name']); mat.use_nodes=True
            bsdf=mat.node_tree.nodes['Principled BSDF']; col=p['color']+[1]; mat.diffuse_color=col
            if p['tex']:
                img=bpy.data.images.load(p['tex']); tn=mat.node_tree.nodes.new('ShaderNodeTexImage'); tn.image=img
                mat.node_tree.links.new(tn.outputs[0],bsdf.inputs['Base Color']); mat.node_tree.nodes.active=tn
            else: bsdf.inputs['Base Color'].default_value=col
            me.materials.append(mat)
    sc.render.resolution_x=1650; sc.render.resolution_y=800; cam.data.ortho_scale=14.4
    shoot(f"{M}/renders/_lineup_front.png",0)
    shoot(f"{M}/renders/_lineup_34.png",-30)
print('RENDER OK')
