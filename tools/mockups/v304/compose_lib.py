
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
AS='/home/user/tab/files/game/mockups/v304/assets/'
FONT='/home/user/.local/share/fonts/FredokaOne.ttf'
def F(s): return ImageFont.truetype(FONT,max(6,int(s)))
INK=(22,20,30)
RAR={'COMMON':(120,230,95),'RARE':(70,160,255),'EPIC':(170,85,255),'LEGENDARY':(255,200,50),'MYTHICAL':(235,45,45),'CELESTIAL':(255,230,140)}
COIN=(255,214,10)
_cache={}
def L(name):
    if name not in _cache: _cache[name]=Image.open(AS+name).convert('RGBA')
    return _cache[name]
def place_img(canvas,name,cx,cy,w,h=None,anchor='c'):
    im=L(name)
    if h is None: h=w*im.size[1]/im.size[0]
    im=im.resize((max(1,int(round(w))),max(1,int(round(h)))),Image.LANCZOS)
    if anchor=='c': x,y=cx-im.size[0]/2,cy-im.size[1]/2
    elif anchor=='b': x,y=cx-im.size[0]/2,cy-im.size[1]
    elif anchor=='t': x,y=cx-im.size[0]/2,cy
    canvas.alpha_composite(im,(int(round(x)),int(round(y))))
    return (x,y,x+im.size[0],y+im.size[1])
def T(d,xy,t,f,fill,anchor='mm',sw=0): d.text(xy,t,font=f,fill=fill,anchor=anchor,stroke_width=int(round(sw)),stroke_fill=INK)
def headshot_circle(canvas,cx,cy,r,hs):
    # light inner disc + avatar headshot clipped to circle
    d=ImageDraw.Draw(canvas)
    d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=(232,240,250,255))
    size=int(2*r); h=hs.resize((size,size),Image.LANCZOS)
    m=Image.new('L',(size*4,size*4),0); ImageDraw.Draw(m).ellipse((0,0,size*4-1,size*4-1),fill=255); m=m.resize((size,size),Image.LANCZOS)
    m=Image.fromarray(np.minimum(np.asarray(m),np.asarray(h.split()[3])))
    canvas.paste(h,(int(cx-size/2),int(cy-size/2)),m)
METALS={1:'gold',2:'silver',3:'bronze'}
PH={1:248,2:186,3:155}
def podium(canvas,cx,y0,s,P):
    """y0 = panel top. Returns panel box."""
    PW_=640*s; PH_=498*s
    pbox=place_img(canvas,'panel_sky_frame.png',cx,y0,PW_*1024/1000,PH_*768/740,'t')
    y_w=y0+428*s
    # rays behind winner
    gx=cx; top1=y_w-PH[1]*s; rc1=top1-46*s
    place_img(canvas,'rays_gold.png',gx,rc1+6*s,330*s)
    # water pool
    place_img(canvas,'water_pool.png',cx,y_w+6*s,600*s,128*s)
    xs={2:cx-168*s,1:cx,3:cx+168*s}
    d=ImageDraw.Draw(canvas)
    for p in (2,3,1):
        x=xs[p]; ph=PH[p]*s; top=y_w-ph; pw=124*s
        # soft shadow on water
        sh=Image.new('RGBA',canvas.size,(0,0,0,0)); ImageDraw.Draw(sh).ellipse((x-62*s,y_w-6*s,x+62*s,y_w+14*s),fill=(0,40,90,110))
        canvas.alpha_composite(sh.filter(ImageFilter.GaussianBlur(4*s)))
        place_img(canvas,f'pillar_{METALS[p]}_{["","1st","2nd","3rd"][p]}.png',x,y_w+8*s,pw,ph,'b')
        place_img(canvas,'splash_foam.png',x,y_w+3*s,156*s,78*s)
        pl=P[p]; d=ImageDraw.Draw(canvas)
        # blessing on the shaft top, number medallion lower on shaft
        cap=36*s; base=26*s
        shaft_top=top+cap+8*s; shaft_bot=y_w+8*s-base
        md=(58 if p==1 else 48)*s
        my=shaft_bot-md/2-(14 if p==1 else 2)*s
        place_img(canvas,f'plate_{p}_{METALS[p]}.png',x,my,md,md)
        # headshot + ring sitting on the capital
        r=(46 if p==1 else 38)*s
        hc=top-r-2*s
        headshot_circle(canvas,x,hc,r*0.86,pl['head'])
        place_img(canvas,f'headshot_ring_{METALS[p]}.png',x,hc,2*r*1.08,2*r*1.08)
        if p==1:
            place_img(canvas,'tag_winner.png',x,hc-r-14*s,150*s,37.5*s)
            for (dx,dy,sz) in [(-78,-30,22),(80,-46,18),(70,20,14),(-70,28,12)]:
                place_img(canvas,'sparkle.png',x+dx*s,hc+dy*s,sz*s,sz*s)
        # name pill overlapping ring bottom
        fn=F(15*s); nm=pl['name']; tw=d.textlength(nm,font=fn)
        pwid=max(tw+26*s,80*s); ny=hc+r*0.98
        place_img(canvas,'name_pill.png',x,ny,pwid,30*s)
        d=ImageDraw.Draw(canvas); T(d,(x,ny+1*s),nm,fn,INK)
        bl,bc=pl['bless']
        by_=top+cap+27*s
        if bc: T(d,(x,by_),bl,F(15*s),bc,sw=3.4*s)
        else: T(d,(x,by_),bl,F(14*s),(240,240,245),sw=3*s)
    # title ribbon on top edge
    place_img(canvas,'banner_round_over.png',cx,y0+4*s,400*s,100*s)
    d=ImageDraw.Draw(canvas); T(d,(cx,y0-2*s),'ROUND OVER',F(30*s),'white',sw=4.5*s)
    # close button at top-right corner
    place_img(canvas,'close_button.png',cx+PW_/2-14*s,y0+16*s,40*s,40*s)
    return pbox
