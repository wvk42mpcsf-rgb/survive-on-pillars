
# bz.py — BERSERKER "FLATLINE" v2 as a ScreenGui layer scene (Tab, Oct 25 2026)
import sys, math, json, os, pickle, numpy as np, cv2
TDIR="/home/user/tab/tasks/c6cc5a96-77ad-4f08-9251-6e05a8bb45fb"; OLD="/home/user/tab/tasks/5d441a96-065f-47bb-80eb-a639b8d5f41c"
sys.path.insert(0,TDIR)
import lay, sc, dsp
from sc import rgba, over, ease, clamp, outexp
W,H,FPS=1280,720,30
BEATS=[0.55,1.60,2.55,3.40,4.14,4.78,5.33,5.80,6.20,6.55,6.86,7.14]
IVS=[BEATS[i+1]-BEATS[i] for i in range(len(BEATS)-1)]+[0.26]
T_FLAT=7.40; T_TXT=7.85; T_TREM=9.15; T_SPIKE=10.0; T_TOP=10.32; T_DROP=10.70; T_SLAM=10.80
T_ROAR=11.40; WORDS=[(11.78,"THEN"),(12.14,"IT"),(12.30,"GOT"),(12.59,"ANGRY.")]
T_CH=13.40; T_PASS=14.50; T_TITLE=14.95; T_FADE=18.40; T_END=18.90
NF=int(T_END*FPS)
EMB=(1.0,0.40,0.09); HOT=(1.0,0.72,0.35); WH=(1.0,0.95,0.86); INK=(0.035,0.018,0.016); ASH=(0.80,0.74,0.70); PINK=(1.0,0.27,0.70)
IMP=(790,612); SPD=640.0; Y0=392
XH0=(640-T_SPIKE*SPD)%W
def g(x,w): return np.exp(-x*x/(2*w*w))
def ecg_signal(tau):
    tau=np.asarray(tau,np.float64); s=np.zeros_like(tau)
    for i,b in enumerate(BEATS):
        iv=IVS[i]; scl=min(1.0,iv/0.9)*0.55+0.45; A=1.0+0.7*(i/11)**1.3; d=tau-b; m=np.abs(d)<0.6
        if not m.any(): continue
        dd=d[m]
        s[m]+=0.10*g(dd+0.16*scl,0.024*scl)-0.13*g(dd+0.028*scl,0.008*scl)+A*g(dd,0.010*scl**0.5)-0.32*g(dd-0.03*scl,0.011*scl)+0.22*g(dd-0.21*scl,0.045*scl)
    late=np.clip((tau-5.3)/1.8,0,1); s+=late*0.10*np.sin(tau*97)*np.sin(tau*31)
    s=np.where(tau>=T_FLAT,0.0,s)
    trem=np.clip((tau-T_TREM)/(T_SPIKE-T_TREM),0,1)**2
    s+=np.where(tau>=T_TREM,trem*(0.05+0.12*np.abs(np.sin(tau*13)))*np.sin(tau*190),0)
    return s
def beat_k(t):
    k=-1
    for i,b in enumerate(BEATS):
        if t>=b: k=i
    return k
def flashp(t):
    k=beat_k(t)
    if k<0 or t>=T_FLAT: return 0.0,k
    return math.exp(-(t-BEATS[k])/0.17),k
def shake(t,amp,freq=23.0,seed=0):
    return (amp*(math.sin(t*freq+seed)*0.6+math.sin(t*freq*1.71+seed*2.3)*0.4), amp*(math.sin(t*freq*1.33+seed*1.7)*0.6+math.sin(t*freq*2.13+seed)*0.4))
