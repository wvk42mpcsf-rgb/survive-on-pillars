import json,shutil,sys
sys.path.insert(0,'/home/user/tab/work/rbx')
import render_v13_lib as R
OUT='/home/user/tab/files/game/shop/v15/'
for dev,dpr in [('shot',1500/1080),('ipad',1.25),('phone',2.0),('pc',1.0)]:
    shutil.copy(f'/tmp/v15_{dev}.json',OUT+f'tree_{dev}.json')
    L=json.load(open(OUT+f'tree_{dev}.json'))['layout']
    vp=(int(L['vp'][0]),int(L['vp'][1]))
    extra=f'<img src="file:///tmp/v14_topbar.png" style="position:absolute;left:0;top:0;width:{300/(1500/1080):.1f}px;z-index:4">'
    R.render_tree(OUT+f'tree_{dev}.json', OUT+f'v15_{dev}.png', vp, "background:url(file:///tmp/v14_amb.jpg) center/cover", extra, dpr)
    print(dev,L['fit'])
