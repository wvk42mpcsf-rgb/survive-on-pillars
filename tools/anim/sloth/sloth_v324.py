# sloth_v324.py - Sloth v324 animation set (Tab, Oct 18 2026). Run from files/game/anim/sloth.
# New: whole-body walk/run (head bob + nod, torso twist/roll/dip, arm swing, offset timing), calm-arm tool variants,
# short-drop-friendly fall, landing squash, FLAT hibernate on a pillow (Action4), softer wake.
import math, json, numpy as np, animlib, sloth_spec, fk, stride_v323 as sv
from sloth_spec import R, L, T, H
sample=animlib.sample; shift=animlib.shift
OUT={}

def body_tracks(Lc, lean, twist, roll_head, nod, armA, armOut, armLag, headLag, dip):
    # torso: lean, yaw twist (shoulders turn with the forward arm), pitch dip at each contact
    root=[]
    for k,(a,e) in enumerate([(0.0,'sio'),(0.25,'sio'),(0.5,'sio'),(0.75,'sio')]):
        s = 1 if k in (0,1) else -1
        p = lean - (dip if k in (0,2) else -dip*0.4)
        y = twist*(1 if k==0 else (0 if k in (1,3) else -1))
        root.append((a*Lc, T(p, y, 0, 0, 0, 0), e))
    # head: nods down after each contact (2x per cycle), counter-turns against the torso twist, rolls lazily late
    head=shift([(0.0,H(-8+nod*0.2,-twist*0.6, roll_head),'sio'),(0.25*Lc,H(-8-nod,0,0),'sio'),
                (0.5*Lc,H(-8+nod*0.2,twist*0.6,-roll_head),'sio'),(0.75*Lc,H(-8-nod,0,0),'sio')],headLag,Lc)
    ra=shift([(0.0,R(-armA*0.8,armOut,-6),'sio'),(0.5*Lc,R(armA,armOut*0.6,6),'sio')],armLag,Lc)
    la=shift([(0.0,L(armA,armOut*0.6,6),'sio'),(0.5*Lc,L(-armA*0.8,armOut,-6),'sio')],armLag,Lc)
    return (ra,la),head,root

def loco(Lc, amp, rollA, **kw):
    arms,head,root=body_tracks(Lc, **kw)
    frames,S=sv.make_cycle3(Lc,amp,arms,head,root,rollA=rollA)
    return frames,S

def calm_arms(frames, Lc, swing_r=5, swing_l=9, base_r=10, base_l=8):
    out=[]
    for i,f in enumerate(frames):
        a=i/len(frames); g=dict(f)
        g['ra']=R(base_r - swing_r*math.cos(2*math.pi*(a-0.12)),5,0)
        g['la']=L(base_l + swing_l*math.cos(2*math.pi*(a-0.12)),5,0)
        out.append(g)
    return out

def clean(frames): return [{j:[float(x) for x in f[j]] for j in animlib.JOINTS} for f in frames]

# ---------------- WALK ----------------
LW=0.76   # one full cycle (2 steps) at playback 1.0 = natural for 12 studs/s
FW,SW=loco(LW,44,7,lean=-12,twist=9,roll_head=6,nod=7,armA=26,armOut=7,armLag=0.12,headLag=0.09,dip=3)
# ---------------- RUN (heavier, bouncier, much bigger upper body) ----------------
LR=0.62  # natural for 16.5 studs/s
FR,SR=loco(LR,50,8,lean=-24,twist=15,roll_head=9,nod=12,armA=52,armOut=14,armLag=0.09,headLag=0.07,dip=5)
# bounce: lift the whole body a little at each passing (feet leave the floor for a beat = a jog, not a walk)
for i,f in enumerate(FR):
    a=i/len(FR); f['root'][4]+=0.18*max(0.0,math.sin(4*math.pi*a-0.6))
OUT['Walk']=dict(loop=True,priority='Core',length=LW,frames=FW)
OUT['Run']=dict(loop=True,priority='Core',length=LR,frames=FR)
OUT['WalkTool']=dict(loop=True,priority='Core',length=LW,frames=calm_arms(FW,LW))
OUT['RunTool']=dict(loop=True,priority='Core',length=LR,frames=calm_arms(FR,LR,8,14,14,10))

