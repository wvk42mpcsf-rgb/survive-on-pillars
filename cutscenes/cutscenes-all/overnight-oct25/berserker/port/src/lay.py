
# lay.py — ScreenGui-semantics layer engine (Tab, Oct 25 2026). Scene -> per-frame draws -> layers.json -> player renders the video.
import json, math, os, numpy as np, cv2
from PIL import Image
W,H,FPS=1280,720,30
class Assets:
    def __init__(s,root): s.root=root; s.a={}; os.makedirs(root,exist_ok=True)
    def img(s,name,rgba,meta=None,maxpx=512):
        """rgba float HxWx4 straight alpha. Downscale so the longest side <= maxpx. Stored 'native' display size = original px."""
        rgba=np.clip(rgba,0,1).astype(np.float32); h,w=rgba.shape[:2]
        k=min(1.0,maxpx/max(h,w)); 
        st=cv2.resize(rgba,(max(1,int(round(w*k))),max(1,int(round(h*k)))),interpolation=cv2.INTER_AREA) if k<1 else rgba
        fn=name+".png"; Image.fromarray((st*255+0.5).astype(np.uint8),"RGBA").save(os.path.join(s.root,fn),optimize=True)
        s.a[name]=dict(type="image",file=fn,tex=[st.shape[1],st.shape[0]],native=[w,h],meta=meta or {}); s.a[name]["_px"]=st
        return name
    def flip(s,name,frames,fps=None,meta=None,maxframe=256,sheet=1024):
        """frames: list of float HxWx4 same size. Packs into <=1024^2 sheets."""
        h,w=frames[0].shape[:2]; k=min(1.0,maxframe/max(h,w)); fw,fh=max(1,int(round(w*k))),max(1,int(round(h*k)))
        cols=max(1,sheet//fw); rows=max(1,sheet//fh); per=cols*rows
        fr=[cv2.resize(np.clip(f,0,1).astype(np.float32),(fw,fh),interpolation=cv2.INTER_AREA) for f in frames]
        files=[]; 
        for si in range(0,len(fr),per):
            chunk=fr[si:si+per]; r=(len(chunk)+cols-1)//cols
            sh=np.zeros((r*fh,min(cols,len(chunk))*fw,4),np.float32)
            for j,f in enumerate(chunk): sh[(j//cols)*fh:(j//cols+1)*fh,(j%cols)*fw:(j%cols+1)*fw]=f
            fn="%s_sheet%d.png"%(name,si//per); Image.fromarray((sh*255+0.5).astype(np.uint8),"RGBA").save(os.path.join(s.root,fn),optimize=True); files.append(fn)
        s.a[name]=dict(type="flipbook",files=files,frame=[fw,fh],cols=cols,rows=rows,count=len(fr),per_sheet=per,native=[w,h],fps=fps,meta=meta or {})
        s.a[name]["_frames"]=fr; return name
    def solid(s,name,meta=None):
        s.a[name]=dict(type="solid",meta=meta or {"roblox":"Frame (BackgroundColor3 = tint, BackgroundTransparency = transparency)"}); return name
    def get(s,name,frame=0):
        A=s.a[name]
        if A["type"]=="image": return A["_px"]
        if A["type"]=="flipbook": return A["_frames"][int(frame)%A["count"]]
        return None
class Rec:
    """immediate-mode recorder: scene calls D(...) per frame."""
    def __init__(s): s.fr=[]; s.cur=None; s.cam=[]
    def begin(s,fi): s.cur=[]; s.fr.append(s.cur)
    def camera(s,zoom=1.0,dx=0.0,dy=0.0,cx=640.0,cy=360.0): s.cam.append((zoom,dx,dy,cx,cy))
    def D(s,lid,asset,x,y,w,h,rot=0.0,a=1.0,tint=(1,1,1),frame=0,z=0,world=True,tile=None,crop=1.0,cropy=1.0):
        if crop<=0.002 or cropy<=0.002: return
        if a<=0.004 or w<=0.5 or h<=0.5: return
        s.cur.append(dict(id=lid,asset=asset,x=float(x),y=float(y),w=float(w),h=float(h),rot=float(rot),a=float(min(a,1.0)),tint=tuple(float(min(max(c,0),1)) for c in tint),frame=int(frame),z=float(z),world=world,tile=tile,crop=float(min(crop,1.0)),cropy=float(min(cropy,1.0))))
def comp(assets,draws,cam,bg=(0,0,0)):
    """composite one frame with ScreenGui semantics: normal alpha blend, ImageColor3 multiply, rotation about centre, world parent = camera frame."""
    acc=np.zeros((H,W,3),np.float32); acc[:]=bg
    zoom,dx,dy,ccx,ccy=cam
    for d in sorted(draws,key=lambda d:d["z"]):
        x,y,w,h=d["x"],d["y"],d["w"],d["h"]
        if d["world"]:
            x=(x-ccx)*zoom+ccx+dx; y=(y-ccy)*zoom+ccy+dy; w*=zoom; h*=zoom
        A=assets.a[d["asset"]]; tint=np.array(d["tint"],np.float32); al=d["a"]
        if A["type"]=="solid":
            x0,y0=int(round(x-w/2)),int(round(y-h/2)); X0,Y0,X1,Y1=max(x0,0),max(y0,0),min(int(round(x+w/2)),W),min(int(round(y+h/2)),H)
            if X1>X0 and Y1>Y0: r=acc[Y0:Y1,X0:X1]; r*=(1-al); r+=tint*al
            continue
        src=assets.get(d["asset"],d["frame"])
        if d.get("crop",1.0)<0.999: src=src[:, :max(1,int(round(src.shape[1]*d["crop"])))]
        if d.get("cropy",1.0)<0.999: src=src[:max(1,int(round(src.shape[0]*d["cropy"]))), :]
        sh,sw=src.shape[:2]
        if d["tile"]:  # ScaleType.Tile: tile size in 720p px
            tw,th=d["tile"]; reps_x=int(math.ceil(w/tw))+1; reps_y=int(math.ceil(h/th))+1
            t1=cv2.resize(src,(max(1,int(round(tw))),max(1,int(round(th)))),interpolation=cv2.INTER_AREA)
            big=np.tile(t1,(reps_y,reps_x,1))[:int(h),:int(w)]
            src=big; sh,sw=src.shape[:2]; sxk=1.0; syk=1.0
        else: sxk=w/sw; syk=h/sh
        th_=math.radians(d["rot"]); c,s_=math.cos(th_),math.sin(th_)
        # affine: dest = R*S*(p - centre_src) + (x,y)   (Roblox Rotation is clockwise in degrees; screen y down -> same matrix)
        M=np.array([[c*sxk,-s_*syk,0],[s_*sxk,c*syk,0]],np.float64)
        M[:,2]=np.array([x,y])-M[:,:2]@np.array([sw/2,sh/2])
        hw=abs(c)*w/2+abs(s_)*h/2; hh=abs(s_)*w/2+abs(c)*h/2
        X0,Y0=max(int(x-hw)-2,0),max(int(y-hh)-2,0); X1,Y1=min(int(x+hw)+3,W),min(int(y+hh)+3,H)
        if X1<=X0 or Y1<=Y0: continue
        M2=M.copy(); M2[0,2]-=X0; M2[1,2]-=Y0
        pm=src.copy(); pm[...,:3]*=pm[...,3:4]
        inter=cv2.INTER_AREA if (sxk<0.7 and syk<0.7 and abs(s_)<1e-3) else cv2.INTER_LINEAR
        if inter==cv2.INTER_AREA:
            nw,nh=max(1,int(round(w))),max(1,int(round(h)))
            pm=cv2.resize(pm,(nw,nh),interpolation=cv2.INTER_AREA); M2=np.array([[1,0,x-nw/2-X0],[0,1,y-nh/2-Y0]],np.float64)
            o=cv2.warpAffine(pm,M2,(X1-X0,Y1-Y0),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT,borderValue=0)
        else:
            o=cv2.warpAffine(pm,M2,(X1-X0,Y1-Y0),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT,borderValue=0)
        a=o[...,3:4]*al; col=o[...,:3]*tint*al
        r=acc[Y0:Y1,X0:X1]; r*=(1-a); r+=col
    return acc
# ---------------- export ----------------
PROPS=["x","y","w","h","rot","tr","r","g","b","frame","crop","cropy"]
def _vals(d):
    return dict(x=d["x"]/W,y=d["y"]/H,w=d["w"]/W,h=d["h"]/H,rot=d["rot"],tr=1-d["a"],r=d["tint"][0],g=d["tint"][1],b=d["tint"][2],frame=d["frame"],crop=d["crop"],cropy=d["cropy"])
TOL=dict(x=0.0012,y=0.0015,w=0.0012,h=0.0015,rot=0.4,tr=0.01,r=0.01,g=0.01,b=0.01,crop=0.004,cropy=0.004)
def _simplify(ts,vs,tol):
    n=len(ts)
    if n<=2: return list(range(n))
    keep=[0]; i=0
    while i<n-1:
        j=i+2
        while j<n:
            t0,t1=ts[i],ts[j]; v0,v1=vs[i],vs[j]
            ok=True
            for k in range(i+1,j):
                f=(ts[k]-t0)/(t1-t0); 
                if abs(v0+(v1-v0)*f-vs[k])>tol: ok=False; break
            if not ok: break
            j+=1
        keep.append(j-1); i=j-1
    return keep
def export(assets,rec,path,meta):
    layers={}; order=[]
    for fi,draws in enumerate(rec.fr):
        for d in draws:
            key=(d["id"],d["asset"])
            L=layers.get(key)
            if L is None:
                L=layers[key]=dict(id=d["id"],asset=d["asset"],z=d["z"],world=d["world"],tile=d["tile"],samples=[]); order.append(key)
            L["samples"].append((fi,_vals(d)))
    out=[]; ids={}
    for key in order: ids[key[0]]=ids.get(key[0],0)+1
    for key in order:
        L=layers[key]; lid=key[0] if ids[key[0]]==1 else key[0]+"@"+key[1]; sm=L["samples"]; spans=[]; cur=[sm[0]]
        for a,b in zip(sm[:-1],sm[1:]):
            if b[0]==a[0]+1: cur.append(b)
            else: spans.append(cur); cur=[b]
        spans.append(cur)
        js=[]
        for sp in spans:
            ts=[f/FPS for f,_ in sp]; tracks={}
            for p in PROPS:
                vs=[v[p] for _,v in sp]
                if p=="frame":
                    k=[[round(ts[0],4),vs[0],"Constant"]]
                    for i in range(1,len(vs)):
                        if vs[i]!=vs[i-1]: k.append([round(ts[i],4),vs[i],"Constant"])
                else:
                    if max(vs)-min(vs)<1e-6: k=[[round(ts[0],4),round(vs[0],5),"Linear"]]
                    else: k=[[round(ts[i],4),round(vs[i],5),"Linear"] for i in _simplify(ts,vs,TOL[p])]
                tracks[p]=k
            js.append(dict(t0=round(ts[0],4),t1=round(ts[-1]+1/FPS,4),keys=tracks))
        A=assets.a[L["asset"]]
        out.append(dict(id=lid,asset=L["asset"],kind=A["type"],z=L["z"],parent="World" if L["world"] else "Screen",scaleType=("Tile" if L["tile"] else "Stretch"),tileSize720=L["tile"],spans=js))
    # asset table + just-in-time windows
    used={}
    for fi,draws in enumerate(rec.fr):
        for d in draws:
            u=used.setdefault(d["asset"],[fi,fi]); u[1]=fi
    at={}
    for n,A in assets.a.items():
        if n not in used: continue
        e={k:v for k,v in A.items() if not k.startswith("_")}
        e["firstUse"]=round(used[n][0]/FPS,3); e["lastUse"]=round(used[n][1]/FPS,3)
        at[n]=e
    cams=[[round(i/FPS,4)]+[round(v,5) for v in c[:3]] for i,c in enumerate(rec.cam)]
    # simplify camera
    ts=[c[0] for c in cams]; keepi=set([0,len(cams)-1])
    for j,tol in ((1,0.0008),(2,0.3),(3,0.3)):
        keepi|=set(_simplify(ts,[c[j] for c in cams],tol))
    cam=[dict(t=cams[i][0],zoom=cams[i][1],dx=cams[i][2]/W,dy=cams[i][3]/H) for i in sorted(keepi)]
    doc=dict(meta,canvas=dict(width=W,height=H,fps=FPS,aspect="16:9",coords="scale 0..1 of the 16:9 canvas; x,y = centre (AnchorPoint 0.5,0.5); w,h = Size scale; rot = Rotation degrees; tr = ImageTransparency; r,g,b = ImageColor3 0..1; frame = flipbook frame index; crop = fraction of the texture width shown from the left (ImageRectSize.X = crop*texW, Size already matches the shown part); cropy = same for height from the top (ImageRectSize.Y) — used for things rising out of the ground"),
             duration=round(len(rec.fr)/FPS,3),camera=dict(note="World layers are children of a 'World' Frame: Size = (zoom, zoom) scale, AnchorPoint 0.5,0.5, Position = (0.5+dx, 0.5+dy). Screen layers are not.",keys=cam),
             assets=at,layers=out)
    json.dump(doc,open(path,"w"),separators=(",",":"))
    return doc
# ---------------- player (reads layers.json; what the game will draw) ----------------
def _ev(keys,t):
    if t<=keys[0][0]: return keys[0][1]
    for a,b in zip(keys[:-1],keys[1:]):
        if t<b[0]:
            if b[2]=="Constant": return a[1]
            f=(t-a[0])/(b[0]-a[0]); return a[1]+(b[1]-a[1])*f
    return keys[-1][1]
def play_frame(assets,doc,fi):
    t=fi/FPS+1e-6; draws=[]
    for L in doc["layers"]:
        for sp in L["spans"]:
            if sp["t0"]-1e-4<=t<sp["t1"]-1e-4:
                k=sp["keys"]; v={p:_ev(k[p],t) for p in PROPS}
                draws.append(dict(asset=L["asset"],x=v["x"]*W,y=v["y"]*H,w=v["w"]*W,h=v["h"]*H,rot=v["rot"],a=1-v["tr"],tint=(v["r"],v["g"],v["b"]),frame=int(round(v["frame"])),z=L["z"],world=L["parent"]=="World",tile=L["tileSize720"],crop=v["crop"],cropy=v["cropy"]))
                break
    ck=doc["camera"]["keys"]; 
    def cv(p):
        if t<=ck[0]["t"]: return ck[0][p]
        for a,b in zip(ck[:-1],ck[1:]):
            if t<b["t"]: f=(t-a["t"])/(b["t"]-a["t"]); return a[p]+(b[p]-a[p])*f
        return ck[-1][p]
    cam=(cv("zoom"),cv("dx")*W,cv("dy")*H,640.0,360.0)
    return comp(assets,draws,cam), len(draws)
