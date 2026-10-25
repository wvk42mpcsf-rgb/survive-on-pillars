
import numpy as np, cv2, math, subprocess, time
from PIL import Image, ImageDraw, ImageFont
W,H,FPS=1280,720,30
FONTS={"cinzel":"/home/user/tab/tasks/2d9bc79f-4c1a-4f4c-92b6-f7aa63849c46/Cinzel.ttf",
       "corm":"/home/user/.local/share/fonts/CormorantGaramond.ttf",
       "anton":"/home/user/.local/share/fonts/Anton-Regular.ttf",
       "oswald":"/home/user/.local/share/fonts/Oswald.ttf",
       "metal":"/home/user/tab/tasks/5d441a96-065f-47bb-80eb-a639b8d5f41c/MetalMania-Regular.ttf","pirata":"/home/user/tab/tasks/5d441a96-065f-47bb-80eb-a639b8d5f41c/PirataOne-Regular.ttf","rocker":"/home/user/tab/tasks/5d441a96-065f-47bb-80eb-a639b8d5f41c/NewRocker-Regular.ttf","mono":"/home/user/tab/tasks/5d441a96-065f-47bb-80eb-a639b8d5f41c/ShareTechMono-Regular.ttf"}
def ease(x): x=min(max(x,0.0),1.0); return x*x*(3-2*x)
def clamp(x,a=0.0,b=1.0): return min(max(x,a),b)
def lin(t,a,b): return clamp((t-a)/(b-a)) if b!=a else float(t>=a)
def outexp(x): x=clamp(x); return 1-2**(-10*x) if x<1 else 1.0
def inquad(x): x=clamp(x); return x*x
def outback(x,s=1.8): x=clamp(x)-1; return 1+x*x*((s+1)*x+s)
def env(t,a,b,c,d): 
    if t<a or t>d: return 0.0
    if t<b: return ease((t-a)/(b-a))
    if t<=c: return 1.0
    return 1-ease((t-c)/(d-c))
def blur(img,sig):
    if sig<=0.3: return img
    k=0
    return cv2.GaussianBlur(img,(0,0),sig)
