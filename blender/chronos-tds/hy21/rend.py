
import bpy, sys, os
argv=sys.argv[sys.argv.index("--")+1:]
blend,outp,res,samples,views=argv[0],argv[1],argv[2],int(argv[3]),argv[4].split(',')
bpy.ops.wm.open_mainfile(filepath=blend)
exec(open('/home/user/tab/files/game/phantom-tds/w/rend.py').read())
rx,ry=[int(v) for v in res.split('x')]
setup_render((rx,ry),samples)
def glare(on=True,thr=0.9,mix_=-0.80,size=7):
    sc=bpy.context.scene; sc.use_nodes=True; nt=sc.node_tree
    for n in list(nt.nodes): nt.nodes.remove(n)
    rl=nt.nodes.new('CompositorNodeRLayers'); co=nt.nodes.new('CompositorNodeComposite')
    gl=nt.nodes.new('CompositorNodeGlare'); gl.glare_type='FOG_GLOW'; gl.threshold=thr; gl.mix=mix_; gl.size=size; gl.quality='HIGH'
    nt.links.new(rl.outputs['Image'],gl.inputs[0]); nt.links.new(gl.outputs[0],co.inputs[0])
glare()
V={'front':((0,-13.6,1.0),(0,0,0.55),45),'side':((13.6,-0.3,1.0),(0,0,0.55),45),'back':((0,13.6,1.0),(0,0,0.55),45),
   'q34':((-7.8,-10.0,2.6),(0,0,0.55),45),'face':((-1.4,-5.6,2.1),(0,0,1.75),55),'backclose':((1.5,8,2.2),(0,0,1.2),50),
   'rside':((-13.6,-0.3,1.0),(0,0,0.55),45)}
for v in views:
    loc,tgt,lens=V[v]
    shoot(cam('c'+v,loc,tgt,lens=lens),f'{outp}-{v}.png')
