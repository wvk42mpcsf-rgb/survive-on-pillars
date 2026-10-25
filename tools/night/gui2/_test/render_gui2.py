import sys, json
sys.path.insert(0,'/home/user/tab/work/rbx')
import render_lib2 as R
J=json.load(open('/home/user/tab/files/game/night/ICON-IDS.json'))['icons']
for k,v in J.items(): R.MAP[v.split('//')[-1]]='/home/user/tab/files/game/night/icons/'+k+'.png'
R.render(sys.argv[1], sys.argv[2], bg_css='background:linear-gradient(#7fc4ef,#3d8fd0)')
print('ok', sys.argv[2])
