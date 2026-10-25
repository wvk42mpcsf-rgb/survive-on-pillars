
import numpy as np
from PIL import Image, ImageDraw, ImageFont
AS='/home/user/tab/files/game/mockups/v304b/assets/'
FONT='/home/user/.local/share/fonts/FredokaOne.ttf'
def F(s): return ImageFont.truetype(FONT,max(6,int(round(s))))
INK=(22,20,30); COIN=(255,214,10)
MCOL={1:(255,200,58),2:(214,223,234),3:(232,146,84)}
METALS={1:'gold',2:'silver',3:'bronze'}
_c={}
def L(n):
    if n not in _c: _c[n]=Image.open(AS+n).convert('RGBA')
    return _c[n]
def put(cv,n,cx,cy,w,h=None,anchor='c'):
    im=L(n); h=h or w*im.size[1]/im.size[0]
    im=im.resize((max(1,round(w)),max(1,round(h))),Image.LANCZOS)
    x={'c':cx-im.size[0]/2}.get(anchor,cx-im.size[0]/2)
    y={'c':cy-im.size[1]/2,'b':cy-im.size[1],'t':cy}[anchor]
    cv.alpha_composite(im,(round(x),round(y)))
def T(d,xy,t,f,fill,anchor='mm',sw=0): d.text(xy,t,font=f,fill=fill,anchor=anchor,stroke_width=round(sw),stroke_fill=INK)
def head(cv,cx,cy,r,hs):
    d=ImageDraw.Draw(cv); d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=(226,240,255,255))
    n=round(2*r); h=hs.resize((n,n),Image.LANCZOS)
    m=Image.new('L',(n*4,n*4),0); ImageDraw.Draw(m).ellipse((0,0,n*4-1,n*4-1),fill=255); m=m.resize((n,n),Image.LANCZOS)
    m=Image.fromarray(np.minimum(np.asarray(m),np.asarray(h.split()[3])))
    cv.paste(h,(round(cx-n/2),round(cy-n/2)),m)
PIL_={1:(92,84),2:(84,68),3:(84,58)}
RING={1:36,2:31,3:31}
def podium(cv,cx,y0,s,P):
    W,H=440*s,250*s
    # soft drop shadow (flat, offset) like the game's boxes
    sh=Image.new('RGBA',cv.size,(0,0,0,0)); ImageDraw.Draw(sh).rounded_rectangle((cx-W/2+4*s,y0+5*s,cx+W/2+4*s,y0+H+5*s),radius=18*s,fill=(0,0,0,70)); cv.alpha_composite(sh)
    put(cv,'panel.png',cx,y0,W,H,'t')
    yf=y0+H-22*s   # pillars stand in the water band
    xs={2:cx-128*s,1:cx,3:cx+128*s}
    for p in (2,3,1):
        x=xs[p]; pw,ph=PIL_[p][0]*s,PIL_[p][1]*s; top=yf-ph
        put(cv,f'pillar_{METALS[p]}_{["","1st","2nd","3rd"][p]}.png',x,yf,pw,ph,'b')
        d=ImageDraw.Draw(cv)
        T(d,(x-3*s,top+ph*0.20+(ph*0.64)/2+1*s),f'#{p}',F((24 if p==1 else 20)*s),MCOL[p],sw=3*s)
        r=RING[p]*s; hc=top-r+2*s
        head(cv,x,hc,r*0.80,P[p]['head'])
        put(cv,f'headshot_ring_{METALS[p]}.png',x,hc,2*r,2*r)
        nm=P[p]['name']; fn=F(13*s); tw=ImageDraw.Draw(cv).textlength(nm,font=fn)
        pwid=max(tw+20*s,64*s); ny=hc+r*0.92
        put(cv,'name_pill.png',x,ny,pwid,22*s)
        d=ImageDraw.Draw(cv); T(d,(x,ny+0.5*s),nm,fn,INK)
        if P[p].get('you'): put(cv,'tag_you.png',x-pwid/2-2*s,ny-12*s,38*s,18*s)
        if p==1: put(cv,'tag_winner.png',x,hc-r-2*s,76*s,22*s)
    put(cv,'title_pill.png',cx,y0+1*s,160*s,36*s)
    d=ImageDraw.Draw(cv); T(d,(cx,y0+2*s),'ROUND OVER',F(20*s),'white',sw=3*s)
    put(cv,'close_button.png',cx+W/2-6*s,y0+6*s,30*s,30*s)
    return (cx-W/2,y0,cx+W/2,y0+H)
def strip(cv,cx,y,s,me):
    W,H=440*s,62*s
    sh=Image.new('RGBA',cv.size,(0,0,0,0)); ImageDraw.Draw(sh).rounded_rectangle((cx-W/2+4*s,y+5*s,cx+W/2+4*s,y+H+5*s),radius=14*s,fill=(0,0,0,70)); cv.alpha_composite(sh)
    put(cv,'result_strip.png',cx,y,W,H,'t')
    x0=cx-W/2; p,n=me['place'],me['of']
    bn={1:'gold',2:'silver',3:'bronze'}.get(p,'white')
    bw,bh=112*s,44*s; bx=x0+9*s+bw/2; yc=y+H/2
    put(cv,f'place_badge_{bn}.png',bx,yc,bw,bh)
    d=ImageDraw.Draw(cv)
    fb=F(24*s); t1=f'#{p}'; w1=d.textlength(t1,font=fb); w2=d.textlength(f'of {n}',font=F(14*s))
    tx=bx-(w1+5*s+w2)/2
    T(d,(tx,yc+1*s),t1,fb,'white','lm',sw=3*s)
    T(d,(tx+w1+5*s,yc+3*s),f'of {n}',F(14*s),INK,'lm')
    segs=[('KNOCK-OFFS',str(me['kos']),INK),('SURVIVED',me['surv'],INK),('COINS',me['coins'],COIN)]
    sx=x0+9*s+bw+8*s; sw_=(x0+W-10*s-sx)/3
    for i,(lab,val,vc) in enumerate(segs):
        c=sx+sw_*i+sw_/2
        if i>0: d.line((sx+sw_*i,y+15*s,sx+sw_*i,y+H-15*s),fill=(214,220,230),width=max(1,round(2*s)))
        T(d,(c,y+18*s),lab,F(10.5*s),(128,132,142))
        if vc==COIN: T(d,(c,y+41*s),val,F(21*s),COIN,sw=3*s)
        else: T(d,(c,y+41*s),val,F(22*s),INK)
def cap2(w,s,l1,l2):
    h=round(60*s); c=Image.new('RGB',(w,h),'white'); d=ImageDraw.Draw(c)
    d.line((0,1,w,1),fill='black',width=max(2,round(3*s)))
    d.text((20*s,21*s),l1,font=F(20*s),fill='black',anchor='lm'); d.text((20*s,44*s),l2,font=F(13.5*s),fill=(70,70,70),anchor='lm')
    return c
