import sys; sys.path.insert(0,'/home/user/tab/work/rbx'); import render_lib2 as R
dump,out=sys.argv[1],sys.argv[2]; dpr=float(sys.argv[3]) if len(sys.argv)>3 else 1.0
bg=sys.argv[4] if len(sys.argv)>4 else "background:url(file:///tmp/v14_amb.jpg) center/cover"
extra='<img src="file:///tmp/v14_topbar.png" style="position:absolute;left:0;top:0;width:216px;z-index:4">'
R.render(dump,out,bg,extra,dpr)
