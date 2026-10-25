
import numpy as np, math, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
OUT='/home/user/tab/files/game/mockups/v304/assets/'
os.makedirs(OUT,exist_ok=True)
FONT='/home/user/.local/share/fonts/FredokaOne.ttf'
def F(s): return ImageFont.truetype(FONT,int(s))
INK=(22,20,30)
SS=4
METAL={
 'gold':  dict(hi=(255,240,150),mid=(250,196,40),lo=(196,128,18),deep=(150,92,10)),
 'silver':dict(hi=(255,255,255),mid=(208,216,230),lo=(150,160,180),deep=(105,114,134)),
 'bronze':dict(hi=(255,200,150),mid=(214,132,66),lo=(156,86,38),deep=(112,58,24)),
}
MARBLE=dict(hi=(255,255,255),mid=(236,239,247),lo=(186,194,214),deep=(150,158,182))
def OV(cv):
    L=Image.new('RGBA',cv.size,(255,255,255,0)); return L, ImageDraw.Draw(L)
def lerp(a,b,t): return tuple(a[i]+(b[i]-a[i])*t for i in range(3))
def cyl_profile(n, pal, hl=0.32):
    # horizontal cylinder shading, 0..1 across width
    xs=np.linspace(0,1,n); out=np.zeros((n,3))
    for i,x in enumerate(xs):
        # light from upper-left
        d=x-hl
        if d<0: t=-d/hl; c=lerp(pal['hi'],pal['mid'],min(1,t*1.6))
        else:
            t=d/(1-hl)
            c=lerp(pal['hi'],pal['mid'],min(1,t*2.2)) if t<0.45 else lerp(pal['mid'],pal['lo'],min(1,(t-0.45)/0.45)) if t<0.9 else lerp(pal['lo'],pal['deep'],(t-0.9)/0.1)
        out[i]=c
    return out
def vert_profile(n,pal):
    ys=np.linspace(0,1,n); return np.array([lerp(pal['hi'],pal['mid'],min(1,y*2)) if y<0.5 else lerp(pal['mid'],pal['lo'],(y-0.5)*2) for y in ys])
def shaded_layer(size, box, pal, mode='cyl'):
    W,H=size; x0,y0,x1,y1=[int(v) for v in box]
    arr=np.zeros((H,W,3),np.float32)
    if mode=='cyl':
        p=cyl_profile(max(2,x1-x0),pal); arr[:,x0:x1]=p[None,:,:]
    else:
        p=vert_profile(max(2,y1-y0),pal); arr[y0:y1,:]=p[:,None,:]
        # mix in horizontal cylinder shading lightly
        c=cyl_profile(max(2,x1-x0),pal); arr[y0:y1,x0:x1]=arr[y0:y1,x0:x1]*0.55+c[None,:,:]*0.45
    return Image.fromarray(np.clip(arr,0,255).astype(np.uint8),'RGB')
def put(canvas, shape_fn, box, pal, mode='cyl', ow=None):
    """shape_fn(draw, fill) draws the shape; fill shading via mask; then outline"""
    m=Image.new('L',canvas.size,0); shape_fn(ImageDraw.Draw(m),255,None,0)
    lay=shaded_layer(canvas.size,box,pal,mode).convert('RGBA'); canvas.paste(lay,(0,0),m)
    if ow: shape_fn(ImageDraw.Draw(canvas),None,INK+(255,),ow)
    return m

