
import bpy,bmesh,sys,os,math,json,numpy as np,mathutils
WD=os.environ['WD']; TX=WD+'/tex/'
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
rng=np.random.default_rng(11)
MATS={}
def mat(name,tex=None,col=None,emit=0.0,ecol=None,rough=0.6,spec=0.25):
    if name in MATS: return MATS[name]
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']
    if tex:
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(TX+tex,check_existing=True); nt.links.new(t.outputs[0],b.inputs['Base Color'])
        if emit>0: nt.links.new(t.outputs[0],b.inputs['Emission Color'])
    if col: b.inputs['Base Color'].default_value=col+(1,)
    if ecol: b.inputs['Emission Color'].default_value=ecol+(1,)
    b.inputs['Emission Strength'].default_value=emit
    b.inputs['Roughness'].default_value=rough
    try: b.inputs['Specular IOR Level'].default_value=spec
    except Exception: pass
    m['tex']=tex or ''
    MATS[name]=m; return m
PARTOF={}
def mk(name,V,F,LUV,m,part,smooth=True):
    """V (n,3); F list of index lists; LUV list (per face) of uv lists."""
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(map(float,v)) for v in V],[],[list(map(int,f)) for f in F]); me.update()
    uv=me.uv_layers.new(name='UVMap')
    k=0
    for p,fu in zip(me.polygons,LUV):
        for li,u in zip(p.loop_indices,fu): uv.data[li].uv=(float(u[0]),float(u[1]))
    ob=bpy.data.objects.new(name,me); sc.collection.objects.link(ob)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bmesh.ops.triangulate(bm,faces=bm.faces[:]); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth=smooth
    me.materials.append(m); PARTOF[name]=part; ob['part']=part
    return ob
def grid(P,UV,wrap=True,flip=False):
    """P (nr,nc,3) rows along v, cols along u. wrap: col nc-1 connects to col 0 (UV u uses 1.0 at seam)."""
    nr,nc=P.shape[:2]; V=P.reshape(-1,3); F=[];L=[]
    cols=nc if wrap else nc-1
    for i in range(nr-1):
        for j in range(cols):
            j2=(j+1)%nc
            a,b,c,d=i*nc+j,i*nc+j2,(i+1)*nc+j2,(i+1)*nc+j
            ua,ub,uc,ud=UV[i,j].copy(),UV[i,j2].copy(),UV[i+1,j2].copy(),UV[i+1,j].copy()
            if wrap and j2==0: ub[0]+=1; uc[0]+=1
            f=[a,b,c,d]; l=[ua,ub,uc,ud]
            if flip: f=f[::-1]; l=l[::-1]
            F.append(f); L.append(l)
    return V,F,L
def merge(*parts):
    V=[];F=[];L=[];o=0
    for (v,f,l) in parts:
        V.append(np.asarray(v,float)); F+= [[i+o for i in ff] for ff in f]; L+=l; o+=len(v)
    return np.concatenate(V),F,L
def cap(V,F,L,ring_idx,center,uvc,flip=False):
    """fan-close a ring"""
    V=np.vstack([V,center]); ci=len(V)-1
    n=len(ring_idx)
    for j in range(n):
        a,b=ring_idx[j],ring_idx[(j+1)%n]
        f=[a,b,ci] if not flip else [b,a,ci]
        F.append(f); L.append([uvc,uvc,uvc])
    return V,F,L
def se(t,hx,hy,n=4):
    c,s=np.cos(t),np.sin(t)
    return hx*np.sign(c)*np.abs(c)**(2/n), hy*np.sign(s)*np.abs(s)**(2/n)
def arcparam(hx,hy,n,N):
    # angles giving equal arc length; returns angles t (N,) and u (N,)
    tt=np.linspace(0,2*np.pi,4001); x,y=se(tt,hx,hy,n); d=np.r_[0,np.cumsum(np.hypot(np.diff(x),np.diff(y)))]; d/=d[-1]
    u=np.arange(N)/N; return np.interp(u,d,tt),u
