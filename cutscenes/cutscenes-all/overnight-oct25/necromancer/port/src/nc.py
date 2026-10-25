
# nc.py — NECROMANCER "KILL FEED" v2 as a ScreenGui layer scene (Tab, Oct 25 2026)
import sys, math, os, pickle, numpy as np, cv2
TDIR="/home/user/tab/tasks/c6cc5a96-77ad-4f08-9251-6e05a8bb45fb"; OLD="/home/user/tab/tasks/5d441a96-065f-47bb-80eb-a639b8d5f41c"
sys.path.insert(0,TDIR)
import lay, sc, dsp, skel, dummy
from sc import rgba, over, ease, clamp, outexp
W,H,FPS=1280,720,30
def outback(x,s=1.8): x=clamp(x)-1; return 1+x*x*((s+1)*x+s)
SOUL=(0.31,1.0,0.55); BONE=(0.93,0.91,0.85); PALE=(0.80,0.92,0.86); PINK=(1.0,0.27,0.70); NIGHT=(0.035,0.03,0.06)
E=[1.20,2.15,3.00,3.75,4.40,4.95,5.43,5.85]
NAMES=["noob_master69","xX_Slayer_Xx","Guest_4821","bacon_hair","ProGamer2013","sk8rboi_77","ItsJustLuca","DaveTheBrave"]
CONV=0.38; TRAVEL=0.95; ARR=[e+CONV+TRAVEL for e in E]
T_L1=7.35; T_L1OUT=9.35; T_WIND=9.40; T_SLAM=9.78; T_RISE0=10.30; RISE_DT=0.18; RISE_D=0.80
T_L2=11.25; T_RISEW=11.95; T_L2OUT=13.25; T_CROUCH=13.20; T_LEAP0=13.45; LEAP_DT=0.19; LEAP_D=0.58
T_HIT=T_LEAP0+7*LEAP_DT+LEAP_D-0.02
T_REV=T_HIT+2/FPS; T_TITLE=T_REV+0.45; T_FADE=T_REV+3.9; T_END=T_FADE+0.5
NF=int(T_END*FPS)
# skeleton slots: (x, ground y, scale, pose) — varied depth/size/pose
SKP=[(165,690,1.18,"claw"),(1110,684,1.10,"tilt"),(405,606,0.80,"slouch"),(880,604,0.84,"rise"),(330,650,0.98,"drag"),(955,646,0.95,"slouch"),(70,600,0.66,"tilt"),(1215,598,0.62,"claw")]
REVP=[(95,690,1.05,"claw"),(1185,688,1.05,"tilt"),(232,640,0.86,"drag"),(1050,642,0.86,"slouch"),(350,606,0.70,"tilt"),(930,606,0.70,"claw"),(465,588,0.56,"slouch"),(815,588,0.56,"drag")]
SKPOSE={
 "rise":dict(lean=0.0,head=-0.15,shA=-2.75,elA=0.25,shB=2.6,elB=-0.3,hipA=-0.1,hipB=0.1),
 "claw":dict(lean=0.08,head=0.25,shA=-2.3,elA=-0.6,shB=0.9,elB=0.9,hipA=-0.2,knA=0.2,hipB=0.15),
 "slouch":dict(lean=0.18,head=0.35,shA=-0.25,elA=-0.25,shB=0.30,elB=0.35,hipA=-0.15,knA=0.25,hipB=0.12,knB=0.1,jaw=0.6),
 "tilt":dict(lean=-0.1,head=-0.45,shA=-0.6,elA=-1.1,shB=0.15,elB=0.1,hipA=-0.25,hipB=0.2,jaw=1.0),
 "drag":dict(lean=0.3,head=0.2,shA=-0.05,elA=0.0,shB=1.4,elB=0.6,hipA=-0.35,knA=0.5,hipB=0.25),
 "crouch":dict(lean=0.0,head=0.1,shA=-0.9,elA=-1.2,shB=0.9,elB=1.2,hipA=-1.7,knA=2.4,hipB=1.7,knB=-2.4),
 "leap":dict(lean=0.0,head=-0.1,shA=-2.2,elA=0.4,shB=2.2,elB=-0.4,hipA=-0.75,knA=0.9,hipB=0.75,knB=-0.9,jaw=1.0),
}
K=[
 (0.0, dict(head=(0.12,0,0),armA=(0,0,0.08),armB=(0,0,-0.08))),
 (1.3, dict(head=(0.12,0,0),armA=(0,0,0.08),armB=(0,0,-0.08))),
 (3.0, dict(head=(-0.22,0,0),armA=(-2.85,0,0.18),armB=(0.05,0,-0.12))),
 (9.38,dict(head=(-0.25,0,0),armA=(-2.95,0,0.15),armB=(0.05,0,-0.12))),
 (9.60,dict(head=(-0.35,0,0),armA=(-3.05,0,0.12),armB=(-3.0,0,-0.12),torso=(-0.12,0,0))),
 (9.80,dict(head=(-0.45,0,0),armA=(-0.40,0,0.18),armB=(-0.35,0,-0.18),torso=(0.55,0,0),legA=(-0.1,0,0.28),legB=(-0.1,0,-0.28))),
 (10.05,dict(head=(-0.45,0,0),armA=(-0.40,0,0.18),armB=(-0.35,0,-0.18),torso=(0.55,0,0),legA=(-0.1,0,0.28),legB=(-0.1,0,-0.28))),
 (10.55,dict(head=(-0.15,0,0),armA=(-2.45,0,0.70),armB=(-2.45,0,-0.70),torso=(-0.06,0,0),legA=(0,0,0.18),legB=(0,0,-0.18))),
 (13.20,dict(head=(-0.10,0,0),armA=(-2.55,0,0.65),armB=(-2.55,0,-0.65),torso=(-0.06,0,0),legA=(0,0,0.18),legB=(0,0,-0.18))),
 (13.45,dict(head=(0.05,0,0),armA=(-1.55,0,0.05),armB=(-0.25,0,-0.35),torso=(0.12,0,0),legA=(0,0,0.18),legB=(0,0,-0.18))),
 (T_HIT,dict(head=(0.05,0,0),armA=(-1.55,0,0.05),armB=(-0.25,0,-0.35),torso=(0.12,0,0),legA=(0,0,0.18),legB=(0,0,-0.18))),
 (T_REV,dict(head=(-0.12,0,0),armA=(-2.3,0,0.75),armB=(-2.3,0,-0.75),torso=(-0.05,0,0),legA=(0,0,0.18),legB=(0,0,-0.18))),
 (99,dict(head=(-0.12,0,0),armA=(-2.3,0,0.75),armB=(-2.3,0,-0.75),torso=(-0.05,0,0),legA=(0,0,0.18),legB=(0,0,-0.18))),
]
PARTN=["head","armA","armB","legA","legB","torso"]
def pose_at(t):
    for (t0,p0),(t1,p1) in zip(K[:-1],K[1:]):
        if t0<=t<t1:
            q=(t-t0)/(t1-t0); q=ease(q) if (t1-t0)>0.3 else 1-(1-q)**3
            return {n:tuple(p0.get(n,(0,0,0))[i]*(1-q)+p1.get(n,(0,0,0))[i]*q for i in range(3)) for n in PARTN}
    return {n:K[-1][1].get(n,(0,0,0)) for n in PARTN}