def pillar(metal, H, W=256, plate=None):
    """full podium pillar: metal abacus+volute capital, marble shaft, metal base. H final px."""
    S=SS; w,h=W*S,H*S; cv=Image.new('RGBA',(w,h),(0,0,0,0)); cx=w/2; pal=METAL[metal]
    ow=int(4.5*S)
    shaftW=146*S; capW=236*S; abH=30*S; echH=34*S; volR=27*S
    baseW1=200*S; baseH1=24*S; baseW2=228*S; baseH2=28*S
    pad=int(3*S)
    y_ab0=pad; y_ab1=y_ab0+abH
    y_ech1=y_ab1+echH
    y_base2_1=h-pad; y_base2_0=y_base2_1-baseH2; y_base1_0=y_base2_0-baseH1
    # shaft
    sx0,sx1=cx-shaftW/2,cx+shaftW/2
    def shaft(d,fill,outline,width):
        d.rectangle((sx0,y_ech1-10*S,sx1,y_base1_0+6*S),fill=fill,outline=outline,width=width)
    put(cv,shaft,(sx0,0,sx1,h),MARBLE,'cyl',ow)
    # flutes (subtle grooves) on shaft
    L,d=OV(cv)
    for i in range(1,6):
        fx=sx0+shaftW*i/6
        t=i/6
        col=(205,211,228,255) if t<0.6 else (160,168,192,255)
        d.line((fx,y_ech1+8*S,fx,y_base1_0-6*S),fill=col,width=int(3*S))
        d.line((fx+2.5*S,y_ech1+8*S,fx+2.5*S,y_base1_0-6*S),fill=(255,255,255,140) if t<0.6 else (210,215,230,120),width=int(1.5*S))
    cv.alpha_composite(L)
    # specular stripe
    hs=Image.new('RGBA',cv.size,(255,255,255,0)); ImageDraw.Draw(hs).rounded_rectangle((sx0+shaftW*0.18,y_ech1+14*S,sx0+shaftW*0.26,y_base1_0-14*S),radius=int(6*S),fill=(255,255,255,170))
    hs=hs.filter(ImageFilter.GaussianBlur(3*S)); cv.alpha_composite(hs)
    # shaft outline redraw (sides)
    d=ImageDraw.Draw(cv); d.line((sx0,y_ech1,sx0,y_base1_0),fill=INK,width=ow); d.line((sx1,y_ech1,sx1,y_base1_0),fill=INK,width=ow)
    # metal neck ring under capital
    nr0=y_ech1-2*S; nr1=nr0+14*S
    def neck(d,fill,outline,width): d.rounded_rectangle((sx0-6*S,nr0,sx1+6*S,nr1),radius=int(6*S),fill=fill,outline=outline,width=width)
    put(cv,neck,(sx0-6*S,nr0,sx1+6*S,nr1),pal,'vert',ow)
    # echinus (curved band) between abacus and neck
    ex0,ex1=cx-(capW/2-volR*1.2),cx+(capW/2-volR*1.2)
    def ech(d,fill,outline,width):
        d.rounded_rectangle((ex0,y_ab1-6*S,ex1,y_ech1),radius=int(14*S),fill=fill,outline=outline,width=width)
    put(cv,ech,(ex0,y_ab1,ex1,y_ech1),pal,'vert',ow)
    # egg-and-dart dots on echinus
    d=ImageDraw.Draw(cv)
    n=5
    for i in range(n):
        ex=ex0+ (ex1-ex0)*(i+0.5)/n; ey=(y_ab1+y_ech1)/2+1*S
        d.ellipse((ex-9*S,ey-11*S,ex+9*S,ey+11*S),fill=lerp_c(pal['lo']),outline=INK,width=int(2.5*S))
        d.ellipse((ex-4*S,ey-7*S,ex+1*S,ey-1*S),fill=pal['hi']+(255,))
    # volutes (scrolls) both sides
    for side in (-1,1):
        vx=cx+side*(capW/2-volR); vy=y_ab1+volR*0.75
        def vol(d,fill,outline,width): d.ellipse((vx-volR,vy-volR,vx+volR,vy+volR),fill=fill,outline=outline,width=width)
        put(cv,vol,(vx-volR,vy-volR,vx+volR,vy+volR),pal,'vert',ow)
        d=ImageDraw.Draw(cv)
        # spiral
        pts=[]
        for k in range(140):
            a=k/140*math.pi*2*2.3*side+ (math.pi if side<0 else 0)
            rr_=volR*0.78*(1-k/160)
            pts.append((vx+math.cos(a)*rr_, vy+math.sin(a)*rr_))
        d.line(pts,fill=pal['deep']+(255,),width=int(3.2*S),joint='curve')
        d.ellipse((vx-6*S,vy-6*S,vx+6*S,vy+6*S),fill=pal['hi']+(255,),outline=INK,width=int(2.5*S))
    # abacus (top slab) — players stand here
    def ab(d,fill,outline,width): d.rounded_rectangle((cx-capW/2,y_ab0,cx+capW/2,y_ab1),radius=int(9*S),fill=fill,outline=outline,width=width)
    put(cv,ab,(cx-capW/2,y_ab0,cx+capW/2,y_ab1),pal,'vert',ow)
    L,d=OV(cv); d.rounded_rectangle((cx-capW/2+10*S,y_ab0+6*S,cx+capW/2-10*S,y_ab0+11*S),radius=int(3*S),fill=(255,255,255,190)); cv.alpha_composite(L)
    # base: torus + plinth
    def b1(d,fill,outline,width): d.rounded_rectangle((cx-baseW1/2,y_base1_0,cx+baseW1/2,y_base2_0+4*S),radius=int(11*S),fill=fill,outline=outline,width=width)
    put(cv,b1,(cx-baseW1/2,y_base1_0,cx+baseW1/2,y_base2_0),pal,'vert',ow)
    def b2(d,fill,outline,width): d.rounded_rectangle((cx-baseW2/2,y_base2_0,cx+baseW2/2,y_base2_1),radius=int(8*S),fill=fill,outline=outline,width=width)
    put(cv,b2,(cx-baseW2/2,y_base2_0,cx+baseW2/2,y_base2_1),pal,'vert',ow)
    L,d=OV(cv); d.rounded_rectangle((cx-baseW2/2+9*S,y_base2_0+5*S,cx+baseW2/2-9*S,y_base2_0+9*S),radius=int(2*S),fill=(255,255,255,170))
    d.rounded_rectangle((cx-baseW1/2+12*S,y_base1_0+5*S,cx+baseW1/2-12*S,y_base1_0+9*S),radius=int(2*S),fill=(255,255,255,170)); cv.alpha_composite(L)
    out=cv.resize((W,H),Image.LANCZOS)
    return out
