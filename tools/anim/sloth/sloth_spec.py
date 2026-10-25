
from animlib import *
def R(p,o=0,tw=0): return [p,tw,o]          # right limb: pitch fwd, out(away from body), twist
def L(p,o=0,tw=0): return [p,-tw,-o]        # left limb, same meaning mirrored
def T(p=0,y=0,r=0,x=0,h=0,z=0): return [p,y,r,x,h,z]   # root/torso: pitch(+back) yaw(+left) roll, pos
def H(p=0,y=0,r=0): return [p,y,r]
A={}

# ---------------- IDLE: slouched, slow breathing, nods off and snaps awake ----------------
Li=6.0
A['Idle']=dict(length=Li,loop=True,priority='Core',tracks=dict(
 root=[(0.0,T(-9,0,0),'sio'),(1.6,T(-6,1.5,-1, 0,0.02),'sio'),(3.1,T(-10,-1.5,1),'sio'),(4.25,T(-13,0,0, 0,-0.03),'out'),
       (4.45,T(-4,0,0,0,0.04),'out'),(4.8,T(-8,0,0),'sio'),(5.4,T(-9,0,0),'sio')],
 head=[(0.0,H(-14,0,3),'sio'),(1.7,H(-20,-4,4),'sio'),(3.2,H(-30,4,-4),'in'),(4.25,H(-42,6,-7),'out'),
       (4.42,H(6,-3,2),'back'),(4.75,H(-6,0,0),'sio'),(5.3,H(-12,0,2),'sio')],
 ra=[(0.0,R(5,4),'sio'),(1.9,R(9,3,-5),'sio'),(3.4,R(1,5),'in'),(4.3,R(-3,4),'out'),
     (4.5,R(-14,10),'back'),(4.95,R(8,3),'sio'),(5.5,R(4,4),'sio')],
 la=[(0.0,L(3,5),'sio'),(2.1,L(8,3,6),'sio'),(3.6,L(0,6),'in'),(4.3,L(-2,5),'out'),
     (4.55,L(-12,11),'back'),(5.05,L(9,3),'sio'),(5.6,L(3,5),'sio')],
 rl=[(0.0,R(0,4),'sio'),(3.0,R(0,5),'sio')],
 ll=[(0.0,L(0,4),'sio'),(3.0,L(0,5),'sio')],
))

# ---------------- YAWN (idle variant): anticipation hunch, huge overhead stretch, gravity flop, belly scratch ----------------
A['IdleYawn']=dict(length=5.2,loop=False,priority='Idle',tracks=dict(
 root=[(0.0,T(-9),'io'),(0.7,T(-17,0,0,0,-0.05),'io'),(1.5,T(13,0,0,0,0.04),'out'),(2.3,T(15,3,2,0,0.05),'sio'),(2.8,T(14,-2,-2,0,0.05),'in'),
       (3.05,T(-18,0,0,0,-0.06),'out'),(3.4,T(-6),'sio'),(3.8,T(-11),'sio'),(4.6,T(-10,3,0),'sio'),(5.2,T(-9),'sio')],
 head=[(0.0,H(-14),'io'),(0.7,H(-28),'io'),(1.45,H(28,0,0),'out'),(2.0,H(36,4,6),'sio'),(2.8,H(30,-3,-5),'in'),
       (3.1,H(-30),'out'),(3.5,H(-8),'sio'),(4.0,H(-18,8,6),'sio'),(4.7,H(-16,10,6),'sio'),(5.2,H(-14),'sio')],
 ra=[(0.0,R(5,4),'io'),(0.75,R(14,-3),'io'),(1.55,R(165,22),'out'),(2.2,R(172,30),'sio'),(2.6,R(168,26),'sio'),(2.82,R(160,24),'in'),
     (3.05,R(-24,8),'out'),(3.35,R(14,3),'sio'),(3.75,R(28,-28,-10),'sio'),(3.95,R(34,-22,-10),'sio'),(4.15,R(26,-30,-10),'sio'),
     (4.35,R(34,-22,-10),'sio'),(4.6,R(26,-28,-10),'io'),(5.2,R(5,4),'sio')],
 la=[(0.0,L(3,5),'io'),(0.85,L(12,-3),'io'),(1.75,L(160,24),'out'),(2.3,L(170,32),'sio'),(2.7,L(165,28),'in'),
     (2.95,L(158,25),'in'),(3.2,L(-22,9),'out'),(3.55,L(12,3),'sio'),(4.1,L(-2,6),'sio'),(5.2,L(3,5),'sio')],
 rl=[(0.0,R(0,4),'io'),(1.5,R(0,7),'sio'),(2.8,R(0,7),'io'),(3.4,R(0,4),'sio')],
 ll=[(0.0,L(0,4),'io'),(1.5,L(0,7),'sio'),(2.8,L(0,7),'io'),(3.4,L(0,4),'sio')],
))

