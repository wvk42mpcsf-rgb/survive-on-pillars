
import numpy as np, cv2, math, sys
sys.path.insert(0,"/home/user/tab/tasks/c6cc5a96-77ad-4f08-9251-6e05a8bb45fb")
from fx import text_mask, letters, FONTS, ease, clamp, outexp, lin
W,H,FPS=1280,720,30
def rgba(col,alpha):
    a=np.clip(alpha,0,1).astype(np.float32); return np.dstack([np.ones(a.shape+(3,),np.float32)*np.array(col,np.float32),a])
def over(dst,src):
    a=src[...,3:4]; out=dst.copy(); out[...,:3]=dst[...,:3]*(1-a)+src[...,:3]*a  # (premult-ish on straight colours, fine for baking)
    na=dst[...,3:4]+a*(1-dst[...,3:4]); out[...,:3]=np.where(na>1e-4,(dst[...,:3]*dst[...,3:4]*(1-a)+src[...,:3]*a)/np.maximum(na,1e-4),0); out[...,3:4]=na; return out
def radial(n=256,power=2.2,col=(1,1,1)):
    y,x=np.mgrid[0:n,0:n].astype(np.float32); d=np.sqrt((x-n/2+0.5)**2+(y-n/2+0.5)**2)/(n/2)
    return rgba(col,np.exp(-d*d*power)*(d<1))
def ring(n=512,th=0.04,col=(1,1,1),noise=0.0,seed=0,soft=0.008):
    y,x=np.mgrid[0:n,0:n].astype(np.float32); d=np.sqrt((x-n/2+0.5)**2+(y-n/2+0.5)**2)/(n/2)
    a=np.clip(1-np.abs(d-(1-th))/th,0,1); a=np.clip(a*1.6,0,1)
    if noise>0:
        r=np.random.default_rng(seed); ang=np.arctan2(y-n/2,x-n/2)
        k=np.zeros_like(a)
        for f in (5,9,17,31): k+=np.sin(ang*f+r.uniform(0,6.28))*r.uniform(0.5,1)
        a*=np.clip((k/2.5+0.4)*2.5,0,1)**1.0*noise+(1-noise)
    return rgba(col,a)
def dot(n=32,col=(1,1,1),core=0.35):
    y,x=np.mgrid[0:n,0:n].astype(np.float32); d=np.sqrt((x-n/2+0.5)**2+(y-n/2+0.5)**2)/(n/2)
    return rgba(col,np.clip((1-d)/0.15,0,1)*(d<core*3)*0+np.clip(1-(d/core),0,1)**0.5*(d<core)+np.exp(-d*d*6)*0.5*(d>=core))
def glowdot(n=64,core=(1,1,1),glow=(1,0.5,0.1),cr=0.12):
    y,x=np.mgrid[0:n,0:n].astype(np.float32); d=np.sqrt((x-n/2+0.5)**2+(y-n/2+0.5)**2)/(n/2)
    c=np.clip((cr-d)/0.04+1,0,1); g=np.exp(-d*d*7)*(1-c)
    a=np.clip(c+g,0,1); col=(np.array(core)*c[...,None]+np.array(glow)*g[...,None])/np.maximum(a[...,None],1e-4)
    return np.dstack([col,a]).astype(np.float32)
def textimg(s,font,size,col=(1,1,1),track=0.0,outline=0,ocol=(0,0,0),glow=0,gcol=(1,1,1),galpha=0.8):
    m=text_mask(s,font,size,track); pad=outline+int(glow*2.2)+4
    m=np.pad(m,pad); a=m.copy(); col_=np.ones(m.shape+(3,),np.float32)*np.array(col,np.float32)
    out=rgba(col,m)
    if outline>0:
        o=cv2.dilate(m,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*outline+1,2*outline+1)))
        out=over(rgba(ocol,o),out)
    if glow>0:
        g=cv2.GaussianBlur(np.maximum(m,cv2.dilate(m,np.ones((3,3),np.uint8))),(0,0),glow)*galpha*1.6
        out=over(rgba(gcol,np.clip(g,0,galpha)),out)
    return out
NZ=None
def _noise(n,seed,octs=4):
    r=np.random.default_rng(seed); out=np.zeros((n,n),np.float32); amp=1.0; tot=0
    for o in range(octs):
        g=4*2**o; z=r.random((g,g)).astype(np.float32)
        z=np.tile(z,(3,3)); big=cv2.resize(z,(n*3,n*3),interpolation=cv2.INTER_CUBIC)[n:2*n,n:2*n]
        out+=big*amp; tot+=amp; amp*=0.5
    out/=tot; return (out-out.min())/(out.max()-out.min())