def strip(canvas,cx,y,s,me):
    W_,H_=500*s,66*s
    sb=place_img(canvas,'result_strip.png',cx+3*s,y+H_/2+4*s,W_*1024/1000,H_*128/112)
    x0=cx-W_/2; d=ImageDraw.Draw(canvas)
    p,n=me['place'],me['of']
    bn={1:'gold',2:'silver',3:'bronze'}.get(p,'white')
    bw=124*s; bh=48*s; bx=x0+10*s+bw/2; byc=y+H_/2
    place_img(canvas,f'place_badge_{bn}.png',bx,byc,bw,bh)
    d=ImageDraw.Draw(canvas)
    T(d,(x0+24*s,byc-13*s),'YOU',F(11*s),INK,'lm')
    fb=F(26*s); t1=f'#{p}'; w1=d.textlength(t1,font=fb)
    T(d,(x0+22*s,byc+8*s),t1,fb,'white','lm',sw=3.4*s)
    T(d,(x0+28*s+w1,byc+10*s),f'of {n}',F(16*s),INK,'lm')
    segs=[('KNOCK-OFFS',str(me['kos']),INK),('SURVIVED',me['surv'],INK),('COINS',me['coins'],COIN)]
    sx=x0+10*s+bw+10*s; segw=(x0+W_-12*s-sx)/3
    for i,(lab,val,vc) in enumerate(segs):
        c=sx+segw*i+segw/2
        if i>0: d.line((sx+segw*i,y+16*s,sx+segw*i,y+H_-16*s),fill=(214,217,226),width=max(1,int(2*s)))
        T(d,(c,y+19*s),lab,F(11*s),(128,130,140))
        if vc==COIN: T(d,(c,y+43*s),val,F(23*s),COIN,sw=3.2*s)
        else: T(d,(c,y+43*s),val,F(25*s),INK)
def cap2(img_w,s,l1,l2):
    capH=int(72*s); c_=Image.new('RGB',(img_w,capH),'white'); dc=ImageDraw.Draw(c_)
    dc.line((0,1,img_w,1),fill='black',width=max(2,int(3*s)))
    dc.text((22*s,24*s),l1,font=F(22*s),fill='black',anchor='lm')
    dc.text((22*s,52*s),l2,font=F(15*s),fill=(70,70,70),anchor='lm')
    return c_