def bloom(img,sig,gain,down=4):
    h,w=img.shape[:2]
    s=cv2.resize(img,(w//down,h//down),interpolation=cv2.INTER_AREA)
    s=cv2.GaussianBlur(s,(0,0),sig/down)
    return cv2.resize(s,(w,h),interpolation=cv2.INTER_LINEAR)*gain
def rgb(c): return np.array(c,np.float32)
def put(acc,src,cx,cy,alpha=1.0,add=False,tint=None,gain=1.0,scale=1.0,rot=0.0):
    """src: float HxWx4 (rgb, a) or HxW mask (then tint required)"""
    if alpha<=0.003 or scale<=0.003: return
    if src.ndim==2:
        a=src; c=None
    else:
        a=src[...,3]; c=src[...,:3]
    if scale!=1.0 or rot!=0.0:
        h,w=a.shape[:2]
        if rot!=0.0:
            M=cv2.getRotationMatrix2D((w/2,h/2),rot,scale)
            cos,sin=abs(M[0,0]),abs(M[0,1]); nw=int(h*sin+w*cos)+2; nh=int(h*cos+w*sin)+2
            M[0,2]+=nw/2-w/2; M[1,2]+=nh/2-h/2
            src2=cv2.warpAffine(src,M,(nw,nh),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT,borderValue=0)
        else:
            nw,nh=max(1,int(w*scale)),max(1,int(h*scale))
            if nw>5000 or nh>5000: return
            src2=cv2.resize(src,(nw,nh),interpolation=cv2.INTER_AREA if scale<1 else cv2.INTER_LINEAR)
        if src2.ndim==2: a=src2; c=None
        else: a=src2[...,3]; c=src2[...,:3]
    h,w=a.shape[:2]
    x0=int(round(cx-w/2)); y0=int(round(cy-h/2))
    X0,Y0=max(x0,0),max(y0,0); X1,Y1=min(x0+w,acc.shape[1]),min(y0+h,acc.shape[0])
    if X1<=X0 or Y1<=Y0: return
    al=a[Y0-y0:Y1-y0,X0-x0:X1-x0,None]*alpha
    if c is None: col=np.broadcast_to(rgb(tint)*gain,(Y1-Y0,X1-X0,3))
    else:
        col=c[Y0-y0:Y1-y0,X0-x0:X1-x0]*gain
        if tint is not None: col=col*rgb(tint)
    reg=acc[Y0:Y1,X0:X1]
    if add: reg+=col*al
    else: reg*=(1-al); reg+=col*al
def addmask(acc,mask,color,gain=1.0):
    acc+=mask[...,None]*rgb(color)*gain
def overmask(acc,mask,color):
    m=mask[...,None]; acc*= (1-m); acc+=m*rgb(color)
_tc={}
def text_mask(s,font,size,track=0.0,ss=2):
    k=(s,font,size,track)
    if k in _tc: return _tc[k]
    f=ImageFont.truetype(FONTS[font],size*ss)
    widths=[f.getlength(ch)+track*ss for ch in s]; tw=int(sum(widths))+size*ss
    asc,desc=f.getmetrics(); th=asc+desc+size*ss//2
    im=Image.new("L",(tw,th),0); d=ImageDraw.Draw(im); x=size*ss//2
    for ch,wd in zip(s,widths): d.text((x,size*ss//4),ch,font=f,fill=255); x+=wd
    bb=im.getbbox() or (0,0,1,1)
    im=im.crop((bb[0]-4*ss,bb[1]-4*ss,bb[2]+4*ss,bb[3]+4*ss))
    im=im.resize((max(1,im.width//ss),max(1,im.height//ss)),Image.LANCZOS)
    a=np.asarray(im).astype(np.float32)/255; _tc[k]=a; return a
def letters(s,font,size,track=0.0):
    """per-letter masks + x offsets (centre-relative) for letter-by-letter animation"""
    f=ImageFont.truetype(FONTS[font],size)
    xs=[];x=0.0
    for ch in s: xs.append(x); x+=f.getlength(ch)+track
    tot=x-track
    out=[]
    for ch,xx in zip(s,xs):
        if ch==" ": out.append(None); continue
        m=text_mask(ch,font,size)
        out.append((m,xx+f.getlength(ch)/2-tot/2))
    return out,tot
def grain(h,w,seed,amt):
    r=np.random.default_rng(seed); return (r.standard_normal((h,w,1)).astype(np.float32))*amt
def vignette(strength=0.55,power=2.2):
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32); d=np.sqrt(((xx-W/2)/(W/2))**2+((yy-H/2)/(H/2))**2)/1.42
    return (1-strength*np.clip(d,0,1)**power)[...,None]
def tonemap(acc):
    # soft shoulder so glows go white-hot instead of clipping hard
    x=np.maximum(acc,0)
    return 1-np.exp(-x*1.25) if False else np.where(x<0.8,x,0.8+0.2*(1-np.exp(-(x-0.8)/0.2)))
def to8(acc): return (np.clip(tonemap(acc),0,1)*255+0.5).astype(np.uint8)
def shake(t,amp,freq=23.0,seed=0):
    return (amp*(math.sin(t*freq+seed)*0.6+math.sin(t*freq*1.71+seed*2.3)*0.4), amp*(math.sin(t*freq*1.33+seed*1.7)*0.6+math.sin(t*freq*2.13+seed)*0.4))
def shift(img,dx,dy):
    M=np.float32([[1,0,dx],[0,1,dy]])
    return cv2.warpAffine(img,M,(img.shape[1],img.shape[0]),borderMode=cv2.BORDER_REFLECT)
def zoom(img,z,cx=W/2,cy=H/2,dx=0,dy=0,rot=0):
    M=cv2.getRotationMatrix2D((cx,cy),rot,z); M[0,2]+=dx; M[1,2]+=dy
    return cv2.warpAffine(img,M,(img.shape[1],img.shape[0]),flags=cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT)
def render_video(frame_fn,nframes,out,procs=3,frames=None,crf=16):
    from multiprocessing import Pool
    fr=list(range(nframes)) if frames is None else frames
    ff=subprocess.Popen(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","rgb24","-s",f"{W}x{H}","-r",str(FPS),"-i","-",
        "-c:v","libx264","-preset","medium","-crf",str(crf),"-pix_fmt","yuv420p",out],stdin=subprocess.PIPE)
    t0=time.time()
    with Pool(procs) as p:
        for i,f in enumerate(p.imap(frame_fn,fr,chunksize=2)):
            ff.stdin.write(f.tobytes())
            if i%90==0: print(i,len(fr),round(time.time()-t0,1),flush=True)
    ff.stdin.close(); ff.wait(); print("done",round(time.time()-t0,1),flush=True)