def loft(cx,cy,zs,hxs,hys,n=4,N=32,nz=None,closetop=True,closebot=True,vmap=None):
    zz=np.linspace(zs[0],zs[-1],nz) if nz else np.array(zs)
    hx=np.interp(zz,zs,hxs); hy=np.interp(zz,zs,hys)
    P=np.zeros((len(zz),N,3)); UV=np.zeros((len(zz),N,2))
    for i,z in enumerate(zz):
        t,u=arcparam(max(hx[i],1e-3),max(hy[i],1e-3),n,N); x,y=se(t,hx[i],hy[i],n)
        P[i,:,0]=cx+x; P[i,:,1]=cy+y; P[i,:,2]=z; UV[i,:,0]=u; UV[i,:,1]=vmap(z) if vmap else (z-zz[0])/(zz[-1]-zz[0])
    V,F,L=grid(P,UV,wrap=True)
    nr=len(zz)
    if closebot: V,F,L=cap(V,F,L,list(range(N))[::-1],[cx,cy,zz[0]],[0.5,UV[0,0,1]])
    if closetop: V,F,L=cap(V,F,L,list(range((nr-1)*N,nr*N)),[cx,cy,zz[-1]],[0.5,UV[-1,0,1]])
    return V,F,L
# ---------------- BODY
pr=json.load(open(WD+'/prof.json'))
v,f,l=loft(0,0,pr['TZ'],pr['THX'],pr['THY'],n=4,N=36,nz=14,vmap=lambda z:(z-2)/2)
mk('Torso',v,f,l,mat('Torso','torso.png',emit=0.08),'Torso')

v,f,l=loft(0,0.02,[3.85,4.15],[0.22,0.21],[0.2,0.19],n=2,N=20,nz=3,vmap=lambda z:0.95)
mk('Neck',v,f,l,mat('Torso','torso.png',emit=0.08),'Torso')
AZ=[2.0,2.03,2.12,2.3,2.6,3.2,3.7,3.88,3.97,4.0]; AH=[0.14,0.22,0.26,0.27,0.28,0.29,0.32,0.32,0.26,0.10]
for side,nm in ((1,'Right Arm'),(-1,'Left Arm')):
    v,f,l=loft(1.5*side,0,AZ,AH,[h*0.95 for h in AH],n=2.5,N=20,nz=12,vmap=lambda z:(z-2)/2)
    mk(nm,v,f,l,mat('Arm','arm.png',emit=0.08),nm)
LZ=[0.0,0.03,0.1,0.5,0.86,0.9,1.6,1.97,2.0]; LH=[0.30,0.40,0.42,0.40,0.40,0.37,0.38,0.38,0.2]
for side,nm in ((1,'Right Leg'),(-1,'Left Leg')):
    v,f,l=loft(0.5*side,0.02,LZ,LH,[h*1.05 for h in LH],n=3.0,N=16,nz=9,vmap=lambda z:z/2)
    mk(nm,v,f,l,mat('Leg','leg.png'),nm)
# ---------------- HEAD (superellipsoid)
HC=np.array([0,0,4.78]); HA,HB,HCc=0.80,0.70,0.74; HE=0.42
def sell(th,ph,A,B,C,e=HE):
    cph,sph=np.cos(ph),np.sin(ph); cth,sth=np.cos(th),np.sin(th)
    fc=lambda w:np.sign(w)*np.abs(w)**e
    return np.stack(np.broadcast_arrays(A*fc(cph)*fc(cth),B*fc(cph)*fc(sth),C*fc(sph)),-1)
nth,nph=40,22
th=np.linspace(0,2*np.pi,nth,endpoint=False); ph=np.linspace(-np.pi/2,np.pi/2,nph)
P=HC+sell(th[None,:],ph[:,None],HA,HB,HCc)
V=P.reshape(-1,3); F=[];L=[]
def huv(p,front):
    if not front: return [0.01,0.5]
    return [(p[0]/HA+1)/2,(p[2]-(HC[2]-HCc))/(2*HCc)]
for i in range(nph-1):
    for j in range(nth):
        j2=(j+1)%nth; idx=[i*nth+j,i*nth+j2,(i+1)*nth+j2,(i+1)*nth+j]
        pc=V[idx].mean(0); front=(pc[1]-HC[1])>0.25*HB
        F.append(idx); L.append([huv(V[k],front) for k in idx])
