
import json, sys
sys.path.insert(0,'/home/user/tab/work/rbx')
import render_v13_lib as R
from PIL import Image, ImageFilter, ImageDraw, ImageFont
OUT='/home/user/tab/files/game/shop/v14/'
shot=Image.open("/home/user/tab/tasks/92c14b72-2c57-4eae-8d4e-35203715a288/input/7af05644-551d-494c-a6f8-ef7e782506f4.jpg").convert('RGB')
# ambient game background: the sky/scenery corner of his screenshot (no UI in it), blown up + blurred
amb=shot.resize((1500,1125)).filter(ImageFilter.GaussianBlur(40))
amb.save('/tmp/v14_amb.jpg',quality=90)
def banner_html(b):
    x,y,w,h=b; s=w/480.0
    return f"""<div style="position:absolute;left:{x}px;top:{y}px;width:480px;height:140px;transform:scale({s});transform-origin:0 0;z-index:5">
 <div style="position:absolute;left:0;top:4px;width:480px;height:140px;border-radius:22px;background:rgba(0,0,0,.35)"></div>
 <div style="position:absolute;inset:0;background:#fff;border-radius:22px;box-shadow:0 0 0 5px #111115"></div>
 <div style="position:absolute;left:6px;top:6px;width:468px;height:36px;border-radius:16px;background:linear-gradient(90deg,#ffd73c,#ff8c0a);box-shadow:0 0 0 3.5px #111115;display:flex;align-items:center;justify-content:center;font-family:F;font-size:20px;color:#fff;-webkit-text-stroke:7px #0f0f14;paint-order:stroke fill">&#x1F525; ROUND STARTING &#x1F525;</div>
 <div style="position:absolute;left:14px;top:46px;height:36px;display:flex;align-items:center;font-family:F;font-size:24px;color:#232832">Starting in 15...</div>
 <div style="position:absolute;left:150px;top:88px;width:180px;height:38px;border-radius:16px;background:linear-gradient(90deg,#ffdc3c,#ffa00a);box-shadow:0 0 0 4px #111115;display:flex;align-items:center;justify-content:center;font-family:F;font-size:18px;color:#fff;-webkit-text-stroke:7px #111115;paint-order:stroke fill">&#x26A1; SKIP (0/1)</div>
</div>"""
res={}
for dev,dpr in [('shot',1500/1080),('ipad',1.25),('phone',2.0),('pc',1.0)]:
    T=json.load(open(OUT+f'tree_{dev}.json')); L=T['layout']
    vp=(int(L['vp'][0]),int(L['vp'][1]))
    bg=f"background:url(file:///tmp/v14_amb.jpg) center/cover"
    extra=banner_html(L['banner'])+f'<img src="file:///tmp/v14_topbar.png" style="position:absolute;left:0;top:0;width:{300/(1500/1080):.1f}px;z-index:4">'
    R.render_tree(OUT+f'tree_{dev}.json', OUT+f'v14_{dev}.png', vp, bg, extra, dpr)
    res[dev]=L
    print(dev, L['fit'], L.get('tag'))
json.dump(res,open('/tmp/v14_layouts.json','w'))
