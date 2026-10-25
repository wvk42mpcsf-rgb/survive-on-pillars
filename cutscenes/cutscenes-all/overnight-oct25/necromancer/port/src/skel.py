
# skel.py — 2D line-art R6-proportioned skeleton puppet (bone ivory, ink outline, soul-green eyes)
import numpy as np, cv2, math
IVORY=np.array([0.93,0.91,0.84],np.float32); SHADE=np.array([0.62,0.62,0.60],np.float32); INKC=np.array([0.05,0.045,0.07],np.float32)
def _rot(v,a): c,s=math.cos(a),math.sin(a); return (v[0]*c-v[1]*s, v[0]*s+v[1]*c)
def puppet(P,u=40,ss=4):
    """P: pose dict of angles (radians, 0 = hanging down / upright): lean, head, shA,elA, shB,elB, hipA,knA, hipB,knB, jaw ; u = px per stud.
    returns RGBA (straight), eyes mask, dict(head=(x,y)) """
    g=P.get
    S=u*ss; Wc=int(9*S); Hc=int(9*S); ox,oy=Wc/2, Hc*0.42
    fill=np.zeros((Hc,Wc),np.float32); line=np.zeros((Hc,Wc),np.float32); eyes=np.zeros((Hc,Wc),np.float32); shade=np.zeros((Hc,Wc),np.float32)
    lean=g("lean",0.0)
    def T(p):  # torso space (studs, y down from torso centre) -> canvas
        q=_rot(p,lean); return (ox+q[0]*S, oy+q[1]*S)
    lw=max(2,int(0.07*S))
    def bone(a,b,w):
        a=np.array(a);b=np.array(b); d=b-a; L=np.linalg.norm(d)+1e-6; n=np.array([-d[1],d[0]])/L
        k1=a+d*0.12; k2=b-d*0.12
        shaft=[k1+n*w*0.30,k2+n*w*0.30,k2-n*w*0.30,k1-n*w*0.30]
        for m,val in ((fill,1.0),):
            cv2.fillPoly(m,[np.int32(shaft)],val,cv2.LINE_AA)
            for c in (a,b):
                for s_ in (-1,1): cv2.circle(m,tuple(np.int32(c+n*w*0.28*s_)),int(w*0.33),val,-1,cv2.LINE_AA)
        cv2.polylines(line,[np.int32(shaft)],True,1.0,lw,cv2.LINE_AA)
        for c in (a,b):
            for s_ in (-1,1): cv2.circle(line,tuple(np.int32(c+n*w*0.28*s_)),int(w*0.33),1.0,lw,cv2.LINE_AA)
        cv2.line(shade,tuple(np.int32(k1-n*w*0.12)),tuple(np.int32(k2-n*w*0.12)),1.0,max(1,int(w*0.18)),cv2.LINE_AA)
    # limbs: chain from a joint
    def limb(root,a1,a2,L1,L2,w):
        p0=np.array(T(root)); d1=_rot((0,1),lean+a1); p1=p0+np.array(d1)*L1*S; d2=_rot((0,1),lean+a1+a2); p2=p1+np.array(d2)*L2*S
        bone(p0,p1,w); bone(p1,p2,w*0.85)
        # hand / foot: three small finger bones
        for k in (-0.35,0,0.35):
            dd=np.array(_rot(d2,k)); cv2.line(line,tuple(np.int32(p2)),tuple(np.int32(p2+dd*0.32*S)),1.0,lw,cv2.LINE_AA); cv2.line(fill,tuple(np.int32(p2)),tuple(np.int32(p2+dd*0.32*S)),1.0,max(1,int(0.06*S)),cv2.LINE_AA)
        return p2
    back=[]; front=[]
    # draw order: back limbs, pelvis+spine+ribs, front limbs, skull
    W_=0.36*S
    hA=limb((0.75,1.05),g("hipA",0.0),g("knA",0.0),1.0,0.95,W_)
    hB=limb((-0.75,1.05),g("hipB",0.0),g("knB",0.0),1.0,0.95,W_)
    # pelvis
    pc=np.array(T((0,0.95)))
    pel=[T((-0.95,0.70)),T((-0.25,0.85)),T((0,0.70)),T((0.25,0.85)),T((0.95,0.70)),T((0.75,1.20)),T((0.2,1.25)),T((0,1.05)),T((-0.2,1.25)),T((-0.75,1.20))]
    cv2.fillPoly(fill,[np.int32(pel)],1.0,cv2.LINE_AA); cv2.polylines(line,[np.int32(pel)],True,1.0,lw,cv2.LINE_AA)
    for s_ in (-1,1): cv2.circle(line,tuple(np.int32(T((0.45*s_,0.98)))),int(0.12*S),1.0,lw,cv2.LINE_AA)
    # spine
    for k in range(7):
        y=-0.95+k*0.25; c=T((0,y)); cv2.ellipse(fill,tuple(np.int32(c)),(int(0.16*S),int(0.09*S)),math.degrees(lean),0,360,1.0,-1,cv2.LINE_AA); cv2.ellipse(line,tuple(np.int32(c)),(int(0.16*S),int(0.09*S)),math.degrees(lean),0,360,1.0,lw,cv2.LINE_AA)
    # ribcage (R6 torso is 2 wide): 4 ribs + sternum + clavicles
    for k in range(4):
        y=-0.70+k*0.27; wdt=0.92-0.06*k
        for s_ in (-1,1):
            pts=[T((0.12*s_,y)),T((0.55*s_*wdt,y-0.10)),T((0.95*s_*wdt,y+0.05)),T((0.85*s_*wdt,y+0.20)),T((0.45*s_*wdt,y+0.12)),T((0.12*s_,y+0.10))]
            cv2.fillPoly(fill,[np.int32(pts)],1.0,cv2.LINE_AA); cv2.polylines(line,[np.int32(pts)],True,1.0,lw,cv2.LINE_AA)
    st=[T((-0.12,-0.80)),T((0.12,-0.80)),T((0.09,0.15)),T((-0.09,0.15))]; cv2.fillPoly(fill,[np.int32(st)],1.0,cv2.LINE_AA); cv2.polylines(line,[np.int32(st)],True,1.0,lw,cv2.LINE_AA)
    for s_ in (-1,1): bone(T((0.12*s_,-0.90)),T((0.95*s_,-0.95)),0.26*S)
    aA=limb((1.05,-0.90),g("shA",0.0),g("elA",0.0),0.95,0.95,0.34*S)
    aB=limb((-1.05,-0.90),g("shB",0.0),g("elB",0.0),0.95,0.95,0.34*S)
    # skull (R6 head: rounded box)
    hc=np.array(T((0,-1.55))); ha=lean+g("head",0.0)
    def Hp(p): q=_rot(p,ha); return (hc[0]+q[0]*S, hc[1]+q[1]*S)
    sk=[Hp((math.cos(a)*0.66*(1 if math.cos(a)>0 else 1)+0.0, math.sin(a)*0.55-0.05)) for a in np.linspace(math.pi,2*math.pi,14)]
    sk+=[Hp((0.62,0.10)),Hp((0.50,0.38)),Hp((0.25,0.48)),Hp((-0.25,0.48)),Hp((-0.50,0.38)),Hp((-0.62,0.10))]
    cv2.fillPoly(fill,[np.int32(sk)],1.0,cv2.LINE_AA); cv2.polylines(line,[np.int32(sk)],True,1.0,lw,cv2.LINE_AA)
    jo=g("jaw",0.0)*0.25
    jw=[Hp((-0.40,0.40+jo)),Hp((0.40,0.40+jo)),Hp((0.34,0.66+jo)),Hp((-0.34,0.66+jo))]
    cv2.fillPoly(fill,[np.int32(jw)],1.0,cv2.LINE_AA); cv2.polylines(line,[np.int32(jw)],True,1.0,lw,cv2.LINE_AA)
    for k in range(-2,3):
        cv2.line(line,tuple(np.int32(Hp((k*0.12,0.40)))),tuple(np.int32(Hp((k*0.12,0.52)))),1.0,max(1,lw//1),cv2.LINE_AA)
        cv2.line(line,tuple(np.int32(Hp((k*0.12,0.40+jo)))),tuple(np.int32(Hp((k*0.12,0.52+jo)))),1.0,max(1,lw//1),cv2.LINE_AA)
    sock=np.zeros_like(fill)
    for s_ in (-1,1):
        cv2.ellipse(sock,tuple(np.int32(Hp((0.26*s_,0.02)))),(int(0.19*S),int(0.17*S)),math.degrees(ha),0,360,1.0,-1,cv2.LINE_AA)
        cv2.circle(eyes,tuple(np.int32(Hp((0.26*s_,0.03)))),int(0.075*S),1.0,-1,cv2.LINE_AA)
    cv2.fillPoly(sock,[np.int32([Hp((0,0.17)),Hp((-0.08,0.31)),Hp((0.08,0.31))])],1.0,cv2.LINE_AA)
    cv2.line(shade,tuple(np.int32(Hp((-0.5,-0.42)))),tuple(np.int32(Hp((0.35,-0.5)))),0.6,max(1,int(0.05*S)),cv2.LINE_AA)
    a=np.clip(np.maximum(fill,line),0,1)
    col=IVORY[None,None]*np.ones((Hc,Wc,1),np.float32)
    col=col*(1-0.35*shade[...,None])+0*shade[...,None]
    col=col*(1-sock[...,None])+INKC*sock[...,None]
    col=col*(1-line[...,None])+INKC*line[...,None]
    out=np.dstack([col,a]); ys,xs=np.nonzero(a>0.02)
    y0,y1,x0,x1=max(ys.min()-ss*3,0),ys.max()+ss*3,max(xs.min()-ss*3,0),xs.max()+ss*3
    out=out[y0:y1,x0:x1]; eyes=eyes[y0:y1,x0:x1]
    h,w=out.shape[:2]; out=cv2.resize(out,(w//ss,h//ss),interpolation=cv2.INTER_AREA); eyes=cv2.resize(eyes,(w//ss,h//ss),interpolation=cv2.INTER_AREA)
    head=((hc[0]-x0)/ss,(hc[1]-y0)/ss)
    return out,eyes,dict(head=head)