def gy_at(x): return float(578-34*math.exp(-((x-640)/260.0)**2)+6*math.sin((x+100)*0.013))
MOONX,MOONY=455,232
SP={}
def build(AS):
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
    t_=np.clip(yy/520,0,1)[...,None]; sky=np.array((0.030,0.025,0.065))*(1-t_)+np.array((0.11,0.105,0.16))*t_
    AS.img("sky",np.dstack([sky,np.ones((H,W))]),maxpx=1024,meta={"desc":"night sky gradient"})
    rs=np.random.default_rng(2)
    for k in range(2):
        m=np.zeros((H,W),np.float32)
        for i in range(70):
            x,y,b=rs.uniform(0,W),rs.uniform(0,440),rs.uniform(0.35,1.0); cv2.circle(m,(int(x*4),int(y*4)),int(rs.uniform(2,6)),b,-1,cv2.LINE_AA,shift=2)
        AS.img("stars%d"%k,rgba(PALE,np.clip(cv2.GaussianBlur(m,(0,0),0.6)*1.6,0,1)),maxpx=1024,meta={"desc":"star field half %d (two halves cross-fade = twinkle)"%k})
    A=pickle.load(open(OLD+"/n_assets.pkl","rb")); f32=lambda a:a.astype(np.float32)/255
    moon=f32(A["moon"]); mf=f32(A["moonfill"])
    AS.img("moon",over(rgba((0.045,0.05,0.08),mf*0.92),rgba((1,1,1),np.clip(moon*1.25,0,1))),meta={"desc":"engraved line-art moon (tint)"}); SP["moon"]=moon.shape[1]
    AS.img("radial",sc.radial(256,2.0),meta={"desc":"soft radial glow (tint)"})
    # clouds (wisps that cross the moon)
    for k in range(3):
        n=sc._noise(256,40+k,5); n=cv2.resize(n,(1024,160)); prof=np.exp(-((np.arange(160)-80)/38.0)**2)[:,None]
        xs=np.linspace(0,1,1024)[None,:]; edge=np.clip(np.minimum(xs,1-xs)*6,0,1)
        AS.img("cloud%d"%k,rgba((0.16,0.15,0.22),np.clip((n-0.42)*2.2,0,1)*prof*edge),maxpx=1024,meta={"desc":"cloud wisp"})
    # far hills + trees
    FAR=np.zeros((H,W+300),np.float32); X=np.arange(-200,W+500); r=np.random.default_rng(5); xs_=np.linspace(-100,W+400,12); ys_=478+r.normal(0,10,12)
    Y=np.interp(X,xs_,ys_); cv2.fillPoly(FAR,[np.int32(np.vstack([np.stack([X+150,Y],1),[[W+500,H],[-200,H]]]))],1.0,cv2.LINE_AA)
    def tree(m,x,y,h,seed):
        rr=np.random.default_rng(seed)
        def br(x,y,a,L,w,d):
            if d==0 or L<4: return
            x2,y2=x+math.cos(a)*L,y+math.sin(a)*L; cv2.line(m,(int(x*4),int(y*4)),(int(x2*4),int(y2*4)),1.0,max(1,int(w*4)),cv2.LINE_AA,shift=2)
            for k in range(rr.integers(2,4)): br(x2,y2,a+rr.uniform(-0.75,0.75),L*rr.uniform(0.55,0.75),w*0.62,d-1)
        br(x,y,-math.pi/2+rr.normal(0,0.08),h*0.38,h*0.06,6)
    tree(FAR,330,486,150,3); tree(FAR,1210,482,110,8); tree(FAR,910,480,70,13); tree(FAR,60,484,95,21)
    far=FAR[330:,:]; AS.img("hills",rgba((0.055,0.05,0.09),far),maxpx=1024,meta={"desc":"far hills + dead trees (parallax 0.45)"}); SP["hills"]=(far.shape[1],far.shape[0])
    G=np.zeros((H-480,W+260),np.float32); X=np.arange(0,W+260); gy=578-34*np.exp(-((X-130-640)/260.0)**2)+6*np.sin((X-30)*0.013)-480
    cv2.fillPoly(G,[np.int32(np.vstack([np.stack([X,gy],1),[[W+260,H],[0,H]]]))],1.0,cv2.LINE_AA)
    rim=np.clip(G-np.roll(G,3,axis=0),0,1)
    AS.img("ground",over(rgba(NIGHT,G),rgba(PALE,rim*0.35)),maxpx=1024,meta={"desc":"graveyard ground w/ moonlit rim (parallax 0.8)"}); SP["ground"]=(G.shape[1],G.shape[0])
    STONES=[(80,64,40,-8,0),(205,52,34,6,1),(470,58,38,-4,0),(560,40,30,10,2),(735,46,34,-7,0),(820,60,40,5,1),(1110,70,44,-10,0),(1235,50,34,8,2),(15,40,30,4,2),(1010,42,30,-3,0)]
    SP["stones"]=[]
    for i,(x,h,w,tilt,kind) in enumerate(STONES):
        m=np.zeros((h+20,w+20),np.float32); cx=(w+20)//2
        if kind==1: cv2.rectangle(m,(cx-5,10),(cx+5,h+10),1.0,-1); cv2.rectangle(m,(cx-w//2+4,22),(cx+w//2-4,32),1.0,-1)
        else:
            cv2.rectangle(m,(10,10+w//2),(10+w,h+10),1.0,-1); cv2.ellipse(m,(cx,10+w//2),(w//2,w//2),0,180,360,1.0,-1,cv2.LINE_AA)
            if kind==2: cv2.rectangle(m,(10,10+w//2-4),(10+w,h+10),1.0,-1)
        M=cv2.getRotationMatrix2D((m.shape[1]/2,m.shape[0]),tilt,1.0); m=cv2.warpAffine(m,M,(m.shape[1],m.shape[0])); rm=np.clip(m-np.roll(m,2,axis=0),0,1)
        AS.img("stone%d"%i,over(rgba((0.02,0.018,0.035),m),rgba(PALE,rm*0.5)),meta={"desc":"gravestone"}); SP["stones"].append((x,m.shape[1],m.shape[0]))
    # fog bands (tileable horizontally)
    fn=sc._noise(256,7,5); fn=np.tile(cv2.resize(fn,(1024,256)),(1,1))
    for k,(hgt,col) in enumerate(((92,(0.42,0.40,0.52)),(120,(0.40,0.40,0.52)))):
        tex=cv2.resize(fn[:, :] if k==0 else np.roll(fn,300,1),(1024,hgt)); prof=np.exp(-((np.arange(hgt)-hgt/2)/(hgt*0.28))**2)[:,None]
        AS.img("fog%d"%k,rgba(col,np.clip((tex-0.35)*2.0,0,1)*prof),maxpx=1024,meta={"desc":"fog band (tileable horizontally; two copies side by side scroll)"})
    # summoning circle flipbook: draw-in (17 frames) + rotation loop (19 frames)
    RUN=[]
    def circle_mask(tt,draw,R=300):
        S=2; n=R*2+40; m=np.zeros((n*S,n*S),np.float32); c=(n*S//2,n*S//2); end=int(360*draw)
        for rr,th in [(R,3),(R-14,1.5),(R*0.62,2.5),(R*0.62-10,1)]:
            cv2.ellipse(m,c,(int(rr*S),int(rr*S)),-90+tt*20*(1 if rr>R*0.7 else -1),0,end,1.0,int(th*S),cv2.LINE_AA)
        if draw>0.4:
            q=clamp((draw-0.4)/0.6); pts=[]
            for k in range(5): a=-math.pi/2+k*4*math.pi/5; pts.append((c[0]+math.cos(a)*R*0.60*S,c[1]+math.sin(a)*R*0.60*S))
            for k in range(5):
                p0=pts[k]; p1=pts[(k+1)%5]; e=q*5-k
                if e<=0: break
                e=min(e,1); p1=(p0[0]+(p1[0]-p0[0])*e,p0[1]+(p1[1]-p0[1])*e); cv2.line(m,(int(p0[0]),int(p0[1])),(int(p1[0]),int(p1[1])),1.0,int(2*S),cv2.LINE_AA)
        nr=28
        for k in range(int(nr*draw)):
            a=k/nr*2*math.pi+math.radians(tt*20); x=c[0]+math.cos(a)*(R-7)*S; y=c[1]+math.sin(a)*(R-7)*S; g_=(k*7)%5
            p1=(x+math.cos(a+1.57)*5*S,y+math.sin(a+1.57)*5*S); p2=(x-math.cos(a+1.57)*5*S,y-math.sin(a+1.57)*5*S)
            cv2.line(m,(int(p1[0]),int(p1[1])),(int(p2[0]),int(p2[1])),1.0,int(1.6*S),cv2.LINE_AA)
            if g_<3: cv2.line(m,(int(p1[0]),int(p1[1])),(int(x+math.cos(a)*4*S),int(y+math.sin(a)*4*S)),1.0,int(1.6*S),cv2.LINE_AA)
        m=cv2.resize(m,(n,n),interpolation=cv2.INTER_AREA); sq=cv2.resize(m,(n,int(n*0.24)),interpolation=cv2.INTER_AREA)
        sq=np.pad(sq,((20,20),(0,0))); gl=cv2.GaussianBlur(sq,(0,0),7)
        return over(rgba(SOUL,np.clip(gl*2.2,0,0.8)),rgba((0.8,1.0,0.88),np.clip(sq*1.4,0,1)))
    fr=[circle_mask(i/30*0.0+0.0,ease(i/16)) for i in range(17)]
    per=360/28/20  # seconds for one rune step
    fr+=[circle_mask(per*i/19,1.0) for i in range(19)]
    SP["circle_n"]=(fr[0].shape[1],fr[0].shape[0])
    AS.flip("circle",fr,fps=30,maxframe=512,meta={"desc":"summoning circle on the ground (perspective-squashed): frames 0-16 draw-in, 17-35 rotation loop @30fps"})
    # necromancer flipbook (grey R6 dummy, soul-green rim), feet anchored at frame bottom-centre
    keys=[]; fmap=[]
    for fi in range(NF):
        t=fi/FPS
        trans=(1.3<=t<3.0) or (9.38<=t<10.6) or (13.2<=t<13.5) or (T_HIT<=t<T_REV+0.3)
        tq=(round(t*15)/15) if trans else t
        p=pose_at(tq)
        key=tuple(round(v,2) for n in PARTN for v in p[n])
        if key not in keys: keys.append(key)
        fmap.append(keys.index(key))
    # rebuild pose per key
    poses={}
    for fi in range(NF):
        k=fmap[fi]
        if k not in poses:
            t=fi/FPS; trans=(1.3<=t<3.0) or (9.38<=t<10.6) or (13.2<=t<13.5) or (T_HIT<=t<T_REV+0.3)
            poses[k]=pose_at((round(t*15)/15) if trans else t)
    CW,CH=440,480; frs=[]; hands=[]
    for k in range(len(keys)):
        d=dsp.sprite(poses[k],yaw=0.0,pitch=0.06,px=62,style="grey",body=(0.44,0.45,0.50),rimcol=SOUL,light=(-0.45,0.55,1.0),rimdir=(0.8,-1))
        im=over(d["glow"]*np.array([1,1,1,0.9],np.float32),d["body"]); al=im[...,3]
        rows=np.nonzero(al.max(1)>0.5)[0]; foot=rows[-1]; cols=np.nonzero(al[foot-3:foot+1].max(0)>0.3)[0]; fx=(cols.min()+cols.max())/2 if len(cols) else im.shape[1]/2
        cv=np.zeros((CH,CW,4),np.float32); ox=int(CW/2-fx); oy=int(CH-14-foot)
        y0,x0=max(oy,0),max(ox,0); y1,x1=min(oy+im.shape[0],CH),min(ox+im.shape[1],CW)
        cv[y0:y1,x0:x1]=im[y0-oy:y1-oy,x0-ox:x1-ox]; frs.append(cv)
        hp=d["pts"].get("armA"); hands.append((hp[0]+ox-CW/2, hp[1]+oy-(CH-14)))
    AS.flip("necro",frs,fps=None,maxframe=340,meta={"desc":"the necromancer: grey R6 placeholder dummy, soul-green rim; one frame per pose (15 fps during moves); feet at frame bottom-centre (14px up)"})
    SP["necro"]=dict(fmap=fmap,hands=hands,size=(CW,CH))
    # skeletons
    SP["sk"]={}
    for n,p in SKPOSE.items():
        o,e,pt=skel.puppet(p,u=40); col=o.copy(); col[...,:3]=col[...,:3]*(1-e[...,None])+np.array(SOUL)*e[...,None]
        AS.img("sk_"+n,col,meta={"desc":"line-art R6 skeleton, pose "+n})
        SP["sk"][n]=dict(native=(o.shape[1],o.shape[0]),head=pt["head"])
        if n=="leap":
            ol=cv2.GaussianBlur(cv2.dilate(o[...,3],np.ones((7,7),np.uint8)),(0,0),3)
            AS.img("sk_leap_aura",rgba(SOUL,np.clip(ol*1.2,0,0.85)),meta={"desc":"green aura behind a leaping skeleton"})
            AS.img("sk_leap_ghost",rgba((1,1,1),o[...,3]),meta={"desc":"skeleton silhouette for trails (tint)"})
    o,e,pt=skel.puppet(SKPOSE["leap"],u=118); col=o.copy(); col[...,:3]=col[...,:3]*(1-e[...,None])+np.array(SOUL)*e[...,None]
    AS.img("sk_leap_big",col,meta={"desc":"close-up leaping skeleton (clean line art) for the last pounce at camera"}); SP["sk"]["leap_big"]=dict(native=(o.shape[1],o.shape[0]),head=pt["head"])
    AS.img("eyeglow",sc.radial(64,3.0),meta={"desc":"eye glow (tint SOUL)"})
    hands_=[f32(h) for h in A["hand"]]; SP["hand"]=(hands_[0].shape[1],hands_[0].shape[0])
    AS.flip("hand",hands_,meta={"desc":"skeletal hand clawing out of the ground, 8 curl frames"})
    AS.img("glowdot",sc.glowdot(64,(0.85,1.0,0.9),SOUL),meta={"desc":"soul / orb core"})
    AS.img("dot",sc.glowdot(16,(1,1,1),(1,1,1),cr=0.35))
    tw,th_=256,32; yb,xb=np.mgrid[0:th_,0:tw].astype(np.float32); u=xb/tw; half=1+13*u; dy=np.abs(yb-th_/2+0.5)
    AS.img("soultrail",over(rgba(SOUL,np.clip((half-dy)/2,0,1)*u**1.3*0.9),rgba((0.85,1,0.9),np.clip((half*0.4-dy)/1.5+0.5,0,1)*u**2)),meta={"desc":"comet tail (right end = head), rotate along the path"})
    AS.img("ring",sc.ring(512,0.025,(1,1,1)),meta={"desc":"thin ring (tint)"})
    bn=np.zeros((24,64),np.float32); cv2.line(bn,(12,12),(52,12),1.0,6,cv2.LINE_AA)
    for x in (10,54):
        for y in (8,16): cv2.circle(bn,(x,y),5,1.0,-1,cv2.LINE_AA)
    AS.img("bone",over(rgba((0.05,0.045,0.07),cv2.dilate(bn,np.ones((3,3),np.uint8))),rgba(BONE,bn)),meta={"desc":"bone shard"})
    AS.solid("solid")
    vig=0.55*np.clip(np.sqrt(((xx-W/2)/(W/2))**2+((yy-H/2)/(H/2))**2)/1.42,0,1)**2.0
    AS.img("vignette",rgba((0,0,0),vig),maxpx=512)
    gr=[]
    for k in range(4):
        n_=np.random.default_rng(k).standard_normal((256,256)).astype(np.float32)
        gr.append(np.dstack([np.repeat((n_>0).astype(np.float32)[...,None],3,2),np.clip(np.abs(n_)*0.5,0,1)]))
    AS.flip("grain",gr,fps=15,maxframe=256,meta={"desc":"film grain, ScaleType=Tile TileSize 256px"})
    # HUD: kill feed
    sk=np.zeros((256,256),np.float32); n=256
    cv2.circle(sk,(n//2,int(n*0.42)),int(n*0.36),1.0,-1,cv2.LINE_AA); cv2.rectangle(sk,(int(n*0.30),int(n*0.55)),(int(n*0.70),int(n*0.86)),1.0,-1,cv2.LINE_AA)
    for ex in (0.36,0.64): cv2.circle(sk,(int(n*ex),int(n*0.47)),int(n*0.11),0.0,-1,cv2.LINE_AA)
    cv2.fillPoly(sk,[np.int32([(n*0.5,n*0.58),(n*0.45,n*0.68),(n*0.55,n*0.68)])],0.0,cv2.LINE_AA)
    for tx in (0.40,0.50,0.60): cv2.line(sk,(int(n*tx),int(n*0.74)),(int(n*tx),int(n*0.86)),0.0,int(n*0.03),cv2.LINE_AA)
    AS.img("skull",rgba((1,1,1),cv2.resize(sk,(64,64),interpolation=cv2.INTER_AREA)),meta={"desc":"kill-feed skull icon (tint)"})
    SP["names"]=[]
    for i,nm in enumerate(NAMES):
        im=sc.textimg(nm,"oswald",52,col=(1,1,1),track=0.5); AS.img("name%d"%i,im,meta={"text":nm,"font":"Oswald 52","robloxFont":"Enum.Font.Oswald — could be a TextLabel"}); SP["names"].append((im.shape[1],im.shape[0]))
        im2=sc.textimg(nm,"oswald",24,col=(1,1,1),track=0.5,outline=2,ocol=(0,0,0)); AS.img("tag%d"%i,im2,meta={"text":nm,"font":"Oswald 24 + black outline","robloxFont":"Enum.Font.Oswald + UIStroke"})
    im=sc.textimg("fell","oswald",44,col=(1,1,1)); AS.img("fell",im,meta={"text":"fell","font":"Oswald 44","robloxFont":"Enum.Font.Oswald"}); SP["fell"]=(im.shape[1],im.shape[0])
    # lines
    def letters(txt,font,size,glow=0):
        L,LW=sc.letters(txt,font,size,1.0); out=[]
        for i,l in enumerate(L):
            if l is None: out.append(None); continue
            m,x=l; im=rgba((1,1,1),np.pad(m,6)); n_="%s_%02d"%(font+str(size),i)
            AS.img(n_,im,meta={"text":txt[i],"font":font+" %d"%size}); out.append((n_,x,im.shape[1],im.shape[0]))
            if glow: AS.img(n_+"_g",rgba((1,1,1),np.clip(cv2.GaussianBlur(np.pad(m,30),(0,0),glow)*2.0,0,0.9)),meta={"desc":"glow behind letter"})
        return out,LW
    SP["L1"],_=letters("You let them fall.","pirata",96)
    SP["L2a"],SP["L2aW"]=letters("I let them","pirata",84)
    SP["L2b"],SP["L2bW"]=letters("RISE.","rocker",190,glow=12)
    for n_ in list(AS.a):
        m=AS.a[n_]["meta"]
        if m.get("font","").startswith("pirata"): m["robloxFont"]="Pirata One not in Roblox — shipped as images (closest Enum.Font.Fondamento / GrenzeGotisch)"
        if m.get("font","").startswith("rocker"): m["robloxFont"]="New Rocker not in Roblox — shipped as images (closest Enum.Font.GrenzeGotisch)"
    T_=sc.text_mask("NECROMANCER","rocker",104,5.0); T_=np.pad(T_,30)
    tl=over(rgba(SOUL,np.clip(cv2.GaussianBlur(T_,(0,0),9)*1.6,0,0.85)),rgba((0.88,1.0,0.92),T_))
    AS.img("title",tl,meta={"text":"NECROMANCER","font":"New Rocker 104 + green glow","robloxFont":"Enum.Font.GrenzeGotisch closest — shipped as image"}); SP["title"]=(T_.shape[1],T_.shape[0])
    tag=sc.text_mask("MYTHICAL","oswald",30,7.0); tw=tag.shape[1]+40; th2=tag.shape[0]+16
    pill=np.zeros((th2+8,tw+8),np.float32)
    cv2.rectangle(pill,(4+th2//2,4),(4+tw-th2//2,4+th2),1.0,-1,cv2.LINE_AA); cv2.circle(pill,(4+th2//2,4+th2//2),th2//2,1.0,-1,cv2.LINE_AA); cv2.circle(pill,(4+tw-th2//2,4+th2//2),th2//2,1.0,-1,cv2.LINE_AA)
    tg=np.zeros_like(pill); y0_=(pill.shape[0]-tag.shape[0])//2; x0_=(pill.shape[1]-tag.shape[1])//2; tg[y0_:y0_+tag.shape[0],x0_:x0_+tag.shape[1]]=tag
    AS.img("tag",over(rgba(PINK,pill),rgba((1,1,1),tg)),meta={"text":"MYTHICAL","font":"Oswald 30 on pink pill","robloxFont":"Enum.Font.Oswald"}); SP["tag"]=(pill.shape[1],pill.shape[0])
    AS.img("backing",sc.radial(256,2.4,(0,0,0)),meta={"desc":"soft dark backing behind big text"})
    rp=np.random.default_rng(12)
    SP["SPK"]=[[(rp.uniform(-40,40),rp.uniform(-14,14),rp.uniform(0,0.22),rp.normal(0,1)) for _ in range(7)] for _ in NAMES]
    SP["DIRT"]=[[(rp.uniform(-1,1),rp.uniform(-1.4,-0.5),rp.uniform(4,9)) for _ in range(8)] for _ in range(8)]
    SP["EYES"]=[(rp.uniform(40,W-40),rp.uniform(560,640),rp.uniform(0.25,0.6),rp.uniform(0,6.28)) for _ in range(20)]
    SP["BONEB"]=[(rp.uniform(0,6.283),rp.uniform(300,1300),rp.uniform(30,64),rp.uniform(0,6.28)) for _ in range(22)]

def shake(t,amp,freq=23.0,seed=0):
    return (amp*(math.sin(t*freq+seed)*0.6+math.sin(t*freq*1.71+seed*2.3)*0.4), amp*(math.sin(t*freq*1.33+seed*1.7)*0.6+math.sin(t*freq*2.13+seed)*0.4))
def scene(R):
    for fi in range(NF):
        t=fi/FPS; R.begin(fi); frame(R,t,fi)
def frame(R,t,fi):
    turn=ease((t-T_SLAM)/1.5); rev=t>=T_REV
    push=1.0+0.22*ease(t/7.6) if t<T_SLAM else (1.22-0.22*outexp((t-T_SLAM)/0.7) if t<T_LEAP0 else 1.0+0.06*ease((t-T_LEAP0)/1.5))
    if rev: push=1.0+0.035*ease((t-T_REV)/4.5)
    panx=40*math.sin(t*0.33+0.6)-40*math.sin(0.6)
    crane=80*(1-ease(t/7.2)) if t<T_SLAM else 0.0
    def P(x,y,f): return x-panx*f, y+crane*f
    shk=0.0
    if T_SLAM<=t<T_SLAM+0.6: shk=14*math.exp(-(t-T_SLAM)/0.18)
    for i in range(8):
        ts=T_RISE0+i*RISE_DT
        if ts<=t<ts+0.3: shk+=3*math.exp(-(t-ts)/0.1)
    if T_HIT<=t<T_HIT+0.5: shk+=18*math.exp(-(t-T_HIT)/0.15)
    sx,sy=shake(t,shk,33,3)
    zz=push; dx=sx+(640-640)*(1-zz); dy=sy+(420-360)*(1-zz); R.camera(zz,dx,dy)
    def cam(p): return ((p[0]-640)*zz+640+dx,(p[1]-360)*zz+360+dy)
    # ---- world
    x,y=P(640,360,0.1); R.D("sky","sky",x,y,W*1.12,H*1.12,z=0)
    tw=0.5+0.5*math.sin(t*2.1)
    R.D("stars0","stars0",x,y,W*1.12,H*1.12,a=0.35+0.45*tw,z=0.1); R.D("stars1","stars1",x,y,W*1.12,H*1.12,a=0.8-0.45*tw,z=0.1)
    mx,my=P(MOONX,MOONY,0.2); mcol=tuple(np.array(PALE)*(1-turn*0.6)+np.array(SOUL)*turn*0.6)
    R.D("moonhalo","radial",mx,my,1100,1100,a=0.16+0.10*turn,tint=mcol,z=0.2)
    R.D("moonhalo2","radial",mx,my,620,620,a=0.28+0.1*turn,tint=mcol,z=0.25)
    ms=SP["moon"]*0.86; R.D("moon","moon",mx,my,ms,ms,a=0.92,tint=mcol,z=0.3)
    for k,(yy_,sp,ph,a_) in enumerate(((175,26,0,0.85),(268,-18,500,0.7),(330,34,900,0.6))):
        cx_=((ph+t*sp)%2200)-460; cx_,cy_=P(cx_,yy_,0.3)
        R.D("cloud%d"%k,"cloud%d"%k,cx_,cy_,1000,150,a=a_,z=0.4)
    hw,hh=SP["hills"]; x,y=P(640+150-150,330+hh/2,0.45); R.D("hills","hills",x+ (W+300)/2-640-150+0,y,hw,hh,z=1)
    for k in range(2):
        ox=(t*14)%1280; x_,y_=P(-ox+k*1280+640,500,0.55); R.D("fogfar%d"%k,"fog0",x_,y_,1282,92,a=0.55,z=1.2)
    gw,gh=SP["ground"]; x,y=P(640,480+gh/2,0.8); R.D("ground","ground",x,y,gw,gh,z=2)
    for i,(sx_,w_,h_) in enumerate(SP["stones"]):
        x_,y_=P(sx_,gy_at(sx_)-h_/2+8,0.8); R.D("stone%d"%i,"stone%d"%i,x_,y_,w_,h_,z=2.1)
    cd=ease((t-T_SLAM)/0.55)
    if t>=T_SLAM:
        cg=(1.0+1.2*math.exp(-(t-T_SLAM)/0.3))*(0.75+0.25*math.sin(t*5))
        if T_L2<=t<T_L2OUT: cg*=0.6
        q=t-T_SLAM; fr=min(16,int(q*30)) if q<17/30 else 17+int((q*30-17)%19)
        cw,ch=SP["circle_n"]; x_,y_=P(640,gy_at(640)+6,0.8)
        R.D("circle","circle",x_,y_,cw,ch,a=clamp(0.55*cg),frame=fr,z=2.5)
        R.D("circleglow","radial",x_,y_,620,200,a=0.4*cd,tint=SOUL,z=2.4)
        R.D("underlight","radial",x_,620,1500,800,a=0.12*turn,tint=SOUL,z=2.3)
    # necromancer
    nf=SP["necro"]["fmap"][int(round(t*FPS))] if int(round(t*FPS))<NF else SP["necro"]["fmap"][-1]
    CW,CH=SP["necro"]["size"]; fx,fy=P(640,gy_at(640)+4,0.8)
    bob=math.sin((t-T_REV)*2.2)*3 if rev else 0
    R.D("necro","necro",fx,fy-(CH-14)+CH/2+bob,CW,CH,frame=nf,z=3)
    hx,hy=SP["necro"]["hands"][nf]; hand=(fx+hx,fy+hy+bob)
    n_arr=sum(1 for a in ARR if t>=a)
    orb=hand
    if 1.25<=t<T_SLAM+0.05:
        r=7+2.6*n_arr+1.5*math.sin(t*8); ox,oy=hand[0],hand[1]-r*0.8
        if t>=T_SLAM-0.2: oy=hand[1]
        R.D("orb","glowdot",ox,oy,r*7,r*7,z=3.5)
        for k in range(min(12,4+n_arr)):
            a=t*3.2+k*2.4; rr=r*1.9+6*math.sin(t*2+k)
            R.D("orbit%d"%k,"dot",ox+math.cos(a)*rr,oy+math.sin(a)*rr*0.6,5,5,tint=SOUL,z=3.6)
        orb=(ox,oy)
    if T_SLAM<=t<T_SLAM+1.0:
        q=t-T_SLAM; x_,y_=P(640,gy_at(640),0.8)
        for j,(Rr,d) in enumerate(((700,0.9),(460,0.7))):
            p=clamp(q/d)
            if p<1: r=Rr*outexp(p); R.D("slamring%d"%j,"ring",x_,y_,2*r,2*r*0.22,a=(1-p),tint=SOUL,z=2.6)
        R.D("slamglow","radial",x_,y_,700,350,a=0.8*math.exp(-q/0.15),tint=SOUL,z=2.6)
    # skeletons
    for i,(x0,by0,sc0,pz) in enumerate(SKP):
        x,by,scl,pz2=(REVP[i] if rev else (x0,by0,sc0,pz))
        f=0.6+0.4*min(1,scl)  # parallax by depth
        ts=T_RISE0+i*RISE_DT
        if t<ts-0.05: continue
        tl=T_LEAP0+i*LEAP_DT
        if T_CROUCH<=t<T_REV and t>=tl+LEAP_D: continue
        depth=clamp((1.15-scl)/0.55)   # far = 1
        tint=tuple(1.0-0.45*depth*np.array((1.0,0.95,0.8)))
        r=1.0
        if rev: kind=pz2
        elif t>=tl: kind=None
        elif t>=T_CROUCH-0.02*i: kind="crouch"
        else:
            r=clamp((t-ts)/RISE_D); kind="rise" if t<ts+RISE_D+0.25 else pz2
        X,BY=P(x,by,f)
        if kind:
            nw,nh=SP["sk"][kind]["native"]; w,h=nw*scl,nh*scl
            rr=1-(1-r)**2.2 if not rev else 1.0
            top=BY-h+(1-rr)*(h*0.92); bob=0 if r<1 else math.sin(t*3+i)*2
            top+=bob; vis=min(h,BY+2-top)
            if vis>1:
                R.D("sk%d"%i,"sk_"+kind,X,top+vis/2,w,vis,tint=tint,cropy=vis/h,z=4+scl)
                hx_,hy_=SP["sk"][kind]["head"]; eyy=top+hy_*scl
                if eyy<BY: R.D("sk%d_eye"%i,"eyeglow",X+(hx_-nw/2)*scl,eyy,70*scl,40*scl,a=0.9*(1-0.4*depth),tint=SOUL,z=4.01+scl)
            if not rev and t<ts+RISE_D+0.5:
                q=t-ts
                if q>=0:
                    R.D("sk%d_burst"%i,"radial",X,BY,260*scl,110*scl,a=0.8*math.exp(-q/0.25),tint=SOUL,z=3.9+scl)
                    for j,(ddx,ddy,s) in enumerate(SP["DIRT"][i]):
                        px=X+ddx*90*scl*q*2.2; py=BY+ddy*260*scl*q+600*q*q
                        if py<BY+4 and q<0.9: R.D("dirt%d_%d"%(i,j),"dot",px,py,s*scl,s*scl,tint=(0.05,0.05,0.07),z=4.02+scl)
            if i in (0,1,4,5) and (t>=ts+0.85) and t<T_L2:
                a_=ease((t-(ts+0.85))/0.35)*(1-ease((t-(T_L2-0.35))/0.3))
                tw_,th_=AS_.a["tag%d"%i]["native"]; R.D("sktag%d"%i,"tag%d"%i,X,top-8,tw_,th_,a=a_,tint=SOUL,z=6)
        if T_LEAP0<=t<T_REV and tl<=t<tl+LEAP_D:
            q=(t-tl)/LEAP_D; s=scl*math.exp(math.log(9.0 if i==7 else 5.5)*q**1.6)
            tx=(640+(x-640)*0.25) if i==7 else (640+(x-640)*2.2+(-260 if x<640 else 260)); ty=360 if i==7 else -260
            def pos(qq,ss_):
                return (X+(tx-X)*ease(qq), BY-150*ss_+(ty-(BY-150*ss_))*ease(qq)-180*math.sin(math.pi*min(qq*1.2,1)))
            px,py=pos(q,scl)
            nw,nh=SP["sk"]["leap"]["native"]; big=s*nh>520
            for j in (3,2,1):
                qj=max(0,q-0.04*j); sj=scl*math.exp(math.log(9.0 if i==7 else 5.5)*qj**1.6)
                if sj*nh>700: continue
                pj=pos(qj,scl); R.D("lp%d_gh%d"%(i,j),"sk_leap_ghost",pj[0],pj[1],nw*sj,nh*sj,a=0.18*(4-j)/3*(1-q),tint=SOUL,z=7+i*0.05-0.01*j)
            if big:
                bw,bh=SP["sk"]["leap_big"]["native"]; k=s*nh/bh
                R.D("lp%d_aura"%i,"sk_leap_aura",px,py,nw*s*1.04,nh*s*1.04,a=0.9,z=7+i*0.05)
                R.D("lp%d"%i,"sk_leap_big",px,py,bw*k,bh*k,z=7.01+i*0.05)
            else:
                R.D("lp%d_aura"%i,"sk_leap_aura",px,py,nw*s*1.04,nh*s*1.04,a=0.9,z=7+i*0.05)
                R.D("lp%d"%i,"sk_leap",px,py,nw*s,nh*s,z=7.01+i*0.05)
    # foreground hands (2) — sink before the line
    hw_,hh_=SP["hand"]
    for j,(th,hx0,hy0,hs,fl) in enumerate(((10.12,150,722,1.6,False),(10.30,1130,722,1.65,True))):
        if th<=t<11.45:
            q=t-th; rise=outback(clamp(q/0.45),1.6); curl=clamp((q-0.2)/0.8); k=min(7,int(curl*7.99))
            hh2=hh_*hs; top=hy0-hh2*rise*0.95+math.sin(t*6+hx0)*2*(q>0.45)
            top+=ease((t-10.95)/0.45)*hh2; vis=min(hh2,H+10-top)
            X,_=P(hx0,0,1.0)
            if vis>2: R.D("fgh%d"%j,"hand",X,top+vis/2,hw_*hs*(-1 if fl else 1) if False else hw_*hs,vis,cropy=vis/hh2,frame=k,z=8)
            R.D("fgh%d_glow"%j,"radial",X,hy0,300*hs,150*hs,a=0.6*math.exp(-q/0.3),tint=SOUL,z=7.9)
    for k in range(2):
        ox=(t*26)%1280; x_,y_=P(ox+(k-1)*1280+640,690,1.0)
        R.D("fognear%d"%k,"fog1",x_,y_,1282,130,a=0.6,tint=tuple(np.array((1,1,1))*(1-0.4*turn)+np.array((0.6,1.0,0.7))*0.4*turn),z=8.5)
    if T_HIT-0.02<=t<T_REV+0.8:
        q=t-T_HIT
        if q>=0:
            for j,(a,v,sz,ph) in enumerate(SP["BONEB"]):
                x_=640+math.cos(a)*v*q; y_=380+math.sin(a)*v*q+300*q*q
                if 0<x_<W and 0<y_<H: R.D("boneb%d"%j,"bone",x_,y_,sz,sz*0.38,rot=math.degrees(ph+q*8),z=9)
    if rev:
        tr=t-T_REV
        for j,(x_,y_,b,ph) in enumerate(SP["EYES"]):
            bl=1.0 if (math.sin(t*1.3+ph*3)>-0.95) else 0.0; a_=ease((tr-ph*0.2)/0.6)*bl
            X,Y=P(x_,y_,0.8)
            if a_>0: R.D("eyes%d"%j,"eyeglow",X,Y,22,10,a=a_,tint=SOUL,z=3.2)
        if t>=T_TITLE:
            q=t-T_TITLE; a=ease(q/0.4); s=1+0.08*(1-outexp(q/0.6)); tw_,th_=SP["title"]
            R.D("titlebk","backing",640,618,tw_*1.3,th_*1.6,a=0.6*a,z=10.9,world=False)
            R.D("title","title",640,612,tw_*s,th_*s,a=a,tint=(1,1,1),z=11,world=False)
            pl=0.85+0.15*math.sin(t*3)
            R.D("titleglow","title",640,612,tw_*s*1.01,th_*s*1.01,a=a*0.25*pl,tint=SOUL,z=11.1,world=False)
            ta=ease((q-0.35)/0.3)
            if ta>0:
                sct=1+0.2*math.exp(-(q-0.35)/0.08); pw,ph_=SP["tag"]; R.D("tag","tag",640,686,pw*sct,ph_*sct,a=ta,z=11.2,world=False)
        for k in range(24):
            ph=k*1.37; x_=(k*97.3)%W; y_=H-((tr*60+k*53)%(H*0.8)); a_=0.5+0.5*math.sin(t*2+ph)
            R.D("ember%d"%k,"dot",x_+math.sin(t+ph)*15,y_,5,5,a=a_,tint=SOUL,z=9.5)
    if t<T_SLAM+0.5:
        ma=ease(t/1.0)*(1-ease((t-T_SLAM)/0.5))
        for k in range(14):
            ph=k*2.17; x_=(k*211.7+t*(18+k*3))%1400-60; y_=430+90*math.sin(t*0.6+ph)+k*7
            X,Y=P(x_,y_,0.6+0.03*k); fl=0.5+0.5*math.sin(t*3+ph)
            R.D("mote%d"%k,"glowdot",X,Y,14+k%3*5,14+k%3*5,a=ma*(0.35+0.4*fl),z=2.05 if k%2 else 8.6)
    # ---- screen layers: feed, souls, pips, words
    orb_s=cam(orb) if orb else None
    if t<T_L1+0.6:
        fa=1-ease((t-T_L1)/0.5)
        for i,e in enumerate(E):
            if t<e: continue
            slot=sum(1 for j,e2 in enumerate(E) if e2<=t and e2>e)
            conv=ease((t-(e+CONV))/0.25)
            alpha=fa*(1-0.5*ease((t-(e+CONV+0.6))/0.6))*(1-ease(slot-3.0))
            q=t-e; sl=outback(clamp(q/0.25),2.0)
            nw,nh=SP["names"][i]; fw,fh=SP["fell"]
            wbox=74+nw+14+fw+24; hb=78
            x1=1258+(1-sl)*(wbox+40); x0=x1-wbox; yc=66+slot*90
            if alpha>0.01:
                R.D("fbox%d"%i,"solid",x0+wbox/2,yc,wbox,hb,a=0.66*alpha,tint=(0.03,0.025,0.06),z=20,world=False)
                R.D("fbar%d"%i,"solid",x0+3,yc,6,hb,a=alpha,tint=SOUL,z=20.1,world=False)
                hl=math.exp(-q/0.18); R.D("fhl%d"%i,"solid",x0+wbox/2,yc,wbox,hb,a=0.35*hl*alpha,tint=SOUL,z=20.2,world=False)
                R.D("fsk%d"%i,"skull",x0+40,yc,52,52,a=alpha,tint=(0.92,0.92,0.95),z=20.3,world=False)
                nx=x0+74+nw/2
                R.D("fname%d"%i,"name%d"%i,nx,yc,nw,nh,a=alpha,tint=tuple(0.97-0.5*conv for _ in range(3)),z=20.3,world=False)
                if 0<conv<1: R.D("fnameg%d"%i,"name%d"%i,nx,yc,nw,nh,a=alpha*conv*(1-conv)*3.0,tint=SOUL,z=20.35,world=False)
                R.D("ffell%d"%i,"fell",x0+74+nw+14+fw/2,yc+1,fw,fh,a=alpha,tint=(0.62,0.62,0.68),z=20.3,world=False)
            start=(x0+74+nw/2,yc)
            if t>=e+CONV and t<ARR[i]+0.25 and orb_s:
                def bez(qq,s0,jit=0.0):
                    qe=qq*qq*(3-2*qq); cx_=(s0[0]+orb_s[0])/2-60-80*jit; cy_=min(s0[1],orb_s[1])-140+40*jit
                    return ((1-qe)**2*s0[0]+2*(1-qe)*qe*cx_+qe*qe*orb_s[0],(1-qe)**2*s0[1]+2*(1-qe)*qe*cy_+qe*qe*orb_s[1])
                for j,(ddx,ddy,dl,jit) in enumerate(SP["SPK"][i]):
                    qq=clamp((t-(e+CONV)-dl)/TRAVEL)
                    if 0<qq<1: p=bez(qq,(start[0]+ddx*nw/90,start[1]+ddy),jit*0.6); R.D("sp%d_%d"%(i,j),"glowdot",p[0],p[1],26,26,a=0.85,z=21,world=False)
                qc=clamp((t-(e+CONV)-0.08)/TRAVEL)
                if 0<qc<1:
                    hp=bez(qc,start); pp=bez(max(0,qc-0.05),start); ang=math.degrees(math.atan2(hp[1]-pp[1],hp[0]-pp[0])); L=max(60,min(240,math.hypot(hp[0]-pp[0],hp[1]-pp[1])*2.6))
                    R.D("tail%d"%i,"soultrail",hp[0]-math.cos(math.radians(ang))*L/2,hp[1]-math.sin(math.radians(ang))*L/2,L,30,rot=ang,z=21.1,world=False)
                    R.D("head%d"%i,"glowdot",hp[0],hp[1],56,56,z=21.2,world=False)
            if ARR[i]<=t<ARR[i]+0.3 and orb_s:
                q2=(t-ARR[i])/0.3; R.D("pop%d"%i,"glowdot",orb_s[0],orb_s[1],60+200*q2,60+200*q2,a=1-q2,z=21.3,world=False)
    if 0.8<=t<T_SLAM+0.6:
        pa=ease((t-0.8)/0.4)*(1-ease((t-(T_L1-0.25))/0.3))
        for k in range(8):
            px=640+(k-3.5)*40; lit=t>=ARR[k]; pop=1+0.5*math.exp(-(t-ARR[k])/0.12) if lit else 1.0
            if pa>0.01:
                if lit: R.D("pipg%d"%k,"radial",px,698,46*pop,46*pop,a=pa*0.8,tint=SOUL,z=19.9,world=False)
                R.D("pip%d"%k,"skull",px,698,26*pop,26*pop,a=pa*(1.0 if lit else 0.5),tint=(0.75,1.0,0.82) if lit else (0.25,0.25,0.30),z=20,world=False)
    bk=0.0
    if T_L1<=t<T_L1OUT+0.9: bk=ease((t-T_L1)/0.4)*(1-ease((t-T_L1OUT-0.3)/0.5))
    if T_L2<=t<T_L2OUT+0.5: bk=max(bk,ease((t-T_L2)/0.4)*(1-ease((t-T_L2OUT)/0.4)))
    if bk>0: R.D("textbk","backing",640,650,1500,330,a=0.75*bk,z=18,world=False)
    if T_L1<=t<T_L1OUT+0.9:
        for i,Lr in enumerate(SP["L1"]):
            if Lr is None: continue
            n,x,lw,lh=Lr; ti=T_L1+i*0.045
            if t<ti: continue
            a=ease((t-ti)/0.35); dy=-26*(1-outback(clamp((t-ti)/0.4),1.4)); cy=640+dy
            if t>=T_L1OUT:
                q=t-T_L1OUT-((i*7)%5)*0.05
                if q>0: cy+=900*q*q; a*=1-ease(q/0.5)
            R.D("l1s%02d"%i,n,640+x+2,cy+3,lw,lh,a=a*0.8,tint=(0,0,0),z=22,world=False)
            R.D("l1%02d"%i,n,640+x,cy,lw,lh,a=a,tint=PALE,z=22.1,world=False)
    if T_L2<=t<T_L2OUT+0.5:
        out_=1-ease((t-T_L2OUT)/0.35); tot=SP["L2aW"]+34+SP["L2bW"]; left=640-tot/2
        xa=left+SP["L2aW"]/2; xb=left+SP["L2aW"]+34+SP["L2bW"]/2; base=704
        for i,Lr in enumerate(SP["L2a"]):
            if Lr is None: continue
            n,x,lw,lh=Lr; ti=T_L2+i*0.04
            if t<ti: continue
            r=outback(clamp((t-ti)/0.45),1.5); top=base-lh*r-10; vis=min(lh,base-top)
            if vis>1: R.D("l2a%02d"%i,n,xa+x,top+vis/2,lw,vis,a=out_,tint=PALE,cropy=vis/lh,z=22,world=False)
        for i,Lr in enumerate(SP["L2b"]):
            if Lr is None: continue
            n,x,lw,lh=Lr; ti=T_RISEW+i*0.07
            if t<ti: continue
            r=outback(clamp((t-ti)/0.5),1.8); top=base+8-lh*r-6; vis=min(lh,base+8-top); fl=0.85+0.15*math.sin(t*13+i)
            gw_,gh_=AS_.a[n+"_g"]["native"]
            if vis>1:
                R.D("l2bg%02d"%i,n+"_g",xb+x,top+lh/2,gw_,gh_,a=out_*fl*clamp(vis/lh*1.5),tint=SOUL,z=21.9,world=False)
                R.D("l2b%02d"%i,n,xb+x,top+vis/2,lw,vis,a=out_,tint=(0.88,1.0,0.92),cropy=vis/lh,z=22,world=False)
    if T_HIT-1/FPS<=t<T_REV: R.D("flash","solid",640,360,W,H,a=0.72,tint=(0.75,1.0,0.85),z=70,world=False)
    if T_SLAM<=t<T_SLAM+1/FPS: R.D("flash","solid",640,360,W,H,a=0.5,tint=(0.6,1.0,0.75),z=70,world=False)
    fin=ease(t/0.5); fo=1-ease((t-T_FADE)/(T_END-T_FADE-0.03))
    R.D("fade","solid",640,360,W+40,H+40,a=1-fin*fo,tint=(0,0,0),z=90,world=False)
    R.D("vignette","vignette",640,360,W,H,z=80,world=False)
    R.D("grain","grain",640,360,W,H,a=0.06,frame=(fi//2)%4,z=81,world=False,tile=(256,256))
AS_=None
def main(out_dir,video_path,frames=None):
    global AS_
    AS_=lay.Assets(out_dir); build(AS_)
    R=lay.Rec(); scene(R)
    doc=lay.export(AS_,R,os.path.join(out_dir,"layers.json"),dict(name="Necromancer",title="KILL FEED",version="v2"))
    return AS_,R,doc