# ---------------- WALK: hunched lazy waddle, feet plop, arms dangle and lag ----------------
Lw=1.5
def walk_legs(amp,length,ease_fwd='sin',ease_back='io'):
    # right leg: forward contact at 0, back at length/2
    h=length/2
    r=[(0.0,R(amp,3),ease_back),(h,R(-amp,3),ease_fwd)]
    l=[(0.0,L(-amp,3),ease_fwd),(h,L(amp,3),ease_back)]
    return r,l
rl,ll=walk_legs(24,Lw)
def bob(drop,length,lift=0.0,lean=-14,sway=5,twist=7,sag=0.05):
    h=length/2
    return [(0.0,T(lean,-twist*0.3,-sway*0.2,0,-drop),'out'),(0.12*length,T(lean-3,-twist*0.1,sway*0.3,0.06,-drop-sag),'sio'),
            (h*0.5+0.0,T(lean+1,twist*0.4,sway,0.07,lift),'in'),
            (h,T(lean,twist*0.3,sway*0.2,0,-drop),'out'),(h+0.12*length,T(lean-3,twist*0.1,-sway*0.3,-0.06,-drop-sag),'sio'),
            (h+h*0.5,T(lean+1,-twist*0.4,-sway,-0.07,lift),'in')]
A['Walk']=dict(length=Lw,loop=True,priority='Core',tracks=dict(
 root=bob(0.17,Lw),
 head=shift([(0.0,H(-12,4,3),'sio'),(Lw*0.25,H(-18,0,-4),'sio'),(Lw*0.5,H(-12,-4,-3),'sio'),(Lw*0.75,H(-18,0,4),'sio')],0.12,Lw),
 rl=rl, ll=ll,
 # arms: opposite to legs, loose, delayed ~0.2s, with floppy overshoot
 ra=shift([(0.0,R(-16,6,-6),'sio'),(Lw*0.5,R(20,4,4),'sio')],0.22,Lw),
 la=shift([(0.0,L(20,4,4),'sio'),(Lw*0.5,L(-16,6,-6),'sio')],0.22,Lw),
))

# ---------------- RUN: reluctant heavy jog, big flop, head and arms whip late ----------------
Lr=0.9
rl,ll=walk_legs(36,Lr,'sout','io')
A['Run']=dict(length=Lr,loop=True,priority='Core',tracks=dict(
 root=bob(0.38,Lr,lift=0.08,lean=-24,sway=7,twist=12,sag=0.07),
 head=shift([(0.0,H(-4,5,4),'out'),(Lr*0.22,H(-22,0,-2),'sio'),(Lr*0.5,H(-4,-5,-4),'out'),(Lr*0.72,H(-22,0,2),'sio')],0.08,Lr),
 rl=rl, ll=ll,
 ra=shift([(0.0,R(-34,14,-10),'out'),(Lr*0.18,R(-40,18,-12),'sio'),(Lr*0.5,R(44,10,6),'out'),(Lr*0.68,R(50,14,8),'sio')],0.16,Lr),
 la=shift([(0.0,L(44,10,6),'out'),(Lr*0.18,L(50,14,8),'sio'),(Lr*0.5,L(-34,14,-10),'out'),(Lr*0.68,L(-40,18,-12),'sio')],0.16,Lr),
))

# ---------------- JUMP: quick squash, body goes up but arms + head lag behind, then lazily fling up ----------------
A['Jump']=dict(length=0.7,loop=False,priority='Core',tracks=dict(
 root=[(0.0,T(-16,0,0,0,-0.05),'out'),(0.12,T(-22,0,0,0,-0.08),'out'),(0.35,T(8,0,-3),'out'),(0.7,T(4,2,-4),'sio')],
 head=[(0.0,H(-10),'out'),(0.14,H(-30),'out'),(0.42,H(-6,0,4),'back'),(0.7,H(-10,4,6),'sio')],
 ra=[(0.0,R(4,4),'out'),(0.18,R(-38,10),'io'),(0.5,R(140,26),'out'),(0.7,R(150,30),'sio')],
 la=[(0.0,L(4,4),'out'),(0.24,L(-34,10),'io'),(0.58,L(120,22),'out'),(0.7,L(126,26),'sio')],
 rl=[(0.0,R(0,3),'out'),(0.25,R(32,6),'back'),(0.7,R(28,8),'sio')],
 ll=[(0.0,L(0,3),'out'),(0.3,L(-14,10),'back'),(0.7,L(-10,12),'sio')],
))