def lerp_c(c): return tuple(int(v) for v in c)+(255,)

def medallion(metal,num,D=128):
    S=SS; w=D*S; cv=Image.new('RGBA',(w,w),(0,0,0,0)); pal=METAL[metal]; c=w/2
    ow=int(5*S)
    # outer ring with notches (star-ish badge)
    pts=[]; N=16
    for i in range(N*2):
        a=i/(N*2)*2*math.pi-math.pi/2; r=(w/2-4*S) if i%2==0 else (w/2-11*S)
        pts.append((c+math.cos(a)*r,c+math.sin(a)*r))
    def star(d,fill,outline,width): d.polygon(pts,fill=fill,outline=outline,width=width)
    put(cv,star,(0,0,w,w),pal,'vert',ow)
    r2=w/2-20*S
    def inner(d,fill,outline,width): d.ellipse((c-r2,c-r2,c+r2,c+r2),fill=fill,outline=outline,width=width)
    put(cv,inner,(c-r2,c-r2,c+r2,c+r2),dict(hi=pal['mid'],mid=pal['lo'],lo=pal['deep'],deep=pal['deep']),'vert',int(4*S))
    L,d=OV(cv)
    d.arc((c-r2+8*S,c-r2+8*S,c+r2-8*S,c+r2-8*S),200,320,fill=(255,255,255,150),width=int(4*S)); cv.alpha_composite(L); d=ImageDraw.Draw(cv)
    f=F(52*S if len(str(num))==1 else 44*S); t=f'#{num}'
    d.text((c+2*S,c+5*S),t,font=f,fill='white',anchor='mm',stroke_width=int(6*S),stroke_fill=INK)
    return cv.resize((D,D),Image.LANCZOS)

