# stride_v323.py - longer-stride Sloth walk/run with ground-matched stance (Tab, Oct 18 2026, v323).
# Run from files/game/anim/sloth (needs animlib, sloth_spec, fk). Writes sloth_baked_v323.json (Walk, Run).
import math, json, copy, numpy as np, animlib, sloth_spec, fk
R=sloth_spec.R; L_=sloth_spec.L
Lw=1.5; Lr=0.9
def leg_bottom(W,leg):
    M=W[leg]; pts=[M@np.array([sx*0.5,-1,sz*0.5,1]) for sx in(-1,1) for sz in(-1,1)]
    c=M@np.array([0,-1,0,1])
    return c[:3], min(p[1] for p in pts), pts

def make_cycle3(L,amp,arm_tr,head_tr,bob_tr,rollA=6,stance_out=3,ob=0.0,phase_shift=0.0):
    N=int(round(L*30)); S=2*2*math.sin(math.radians(amp)); frames=[]
    legname={'rl':'Right Leg','ll':'Left Leg'}
    def mk(side,th,o): return (R if side=='rl' else L_)(th,o)
    for i in range(N):
        t=i/30; a=i/N
        rootv=list(animlib.sample(bob_tr,t,L,True)); rootv[4]=0.0
        rootv[2]=-rollA*math.sin(2*math.pi*(a+phase_shift))
        f={'root':rootv,'head':animlib.sample(head_tr,t,L,True),'ra':animlib.sample(arm_tr[0],t,L,True),'la':animlib.sample(arm_tr[1],t,L,True),'rl':[0,0,0],'ll':[0,0,0]}
        if a<0.5: st,sw,b='rl','ll',a*2
        else: st,sw,b='ll','rl',(a-0.5)*2
        o_sw=stance_out+ob*math.sin(math.pi*b)
        W=fk.world(f,hrp=fk.CF(0,3,0))
        hipz=0.5*((W['Right Leg']@np.array([0,1,0,1]))[2]+(W['Left Leg']@np.array([0,1,0,1]))[2])
        tgt_st=hipz-S/2+S*b; tgt_sw=hipz-(tgt_st-hipz)
        th={st:math.degrees(math.asin(-(tgt_st-hipz)/2)), sw:math.degrees(math.asin(-(tgt_sw-hipz)/2))}
        for it in range(8):
            f[st]=mk(st,th[st],stance_out); f[sw]=mk(sw,th[sw],o_sw)
            W=fk.world(f,hrp=fk.CF(0,3,0))
            for side,tg in ((st,tgt_st),(sw,tgt_sw)):
                z=leg_bottom(W,legname[side])[0][2]
                th[side]+=math.degrees((z-tg)/2/max(0.3,math.cos(math.radians(th[side]))))
        f[st]=mk(st,th[st],stance_out); f[sw]=mk(sw,th[sw],o_sw)
        W=fk.world(f,hrp=fk.CF(0,3,0))
        miny=min(leg_bottom(W,'Right Leg')[1],leg_bottom(W,'Left Leg')[1]); f['root'][4]=-miny
        frames.append(f)
    return frames,S

def gaps(fw):
    g=[]
    for i,f in enumerate(fw):
        W=fk.world(f); r=leg_bottom(W,'Right Leg')[1]; l=leg_bottom(W,'Left Leg')[1]
        g.append(round((l-r) if i<len(fw)/2 else (r-l),3))
    return g

