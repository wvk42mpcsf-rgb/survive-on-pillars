
import numpy as np
from PIL import Image
OBJ="/home/user/tab/files/game/berserker-contest/Dummy.obj"
_V=[];_G={};_c=None
for _l in open(OBJ):
    if _l.startswith("v "): _V.append([float(x) for x in _l.split()[1:4]])
    elif _l.startswith("g "): _c=_l.split()[1]; _G[_c]=[]
    elif _l.startswith("f "):
        _i=[int(p.split("/")[0])-1 for p in _l.split()[1:]]
        for k in range(1,len(_i)-1): _G[_c].append([_i[0],_i[k],_i[k+1]])
_V=np.array(_V,np.float64); _V-=np.array([-4.8,3.0,3.35])   # torso centre at origin, y up
NAMES={"Dummy1":"head","Dummy2":"armA","Dummy3":"armB","Dummy4":"legA","Dummy5":"legB","Dummy6":"torso"}
PARTS={}
for g,n in NAMES.items():
    f=np.array(_G[g]); PARTS[n]=(_V, f)
# armA at x=+1.5, armB at x=-1.5, legA x=+0.5, legB x=-0.5 ; character faces -Z or +Z? we treat camera looking along -Z (viewer at +z)
PIV={"head":(0,1.0,0),"armA":(1.5,0.5,0),"armB":(-1.5,0.5,0),"legA":(0.5,-1.0,0),"legB":(-0.5,-1.0,0),"torso":(0,0,0)}
def Rx(a): c,s=np.cos(a),np.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def Ry(a): c,s=np.cos(a),np.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def Rz(a): c,s=np.cos(a),np.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
HANDS={"armA":np.array([1.5,-1.0,0]),"armB":np.array([-1.5,-1.0,0])}
def render(pose=None, yaw=0.0, pitch=0.0, roll=0.0, px=60, size=None, color=(0.62,0.63,0.66), light=(-0.5,0.7,0.6),
           amb=0.35, rim=None, rimdir=(1,0.2,-0.3), ss=2, partcol=None):
    """pose: {part:(rx,ry,rz)} radians about its joint. returns (RGBA float array HxWx4, points dict in px)"""
    pose=pose or {}
    B=Rz(roll)@Rx(pitch)@Ry(yaw)
    tris=[];cols=[];pts={}
    L=np.array(light,float);L/=np.linalg.norm(L); RD=np.array(rimdir,float);RD/=np.linalg.norm(RD)
    for n,(V,F) in PARTS.items():
        a=pose.get(n,(0,0,0)); p=np.array(PIV[n],float)
        R=Rz(a[2])@Ry(a[1])@Rx(a[0])
        vv=(V[np.unique(F)]); 
        W_=(V-p)@R.T+p
        if n=="head" and "torso" in pose: pass
        tw=pose.get("torso",(0,0,0)); RT=Rz(tw[2])@Ry(tw[1])@Rx(tw[0])
        if n!="torso": W_=W_@RT.T
        else: W_=V@RT.T
        W_=W_@B.T
        t=W_[F]; tris.append(t)
        c=np.array(partcol.get(n,color) if partcol else color)
        cols.append(np.repeat(c[None],len(F),0))
        if n in HANDS:
            h=(HANDS[n]-p)@R.T+p; h=h@RT.T@B.T; pts[n]=h
    hp=np.array([0,1.6,0]); pts["head"]=hp@ (Rz(pose.get("torso",(0,0,0))[2])@Ry(pose.get("torso",(0,0,0))[1])@Rx(pose.get("torso",(0,0,0))[0])).T@B.T
    T=np.concatenate(tris); C=np.concatenate(cols)
    nrm=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); nl=np.linalg.norm(nrm,axis=1,keepdims=True)+1e-9; nrm/=nl
    vis=nrm[:,2]>0
    T=T[vis];C=C[vis];nrm=nrm[vis]
    sh=amb+(1-amb)*np.clip(nrm@L,0,1)
    shade=C*sh[:,None]
    if rim is not None:
        rk=np.clip(nrm@RD,0,1)**2.0
        shade=shade+np.array(rim)[None]*rk[:,None]
    allp=np.concatenate([T.reshape(-1,3)]+[v[None] for v in pts.values()])
    s=px*ss
    mn=allp[:,:2].min(0)-0.4; mx=allp[:,:2].max(0)+0.4
    if size is None:
        Wd=int((mx[0]-mn[0])*s)+4; Hd=int((mx[1]-mn[1])*s)+4; cx=(mn[0]+mx[0])/2; cy=(mn[1]+mx[1])/2
    else:
        Wd,Hd=size[0]*ss,size[1]*ss; cx,cy=0.0,0.0
    def P(v): return np.stack([(v[...,0]-cx)*s+Wd/2,(-(v[...,1]-cy))*s+Hd/2,v[...,2]],-1)
    T2=P(T)
    img=np.zeros((Hd,Wd,3),np.float32); zb=np.full((Hd,Wd),-1e9,np.float32); al=np.zeros((Hd,Wd),np.float32)
    for i in range(len(T2)):
        a,b,c=T2[i]
        x0=int(max(min(a[0],b[0],c[0]),0)); x1=int(min(max(a[0],b[0],c[0])+1,Wd)); y0=int(max(min(a[1],b[1],c[1]),0)); y1=int(min(max(a[1],b[1],c[1])+1,Hd))
        if x1<=x0 or y1<=y0: continue
        xs,ys=np.meshgrid(np.arange(x0,x1)+0.5,np.arange(y0,y1)+0.5)
        d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        w0=((b[1]-c[1])*(xs-c[0])+(c[0]-b[0])*(ys-c[1]))/d; w1=((c[1]-a[1])*(xs-c[0])+(a[0]-c[0])*(ys-c[1]))/d; w2=1-w0-w1
        m=(w0>=-1e-4)&(w1>=-1e-4)&(w2>=-1e-4)
        if not m.any(): continue
        z=w0*a[2]+w1*b[2]+w2*c[2]
        reg=zb[y0:y1,x0:x1]; m=m&(z>reg)
        reg[m]=z[m]; img[y0:y1,x0:x1][m]=shade[i]; al[y0:y1,x0:x1][m]=1
    out=np.dstack([img,al])
    im=Image.fromarray((np.clip(out,0,1)*255).astype(np.uint8),"RGBA")
    if ss>1: im=im.resize((Wd//ss,Hd//ss),Image.LANCZOS)
    P2={k:((v[0]-cx)*px+Wd/ss/2,(-(v[1]-cy))*px+Hd/ss/2) for k,v in pts.items()}
    return im,P2