def ring(metal,D=256):
    S=SS; w=D*S; cv=Image.new('RGBA',(w,w),(0,0,0,0)); pal=METAL[metal]; c=w/2
    ro=w/2-4*S; ri=w/2-30*S
    m=Image.new('L',(w,w),0); md=ImageDraw.Draw(m); md.ellipse((c-ro,c-ro,c+ro,c+ro),fill=255); md.ellipse((c-ri,c-ri,c+ri,c+ri),fill=0)
    lay=shaded_layer((w,w),(c-ro,c-ro,c+ro,c+ro),pal,'vert').convert('RGBA'); cv.paste(lay,(0,0),m)
    d=ImageDraw.Draw(cv); ow=int(6*S)
    d.ellipse((c-ro,c-ro,c+ro,c+ro),outline=INK,width=ow); d.ellipse((c-ri,c-ri,c+ri,c+ri),outline=INK,width=int(5*S))
    # studs
    for i in range(12):
        a=i/12*2*math.pi; rm=(ro+ri)/2; x=c+math.cos(a)*rm; y=c+math.sin(a)*rm
        d.ellipse((x-5*S,y-5*S,x+5*S,y+5*S),fill=pal['hi']+(255,),outline=pal['deep']+(255,),width=int(2*S))
    L,d2=OV(cv); d2.arc((c-ro+8*S,c-ro+8*S,c+ro-8*S,c+ro-8*S),205,300,fill=(255,255,255,170),width=int(5*S)); cv.alpha_composite(L)
    return cv.resize((D,D),Image.LANCZOS)

def ribbon(fill_pal,Wd=1024,Hd=256,text=None,tsize=None):
    S=2; w,h=Wd*S,Hd*S; cv=Image.new('RGBA',(w,h),(0,0,0,0)); ow=int(7*S)
    bh=h*0.58; by0=(h-bh)/2-h*0.05; by1=by0+bh
    tail=w*0.13; fold=h*0.14
    # tails (behind, darker)
    dk=dict(hi=fill_pal['lo'],mid=fill_pal['lo'],lo=fill_pal['deep'],deep=fill_pal['deep'])
    for side in (-1,1):
        if side<0: x0,x1=6*S,tail+w*0.06
        else: x0,x1=w-tail-w*0.06,w-6*S
        ty0=by0+fold*1.6; ty1=by1+fold*1.6
        if side<0: pts=[(x1,ty0),(x0,ty0),(x0+tail*0.45,(ty0+ty1)/2),(x0,ty1),(x1,ty1)]
        else: pts=[(x0,ty0),(x1,ty0),(x1-tail*0.45,(ty0+ty1)/2),(x1,ty1),(x0,ty1)]
        def tl(d,fill,outline,width,pts=pts): d.polygon(pts,fill=fill,outline=outline,width=width)
        put(cv,tl,(0,ty0,w,ty1),dk,'vert',ow)
        # fold triangle
        fx=tail+w*0.06 if side<0 else w-tail-w*0.06
        fx2=fx+side*(-0) 
        pts2=[(fx,by1),(fx,ty1),(fx+(-side)*-1* (w*0.045),by1)] if False else [(fx,by1-2*S),(fx,ty1),(fx-side*(w*0.045)*-1,by1-2*S)]
        d=ImageDraw.Draw(cv); d.polygon(pts2,fill=fill_pal['deep']+(255,),outline=INK,width=ow)
    # main band with slight arc
    bx0,bx1=tail,w-tail
    def band(d,fill,outline,width): d.rounded_rectangle((bx0,by0,bx1,by1),radius=int(14*S),fill=fill,outline=outline,width=width)
    put(cv,band,(bx0,by0,bx1,by1),fill_pal,'vert',ow)
    L,d=OV(cv)
    d.rounded_rectangle((bx0+16*S,by0+10*S,bx1-16*S,by0+18*S),radius=int(4*S),fill=(255,255,255,120))
    # stitch lines
    for yy in (by0+26*S,by1-24*S):
        for x in range(int(bx0+24*S),int(bx1-24*S),int(22*S)):
            d.line((x,yy,x+11*S,yy),fill=(255,255,255,110),width=int(3*S))
    cv.alpha_composite(L); d=ImageDraw.Draw(cv)
    if text:
        d.text((w/2,(by0+by1)/2+4*S),text,font=F((tsize or 100)*S),fill='white',anchor='mm',stroke_width=int(8*S),stroke_fill=INK)
    return cv.resize((Wd,Hd),Image.LANCZOS)

