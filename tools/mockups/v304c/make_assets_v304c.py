
# v304c: podium pillars drawn as cartoon versions of the game's own arena pillars
# (chunky toy-like column: flat top slab, puffy roll capital, smooth round shaft, torus + plinth base),
# one solid bright colour per pillar like the arena (gold=yellow, silver=white, bronze=orange),
# thick INK outline, one highlight stripe + one shadow tone, no texture.
import sys, shutil, os
sys.path.insert(0,'/home/user/tab/files/game/mockups/v304b')
import make_assets_v304b as B
from PIL import Image, ImageDraw
AS='/home/user/tab/files/game/mockups/v304c/assets/'
os.makedirs(AS,exist_ok=True)
B.AS=AS
INK=B.INK; OL=3
COL={'gold':((255,206,48),(226,148,22),(255,238,150)),
     'silver':((234,240,248),(166,180,200),(255,255,255)),
     'bronze':((242,146,72),(188,98,44),(255,196,140))}
def pillar(metal,dw,dh,k=4):
    S=k*4; W,H=dw*S,dh*S; w=OL*S; u=lambda v:int(v*S)
    c,sh,hl=[tuple(x)+(255,) for x in COL[metal]]
    im=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
    def slab(box,r,shade_frac=0.42):
        x0,y0,x1,y1=box
        d.rounded_rectangle(box,radius=r,fill=c)
        # one shade tone on the lower part (clipped to the shape)
        m=Image.new('L',(W,H),0); ImageDraw.Draw(m).rounded_rectangle(box,radius=r,fill=255)
        lo=Image.new('L',(W,H),0); ImageDraw.Draw(lo).rectangle((0,int(y1-(y1-y0)*shade_frac),W,H),fill=255)
        from PIL import ImageChops
        im.paste(Image.new('RGBA',(W,H),sh),(0,0),ImageChops.multiply(m,lo))
        # highlight stripe on top edge
        dd=ImageDraw.Draw(im); hy=y0+w+u(1.5)
        if y1-y0>u(12): dd.rounded_rectangle((x0+r*0.6+w,hy,x0+(x1-x0)*0.45,hy+u(2.6)),radius=u(1.3),fill=hl)
        dd.rounded_rectangle(box,radius=r,outline=INK,width=w)
    sx0,sx1=u(dw*0.18),W-u(dw*0.18)
    capY1=u(40); baseY0=H-u(28)
    # shaft (behind everything)
    d.rectangle((sx0,capY1-u(4),sx1,baseY0+u(4)),fill=c)
    d.rectangle((sx1-int((sx1-sx0)*0.30),capY1-u(4),sx1,baseY0+u(4)),fill=sh)
    d.rounded_rectangle((sx0+u(6),capY1+u(6),sx0+u(13),baseY0-u(6)),radius=u(3.5),fill=hl)
    d.rectangle((sx0,capY1-u(4),sx1,baseY0+u(4)),outline=INK,width=w)
    # neck ring
    slab((sx0-u(4),capY1-u(4),sx1+u(4),capY1+u(4)),u(4),0.5)
    # puffy roll capital: capsule with round roll ends
    vy0,vy1=u(12),u(41); vr=(vy1-vy0)//2
    slab((u(1.5),vy0,W-u(1.5),vy1),vr,0.45)
    d=ImageDraw.Draw(im)
    for cx in (u(1.5)+vr, W-u(1.5)-vr):
        cy=(vy0+vy1)//2
        d.ellipse((cx-vr,cy-vr,cx+vr,cy+vr),fill=c,outline=INK,width=w)
        ri=int(vr*0.45); d.ellipse((cx-ri,cy-ri,cx+ri,cy+ri),fill=sh,outline=INK,width=int(w*0.8))
    # flat top slab
    slab((u(7),u(1.5),W-u(7),u(16)),u(5),0.40)
    # base: torus + plinth
    slab((u(dw*0.13),baseY0,W-u(dw*0.13),baseY0+u(14)),u(7),0.5)
    slab((u(4),H-u(16),W-u(4),H-u(1.5)),u(5),0.42)
    return im.resize((dw*k,dh*k),Image.LANCZOS)
PDIM={1:(96,184),2:(88,140),3:(88,114)}
def build(panelH):
    for p,(metal,n) in {1:('gold','1st'),2:('silver','2nd'),3:('bronze','3rd')}.items():
        pillar(metal,*PDIM[p]).save(AS+f'pillar_{metal}_{n}.png',optimize=True)
    for f in os.listdir('/home/user/tab/files/game/mockups/v304b/assets/'):
        if not f.startswith('pillar_') and f!='panel.png':
            shutil.copy('/home/user/tab/files/game/mockups/v304b/assets/'+f,AS+f)
    B.box(440,panelH,18,water=True).save(AS+'panel.png',optimize=True)
if __name__=='__main__':
    build(int(sys.argv[1]) if len(sys.argv)>1 else 340)