P1POSE=["limp","limp","limp","clench","clench","clench","hunch","hunch","hunch","wide","wide","wide"]
POSES={
 "limp":(dict(head=(0.35,0,0),armA=(0,0,0.05),armB=(0,0,-0.05)),0.0),
 "clench":(dict(head=(0.25,0,0),armA=(-0.25,0,0.12),armB=(-0.25,0,-0.12),torso=(0.1,0,0)),0.2),
 "hunch":(dict(head=(0.05,0,0),armA=(-0.5,0,0.4),armB=(-0.5,0,-0.4),torso=(0.22,0,0),legA=(-0.15,0,0.1),legB=(0.2,0,-0.1)),-0.25),
 "wide":(dict(head=(-0.05,0,0),armA=(-0.3,0,0.75),armB=(-0.3,0,-0.75),torso=(0.18,0,0),legA=(0,0,0.15),legB=(0,0,-0.15)),0.15),
 "slam":(dict(head=(-0.55,0,0),armA=(-0.45,0,0.28),armB=(-0.45,0,-0.28),torso=(0.6,0,0),legA=(-0.1,0,0.38),legB=(-0.1,0,-0.38)),0.0),
 "dash":(dict(head=(-0.25,0,0),armA=(-1.5,0,0.05),armB=(1.0,0,-0.05),torso=(0.5,0,0),legA=(-0.8,0,0),legB=(0.75,0,0)),1.35),
 "roar":(dict(head=(-0.5,0,0),armA=(0.2,0,1.05),armB=(0.2,0,-1.05),torso=(-0.22,0,0),legA=(0,0,0.22),legB=(0,0,-0.22)),0.0),
 "stance":(dict(head=(0.15,0,0),armA=(-0.3,0,0.3),armB=(-0.3,0,-0.3),torso=(0.06,0,0),legA=(0,0,0.17),legB=(0,0,-0.17)),0.22),
}
SP={}   # name -> dict(native (w,h), pts)
def build(AS):
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
    # ---- P1 plates
    r_=np.sqrt((xx-640)**2+(yy-340)**2)/760
    bg1=np.dstack([0.085-0.065*r_,0.045-0.036*r_,0.035-0.029*r_]).clip(0.006,1)
    AS.img("bg1_plate",np.dstack([bg1,np.ones((H,W))]).astype(np.float32),maxpx=1024,meta={"desc":"P1 warm charcoal backdrop"})
    G=np.zeros((H,W),np.float32)
    for x in range(0,W,40): G[:,x]=0.30
    for y in range(20,H,40): G[y,:]=np.maximum(G[y,:],0.30)
    for x in range(0,W,200): G[:,max(x-1,0):x+1]=0.75
    for y in range(180,H,200): G[y-1:y+1,:]=0.75
    G=cv2.GaussianBlur(G,(0,0),0.7)
    AS.img("grid",rgba(EMB,G),maxpx=1024,meta={"desc":"ECG paper grid, ember"})
    AS.img("radial",sc.radial(256,2.2),meta={"desc":"soft radial glow (tint)"})
    AS.img("glowdot",sc.glowdot(64,WH,EMB),meta={"desc":"ECG pen head"})
    vig=(0.6*np.clip(np.sqrt(((xx-W/2)/(W/2))**2+((yy-H/2)/(H/2))**2)/1.42,0,1)**2.0)
    AS.img("vignette",rgba((0,0,0),vig),maxpx=512)
    gr=[]
    for k in range(4):
        n=np.random.default_rng(k).standard_normal((256,256)).astype(np.float32)
        gr.append(np.dstack([np.repeat((n>0).astype(np.float32)[...,None],3,2),np.clip(np.abs(n)*0.5,0,1)]))
    AS.flip("grain",gr,fps=15,maxframe=256,meta={"desc":"film grain, ScaleType=Tile TileSize 256px"})
    hm=cv2.imread(OLD+"/heart.png",cv2.IMREAD_GRAYSCALE).astype(np.float32)/255; hm=np.clip((hm-0.12)/0.75,0,1)
    s_=600/hm.shape[0]; hm=cv2.resize(hm,(int(hm.shape[1]*s_),600),interpolation=cv2.INTER_AREA)
    SP["heart"]=dict(native=(hm.shape[1],hm.shape[0]))
    AS.img("heart",rgba((1,1,1),hm),meta={"desc":"line-art anatomical heart (tint)"})
    hg=cv2.GaussianBlur(hm,(0,0),14); AS.img("heart_glow",rgba((1,1,1),np.clip(hg*2.2,0,1)),meta={"desc":"heart glow (tint)"})
    # ---- dummy sprites
    for k in range(12):
        p=k/11.0; px=int(44+112*p**1.4); pose,yaw=POSES[P1POSE[k]]
        d=dsp.sprite(pose,yaw=yaw,px=px,style="grey",light=(0.35,0.55,1.0),rimdir=(1,-1) if k%2==0 else (-1,-1))
        n="dummy_b%d"%k; AS.img(n,d["body"],meta={"desc":"grey R6 dummy, strobe beat %d (%s)"%(k,P1POSE[k])}); AS.img(n+"_rim",d["glow"])
        SP[n]=dict(native=(d["body"].shape[1],d["body"].shape[0]),pts=d["pts"])
    for n,px in [("slam",95),("roar",100),("stance",104),("dash",110)]:
        pose,yaw=POSES[n]
        d=dsp.sprite(pose,yaw=yaw,px=px,style="ink",light=(-0.4,0.6,1.0),rimdir=(1,-1) if n!="dash" else (-1,-0.4))
        AS.img("ink_"+n,d["body"],meta={"desc":"rage dummy (ink body, ember limb seams, hot rim): "+n}); AS.img("ink_"+n+"_glow",d["glow"])
        sil=rgba((1,1,1),d["body"][...,3]); AS.img("sil_"+n,sil,meta={"desc":"white silhouette (tint) for afterimages"})
        SP[n]=dict(native=(d["body"].shape[1],d["body"].shape[0]),pts=d["pts"])
    # ---- ECG strip tiles (P1)
    tiles=sc.strip(ecg_signal,0.25,T_SPIKE+0.01,SPD,Y0,150,480,tilew=160,x0=XH0,base=0.62)
    # strip() puts baseline at hgt/2 -> we want headroom: re-draw with custom baseline: shift via padding
    SP["ecg"]=[]
    for i,(xu,img) in enumerate(tiles):
        n="ecg_%02d"%i; AS.img(n,img,meta={"desc":"ECG trace tile (unwrapped x %d)"%xu}); SP["ecg"].append((xu,n))
    # ---- leap / spike
    bw=64; bh=512; yb,xb=np.mgrid[0:bh,0:bw].astype(np.float32); dxb=np.abs(xb-bw/2+0.5)
    core=np.clip(1-dxb/3.0,0,1); glw=np.exp(-dxb**2/(2*9**2))*0.85
    beam=over(rgba(EMB,glw),rgba(WH,core)); AS.img("beam",beam,meta={"desc":"vertical white-hot beam w/ ember glow"})
    st=np.zeros((64,8),np.float32); st[:, 3:5]=1; st=cv2.GaussianBlur(st,(0,0),0.6)*np.linspace(0,1,64)[:,None]
    AS.img("streak",rgba((1,1,1),st),meta={"desc":"thin streak (tint)"})
    # ---- text
    TXT1="My heart stopped."
    AS_L=[]
    L1,L1W=sc.letters(TXT1,"mono",62,3.0)
    for i,L in enumerate(L1):
        if L is None: AS_L.append(None); continue
        m,x=L; n="t1_%02d"%i; AS.img(n,rgba((1,1,1),np.pad(m,4)),meta={"text":TXT1[i],"font":"Share Tech Mono 62px","robloxFont":"Enum.Font.RobotoMono (closest) — shipped as image"}); AS_L.append((n,x,m.shape[1]+8,m.shape[0]+8))
    SP["L1"]=AS_L; SP["L1W"]=L1W
    AS.solid("solid")
    for v in sorted(set([int(round(60/iv)) for iv in IVS]+[0])):
        AS.img("bpm_%03d"%v,sc.textimg("%03d"%v,"oswald",54,track=2.0),meta={"text":"%03d"%v,"font":"Oswald 54","robloxFont":"Enum.Font.Oswald (exact family) — shipped as image"})
    for s_,n in (("BPM","lbl_bpm"),("HR","lbl_hr"),("LEAD II","lbl_lead")):
        AS.img(n,sc.textimg(s_,"oswald",20,track=4.0),meta={"text":s_,"font":"Oswald 20","robloxFont":"Enum.Font.Oswald"})
    # ---- P2 plates
    c=np.sqrt((xx-790)**2+((yy-612)*1.15)**2)
    def grad(d):
        stp=[(0,(1.0,0.97,0.84)),(230,(1.0,0.76,0.26)),(620,(0.96,0.42,0.07)),(1150,(0.62,0.13,0.03))]
        out=np.zeros((H,W,3),np.float32)
        for (d0,c0),(d1,c1) in zip(stp[:-1],stp[1:]):
            m=(d>=d0)&(d<d1); tt=((d-d0)/(d1-d0))[...,None]; out=np.where(m[...,None],np.array(c0)*(1-tt)+np.array(c1)*tt,out)
        return np.where((d>=stp[-1][0])[...,None],np.array(stp[-1][1]),out).astype(np.float32)
    def halftone(cc):
        HT=np.ones((H,W),np.float32); cell=12; rad=np.clip((cc-260)/760,0,1)**0.9*cell*0.48
        for cy in range(cell//2,H,cell):
            for cx in range(cell//2,W,cell):
                r=rad[cy,cx]
                if r>0.6: cv2.circle(HT,(cx*4,cy*4),int(r*4),0.0,-1,cv2.LINE_AA,shift=2)
        return 0.74+0.26*cv2.GaussianBlur(HT,(0,0),0.5)
    AS.img("bg2_plate",np.dstack([grad(c)*halftone(c)[...,None],np.ones((H,W))]),maxpx=1024,meta={"desc":"rage flip: molten orange halftone, impact-centred"})
    c2=np.sqrt((xx-640)**2+((yy-400)*1.1)**2)
    AS.img("bg2r_plate",np.dstack([grad(c2)*halftone(c2)[...,None],np.ones((H,W))]),maxpx=1024,meta={"desc":"reveal backdrop, centred"})
    sm=sc._noise(512,11,5); sm=cv2.resize(sm,(W+400,H+400))
    AS.img("smoke",rgba((0.22,0.05,0.01),np.clip(sm*0.5,0,1)),maxpx=1024,meta={"desc":"drifting smoke (dark), panned slowly; plate is larger than the screen"})
    # cracks
    CRK=np.zeros((H,W),np.float32); r2=np.random.default_rng(21)
    for k in range(11):
        ang=k/11*6.283+r2.normal(0,0.2); x,y=IMP; pts=[(x,y)]
        for s in range(60):
            ang+=r2.normal(0,0.10); st_=r2.uniform(22,44); x+=math.cos(ang)*st_; y+=math.sin(ang)*st_*0.8; pts.append((x,y))
            if r2.random()<0.12:
                a2=ang+r2.choice([-1,1])*r2.uniform(0.5,1.0); bx,by=x,y; bp=[(bx,by)]
                for q in range(int(r2.uniform(3,9))): a2+=r2.normal(0,0.3); bx+=math.cos(a2)*18; by+=math.sin(a2)*15; bp.append((bx,by))
                cv2.polylines(CRK,[np.int32(np.array(bp)*4)],False,0.8,5,cv2.LINE_AA,shift=2)
            if not(-50<x<W+50 and -50<y<H+50): break
        cv2.polylines(CRK,[np.int32(np.array(pts)*4)],False,1.0,6,cv2.LINE_AA,shift=2)
    D=np.sqrt((xx-IMP[0])**2+(yy-IMP[1])**2)
    hotc=cv2.GaussianBlur(CRK,(0,0),2.5)
    crk_img=over(rgba(WH,np.clip(hotc*1.2,0,0.9)*(D<520)),rgba(INK,CRK*(0.15+0.85*np.clip(D/250,0,1))))
    AS.img("cracks_near",np.where((D<380)[...,None],crk_img,0),maxpx=1024,meta={"desc":"ground cracks, first frame (r<380)"})
    AS.img("cracks",crk_img,maxpx=1024,meta={"desc":"ground cracks, full"})
    # speed-line burst flipbook (4 variants)
    sl=[]
    for v in range(4):
        n=512; m=np.zeros((n,n),np.float32); r=np.random.default_rng(100+v)
        for i in range(110):
            a=r.uniform(0,6.283); ra=r.uniform(70,170); L=r.uniform(120,300); wd=r.uniform(1.0,4.0)
            x1,y1=n/2+math.cos(a)*ra,n/2+math.sin(a)*ra; x2,y2=n/2+math.cos(a)*(ra+L),n/2+math.sin(a)*(ra+L); nx,ny=-math.sin(a)*wd,math.cos(a)*wd
            cv2.fillPoly(m,[np.int32(np.array([(x1,y1),(x2+nx,y2+ny),(x2-nx,y2-ny)])*4)],1.0,cv2.LINE_AA,shift=2)
        sl.append(rgba((1,1,1),m))
    AS.flip("speedburst",sl,fps=15,maxframe=512,meta={"desc":"radial speed-line burst (tint INK), 4 variants cycled at 15 fps"})
    AS.flip("ring_ink",[sc.ring(512,th,(1,1,1),noise=0.55,seed=3) for th in (0.10,0.06,0.035,0.02)],maxframe=512,meta={"desc":"broken shock ring, thick->thin by progress (tint)"})
    AS.img("ring_hot",sc.ring(512,0.012,(1,1,1)),meta={"desc":"thin clean ring (tint)"})
    # flames
    FR=[]; 
    for i in range(24):
        f,anc=sc.flame_frame(112,i/30,1); FR.append(f)
    SP["flame_anchor"]=(anc[0]/FR[0].shape[1],anc[1]/FR[0].shape[0]); SP["flame_native"]=(FR[0].shape[1],FR[0].shape[0])
    AS.flip("flame",FR,fps=30,maxframe=256,meta={"desc":"cel fire on the fists: ink outline, orange body, white core; 24-frame loop @30fps; anchor (fist) at %.3f,%.3f of the frame"%SP["flame_anchor"]})
    # fist trail (tapered streak, white core) pointing left from its right end
    tw,th_=512,64; yb,xb=np.mgrid[0:th_,0:tw].astype(np.float32); u=xb/tw
    half=2+26*u**1.2; dy=np.abs(yb-th_/2+0.5)
    core=np.clip((half*0.35-dy)/1.5+0.5,0,1)*u**1.5; edge=np.clip((half-dy)/1.5,0,1)*u**1.2
    AS.img("fisttrail",over(rgba((1.0,0.52,0.12),edge*0.95),rgba(WH,core)),meta={"desc":"fist trail: tapered ember streak, white-hot core; right end = fist"})
    # words
    for wd in ("THEN","IT","GOT","ANGRY."):
        big=(wd=="ANGRY."); im=sc.textimg(wd,"anton",200 if big else 92,col=(1,1,1))
        AS.img("w_"+wd.strip("."),im,meta={"text":wd,"font":"Anton %d"%(200 if big else 92),"robloxFont":"Enum.Font.Bangers / LuckiestGuy closest; shipped as image"})
    # debris shards
    for v in range(4):
        r=np.random.default_rng(300+v); n=48; m=np.zeros((n,n),np.float32); nv=int(r.integers(3,6))
        pts=[(n/2+math.cos(k*6.283/nv+r.normal(0,0.3))*n*0.42*r.uniform(0.6,1),n/2+math.sin(k*6.283/nv+r.normal(0,0.3))*n*0.42*r.uniform(0.6,1)) for k in range(nv)]
        cv2.fillPoly(m,[np.int32(np.array(pts)*4)],1.0,cv2.LINE_AA,shift=2)
        AS.img("shard%d"%v,rgba((1,1,1),m),meta={"desc":"rock shard (tint INK)"})
    # title
    T_=sc.text_mask("BERSERKER","metal",148,4.0); T_=np.pad(T_,24)
    out=cv2.dilate(T_,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(13,13)))
    tl=rgba((1.0,0.86,0.55),out); tl=over(rgba(HOT,np.clip(cv2.GaussianBlur(out,(0,0),5)*1.2,0,0.8)),tl); tl=over(tl,rgba(INK,T_))
    TCR=np.zeros_like(T_); rl=np.random.default_rng(5)
    p_=[(0,T_.shape[0]*0.55)]+[(i*T_.shape[1]/29, T_.shape[0]*(0.55+rl.normal(0,0.06))) for i in range(1,30)]
    cv2.polylines(TCR,[np.int32(p_)],False,1.0,3,cv2.LINE_AA); TCR*=cv2.dilate(T_,np.ones((3,3),np.uint8))
    AS.img("title",tl,meta={"text":"BERSERKER","font":"Metal Mania 148 + hot outline","robloxFont":"none close (Enum.Font.Creepster is nearest mood) — shipped as image"})
    AS.img("title_crack",over(rgba(HOT,np.clip(cv2.GaussianBlur(TCR,(0,0),3)*2,0,0.9)),rgba(WH,TCR)),meta={"desc":"molten crack across the title (flicker)"})
    SP["title"]=(T_.shape[1],T_.shape[0])
    tag=sc.text_mask("MYTHICAL","oswald",34,7.0); tw=tag.shape[1]+44; th2=tag.shape[0]+18
    pill=np.zeros((th2+8,tw+8),np.float32)
    cv2.rectangle(pill,(4+th2//2,4),(4+tw-th2//2,4+th2),1.0,-1,cv2.LINE_AA); cv2.circle(pill,(4+th2//2,4+th2//2),th2//2,1.0,-1,cv2.LINE_AA); cv2.circle(pill,(4+tw-th2//2,4+th2//2),th2//2,1.0,-1,cv2.LINE_AA)
    po=cv2.dilate(pill,np.ones((5,5),np.uint8)); tg=np.zeros_like(pill); y0_=(pill.shape[0]-tag.shape[0])//2; x0_=(pill.shape[1]-tag.shape[1])//2; tg[y0_:y0_+tag.shape[0],x0_:x0_+tag.shape[1]]=tag
    AS.img("tag",over(over(rgba(INK,po),rgba(PINK,pill)),rgba((1,1,1),tg)),meta={"text":"MYTHICAL","font":"Oswald 34 on pink pill","robloxFont":"Enum.Font.Oswald (pill could be a Frame+UICorner+TextLabel)"})
    SP["tag"]=(pill.shape[1],pill.shape[0])
    # floor ECG (reveal) – periodic rage tempo, ink
    iv=0.43
    def fsig(tau):
        ph=np.mod(tau,iv); return 1.0*np.exp(-((ph-0.05)**2)/(2*0.009**2))-0.35*np.exp(-((ph-0.08)**2)/(2*0.01**2))+0.18*np.exp(-((ph-0.25)**2)/(2*0.04**2))
    ft=sc.strip(fsig,-2.0,4.6,700.0,694,44,128,tilew=160,x0=0.0,ink=INK,lw=4)
    SP["fecg"]=[]
    for i,(xu,img) in enumerate(ft):
        n="fecg_%02d"%i; AS.img(n,img,meta={"desc":"floor ECG ink tile"}); SP["fecg"].append((xu,n))
    rd=np.random.default_rng(9)
    SP["DEB"]=[(rd.uniform(-2.9,-0.25), rd.uniform(500,1500), rd.uniform(10,40), rd.uniform(0,6.28), rd.uniform(-12,12), int(rd.integers(0,4))) for _ in range(34)]
    SP["SPARK"]=[(rd.uniform(0,W),rd.uniform(0,1),rd.uniform(60,220),rd.uniform(1.0,3.2),rd.uniform(0,6.28),rd.uniform(0.6,1.4)) for _ in range(50)]
    SP["ASH"]=[(rd.uniform(0,W),rd.uniform(0,H),rd.uniform(10,35),rd.uniform(0.8,2.2),rd.uniform(0,6.28)) for _ in range(40)]
    AS.img("dot",sc.glowdot(16,(1,1,1),(1,1,1),cr=0.35),meta={"desc":"small soft dot (tint)"})

def scene(R):
    L1=SP["L1"]; rl=np.random.default_rng(5); L1V=[(rl.uniform(-260,260),rl.uniform(-1500,-800),rl.uniform(-400,400)) for _ in L1]
    fa_,fb_=SP["flame_anchor"]; FW,FH=SP["flame_native"]
    def flame(lid,x,y,F,t,z,a=1.0,seed=0):
        if F<4: return
        k=F/112.0; w,h=FW*k,FH*k
        cx=x+(0.5-fa_)*w; cy=y+(0.5-fb_)*h
        R.D(lid,"flame",cx,cy,w,h,a=a,frame=int(t*30+seed*7)%24,z=z)
    def sprite(lid,name,cx,cy,scale,z,a=1.0,tint=(1,1,1),glow=None,galpha=1.0,flip=False,sx=1.0,sil=None):
        nw,nh=SP[name]["native"]; w=nw*scale*sx; h=nh*scale
        ww=-w if flip else w
        if glow: R.D(lid+"_g",glow,cx,cy,abs(ww),h,a=a*galpha,tint=(1,1,1),z=z-0.1,rot=0)
        if sil is not None: R.D(lid,"sil_"+name if name in ("slam","roar","stance","dash") else name,cx,cy,abs(ww),h,a=a,tint=sil,z=z)
        else: R.D(lid,(("ink_"+name) if name in ("slam","roar","stance","dash") else name),cx,cy,abs(ww),h,a=a,tint=tint,z=z)
        pts={}
        for k_,v in SP[name]["pts"].items():
            px_=(v[0]-nw/2)*scale*sx; pts[k_]=(cx+(-px_ if flip else px_), cy+(v[1]-nh/2)*scale)
        return pts
    for fi in range(NF):
        t=fi/FPS; R.begin(fi)
        fin=ease(t/0.35); fo=1-ease((t-T_FADE)/(T_END-T_FADE-0.05))
        R.D("fade","solid",640,360,W+40,H+40,a=1-fin*fo,tint=(0,0,0),z=90,world=False)
        R.D("vignette","vignette",640,360,W,H,a=1.0,z=80,world=False)
        R.D("grain","grain",640,360,W,H,a=0.06,frame=(fi//2)%4,z=81,world=False,tile=(256,256))
        if t<T_SLAM: p1(R,t,fi,sprite,flame,L1,L1V)
        else: p2(R,t,fi,sprite,flame)
def p1(R,t,fi,sprite,flame,L1,L1V):
    fp,k=flashp(t); drain=ease((t-T_FLAT)/0.6); hang=ease((t-T_SPIKE)/0.3)
    R.D("bg1","bg1_plate",640,360,W*1.04,H*1.04,z=0)
    if k>=0 and t<T_FLAT:
        p=k/11; nm="dummy_b%d"%k; nw,nh=SP[nm]["native"]; hx,hy=SP[nm]["pts"]["head"]
        scl=1.0+0.035*(t-BEATS[k]); offs=[0,-150,130,-95,85,-60,45,-30,18,-10,0,0][k]
        cx=640+offs; cy=255-(hy-nh/2)*scl+(40 if k<3 else 0)
        Rr=330+260*p; R.D("backlight","radial",cx,cy-30*(1-p),Rr*2.2,Rr*2.2,a=min(1,0.7*fp+0.08),tint=EMB,z=1)
    gk=(0.55+0.45*fp)*(1-0.6*drain)*(1-0.7*hang)
    R.D("grid","grid",640,360,W,H,a=min(1,gk*0.75),z=2)
    if t<T_SPIKE+0.4:
        lp=0.0
        if k>=0 and t<T_FLAT:
            d=t-BEATS[k]; lp=math.exp(-d/0.16)+0.45*math.exp(-max(d-0.17,0)/0.12)*(d>0.17)
        hs=1.0+0.05*lp; hb=(0.13+0.38*lp)*(1-0.55*drain)*(1-hang)
        hc=tuple(np.array(EMB)*(1-drain)+np.array((0.55,0.5,0.48))*drain)
        hw,hh=SP["heart"]["native"]
        R.D("heart_glow","heart_glow",640,322,hw*hs,hh*hs,a=min(1,hb*1.2),tint=hc,z=3)
        R.D("heart","heart",640,322,hw*hs,hh*hs,a=min(1,hb*1.6),tint=tuple(min(1,c*1.15+0.1*lp) for c in hc),z=3.1)
    sw=ease((t-T_TREM)/0.85)*(1-ease((t-T_SPIKE)/0.2))
    if sw>0:
        fl=0.75+0.25*math.sin(t*31)*math.sin(t*9); hw,hh=SP["heart"]["native"]; s_=1.0+0.01*math.sin(t*60)
        R.D("heart_swell_g","heart_glow",640,322,hw*s_,hh*s_,a=sw*0.8*fl,tint=EMB,z=3.2)
        R.D("heart_swell","heart",640,322,hw*s_,hh*s_,a=sw*0.85*fl,tint=HOT,z=3.3)
        R.D("heart_halo","radial",640,330,620,620,a=0.45*sw*fl,tint=EMB,z=3.05)
    if k>=0 and t<T_FLAT:
        p=k/11; nm="dummy_b%d"%k; nw,nh=SP[nm]["native"]; hx,hy=SP[nm]["pts"]["head"]
        scl=1.0+0.035*(t-BEATS[k]); offs=[0,-150,130,-95,85,-60,45,-30,18,-10,0,0][k]
        cx=640+offs; cy=255-(hy-nh/2)*scl+(40 if k<3 else 0)
        bg_=0.10+0.75*fp
        R.D("dummy_rim",nm+"_rim",cx,cy,nw*scl,nh*scl,a=min(1,0.25+1.1*fp),tint=HOT,z=5)
        R.D("dummy",nm,cx,cy,nw*scl,nh*scl,a=1.0,tint=(min(1,bg_*1.0),min(1,bg_*0.78),min(1,bg_*0.62)),z=5.1)
    # ECG
    te=min(t,T_SPIKE); Xh=XH0+te*SPD; gain=1.0-0.25*drain
    for (xu,n) in SP["ecg"]:
        if xu>=Xh: continue
        x1=min(xu+160,Xh); crop=(x1-xu)/160; agec=(Xh-(xu+x1)/2)/SPD
        if (Xh-x1)/SPD>(W-70)/SPD: continue
        a=(0.22+0.78*math.exp(-agec/0.85))*gain
        sx=xu%W; R.D(n,n,sx+(x1-xu)/2,Y0-0.62*480+240,(x1-xu),480,a=a,crop=crop,z=7)
    if t<T_SPIKE:
        yh=Y0-float(ecg_signal(np.array([te]))[0])*150; R.D("pen","glowdot",Xh%W,yh,64,64,a=0.95,z=8)
    if T_SPIKE<=t<T_TOP+0.12:
        pr=outexp((t-T_SPIKE)/0.28); ytip=Y0-(Y0+120)*pr; vib=(t>T_TOP)*math.sin(t*90)*3
        R.D("spike","beam",640+vib,(Y0+ytip)/2,64,max(2,Y0-ytip),z=11)
        if ytip>-20: R.D("spike_tip","glowdot",640,ytip,90,90,z=11.1)
        r=np.random.default_rng(int(t*30))
        for i in range(12):
            px=640+r.normal(0,16); py=r.uniform(ytip,Y0); L=r.uniform(20,70)
            R.D("spk_%d"%i,"streak",px,py+L/2,4,L,a=0.9,tint=HOT,z=11.2)
    if t>=T_TOP-0.05:
        q=clamp((t-(T_TOP-0.05))/(T_SLAM-(T_TOP-0.05)))
        Rr=520+300*q; R.D("sky_glow","radial",640,-60,Rr*2.3,Rr*2.3,a=min(1,0.35+0.6*q),tint=EMB,z=10)
        Rr=200+200*q; R.D("imp_glow","radial",IMP[0],IMP[1],Rr*2.3,Rr*2.3,a=0.5*q*q,tint=HOT,z=10.1)
        for j in (3,2,1,0):
            qj=max(0,q-0.05*j)**1.6; yj=-170+(IMP[1]-232+170)*qj; sj=0.45+0.55*qj; xj=640+(IMP[0]-640)*qj
            if j==0: sprite("fall","slam",xj,yj,sj,12.5,glow="ink_slam_glow")
            else: sprite("fall_ghost%d"%j,"slam",xj,yj-30*j,sj,12.4-0.01*j,a=0.32*(4-j)/3,sil=(1.0,0.45,0.12))
        r=np.random.default_rng(int(t*30)+5)
        for i in range(18):
            px=r.uniform(200,1080); py=r.uniform(0,H); L=r.uniform(40,160)*(0.5+q)
            R.D("heat_%d"%i,"streak",px,py-L/2,3,L,a=0.6,tint=HOT,z=10.5)
    if T_TXT<=t<T_SPIKE+0.45:
        for i,Lr in enumerate(L1):
            if Lr is None: continue
            n,x,lw,lh=Lr; ti=T_TXT+i*0.055
            if t<ti: continue
            a=ease((t-ti)/0.3); dy=8*(1-a); cx=640+x; cy=262+dy; rot=0.0
            if t>=T_SPIKE:
                q=t-T_SPIKE; vx,vy,vr=L1V[i]; cx+=vx*q; cy+=vy*q*q*1.8+vy*q*0.4; rot=vr*q; a*=1-ease(q/0.42)
            gl=ease((t-T_TREM-0.2)/0.8)*(t<T_SPIKE)
            if gl>0:
                rj=np.random.default_rng(int(t*20)*31+i)
                if rj.random()<0.25+0.5*gl: cx+=rj.normal(0,10*gl); cy+=rj.normal(0,3*gl)
                R.D("t1g_%02d"%i,n,cx-4*gl,cy,lw,lh,a=a*gl,tint=EMB,z=9.9)
            R.D("t1_%02d"%i,n,cx,cy,lw,lh,a=a,tint=ASH if gl<0.5 else (1.0,0.75,0.55),rot=rot,z=10)
        tl=T_TXT+len(L1)*0.055
        if tl<=t<T_SPIKE and (int(t*3)%2==0): R.D("cursor","solid",640+SP["L1W"]/2+26,262,26,52,a=0.8,tint=ASH,z=10)
    if t>=T_FLAT-0.2:
        a0=ease((t-T_FLAT)/0.8)*(1-hang)
        for i,(x,y,sp,s_,ph) in enumerate(SP["ASH"]):
            yy_=(y+sp*t)%H; x_=x+math.sin(t*s_+ph)*14
            R.D("ash_%d"%i,"dot",x_,yy_,5,5,a=0.55*a0,tint=ASH,z=9)
    if t>=0.45 and t<T_SPIKE:
        bpm=int(round(60/IVS[k])) if (k>=0 and t<T_FLAT) else 0
        hudc=EMB if t<T_FLAT else (0.85,0.25,0.12); blink=1.0 if t<T_FLAT else (0.35+0.65*(math.sin(t*9)>0))
        R.D("hud_bpm","bpm_%03d"%bpm,1150,640,None or 120,70,a=0.95*blink,tint=tuple(min(1,c*(1.1+0.4*fp)) for c in hudc),z=20,world=False)
        R.D("hud_lbl","lbl_bpm",1150,600,58,30,a=0.7,tint=hudc,z=20,world=False)
        R.D("hud_hr","lbl_hr",120,600,40,30,a=0.6,tint=hudc,z=20,world=False)
        R.D("hud_lead","lbl_lead",130,80,100,30,a=0.55,tint=hudc,z=20,world=False)
    push=1.0+0.07*ease(t/7.4)
    sx,sy=shake(t,fp*(1.5+7*(k/11 if k>=0 else 0))+(t>T_TREM)*(t<T_SPIKE)*3*ease((t-T_TREM)/0.8),31,1)
    if t>=T_SPIKE: push=1.07+0.05*ease((t-T_SPIKE)/0.5); sy+=-(t-T_SPIKE)*30
    R.camera(push,sx+(640-640)*(1-push),sy+(380-360)*(1-push))

DASHES=[(13.40,13.82,1,470,0.72),(13.82,14.18,-1,490,0.90),(14.18,14.50,1,440,1.30)]
def p2(R,t,fi,sprite,flame):
    ts=t-T_SLAM; rev=t>=T_PASS
    z=1.0+(0.04*ease((t-T_PASS)/4.0) if rev else 0.02*ease(ts/2.5))
    if not rev:
        R.D("bg2","bg2_plate",640,360,W*1.06,H*1.06,z=0)
        ox=200+60*math.sin(t*0.4); oy=(t*25)%200
        R.D("smoke","smoke",640+200-ox,360+200-200+oy-100,W+400,H+400,a=0.85,z=1)
        for i,(x,y0,sp,s_,ph,b) in enumerate(SP["SPARK"]):
            y=H-((y0*H+sp*t*1.6)%(H+40)); x_=x+math.sin(t*s_+ph)*20
            R.D("spark_%d"%i,"dot",x_,y,5+3*(b>1.2),5+3*(b>1.2),tint=(1.0,0.97,0.85),z=2)
        cf=1-ease((t-11.7)/0.8)
        if cf>0:
            R.D("cracks","cracks_near" if ts<1.5/FPS else "cracks",640,360,W,H,a=cf,z=3)
        si=ease(1-ts/0.7)*0.95
        if si>0.01: R.D("burst","speedburst",IMP[0],IMP[1]-80,2600,2600,a=si,tint=INK,frame=int(t*15)%4,z=4)
        def shock(lid,t0,cx,cy,Rr,aspect,dur,hot=True):
            p=(t-t0)/dur
            if p<0 or p>1: return
            r=Rr*outexp(p); a=1-p**2
            R.D(lid,"ring_ink",cx,cy,2*r,2*r*aspect,a=a,tint=INK,frame=min(3,int(p*4)),z=6)
            if hot: R.D(lid+"_hot","ring_hot",cx,cy,2*r*0.93,2*r*0.93*aspect,a=a,tint=WH,z=6.1)
        shock("shockA",T_SLAM,IMP[0],IMP[1],900,0.32,0.8); shock("shockB",T_SLAM+0.08,IMP[0],IMP[1],620,0.32,0.7)
        hands=[]
        if t<T_ROAR:
            sq=1.0-0.08*math.exp(-ts/0.08)
            pt=sprite("hero","slam",IMP[0],IMP[1]-232,1.0*sq,10,glow="ink_slam_glow",sx=1/sq); hands=[pt.get("armA"),pt.get("armB")]
        elif t<T_CH:
            q=t-T_ROAR; sq=1+0.05*math.exp(-q/0.12)*math.sin(q*40); cy=IMP[1]-238-6*math.sin(q*3)
            pt=sprite("hero","roar",IMP[0],cy,0.98*sq,10,glow="ink_roar_glow"); hands=[pt.get("armA"),pt.get("armB")]
            hx,hy=pt["head"]
            for j in range(4): shock("roar%d"%j,T_ROAR+j*0.28,hx,hy,700+j*60,1.0,0.9,hot=(j==0))
            R.D("roarburst","speedburst",hx,hy,1600,1600,a=0.55*math.exp(-q/0.6)+0.12,tint=INK,frame=int(t*15)%4,z=4.5)
        else:
            # DASH v2: crisp ink speed bars, one focal runner, ember afterimages, white-hot fist trail
            for (d0,d1,dr,yc,scl) in DASHES:
                if not (d0<=t<d1): continue
                rb=np.random.default_rng(int(d0*100))
                for i in range(22):
                    y=rb.uniform(20,H-20); L=rb.uniform(160,520); th=rb.uniform(2,7); v=rb.uniform(2200,3400)
                    x=(rb.uniform(0,W+L)-(t-d0)*v*dr)%(W+L)-L/2
                    R.D("bar_%d"%i,"solid",x,y,L,th,a=0.85,tint=INK,z=4)
                def xat(tt):
                    q=clamp((tt-d0)/(d1-d0)); q=q*q*(3-2*q)*0.7+q*0.3
                    return (-180+(W+360)*q) if dr>0 else (W+180-(W+360)*q)
                for j,(lag,al) in enumerate(((0.03,0.45),(0.06,0.27),(0.09,0.13))):
                    tj=t-lag
                    if tj>=d0: sprite("ghost%d"%j,"dash",xat(tj),yc,scl,9.5-0.1*j,a=al,flip=dr<0,sil=(0.72,0.17,0.04))
                pt=sprite("runner","dash",xat(t),yc,scl,10,glow="ink_dash_glow",flip=dr<0)
                fa=pt.get("armA")
                if fa:
                    L=420*min(scl,1.4); wd=36*min(scl,1.4)
                    R.D("fisttrail","fisttrail",fa[0]-dr*L/2,fa[1],L,wd,rot=0 if dr>0 else 180,z=10.05)
                    flame("fistA",fa[0],fa[1]+8,min(120*scl,420),t,10.2,seed=1)
                fb=pt.get("armB")
                if fb: flame("fistB",fb[0],fb[1]+8,min(80*scl,300),t,9.9,seed=2)
        if t>=T_SLAM+0.25 and t<T_CH:
            for j,hp in enumerate(hands):
                if hp: flame("fist%d"%j,hp[0],hp[1]+6,135*(0.7+0.3*ease((t-T_SLAM-0.25)/0.4)),t,10.2,seed=j)
        for i,(ang,v,sz,ph,rs,sh) in enumerate(SP["DEB"]):
            x=IMP[0]+math.cos(ang)*v*ts*1.2; y=IMP[1]+math.sin(ang)*v*ts+900*ts*ts
            if -40<x<W+40 and -40<y<H+40 and ts<1.6:
                R.D("deb_%d"%i,"shard%d"%sh,x,y,sz,sz,rot=math.degrees(ph+rs*ts),tint=INK,z=11)
        for i,(tw,wd) in enumerate(WORDS):
            if t<tw: continue
            q=t-tw; big=(wd=="ANGRY."); s_=1.0+0.9*math.exp(-q/0.06); out=1-ease((t-T_CH+0.05)/0.25)
            if out<=0: continue
            xs={"THEN":250,"IT":400,"GOT":530}; cx=xs.get(wd,380); cy=225 if not big else 360
            nm="w_"+wd.strip("."); im=AS_.a[nm]["native"]; ww,hh=im[0]*s_,im[1]*s_
            R.D(nm+"_sh",nm,cx+6,cy+8,ww,hh,a=0.35*out,tint=(0.5,0.12,0.02),z=12)
            R.D(nm,nm,cx,cy,ww,hh,a=out,tint=INK,z=12.1)
        if ts<2/FPS: R.D("flash","solid",640,360,W,H,a=0.55,tint=WH,z=70,world=False)
        if T_PASS-2/FPS<=t: R.D("flash2","solid",640,360,W,H,a=0.8,tint=WH,z=70,world=False)
        sx,sy=shake(t,26*math.exp(-ts/0.25)+(14*math.exp(-(t-T_ROAR)/0.4) if t>=T_ROAR else 0)+(3 if t>=T_CH else 0),37,2)
        R.camera(z,sx,sy+(400-360)*(1-z)); return
    tr=t-T_PASS
    R.D("bg2r","bg2r_plate",640,360,W*1.06,H*1.06,z=0)
    for i,(x,y0,sp,s_,ph,b) in enumerate(SP["SPARK"]):
        y=H-((y0*H+sp*t*1.2)%(H+40)); x_=x+math.sin(t*s_+ph)*20
        R.D("spark_%d"%i,"dot",x_,y,5+3*(b>1.2),5+3*(b>1.2),tint=(1.0,0.97,0.85),z=2)
    R.D("rburst","speedburst",640,380,2400,2400,a=0.12,tint=INK,frame=int(t*4)%4,z=3)
    iv=0.43; d=(tr%iv); lp=math.exp(-d/0.12)
    hw,hh=SP["heart"]["native"]; R.D("rheart","heart",640,372,hw*1.55*(1+0.03*lp),hh*1.55*(1+0.03*lp),a=0.30,tint=INK,z=4)
    Xh=tr*700.0
    for (xu,n) in SP["fecg"]:
        if xu>=Xh: continue
        x1=min(xu+160,Xh); agec=(Xh-(xu+x1)/2)/700
        if (Xh-x1)>W-42: continue
        R.D(n,n,(xu%W)+(x1-xu)/2,694,(x1-xu),128,a=0.35+0.65*math.exp(-agec/0.9),crop=(x1-xu)/160,z=5)
    iv_=iv; ph=(tr%iv_); v=1.0*math.exp(-((ph-0.05)**2)/(2*0.009**2))-0.35*math.exp(-((ph-0.08)**2)/(2*0.01**2))+0.18*math.exp(-((ph-0.25)**2)/(2*0.04**2))
    flame("fecg_flame",Xh%W,694-v*44+6,46,t,6,seed=5)
    br=math.sin(tr*2.4)*3
    pt=sprite("hero","stance",640,372+br,0.82,10,glow="ink_stance_glow")
    for j,k_ in enumerate(["armA","armB"]):
        hp=pt.get(k_)
        if hp: flame("rfist%d"%j,hp[0],hp[1]+4,104+8*math.sin(t*7+j),t,10.3,seed=j+3)
    if t>=T_TITLE:
        q=t-T_TITLE; s_=1+0.45*math.exp(-q/0.07); a=clamp(q/0.05); tw,th=SP["title"]
        R.D("title_sh","title",646,556,tw*s_,th*s_,a=a*0.4,tint=(0.45,0.10,0.02),z=12)
        R.D("title","title",640,548,tw*s_,th*s_,a=a,z=12.1)
        fl=0.6+0.4*math.sin(t*23)*math.sin(t*7.3)
        R.D("title_crack","title_crack",640,548,tw*s_,th*s_,a=a*clamp(fl*1.2),z=12.2)
        p=(t-T_TITLE)/0.6
        if p<1: r=900*outexp(p); R.D("title_ring","ring_ink",640,548,2*r,2*r*0.5,a=1-p**2,tint=INK,frame=min(3,int(p*4)),z=11)
        ta=ease((t-T_TITLE-0.35)/0.3)
        if ta>0:
            sct=1+0.25*math.exp(-(t-T_TITLE-0.35)/0.08); pw,ph_=SP["tag"]
            R.D("tag","tag",640,630,pw*sct,ph_*sct,a=ta,z=12.3)
    rr=d/iv
    if rr<0.8:
        r=120+700*outexp(rr/0.8); R.D("beatring","ring_ink",640,640,2*r,2*r*0.3,a=0.5*(1-rr),tint=INK,frame=3,z=4.5)
    if tr<1/FPS: R.D("flash3","solid",640,360,W,H,a=0.55,tint=WH,z=70,world=False)
    sx,sy=shake(t,10*math.exp(-(t-T_TITLE)/0.2) if t>=T_TITLE else 0,37,4)
    zz=z*(1+0.012*lp); R.camera(zz,sx,sy+(400-360)*(1-zz))
AS_=None
def main(out_dir,video_path,frames=None):
    global AS_
    AS_=lay.Assets(out_dir); build(AS_)
    R=lay.Rec(); scene(R)
    doc=lay.export(AS_,R,os.path.join(out_dir,"layers.json"),dict(name="Berserker",title="FLATLINE",version="v2"))
    return AS_,R,doc