def rays(Dd=512,col=(255,214,80)):
    w=Dd*2; cv=Image.new('RGBA',(w,w),(0,0,0,0)); d=ImageDraw.Draw(cv); c=w/2
    N=18
    for i in range(N):
        a0=(i/N)*2*math.pi; a1=a0+math.pi/N*0.9
        d.polygon([(c,c),(c+math.cos(a0)*w,c+math.sin(a0)*w),(c+math.cos(a1)*w,c+math.sin(a1)*w)],fill=col+(150,))
    # radial fade mask
    yy,xx=np.mgrid[0:w,0:w]; r=np.sqrt((xx-c)**2+(yy-c)**2)/(w/2)
    fade=np.clip(1-r,0,1)**1.3
    a=np.asarray(cv.split()[3]).astype(float)*fade
    glow=np.clip(1-r*1.25,0,1)**2*200
    a=np.maximum(a,glow)
    rgb=np.zeros((w,w,3),np.uint8); rgb[:]=col
    core=np.clip(1-r*2.2,0,1)[...,None]
    rgb=(rgb*(1-core)+np.array([255,250,220])*core).astype(np.uint8)
    im=Image.fromarray(np.dstack([rgb,a.astype(np.uint8)]),'RGBA')
    return im.resize((Dd,Dd),Image.LANCZOS)

def water(Wd=1024,Hd=256):
    S=2; w,h=Wd*S,Hd*S; cv=Image.new('RGBA',(w,h),(0,0,0,0)); ow=int(6*S)
    box=(8*S,20*S,w-8*S,h-10*S)
    pal=dict(hi=(130,225,255),mid=(40,170,240),lo=(20,110,210),deep=(12,80,170))
    def el(d,fill,outline,width): d.ellipse(box,fill=fill,outline=outline,width=width)
    m=put(cv,el,box,pal,'vert',ow)
    L,d=OV(cv)
    # foam rim
    d.ellipse((box[0]+10*S,box[1]+8*S,box[2]-10*S,box[3]-8*S),outline=(235,250,255,230),width=int(9*S))
    # ripples
    import random; rnd=random.Random(7)
    for i in range(16):
        cx=rnd.uniform(0.15,0.85)*w; cy=rnd.uniform(0.35,0.8)*h; rw=rnd.uniform(40,110)*S
        d.arc((cx-rw,cy-rw*0.22,cx+rw,cy+rw*0.22),200,340,fill=(220,245,255,200),width=int(4*S))
    for i in range(10):
        cx=rnd.uniform(0.12,0.88)*w; cy=rnd.uniform(0.3,0.85)*h
        d.ellipse((cx-5*S,cy-3*S,cx+5*S,cy+3*S),fill=(255,255,255,220))
    cv.alpha_composite(L); d=ImageDraw.Draw(cv)
    d.ellipse(box,outline=INK,width=ow)
    return cv.resize((Wd,Hd),Image.LANCZOS)

