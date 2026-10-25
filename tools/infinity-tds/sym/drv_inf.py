#!/usr/bin/env python3
import os,sys,time,subprocess
os.environ['DISPLAY']=':99'
SECS=int(sys.argv[1]); TAG=sys.argv[2]; END=time.time()+SECS; T0=time.time()
OUT=f'/home/user/tab/files/game/infinity-tds/sym/shots_{TAG}'; os.makedirs(OUT,exist_ok=True)
L=open(f'/home/user/tab/files/game/infinity-tds/sym/drv_{TAG}.log','a',buffering=1)
def log(m): L.write(f"{time.time()-T0:7.1f} {m}\n")
def x(*a):
    try: subprocess.run(['xdotool',*map(str,a)],timeout=10)
    except Exception as e: log(f'xdotool {e}')
def hold(k,s): x('keydown',k); time.sleep(s); x('keyup',k)
def shot(tag):
    subprocess.Popen(f'ffmpeg -v error -y -f x11grab -video_size 1280x720 -i :99 -frames:v 1 {OUT}/{int(time.time()-T0):04d}_{tag}.jpg',shell=True,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
log('start'); time.sleep(55); shot('join')
for _ in range(3):
    x('mousemove',446,252); time.sleep(0.1); x('mousemove',452,252); time.sleep(0.2); x('click',1); log('dismiss'); time.sleep(4)
x('mousemove',640,420); time.sleep(0.2)
for _ in range(int(os.environ.get('ZOOM','7'))): x('click',4); time.sleep(0.15)
n=0
while time.time()<END:
    n+=1; hold('Left',0.35); time.sleep(0.5); shot(f'r{n}'); time.sleep(1.6)
log('end')