def slip_eval(frames,L,spd,pb,label=''):
    # play frames at pb while HRP moves at spd; stance = lowest foot corner; slip = its world z speed
    N=len(frames); T=L/pb; nt=int(T*30*4); sl=[]
    for k in range(nt):
        t=k/(30*4); ta=(t*pb)%L; i=int(ta*30)%N; j=(i+1)%N; u=ta*30-int(ta*30)
        def lerp(fa,fb): return {jn:[x+(y-x)*u for x,y in zip(fa[jn],fb[jn])] for jn in fa}
        dt=1/120
        def footpos(tt):
            ta=(tt*pb)%L; i=int(ta*30)%N; j=(i+1)%N; u=ta*30-int(ta*30)
            f={jn:[x+(y-x)*u for x,y in zip(frames[i][jn],frames[j][jn])] for jn in frames[i]}
            W=fk.world(f,hrp=fk.CF(0,3,-spd*tt))
            r=leg_bottom(W,'Right Leg'); l=leg_bottom(W,'Left Leg')
            return (r if r[1]<l[1] else l), ('r' if r[1]<l[1] else 'l')
        (p0,_,_),s0=footpos(t); (p1,_,_),s1=footpos(t+dt)
        if s0==s1: sl.append(abs(p1[2]-p0[2])/dt)
    v=np.mean(sl); tstep=L/2/pb
    print(f"{label:10} spd {spd} pb {pb}: mean stance-foot slip {v:.2f} studs/s = {v*tstep:.2f} studs/step ({100*v/spd:.0f}% of speed), {1/tstep:.2f} steps/s")
    return v*tstep

def walk_parts2():
    head=animlib.shift([(0.0,sloth_spec.H(-13,3,2),'sio'),(Lw*0.25,sloth_spec.H(-17,0,-3),'sio'),(Lw*0.5,sloth_spec.H(-13,-3,-2),'sio'),(Lw*0.75,sloth_spec.H(-17,0,3),'sio')],0.12,Lw)
    ra=animlib.shift([(0.0,R(-22,6,-6),'sio'),(Lw*0.5,R(27,4,4),'sio')],0.22,Lw)
    la=animlib.shift([(0.0,L_(27,4,4),'sio'),(Lw*0.5,L_(-22,6,-6),'sio')],0.22,Lw)
    root=sloth_spec.bob(0.0,Lw)
    return (ra,la),head,root

def run_parts2():
    head=animlib.shift([(0.0,sloth_spec.H(-4,5,4),'out'),(Lr*0.22,sloth_spec.H(-22,0,-2),'sio'),(Lr*0.5,sloth_spec.H(-4,-5,-4),'out'),(Lr*0.72,sloth_spec.H(-22,0,2),'sio')],0.08,Lr)
    k=1.15
    ra=animlib.shift([(0.0,R(-34*k,14,-10),'out'),(Lr*0.18,R(-40*k,18,-12),'sio'),(Lr*0.5,R(44*k,10,6),'out'),(Lr*0.68,R(50*k,14,8),'sio')],0.16,Lr)
    la=animlib.shift([(0.0,L_(44*k,10,6),'out'),(Lr*0.18,L_(50*k,14,8),'sio'),(Lr*0.5,L_(-34*k,14,-10),'out'),(Lr*0.68,L_(-40*k,18,-12),'sio')],0.16,Lr)
    root=sloth_spec.bob(0.0,Lr,lift=0.0,lean=-24,sway=7,twist=12,sag=0.0)
    return (ra,la),head,root

def clean(frames): return [{j:[float(x) for x in f[j]] for j in animlib.JOINTS} for f in frames]

if __name__=="__main__":
    arms,head,root=walk_parts2(); FW,_=make_cycle3(Lw,46,arms,head,root,rollA=6)
    arms,head,root=run_parts2(); FR,_=make_cycle3(Lr,50,arms,head,root,rollA=7)
    B=json.load(open("sloth_baked.json"))
    slip_eval(B["Walk"]["frames"],1.5,18,1.0,"OLD walk"); slip_eval(B["Run"]["frames"],0.9,24.75,1.0,"OLD run")
    slip_eval(FW,Lw,12,2.0,"NEW walk"); slip_eval(FR,Lr,16.5,1.6,"NEW run")
    json.dump({"Walk":{"loop":True,"priority":"Core","length":Lw,"fps":30,"frames":clean(FW)},"Run":{"loop":True,"priority":"Core","length":Lr,"fps":30,"frames":clean(FR)}},open("sloth_baked_v323.json","w"))