def splash(Wd=256,Hd=128):
    S=4; w,h=Wd*S,Hd*S; cv=Image.new('RGBA',(w,h),(0,0,0,0)); d=ImageDraw.Draw(cv); ow=int(4.5*S)
    cy=h*0.62; rx=w*0.42; ry=h*0.13
    pts=[]
    for k in range(18):
        a=math.pi*2*k/18
        pts.append((w/2+math.cos(a)*rx, cy+math.sin(a)*ry, (15 if math.sin(a)>0 else 11)*S))
    pts.sort(key=lambda p:p[1])
    for (x,y,r) in pts: d.ellipse((x-r-ow,y-r-ow,x+r+ow,y+r+ow),fill=INK+(255,))
    for (x,y,r) in pts: d.ellipse((x-r,y-r,x+r,y+r),fill=(242,252,255,255))
    for (x,y,r) in pts:
        if y>cy: d.arc((x-r*0.7,y-r*0.7,x+r*0.7,y+r*0.7),20,160,fill=(170,222,248,255),width=int(3*S))
    for (x,y,r) in [(0.1,0.18,7),(0.9,0.22,6),(0.28,0.06,5),(0.72,0.05,6)]:
        d.ellipse((x*w-r*S-3*S,y*h-r*S-3*S,x*w+r*S+3*S,y*h+r*S+3*S),fill=INK+(255,)); d.ellipse((x*w-r*S,y*h-r*S,x*w+r*S,y*h+r*S),fill=(242,252,255,255))
    return cv.resize((Wd,Hd),Image.LANCZOS)

def panel(Wd=1024,Hd=768):
    S=2; w,h=Wd*S,Hd*S; cv=Image.new('RGBA',(w,h),(0,0,0,0)); ow=int(8*S)
    R=int(48*S)
    # shadow
    sh=Image.new('RGBA',(w,h),(0,0,0,0)); ImageDraw.Draw(sh).rounded_rectangle((14*S,22*S,w-8*S,h-4*S),radius=R,fill=(0,0,0,120))
    cv.alpha_composite(sh.filter(ImageFilter.GaussianBlur(8*S)))
    box=(8*S,8*S,w-16*S,h-20*S)
    # white frame
    ImageDraw.Draw(cv).rounded_rectangle(box,radius=R,fill=(255,255,255,255),outline=INK,width=ow)
    ib=(box[0]+22*S,box[1]+22*S,box[2]-22*S,box[3]-22*S)
    # sky gradient interior
    m=Image.new('L',(w,h),0); ImageDraw.Draw(m).rounded_rectangle(ib,radius=R-int(20*S),fill=255)
    yy=np.linspace(0,1,h)[:,None]
    top=np.array([92,170,255]); bot=np.array([170,225,255])
    g=(top*(1-yy)+bot*yy)[...,None].transpose(0,2,1)
    g=np.repeat(g.reshape(h,1,3),w,axis=1).astype(np.uint8)
    cv.paste(Image.fromarray(g,'RGB').convert('RGBA'),(0,0),m)
    CL,d=OV(cv)
    # cartoon clouds
    def cloud(cx,cy,sc,a=235):
        for (dx,dy,r) in [(-60,10,38),(-20,-12,50),(30,-4,44),(70,14,32),(0,18,40)]:
            d.ellipse((cx+(dx-r)*sc*S,cy+(dy-r)*sc*S,cx+(dx+r)*sc*S,cy+(dy+r)*sc*S),fill=(255,255,255,a))
    cloud(w*0.18,h*0.22,0.9); cloud(w*0.84,h*0.17,0.75); cloud(w*0.55,h*0.1,0.5,200); cloud(w*0.08,h*0.55,0.55,190); cloud(w*0.94,h*0.5,0.6,190)
    CL.putalpha(ImageChops.multiply(CL.split()[3],m)); cv.alpha_composite(CL); d=ImageDraw.Draw(cv)
    # inner outline
    d.rounded_rectangle(ib,radius=R-int(20*S),outline=INK,width=int(5*S))
    # corner studs on frame
    for (x,y) in [(box[0]+11*S,box[1]+11*S),(box[2]-11*S,box[1]+11*S),(box[0]+11*S,box[3]-11*S),(box[2]-11*S,box[3]-11*S)]:
        pass
    return cv.resize((Wd,Hd),Image.LANCZOS)

