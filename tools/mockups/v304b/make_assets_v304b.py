
# v304b flat/vector podium assets. All shapes: solid fills, one shade tone, INK outline 3 px at display size.
import numpy as np
from PIL import Image, ImageDraw, ImageFont
AS='/home/user/tab/files/game/mockups/v304b/assets/'
FONT='/home/user/.local/share/fonts/FredokaOne.ttf'
def F(s): return ImageFont.truetype(FONT,max(6,int(s)))
INK=(22,20,30,255); WHITE=(255,255,255,255); SHAFT_SHADE=(214,224,236,255)
MET={'gold':((255,200,58,255),(226,150,30,255)),'silver':((214,223,234,255),(160,175,194,255)),'bronze':((232,146,84,255),(184,102,48,255))}
OL=3  # outline px at display size
def save(im,name,size=None):
    if size: im=im.resize(size,Image.LANCZOS)
    im.save(AS+name,optimize=True)
def rr(d,box,r,fill,w): d.rounded_rectangle(box,radius=r,fill=fill,outline=INK,width=w)

def pillar(metal,dw,dh,k=4):
    """display size dw x dh; drawn at k*4 then saved at k x display"""
    S=k*4; W,H=dw*S,dh*S; w=OL*S
    im=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    c,sh=MET[metal]
    capH=int(H*0.20); baseH=int(H*0.16); neck=int(max(H*0.07,2.4*w))
    sx0=int(W*0.15); sx1=W-sx0
    # shaft
    d.rectangle((sx0,capH-w,sx1,H-baseH+w),fill=WHITE)
    d.rectangle((sx1-int((sx1-sx0)*0.26),capH-w,sx1,H-baseH+w),fill=SHAFT_SHADE)
    d.rectangle((sx0,capH-w,sx1,H-baseH+w),outline=INK,width=w)
    # neck ring under cap + above base (metal)
    nx0=int(W*0.09); nx1=W-nx0
    for y0 in (capH-w//2, H-baseH-neck+w//2):
        d.rectangle((nx0,y0,nx1,y0+neck),fill=sh,outline=INK,width=w)
    # cap & base slabs
    for (y0,y1) in ((w//2,capH),(H-baseH,H-w//2)):
        rr(d,(w//2,y0,W-w//2,y1),min(int(w*1.2),(y1-y0)//3),c,w)
        t0=y1-max(int((y1-y0)*0.40),w+S*3); d.rectangle((w+w//2,min(t0,y1-w-S),W-w-w//2,y1-w),fill=sh)
    return im.resize((dw*k,dh*k),Image.LANCZOS)

def ring(metal,dr,k=4):
    S=k*4; R=dr*S; w=OL*S; band=int(R*0.17)
    im=Image.new('RGBA',(2*R,2*R),(0,0,0,0)); d=ImageDraw.Draw(im)
    c,sh=MET[metal]
    d.ellipse((0,0,2*R-1,2*R-1),fill=INK)
    d.ellipse((w,w,2*R-1-w,2*R-1-w),fill=c)
    # one shade tone: lower half of band
    m=Image.new('L',im.size,0); ImageDraw.Draw(m).ellipse((w,w,2*R-1-w,2*R-1-w),fill=255)
    lo=Image.new('L',im.size,0); ImageDraw.Draw(lo).rectangle((0,int(R*1.05),2*R,2*R),fill=255)
    im.paste(Image.new('RGBA',im.size,sh),(0,0),Image.fromarray(np.minimum(np.asarray(m),np.asarray(lo))))
    d=ImageDraw.Draw(im)
    i0=w+band; d.ellipse((i0,i0,2*R-1-i0,2*R-1-i0),fill=INK)
    i1=i0+w; d.ellipse((i1,i1,2*R-1-i1,2*R-1-i1),fill=(0,0,0,0))
    return im.resize((2*dr*k,2*dr*k),Image.LANCZOS)

def pill(dw,dh,fill,k=4,text=None,tcol=INK,tsize=None,stroke=0):
    S=k*4; W,H=dw*S,dh*S; w=OL*S
    im=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    rr(d,(w//2,w//2,W-w//2,H-w//2),H//2,fill,w)
    if text:
        d.text((W/2,H/2+S*0.5),text,font=F((tsize or dh*0.55)*S),fill=tcol,anchor='mm',stroke_width=int(stroke*S),stroke_fill=INK)
    return im.resize((dw*k,dh*k),Image.LANCZOS)

def box(dw,dh,r,k=2,water=False):
    S=k*4; W,H=dw*S,dh*S; w=OL*S; R=r*S
    im=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    d.rounded_rectangle((w//2,w//2,W-w//2,H-w//2),radius=R,fill=WHITE)
    if water:
        wy=H-int(30*S)
        m=Image.new('L',(W,H),0); ImageDraw.Draw(m).rounded_rectangle((w//2,w//2,W-w//2,H-w//2),radius=R,fill=255)
        wl=Image.new('L',(W,H),0); dl=ImageDraw.Draw(wl)
        # flat wave top edge
        pts=[(x, wy+int(3*S*np.sin(x/(26*S)*2*np.pi))) for x in range(0,W+1,S)]
        dl.polygon(pts+[(W,H),(0,H)],fill=255)
        im.paste(Image.new('RGBA',(W,H),(74,170,255,255)),(0,0),Image.fromarray(np.minimum(np.asarray(m),np.asarray(wl))))
        # one lighter tone band under the wave
        wl2=Image.new('L',(W,H),0); d2=ImageDraw.Draw(wl2)
        d2.polygon(pts+[(W,wy+int(9*S)),(0,wy+int(9*S))],fill=255)
        im.paste(Image.new('RGBA',(W,H),(140,206,255,255)),(0,0),Image.fromarray(np.minimum(np.asarray(m),np.asarray(wl2))))
        d=ImageDraw.Draw(im); d.line(pts,fill=INK,width=int(w*0.7))
    d.rounded_rectangle((w//2,w//2,W-w//2,H-w//2),radius=R,outline=INK,width=w)
    return im.resize((dw*k,dh*k),Image.LANCZOS)

def close_btn(dd,k=4):
    S=k*4; D=dd*S; w=OL*S
    im=Image.new('RGBA',(D,D),(0,0,0,0)); d=ImageDraw.Draw(im)
    d.ellipse((w//2,w//2,D-w//2,D-w//2),fill=(255,82,82,255),outline=INK,width=w)
    d.chord((w,w,D-w,D-w),20,160,fill=(214,52,52,255))
    d.ellipse((w//2,w//2,D-w//2,D-w//2),outline=INK,width=w)
    a=D*0.32; L=int(w*1.25)
    for p in (((a,a),(D-a,D-a)),((D-a,a),(a,D-a))):
        d.line(p,fill=INK,width=L+2*w//2+S*2); 
    for p in (((a,a),(D-a,D-a)),((D-a,a),(a,D-a))):
        d.line(p,fill=WHITE,width=L)
    return im.resize((dd*k,dd*k),Image.LANCZOS)

def build():
    out=[]
    for metal,n,dw,dh in (('gold','1st',92,84),('silver','2nd',84,68),('bronze','3rd',84,58)):
        im=pillar(metal,dw,dh); im.save(AS+f'pillar_{metal}_{n}.png',optimize=True); out.append(f'pillar_{metal}_{n}.png')
        im=ring(metal,36 if metal=='gold' else 31); im.save(AS+f'headshot_ring_{metal}.png',optimize=True); out.append(f'headshot_ring_{metal}.png')
    pill(64,22,WHITE).save(AS+'name_pill.png',optimize=True)
    pill(76,22,MET['gold'][0],text='WINNER',tsize=13).save(AS+'tag_winner.png',optimize=True)
    pill(160,36,(59,160,255,255)).save(AS+'title_pill.png',optimize=True)
    pill(38,18,(59,160,255,255),text='YOU',tcol=WHITE,tsize=11,stroke=1.6).save(AS+'tag_you.png',optimize=True)
    box(440,250,18,water=True).save(AS+'panel.png',optimize=True)
    box(440,62,14).save(AS+'result_strip.png',optimize=True)
    for nm,col in (('gold',MET['gold'][0]),('silver',MET['silver'][0]),('bronze',MET['bronze'][0]),('white',WHITE)):
        pill(112,44,col).save(AS+f'place_badge_{nm}.png',optimize=True)
    close_btn(30).save(AS+'close_button.png',optimize=True)