_NZ=_noise(256,3)
def nsample(u,v): return cv2.remap(_NZ,(u%256).astype(np.float32),(v%256).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)
TONG=[(0.0,1.0,0.62),(-0.40,0.66,0.42),(0.40,0.72,0.42),(-0.70,0.40,0.28),(0.68,0.44,0.28),(-0.18,0.86,0.36),(0.20,0.80,0.34)]
def flame_frame(F,t,seed,ink=(0.035,0.018,0.016),mid=(1.0,0.56,0.08),core=(1.0,0.95,0.86),glow=(1.0,0.6,0.2),inkon=True):
    """cel flame on transparent canvas; anchor (fist) at canvas x=w/2, y = 0.62*h. returns RGBA"""
    h=int(F*1.5); w=int(F*1.15); P=int(F*0.25)
    vv,uu=np.mgrid[0:h,0:w].astype(np.float32)
    u=(uu/w-0.5)*2.2; v=(1-vv/h)*1.2-0.2
    n=nsample(uu/w*50+seed*37,vv/h*70+t*230+seed*53); n2=nsample(uu/w*120+seed*11,vv/h*150+t*380)
    ud=u+(n-0.5)*0.75*np.clip(v,0,2); vd=v+(n2-0.5)*0.10
    I=np.full(u.shape,-1.0,np.float32)
    for k,(uc,hc,wc) in enumerate(TONG):
        fl=0.82+0.18*math.sin(t*(11+k*2.3)+seed+k); ht=hc*fl; sway=(0.30*math.sin(t*6+k*1.7+seed)+0.12*uc)*np.clip(vd,0,2)**1.4
        q=np.clip(vd/ht,0,1.0); bot=np.sqrt(np.clip(1-(np.minimum(vd,0)/0.16)**2,0,1)); prof=wc*(1-q)**0.8*bot
        Ik=1-np.abs(ud-uc-sway*q)/(prof+1e-3); Ik=np.where(prof>0.004,Ik,-1); I=np.maximum(I,Ik)
    blob=1-np.sqrt((u/0.85)**2+((v-0.10)/0.22)**2); I=np.maximum(I,blob*1.3)
    outer=np.clip((I+0.07)*14,0,1); mi=np.clip((I-0.10)*12,0,1); co=np.clip((I-0.64)*10,0,1)
    out=np.zeros((h+2*P,w+2*P,4),np.float32)
    g=cv2.GaussianBlur(np.pad(mi,P),(0,0),F*0.12)
    out=over(out,rgba(glow,np.clip(g*0.9,0,0.75)))
    sl=(slice(P,P+h),slice(P,P+w))
    lay=np.zeros_like(out)
    if inkon: lay[sl]=rgba(ink,outer); out=over(out,lay)
    lay=np.zeros_like(out); lay[sl]=rgba(mid,mi); out=over(out,lay)
    lay=np.zeros_like(out); lay[sl]=rgba(core,co); out=over(out,lay)
    # anchor: original y+F*0.5-h = top => fist at (w/2, h-F*0.5) inside the flame box
    return out,(P+w/2, P+h-F*0.5)
def strip(sig,tau0,tau1,spd,y0,amp,hgt,core=(1,0.95,0.86),glow=(1,0.4,0.09),lw=3.0,g1=9,g2=26,tilew=160,x0=0.0,ink=None,base=0.5):
    """ECG strip: unwrapped x = x0 + tau*spd. returns list of (unwrapped_x_start, RGBA tile tilew x hgt) and local y offset (tile top = y0-hgt/2)"""
    X0=x0+tau0*spd; X1=x0+tau1*spd
    j0=int(math.floor(X0/tilew)); j1=int(math.ceil(X1/tilew))
    L=(j1-j0)*tilew; xs=np.arange(0,L,0.5,dtype=np.float32)+j0*tilew
    tau=(xs-x0)/spd; v=sig(tau); v=np.where((tau>=tau0)&(tau<=tau1),v,np.nan)
    ys=hgt*base-v*amp
    ss=4; m=np.zeros((hgt,L),np.float32)
    ok=~np.isnan(ys); P=np.stack([xs-j0*tilew,ys],1)
    segs=np.split(np.arange(len(xs)),np.where(np.diff(ok.astype(int))!=0)[0]+1)
    for sg in segs:
        if not ok[sg[0]] or len(sg)<2: continue
        cv2.polylines(m,[np.int32(np.round(P[sg]*ss))],False,1.0,int(lw),cv2.LINE_AA,shift=2)
    if ink is not None:
        img=rgba(ink,np.clip(m*1.5,0,1))
    else:
        a1=cv2.GaussianBlur(m,(0,0),g1); a2=cv2.GaussianBlur(m,(0,0),g2)
        img=np.zeros((hgt,L,4),np.float32)
        img=over(img,rgba(glow,np.clip(a2*3.0,0,0.55)))
        img=over(img,rgba(glow,np.clip(a1*4.0,0,0.9)))
        img=over(img,rgba(core,np.clip(m*1.3,0,1)))
    tiles=[((j0+i)*tilew, img[:,i*tilew:(i+1)*tilew].copy()) for i in range(j1-j0)]
    return tiles