def bake(name,length,loop,priority,tracks,mask=None):
    a=dict(length=length,loop=loop,priority=priority,tracks=tracks)
    fr=animlib.bake(a)
    d=dict(loop=loop,priority=priority,length=length,frames=fr)
    if mask: d['mask']=mask
    OUT[name]=d

# ---------------- FALL: legs together dangling, arms drift up lazily (no starfish splay) ----------------
Lf=1.6
bake('Fall',Lf,True,'Core',dict(
 root=[(0.0,T(4,0,-2),'sio'),(Lf*0.5,T(7,-3,2),'sio')],
 head=shift([(0.0,H(-16,5,-4),'sio'),(Lf*0.5,H(-10,-5,4),'sio')],0.25,Lf),
 ra=shift([(0.0,R(62,16,-4),'sio'),(Lf*0.5,R(78,20,4),'sio')],0.0,Lf),
 la=shift([(0.0,L(58,16,-4),'sio'),(Lf*0.5,L(74,20,4),'sio')],0.35,Lf),
 rl=[(0.0,R(14,4),'sio'),(Lf*0.5,R(4,5),'sio')],
 ll=[(0.0,L(4,4),'sio'),(Lf*0.5,L(14,5),'sio')],
))
# ---------------- LAND: quick squash + lazy settle (upper body only, so walking legs keep going) ----------------
bake('Land',0.5,False,'Movement',dict(
 root=[(0.0,T(-6,0,0,0,0),'out'),(0.08,T(-20,0,0,0,-0.28),'out'),(0.26,T(-8,0,0,0,0.04),'sio'),(0.5,T(-12,0,0,0,0),'sio')],
 head=[(0.0,H(-8),'out'),(0.12,H(-30),'out'),(0.32,H(-2),'sio'),(0.5,H(-10),'sio')],
 ra=[(0.0,R(30,12),'out'),(0.12,R(-10,22),'out'),(0.3,R(8,6),'sio'),(0.5,R(4,5),'sio')],
 la=[(0.0,L(30,12),'out'),(0.14,L(-10,22),'out'),(0.32,L(8,6),'sio'),(0.5,L(4,5),'sio')],
),mask=['root','head','ra','la'])