mk('Head',V,F,L,mat('Head','head.png',rough=0.55,spec=0.2,emit=0.12),'Head')
# ---------------- HAIR
HM=mat('Hair','hair.png',rough=0.45,spec=0.45)
CA,CB,CC=HA+0.09,HB+0.10,HCc+0.085; HC2=HC+np.array([0,-0.02,0.03])
def capP(thd,phd,s=1.0): return HC2+sell(np.radians(thd),np.radians(phd),CA*s,CB*s,CC*s)
def phmin(thd):
    f=math.sin(math.radians(thd))
    if f>0: return -28+48*f**0.6
    return -28-30*(-f)**1.5
nth2,nph2=48,12
Pc=np.zeros((nph2,nth2,3)); Uc=np.zeros((nph2,nth2,2))
for j in range(nth2):
    t=360*j/nth2; p0=phmin(t)
    for i in range(nph2):
        pp=p0+(90-p0)*(i/(nph2-1))**0.85
        Pc[i,j]=capP(t,pp); Uc[i,j]=[0.38+0.24*((j*4/nth2)%1.0),0.05+0.6*(1-i/(nph2-1))]
hairparts=[grid(Pc,Uc,wrap=True)]
def catmull(pts,M):
    pts=np.asarray(pts,float); P=np.vstack([pts[0]*2-pts[1],pts,pts[-1]*2-pts[-2]]); out=[]
    nseg=len(pts)-1
    for k in range(M):
        s=k/(M-1)*nseg; i=min(int(s),nseg-1); t=s-i
        p0,p1,p2,p3=P[i],P[i+1],P[i+2],P[i+3]
        out.append(0.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t**3))
    return np.array(out)
def strand(ctrl,w0,t0,M=18,NR=6,tipk=0.7,wrootk=0.8,outdir=None,u0=0.0):
    C=catmull(ctrl,M); P=np.zeros((M,NR,3)); UV=np.zeros((M,NR,2))
    for k in range(M):
        s=k/(M-1)
        T=C[min(k+1,M-1)]-C[max(k-1,0)]; T/=np.linalg.norm(T)+1e-9
        if outdir is None:
            o=C[k]-np.array([0,0,C[k][2]]); o=o if np.linalg.norm(o)>1e-3 else np.array([0,-1,0.])
        else: o=np.array(outdir,float)
        N=o-np.dot(o,T)*T; N/=np.linalg.norm(N)+1e-9; Bv=np.cross(T,N)
        w=w0*(wrootk+(1-wrootk)*min(1,s/0.25))
        if s>tipk: w*=max(0.06,(1-((s-tipk)/(1-tipk))**2)**0.5)
        tt=t0*(0.6+0.4*min(1,s/0.2))*(1 if s<tipk else max(0.25,(1-(s-tipk)/(1-tipk))))
        for r in range(NR):
            a=2*np.pi*r/NR
            P[k,r]=C[k]+Bv*w*np.cos(a)+N*tt*np.sin(a); UV[k,r]=[u0+0.3*r/NR,s]
    V,F,L=grid(P,UV,wrap=True)
    V,F,L=cap(V,F,L,list(range(NR))[::-1],C[0],[u0,0.0])
    V,F,L=cap(V,F,L,list(range((M-1)*NR,M*NR)),C[-1],[u0,1.0])
    return V,F,L
# ---- hair strands (voluminous wavy)
def wavy(pts,lat,amp,ph,freq=1.0):
    # pts: list of [x,y,z]; add lateral sinusoid growing with index
    out=[]
    n=len(pts)
    for k,p in enumerate(pts):
        f=k/(n-1); a=amp*min(1,f*1.6)
        out.append(np.array(p,float)+np.array(lat,float)*a*math.sin(ph+freq*k*2.2))
    return out
nb=13
for i in range(nb):
    a=-1+2*i/(nb-1); ph=rng.uniform(0,6.28)
    thr=-90+a*80
    p0=capP(thr,25,0.88); p1=capP(thr,-22,1.04)
    x0=a*0.80; yb=-0.74-0.05*(1-abs(a))
    pts=[[x0*0.92,yb,3.98],[x0*1.0,yb+0.02,3.55],[x0*1.06,yb+0.03,3.10],[x0*1.12,yb+0.05,2.70],[x0*1.15+0.06*a,yb+0.10,2.38+0.12*abs(a)+rng.uniform(-0.05,0.05)]]
    ctrl=[p0,p1]+wavy(pts,[1,0,0],0.11,ph)
    hairparts.append(strand(ctrl,0.21,0.085,M=12,NR=5,u0=rng.uniform(0,0.7)))
