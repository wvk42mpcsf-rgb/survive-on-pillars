# ground.py - lowest point of the posed Sloth v3 meshes (HRP at y=3, floor y=0). Tab, v324.
import numpy as np, fk
PD='/home/user/tab/files/game/avatars3d/sloth/v3/parts/'
FN={'Head':'Head','Torso':'Torso','Right Arm':'RightArm','Left Arm':'LeftArm','Right Leg':'RightLeg','Left Leg':'LeftLeg'}
V={n:np.array([list(map(float,l.split()[1:4])) for l in open(PD+f+'.obj') if l.startswith('v ')])[::3] for n,f in FN.items()}
RI={n:np.linalg.inv(fk.REST[n]) for n in FN}
def posed(frame):
    W=fk.world(frame); return {n:(np.c_[v,np.ones(len(v))]@(W[n]@RI[n]).T)[:,:3] for n,v in V.items()}
def min_y(frame): return min(v[:,1].min() for v in posed(frame).values())
