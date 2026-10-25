
import bpy, sys, numpy as np, bmesh
argv=sys.argv[sys.argv.index("--")+1:]; inp,out=argv[0],argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=inp)
obs=[o for o in bpy.data.objects if o.type=="MESH"]
print("OBJS",[(o.name,len(o.data.polygons),tuple(o.matrix_world.to_translation()), len(o.data.materials)) for o in obs])
o=obs[0]; me=o.data; me.transform(o.matrix_world); o.matrix_world.identity()
# image
mat=me.materials[0]; imgs=[n.image for n in mat.node_tree.nodes if n.type=="TEX_IMAGE" and n.image]
for n in mat.node_tree.nodes:
    if n.type=="TEX_IMAGE": print("TEX",n.name,n.image.name,n.image.size[:], [l.to_socket.name for l in n.outputs[0].links])
img=imgs[0]; W,H=img.size; px=np.array(img.pixels[:],dtype=np.float32).reshape(H,W,4)
np.save(out+"_tex.npy",(px[::-1,:,:3]*255).astype(np.uint8))
uvl=me.uv_layers.active.data
F=len(me.polygons); cen=np.zeros((F,3)); col=np.zeros((F,3)); nrm=np.zeros((F,3)); area=np.zeros(F)
for p in me.polygons:
    cen[p.index]=p.center; nrm[p.index]=p.normal; area[p.index]=p.area
    uv=np.mean([uvl[i].uv[:] for i in p.loop_indices],axis=0)
    x=int(min(W-1,max(0,uv[0]*W))); y=int(min(H-1,max(0,uv[1]*H)))
    col[p.index]=px[y,x,:3]
v=np.array([vv.co[:] for vv in me.vertices])
print("BBOX",v.min(0),v.max(0),"F",F)
np.savez(out+"_faces.npz",cen=cen,col=col,nrm=nrm,area=area)