def pill(Wd=256,Hd=64,fill=(255,255,255)):
    S=4; w,h=Wd*S,Hd*S; cv=Image.new('RGBA',(w,h),(0,0,0,0)); d=ImageDraw.Draw(cv)
    d.rounded_rectangle((3*S,3*S,w-3*S,h-3*S),radius=int(h/2-3*S),fill=fill+(255,),outline=INK,width=int(4*S))
    return cv.resize((Wd,Hd),Image.LANCZOS)

def strip_box(Wd=1024,Hd=128):
    S=2; w,h=Wd*S,Hd*S; cv=Image.new('RGBA',(w,h),(0,0,0,0)); d=ImageDraw.Draw(cv)
    sh=Image.new('RGBA',(w,h),(0,0,0,0)); ImageDraw.Draw(sh).rounded_rectangle((10*S,14*S,w-4*S,h-2*S),radius=int(30*S),fill=(0,0,0,110))
    cv.alpha_composite(sh.filter(ImageFilter.GaussianBlur(5*S))); d=ImageDraw.Draw(cv)
    d.rounded_rectangle((4*S,4*S,w-12*S,h-14*S),radius=int(30*S),fill=(255,255,255,255),outline=INK,width=int(7*S))
    return cv.resize((Wd,Hd),Image.LANCZOS)

def badge(fill_pal,Wd=256,Hd=128):
    S=4; w,h=Wd*S,Hd*S; cv=Image.new('RGBA',(w,h),(0,0,0,0)); ow=int(5*S)
    box=(4*S,4*S,w-4*S,h-4*S)
    def b(d,fill,outline,width): d.rounded_rectangle(box,radius=int(24*S),fill=fill,outline=outline,width=width)
    put(cv,b,box,fill_pal,'vert',ow)
    L,d=OV(cv); d.rounded_rectangle((box[0]+14*S,box[1]+9*S,box[2]-14*S,box[1]+16*S),radius=int(3*S),fill=(255,255,255,150)); cv.alpha_composite(L)
    return cv.resize((Wd,Hd),Image.LANCZOS)

def close_btn(D=128):
    S=4; w=D*S; cv=Image.new('RGBA',(w,w),(0,0,0,0)); d=ImageDraw.Draw(cv); c=w/2
    d.ellipse((6*S,10*S,w-2*S,w-2*S),fill=(0,0,0,90))
    d.ellipse((4*S,4*S,w-8*S,w-8*S),fill=(255,255,255,255),outline=INK,width=int(7*S))
    k=w*0.2; cc=(w-4*S)/2
    for a,b_ in [((cc-k,cc-k),(cc+k,cc+k)),((cc-k,cc+k),(cc+k,cc-k))]:
        d.line([a,b_],fill=INK,width=int(14*S))
    return cv.resize((D,D),Image.LANCZOS)

def sparkle(D=64,col=(255,240,160)):
    S=4; w=D*S; cv=Image.new('RGBA',(w,w),(0,0,0,0)); d=ImageDraw.Draw(cv); c=w/2
    pts=[]
    for i in range(8):
        a=i/8*2*math.pi-math.pi/2; r=(w/2-3*S) if i%2==0 else w*0.12
        pts.append((c+math.cos(a)*r,c+math.sin(a)*r))
    d.polygon(pts,fill=col+(255,),outline=INK,width=int(3*S))
    return cv.resize((D,D),Image.LANCZOS)
