
import sys
sys.path.insert(0,'/home/user/tab/files/game/mockups/v304b')
import compose_v304b as C
from PIL import Image, ImageDraw
import numpy as np
C.AS='/home/user/tab/files/game/mockups/v304c/assets/'; C._c.clear()
F,T,put,head,INK=C.F,C.T,C.put,C.head,C.INK
PIL_={1:(96,184),2:(88,140),3:(88,114)}
RING={1:36,2:31,3:31}
PH=340
def podium(cv,cx,y0,s,P):
    W,H=440*s,PH*s
    sh=Image.new('RGBA',cv.size,(0,0,0,0)); ImageDraw.Draw(sh).rounded_rectangle((cx-W/2+4*s,y0+5*s,cx+W/2+4*s,y0+H+5*s),radius=18*s,fill=(0,0,0,70)); cv.alpha_composite(sh)
    put(cv,'panel.png',cx,y0,W,H,'t')
    yf=y0+H-20*s
    xs={2:cx-130*s,1:cx,3:cx+130*s}
    for p in (2,3,1):
        x=xs[p]; pw,ph=PIL_[p][0]*s,PIL_[p][1]*s; top=yf-ph
        put(cv,f'pillar_{C.METALS[p]}_{["","1st","2nd","3rd"][p]}.png',x,yf,pw,ph,'b')
        d=ImageDraw.Draw(cv)
        sy=top+(40*s+ph-28*s)/2+6*s
        T(d,(x-2*s,sy),f'#{p}',F((26 if p==1 else 22)*s),'white',sw=3.4*s)
        r=RING[p]*s; hc=top-r+3*s
        head(cv,x,hc,r*0.80,P[p]['head'])
        put(cv,f'headshot_ring_{C.METALS[p]}.png',x,hc,2*r,2*r)
        nm=P[p]['name']; fn=F(13*s); tw=ImageDraw.Draw(cv).textlength(nm,font=fn)
        pwid=max(tw+20*s,64*s); ny=hc+r*0.92
        put(cv,'name_pill.png',x,ny,pwid,22*s)
        d=ImageDraw.Draw(cv); T(d,(x,ny+0.5*s),nm,fn,INK)
        if P[p].get('you'): put(cv,'tag_you.png',x-pwid/2-2*s,ny-12*s,38*s,18*s)
        if p==1: put(cv,'tag_winner.png',x,hc-r-2*s,76*s,22*s)
    put(cv,'title_pill.png',cx,y0+1*s,160*s,36*s)
    d=ImageDraw.Draw(cv); T(d,(cx,y0+2*s),'ROUND OVER',F(20*s),'white',sw=3*s)
    put(cv,'close_button.png',cx+W/2-6*s,y0+6*s,30*s,30*s)
    return y0+H
def tight(path,f=0.76):
    im=Image.open(path).convert('RGBA'); n=im.size[0]; m=int(n*(1-f)/2)
    return im.crop((m,m,n-m,n-m))
HD='/tmp/v304c/'
hs={k:tight(HD+f'h_{k}.png') for k in ('tester8','ronaldo','mubashir')}
def make(bg,out,s,cx,y0,P,me,cs,l1,l2):
    cv=Image.open(bg).convert('RGBA')
    yb=podium(cv,cx,y0,s,P)
    C.strip(cv,cx,yb+12*s,s,me)
    cap=C.cap2(cv.size[0],cs,l1,l2)
    o=Image.new('RGB',(cv.size[0],cv.size[1]+cap.size[1]),'white'); o.paste(cv.convert('RGB'),(0,0)); o.paste(cap,(0,cv.size[1]))
    o.save(out,optimize=True)
D='/home/user/tab/files/game/mockups/v304c/'
make(HD+'bgPC.png',D+'v304c-podium-pc.png',1.0,640,92,
     {1:{'name':'RonaldoIsMyGoat','head':hs['ronaldo']},2:{'name':'SOP_Tester8','head':hs['tester8']},3:{'name':'mubashir34','head':hs['mubashir']}},
     {'place':5,'of':8,'kos':1,'surv':'0:58','coins':'+50'},1.0,
     'v304c podium (mockup) - PC, you came 5th','pillars drawn like the arena pillars, taller; your result in the strip')
make(HD+'bgPH.png',D+'v304c-podium-phone.png',1.15,844,66,
     {1:{'name':'SOP_Tester8','head':hs['tester8'],'you':True},2:{'name':'RonaldoIsMyGoat','head':hs['ronaldo']},3:{'name':'mubashir34','head':hs['mubashir']}},
     {'place':1,'of':8,'kos':3,'surv':'2:14','coins':'+250'},1.5,
     'v304c podium (mockup) - phone, you won','YOU on #1, gold #1 of 8 in your strip')
