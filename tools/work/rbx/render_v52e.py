import sys,json; sys.path.insert(0,'/home/user/tab/work/rbx'); import render_lib2 as R
dump,out=sys.argv[1],sys.argv[2]
if len(sys.argv)>3 and sys.argv[3]!='-': R.MAP.update(json.load(open(sys.argv[3])))
R.render(dump,out,'background:#7fb0d8','',3.0)
