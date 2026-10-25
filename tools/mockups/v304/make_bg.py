import os
import numpy as np
from PIL import Image
import subprocess, cv2
from PIL import ImageDraw, ImageFont, ImageFilter
os.makedirs('/tmp/mk',exist_ok=True)
d='/home/user/tab/files/game/night/retest301/'
subprocess.run(['timeout','-k','5','30','ffmpeg','-v','error','-y','-ss','1','-i',d+'t8-r1-tank-play.mp4','-frames:v','1','/tmp/mk/b-t8-r1-tank-play.png'])
im=Image.open('/tmp/mk/b-t8-r1-tank-play.png').convert('RGB'); a=np.array(im).astype(int)
rows=a.mean(axis=(1,2)); nz=np.where(rows>8)[0]; g=a[nz[0]:nz[-1]+1]
G=Image.fromarray(g.astype('uint8')); print(G.size)
def patch(img, box, dx, feather=6):
    x0,y0,x1,y1=box
    src=img.crop((x0+dx-feather,y0-feather,x1+dx+feather,y1+feather))
    m=Image.new('L',src.size,0); ImageDraw.Draw(m).rectangle((feather,feather,src.size[0]-feather,src.size[1]-feather),fill=255)
    m=m.filter(ImageFilter.GaussianBlur(feather/3))
    img.paste(src,(x0-feather,y0-feather),m)
P=G.copy()
arr=np.array(P); sub=arr[200:230,494:510].astype(int)
mm=((sub.min(axis=2)>200)|(sub.max(axis=2)<60)).astype(np.uint8)*255
mask=np.zeros(arr.shape[:2],np.uint8); mask[200:230,494:510]=cv2.dilate(mm,np.ones((3,3),np.uint8))
P=G.copy(); patch(P,(458,60,800,154),-352); patch(P,(552,146,792,197),-340)
P=Image.fromarray(cv2.inpaint(np.array(P),mask,3,cv2.INPAINT_TELEA))
FONT='/home/user/.local/share/fonts/FredokaOne.ttf'
def F(s): return ImageFont.truetype(FONT,s)
a=np.array(P).astype(int)
P2=P.copy(); dd=ImageDraw.Draw(P2)
bgc=tuple(int(v) for v in a[36,326]); dd.rectangle((329,28,339,44),fill=bgc)
dd.text((334,37),'1',font=F(16),fill=(25,25,30),anchor='mm')
L=Image.open(d+'newbug-strip-missing-lobby-after-fell-death-t5.png').convert('RGB').crop((0,60,800,660))
la=np.array(L).copy()
top=Image.fromarray(la[0:60,470:800]).transpose(Image.FLIP_TOP_BOTTOM).resize((330,94),Image.LANCZOS)
la[58:152,470:800]=np.array(top)
la[150:182,560:800]=la[182:214,560:800][::-1]
m=np.zeros(la.shape[:2],np.uint8); m[54:62,470:800]=255; m[148:155,470:800]=255; m[179:185,560:800]=255; m[150:182,556:564]=255; m[58:152,466:474]=255
L3=Image.fromarray(cv2.inpaint(la,m,5,cv2.INPAINT_TELEA))
U=2
bgPC=L3.crop((0,0,800,450)).resize((1280,720),Image.LANCZOS).convert('RGBA')
bgPH=P2.crop((0,0,800,370)).resize((844*U,390*U),Image.LANCZOS).convert('RGBA')