for side in (1,-1):
    for k,thd in enumerate([-12,-35,-58]):
        t=thd if side>0 else 180-thd
        ph=rng.uniform(0,6.28); oy=math.sin(math.radians(t))
        p0=capP(t,25,0.9); p1=capP(t,-18,1.08)
        pts=[[side*0.98,oy*0.75-0.05,3.95],[side*1.04,oy*0.7-0.12,3.50],[side*1.02,oy*0.68-0.18,3.05],[side*1.05,oy*0.62-0.22,2.62]]
        ctrl=[p0,p1]+wavy(pts,[0,1,0],0.10,ph)
        hairparts.append(strand(ctrl,0.19,0.085,M=14,NR=5,u0=rng.uniform(0,0.7)))
    for k,(thd,xe,ye,ze) in enumerate([(8,0.92,0.22,2.70),(25,0.84,0.45,2.55),(42,0.74,0.60,2.62),(58,0.62,0.66,2.80)]):
        t=thd if side>0 else 180-thd
        ph=rng.uniform(0,6.28)
        p0=capP(t,22,0.9); p1=capP(t,-8,1.07)
        pts=[[side*(xe+0.10),ye*0.6,4.05],[side*(xe+0.06),ye*0.88,3.62],[side*(xe+0.02),ye,3.20],[side*xe,ye*1.0,ze+0.2],[side*(xe-0.06),ye*0.96,ze]]
        ctrl=[p0,p1]+wavy(pts,[side,0,0],0.09,ph)
        hairparts.append(strand(ctrl,0.18,0.08,M=13,NR=5,u0=rng.uniform(0,0.7)))
# bangs (thin swept curtain bangs hugging the forehead)
for side in (1,-1):
    for k in range(4):
        xx=0.06+0.19*k
        root=[side*0.02,0.10,HC2[2]+CC*0.97]
        fy=HB+0.045
        ctrl=[root,[side*(xx*0.5+0.04),0.55,5.53],[side*(xx+0.04),fy,5.33-0.03*k],[side*(xx+0.13+0.05*k),fy+0.005,5.13-0.07*k*k*0.55]]
        hairparts.append(strand(ctrl,0.15,0.035,M=12,tipk=0.6,wrootk=0.9,outdir=[0,1,0.2],u0=rng.uniform(0,0.7)))
    # face-framing lock
    ctrl=[capP(65 if side>0 else 115,30,0.95),[side*0.86,0.50,4.75],[side*0.88,0.55,4.30],[side*0.84,0.58,3.95],[side*0.90,0.52,3.65]]
    hairparts.append(strand(ctrl,0.12,0.06,M=16,outdir=[side,0.6,0],u0=0.3))
v,f,l=merge(*hairparts); mk('Hair',v,f,l,HM,'Head')
# ---------------- TIARA + HALO
GM=mat('Gold','gold.png',rough=0.25,spec=0.8)
GEM=mat('Gem',col=(0.55,0.85,1.0),rough=0.05,spec=1.0,emit=0.4,ecol=(0.5,0.85,1.0))
tp=[]
for k in range(25):
    t=50+80*k/24; tp.append(capP(t,24,1.04))
tp=np.array(tp)
tparts=[strand(tp,0.035,0.03,M=25,NR=4,tipk=0.97,wrootk=1.0,outdir=[0,0,1])]
def diamond(c,up,side,h,w,d=0.03):
    c=np.array(c);up=np.array(up);side=np.array(side);fw=np.cross(side,up)
    V=[c-side*w,c+side*w,c+up*h,c-up*h*0.15,c+fw*d,c-fw*d]
    F=[[0,4,2],[4,1,2],[1,5,2],[5,0,2],[4,0,3],[1,4,3],[5,1,3],[0,5,3]]
    return np.array(V),F,[[[0.5,0.5]]*3]*8