# ---------------- HIBERNATE: yawn, wobble, FLOP flat on his back onto the pillow ----------------
LIE_Y=-1.84; LIE_Z=0.0
LIE=T(88,0,0,0,LIE_Y,LIE_Z)
LIE_H=H(6,12,4)              # head sunk into the pillow, turned a little to the side
LIE_RA=R(0,60,-20)           # right arm flopped out on the floor too (sprawled nap)
LIE_LA=L(-55,35,0)           # left arm flopped out on the floor
LIE_RL=R(-7,6,6); LIE_LL=L(-7,4,-4)   # v324 steer: legs/feet resting on the floor
bake('Hibernate',1.8,False,'Action4',dict(
 root=[(0.0,T(-9),'io'),(0.3,T(-16,0,0,0,-0.05),'out'),(0.62,T(12,0,0,0,0.03),'sio'),(0.9,T(16,3,2,0,0.02),'in'),
       (1.3,T(93,0,0,0,LIE_Y-0.03,LIE_Z),'out'),(1.5,T(86,0,0,0,LIE_Y+0.1,LIE_Z),'sio'),(1.8,LIE,'sio')],
 head=[(0.0,H(-14),'io'),(0.3,H(-26),'out'),(0.66,H(30),'sio'),(0.95,H(26,0,4),'in'),(1.3,H(-4,10,2),'out'),(1.52,H(14,16,6),'sio'),(1.8,LIE_H,'sio')],
 ra=[(0.0,R(5,4),'io'),(0.32,R(12,-2),'out'),(0.7,R(160,24),'sio'),(0.92,R(165,26),'in'),(1.32,R(60,10),'out'),(1.55,R(8,66,-16),'sio'),(1.8,LIE_RA,'sio')],
 la=[(0.0,L(3,5),'io'),(0.35,L(10,-2),'out'),(0.75,L(156,22),'sio'),(0.95,L(160,24),'in'),(1.35,L(30,60),'out'),(1.55,L(-40,50),'sio'),(1.8,LIE_LA,'sio')],
 rl=[(0.0,R(0,4),'io'),(0.9,R(0,6),'in'),(1.3,R(18,10),'out'),(1.5,R(-8,9),'sio'),(1.8,LIE_RL,'sio')],
 ll=[(0.0,L(0,4),'io'),(0.95,L(0,6),'in'),(1.32,L(14,6),'out'),(1.52,L(-8,5),'sio'),(1.8,LIE_LL,'sio')],
))
Ls=3.2
def add(v,dv): return [a+b for a,b in zip(v,dv)]
bake('HibernateSleep',Ls,True,'Action4',dict(
 root=[(0.0,LIE,'sio'),(1.4,add(LIE,[0,0,0,0,0.05,0]),'sio')],     # belly breathing
 head=[(0.0,LIE_H,'sio'),(1.5,add(LIE_H,[-3,1,1]),'sio')],
 ra=[(0.0,LIE_RA,'sio'),(1.4,add(LIE_RA,[4,0,0]),'sio')],          # hand rises with the belly
 la=[(0.0,LIE_LA,'sio'),(1.6,add(LIE_LA,[0,-2,0]),'sio')],
 rl=[(0.0,LIE_RL,'sio'),(1.5,LIE_RL,'sio')],
 ll=[(0.0,LIE_LL,'sio'),(1.5,add(LIE_LL,[0,0,-3]),'sio')],
))
# ---------------- WAKE: groggy sit-up, rub, back to the slouch ----------------
bake('HibernateWake',1.2,False,'Action4',dict(
 root=[(0.0,LIE,'in'),(0.42,T(45,0,0,0,-1.05,0.0),'out'),(0.75,T(-14,0,0,0,0.0),'back'),(0.98,T(-6),'sio'),(1.2,T(-9),'sio')],
 head=[(0.0,LIE_H,'in'),(0.45,H(-30,6,4),'out'),(0.8,H(10),'back'),(1.2,H(-14,0,3),'sio')],
 ra=[(0.0,LIE_RA,'in'),(0.45,R(-30,20),'out'),(0.85,R(12,6),'back'),(1.2,R(5,4),'sio')],
 la=[(0.0,LIE_LA,'in'),(0.5,L(-26,20),'out'),(0.9,L(10,6),'back'),(1.2,L(3,5),'sio')],
 rl=[(0.0,LIE_RL,'in'),(0.42,R(-10,8),'out'),(0.75,R(0,4),'sio')],
 ll=[(0.0,LIE_LL,'in'),(0.46,L(-10,8),'out'),(0.8,L(0,4),'sio')],
))
for k in OUT: OUT[k]['fps']=30; OUT[k]['frames']=clean(OUT[k]['frames'])
for k in ('Walk','Run','WalkTool','RunTool'):
    for f in OUT[k]['frames']: f['root'][4]+=0.12   # skin feet are deeper than the R6 box legs: keep toes out of the floor
# ground clamp with the REAL Sloth v3 meshes: during the flop / sit-up nothing goes through the floor
import ground
for k in ('Hibernate','HibernateWake','HibernateSleep'):
    fr=OUT[k]['frames']; lifts=[max(0.0,-ground.min_y(f)-0.12) for f in fr]   # soft contact: up to 0.12 studs of squish into the floor
    sm=[max(lifts[max(0,i-3):i+4]) for i in range(len(fr))]          # widen, then smooth, so the lift eases in/out
    sm=[sum(sm[max(0,i-3):i+4])/len(sm[max(0,i-3):i+4]) for i in range(len(fr))]
    for f,l in zip(fr,sm): f['root'][4]+=l

if __name__=="__main__":
    json.dump(OUT,open("sloth_baked_v324.json","w"))
    print({k:len(v['frames']) for k,v in OUT.items()})
    print("walk step",round(SW/2,2),"run step",round(SR/2,2))
    sv.slip_eval(FW,LW,12,1.0,"v324 walk"); sv.slip_eval(FR,LR,16.5,1.0,"v324 run")