# ---------------- FALL: unbothered limp starfish, slow wobble ----------------
Lf=1.6
A['Fall']=dict(length=Lf,loop=True,priority='Core',tracks=dict(
 root=[(0.0,T(6,0,-3),'sio'),(Lf*0.5,T(9,-4,3),'sio')],
 head=shift([(0.0,H(-14,6,-6),'sio'),(Lf*0.5,H(-6,-6,6),'sio')],0.25,Lf),
 ra=shift([(0.0,R(150,28),'sio'),(Lf*0.5,R(165,40),'sio')],0.0,Lf),
 la=shift([(0.0,L(150,28),'sio'),(Lf*0.5,L(165,40),'sio')],0.4,Lf),
 rl=[(0.0,R(18,14),'sio'),(Lf*0.5,R(-6,20),'sio')],
 ll=[(0.0,L(-6,20),'sio'),(Lf*0.5,L(18,14),'sio')],
))

# ---------------- HIBERNATE (Sloth blessing): big yawn, flop back onto the pillow, out cold ----------------
LIE=T(88,6,-4,0,-1.88,0.25)
A['Hibernate']=dict(length=1.6,loop=False,priority='Action',tracks=dict(
 root=[(0.0,T(-9),'io'),(0.3,T(-16,0,0,0,-0.05),'out'),(0.6,T(12,0,0,0,0.03),'in'),(0.75,T(16,0,0,0,0.02),'in'),
       (1.2,T(92,6,-4,0,-1.96,0.25),'out'),(1.38,T(84,6,-4,0,-1.80,0.25),'sio'),(1.6,LIE,'sio')],
 head=[(0.0,H(-14),'io'),(0.3,H(-26),'out'),(0.65,H(30),'sio'),(0.9,H(26),'in'),(1.22,H(-4,-22,-18),'out'),(1.42,H(-14,-26,-22),'sio'),(1.6,H(-10,-26,-20),'sio')],
 ra=[(0.0,R(5,4),'io'),(0.32,R(12,-2),'out'),(0.7,R(160,24),'sio'),(0.85,R(165,26),'in'),(1.25,R(40,60),'out'),(1.42,R(-6,80,-42),'sio'),(1.6,R(-4,76,-36),'sio')],
 la=[(0.0,L(3,5),'io'),(0.35,L(10,-2),'out'),(0.75,L(156,22),'sio'),(0.9,L(160,24),'in'),(1.3,L(40,-26,0),'out'),(1.45,L(14,-36,-10),'sio'),(1.6,L(18,-32,-10),'sio')],
 rl=[(0.0,R(0,4),'io'),(0.8,R(0,6),'in'),(1.2,R(-50,12),'out'),(1.4,R(-26,16),'sio'),(1.6,R(-30,15),'sio')],
 ll=[(0.0,L(0,4),'io'),(0.85,L(0,6),'in'),(1.25,L(-46,18),'out'),(1.45,L(-22,22),'sio'),(1.6,L(-28,21),'sio')],
))
Ls=3.0
A['HibernateSleep']=dict(length=Ls,loop=True,priority='Action',tracks=dict(
 root=[(0.0,LIE,'sio'),(1.3,T(91,6,-4,0,-1.84,0.25),'sio')],
 head=[(0.0,H(-10,-26,-20),'sio'),(1.4,H(-4,-24,-18),'sio')],
 ra=[(0.0,R(-4,76,-36),'sio'),(1.5,R(-2,77,-34),'sio')],
 la=[(0.0,L(18,-32,-10),'sio'),(1.35,L(24,-28,-10),'sio')],
 rl=[(0.0,R(-30,15),'sio'),(1.5,R(-30,15),'sio')],
 ll=[(0.0,L(-28,21),'sio'),(1.5,L(-28,21),'sio')],
))
# ---------------- WAKE (when Hibernate ends): groggy sit-up, stretch, back to slouch ----------------
A['HibernateWake']=dict(length=1.3,loop=False,priority='Action',tracks=dict(
 root=[(0.0,LIE,'in'),(0.45,T(40,0,0,0,-1.0,0.1),'out'),(0.8,T(-14,0,0,0,0.0),'back'),(1.05,T(-6),'sio'),(1.3,T(-9),'sio')],
 head=[(0.0,H(-10,-26,-20),'in'),(0.5,H(-30,6,4),'out'),(0.85,H(10),'back'),(1.3,H(-14,0,3),'sio')],
 ra=[(0.0,R(-4,76,-36),'in'),(0.5,R(-30,20),'out'),(0.9,R(12,6),'back'),(1.3,R(5,4),'sio')],
 la=[(0.0,L(18,-32,-10),'in'),(0.55,L(-26,20),'out'),(0.95,L(10,6),'back'),(1.3,L(3,5),'sio')],
 rl=[(0.0,R(-30,15),'in'),(0.45,R(-10,8),'out'),(0.8,R(0,4),'sio')],
 ll=[(0.0,L(-28,21),'in'),(0.5,L(-10,8),'out'),(0.85,L(0,4),'sio')],
))