for k,t in enumerate([60,75,90,105,120]):
    p=capP(t,24,1.05); h=[0.09,0.13,0.20,0.13,0.09][k]
    ang=math.radians(t); side=[-math.sin(ang),math.cos(ang),0]
    tparts.append(diamond(p,[0,0.35,1],side,h,0.07+0.02*(k==2),d=0.045))
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=0.03,location=tuple(np.array(p)+np.array([0,0.35,1])/np.linalg.norm([0,0.35,1])*h*1.05)); bb=bpy.context.active_object; bb.name='TiaraBead%d'%k; bb.data.materials.append(GM); bb['part']='Head'
v,f,l=merge(*tparts); mk('Tiara',v,f,l,GM,'Head')
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=0.055,location=tuple(capP(90,24,1.08)+np.array([0,0.04,0.09])))
g=bpy.context.active_object; g.name='TiaraGem'; g.scale=(1,0.6,1.3); g.data.materials.append(GEM); g['part']='Head'
bpy.ops.mesh.primitive_torus_add(major_radius=0.56,minor_radius=0.06,major_segments=40,minor_segments=6,location=(0,-0.02,6.06),rotation=(math.radians(16),0,0))
h=bpy.context.active_object; h.name='Halo'; h['part']='Head'
h.data.materials.append(mat('HaloM',col=(1.0,0.70,0.12),emit=2.2,ecol=(1.0,0.55,0.05),rough=0.3))
# ---------------- DRESS
DZ=np.array([2.82,2.4,2.0,1.5,1.0,0.55]); DX=np.array([0.88,1.02,1.16,1.38,1.60,1.80]); DYF=np.array([0.53,0.70,0.86,1.10,1.38,1.62]); DYB=np.array([0.53,0.66,0.80,0.98,1.16,1.36])
def prof(z):
    z=np.clip(z,DZ[-1],DZ[0]); return np.interp(-z,-DZ,DX),np.interp(-z,-DZ,DYF),np.interp(-z,-DZ,DYB)
NRUF=15; NA=75
TIERS=[(2.84,2.02,0.00),(2.20,1.48,0.04),(1.68,0.98,0.08),(1.18,0.52,0.12)]
TM=mat('Tier','tier.png',rough=0.55,spec=0.2)
dparts=[];trims=[]
for ti,(zt,zh,push) in enumerate(TIERS):
    nr=5; P=np.zeros((nr+1,NA,3)); UV=np.zeros((nr+1,NA,2))
    th=np.linspace(0,2*np.pi,NA,endpoint=False)
    for i in range(nr):
        s=i/(nr-1); z=zt+(zh-zt)*s
        rx,ryf,ryb=prof(z)
        ry=np.where(np.sin(th)>0,ryf,ryb)
        amp=(0.012+0.055*s**1.2)*(1+0.15*ti)
        wav=np.sin(NRUF*th)
        fl=push+0.12*s**2+(0.0 if ti==0 else 0.03*(1-s))
        x=(rx+fl+amp*wav)*np.cos(th); y=(ry+fl+amp*wav)*np.sin(th)
        zz=z-0.012*s**2*(wav+1)
        P[i,:,0]=x;P[i,:,1]=y;P[i,:,2]=zz; UV[i,:,0]=th/(2*np.pi); UV[i,:,1]=1-s
    P[nr]=P[nr-1]*np.array([0.985,0.985,1.0])+np.array([0,0,-0.03]); UV[nr]=UV[nr-1]; UV[nr,:,1]=0.008; UV[nr-1,:,1]=0.02
    dparts.append(grid(P,UV,wrap=True,flip=True))
    pass #trims.append(strand(np.vstack([P[-1],P[-1][:1]])*np.array([1,1,1])+np.array([0,0,0.005]),0.016,0.016,M=NA+1,NR=3,tipk=2,wrootk=1.0,outdir=[0,0,1]))
v,f,l=merge(*dparts); dr=mk('Dress',v,f,l,TM,'Torso')
# belt + bow + chest gem
bel=[]
for k in range(65):
    t=2*np.pi*k/64; x,y=se(np.array(t),0.79,0.445,4); bel.append([float(x),float(y),2.80])
