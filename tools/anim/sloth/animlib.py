
# Sloth R6 animation authoring: per-joint tracks -> baked 30 fps samples.
# Angles in degrees, character space: pitch (about X; + = limb swings FORWARD / torso+head tilt BACK),
# yaw (about Y; + = turn to character's LEFT), roll (about Z). Use side-aware helpers for limbs.
# root also has pos (x,y,z) studs, Roblox axes (y up, -z forward).
import math, json
FPS=30
def ease(kind,a):
    if kind=='lin': return a
    if kind=='const': return 0.0
    if kind=='in': return a*a*a
    if kind=='out': return 1-(1-a)**3
    if kind=='io': return 4*a*a*a if a<.5 else 1-(-2*a+2)**3/2
    if kind=='sio': return -(math.cos(math.pi*a)-1)/2          # sine in-out (floaty)
    if kind=='sin': return 1-math.cos(a*math.pi/2)
    if kind=='sout': return math.sin(a*math.pi/2)
    if kind=='back': c1=1.70158;c3=c1+1; return 1+c3*(a-1)**3+c1*(a-1)**2   # overshoot out
    if kind=='qin': return a*a*a*a
    if kind=='qout': return 1-(1-a)**4
    raise ValueError(kind)
JOINTS=['root','head','ra','la','rl','ll']
def sample(track,t,length,loop):
    # track: list of (t, vec, ease-to-next)
    ks=sorted(track,key=lambda k:k[0])
    if loop:
        t=t%length
        if t<ks[0][0]: # wrap from last key to first+length
            k0=ks[-1]; k1=(ks[0][0]+length,ks[0][1],ks[0][2]); t+=length
            return _seg(k0,k1,t)
        if t>=ks[-1][0]:
            k0=ks[-1]; k1=(ks[0][0]+length,ks[0][1],ks[0][2]); return _seg(k0,k1,t)
    else:
        if t<=ks[0][0]: return list(ks[0][1])
        if t>=ks[-1][0]: return list(ks[-1][1])
    for i in range(len(ks)-1):
        if ks[i][0]<=t<=ks[i+1][0]: return _seg(ks[i],ks[i+1],t)
    return list(ks[-1][1])
def _seg(k0,k1,t):
    d=k1[0]-k0[0]; a=0 if d<=0 else (t-k0[0])/d
    e=ease(k0[2],a)
    return [x+(y-x)*e for x,y in zip(k0[1],k1[1])]
def shift(track,dt,length):
    "delay a looping track by dt (follow-through/overlap)"
    return [((t+dt)%length,v,e) for t,v,e in track]
def mirror_limb(track):
    "mirror a right-limb track to the left side (yaw and roll flip)"
    return [(t,[v[0],-v[1],-v[2]],e) for t,v,e in track]
def bake(anim):
    L=anim['length']; loop=anim['loop']; n=int(round(L*FPS)) + (0 if loop else 1)
    frames=[]
    for i in range(n):
        t=i/FPS; f={}
        for j in JOINTS:
            tr=anim['tracks'].get(j)
            if not tr: f[j]=[0]*(6 if j=='root' else 3); continue
            v=sample(tr,t,L,loop)
            if j=='root' and len(v)==3: v=v+[0,0,0]
            f[j]=v
        frames.append(f)
    return frames