trims.append(strand(bel,0.05,0.03,M=65,NR=4,tipk=2,wrootk=1.0,outdir=[0,0,1]))
def loop(c,dirx,L,R):
    pts=[]
    for k in range(17):
        a=2*np.pi*k/16; pts.append([c[0]+dirx*(L*0.5*(1-math.cos(a))),c[1]+0.03*math.sin(a)**2,c[2]+R*math.sin(a)])
    return strand(pts,0.05,0.025,M=24,NR=5,tipk=2,wrootk=1.0,outdir=[0,1,0])
for sd in (1,-1):
    trims.append(loop([0,0.47,2.82],sd,0.30,0.10))
    trims.append(strand([[0,0.47,2.79],[sd*0.06,0.50,2.62],[sd*0.12,0.53,2.45]],0.045,0.02,M=10,NR=4,tipk=0.6,wrootk=1.0,outdir=[0,1,0]))
v,f,l=merge(*trims); mk('DressGold',v,f,l,GM,'Torso')
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=0.06,location=(0,0.5,2.82)); g=bpy.context.active_object; g.name='BowKnot'; g.data.materials.append(GM); g['part']='Torso'
# chest heart gem with gold frame
hp=[]
for k in range(41):
    t=2*np.pi*k/40; x=16*math.sin(t)**3; y=13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
    hp.append([x*0.0085,0.0,y*0.0085])
hp=np.array(hp)
def onchest(p,zc):
    q=p.copy(); q[:,2]+=zc; q[:,1]=0.475+0.02; return q
v,f,l=strand(onchest(hp,3.50),0.016,0.016,M=41,NR=4,tipk=2,wrootk=1.0,outdir=[0,1,0]); mk('ChestFrame',v,f,l,GM,'Torso')
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=0.09,location=(0,0.50,3.505)); g=bpy.context.active_object; g.name='ChestGem'; g.scale=(1.05,0.5,0.95); g.data.materials.append(GEM); g['part']='Torso'
# ---------------- SLEEVES
SM=mat('Sleeve','sleeve.png',rough=0.55,spec=0.2)
for side,nm in ((1,'Right Arm'),(-1,'Left Arm')):
    na,nr=36,9; P=np.zeros((nr,na,3)); UV=np.zeros((nr,na,2))
    th=np.linspace(0,2*np.pi,na,endpoint=False)
    for i in range(nr):
        s=i/(nr-1); ph=math.radians(80-130*s)
        r=0.56*math.cos(ph)*(1+0.06*np.sin(8*th)*math.sin(math.pi*s)) ; z=3.70+0.40*math.sin(ph)
        if s>0.85: r=r*(1+0.4*(s-0.85))
        P[i,:,0]=1.5*side+r*np.cos(th)*1.0; P[i,:,1]=r*np.sin(th)*0.95; P[i,:,2]=z; UV[i,:,0]=th/(2*np.pi); UV[i,:,1]=1-s*0.95
    V1,F1,L1=grid(P,UV,wrap=True,flip=(side<0))
    V1,F1,L1=cap(V1,F1,L1,list(range(na)) if side>0 else list(range(na))[::-1],[1.5*side,0,4.12],[0.5,1.0])
    mk('Sleeve'+('R' if side>0 else 'L'),V1,F1,L1,SM,nm)
# ---------------- WINGS
with bpy.data.libraries.load(os.environ['WINGS']) as (src,dst): dst.objects=['WingR','WingL']
WMm=mat('Wing','feather.png',rough=0.6,spec=0.15,emit=0.15)
for ob in dst.objects:
    sc.collection.objects.link(ob); ob.data.materials.clear(); ob.data.materials.append(WMm); ob['part']='Torso'
# ---------------- report
tot=0
for o in bpy.data.objects:
    if o.type=='MESH':
        n=sum(len(p.vertices)-2 for p in o.data.polygons); tot+=n; print('TRIS',o.name,n,o.get('part'))
print('TOTAL',tot)
for o in bpy.data.objects:
    if o.type=='MESH': o.select_set(False)
bpy.ops.wm.save_as_mainfile(filepath=WD+'/princess.blend')
print('BUILD_OK')
