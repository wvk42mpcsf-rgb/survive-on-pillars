
import sys, os, subprocess, time, importlib, numpy as np
sys.path.insert(0,"/home/user/tab/tasks/c6cc5a96-77ad-4f08-9251-6e05a8bb45fb")
import lay
mod=importlib.import_module(sys.argv[1]); outdir=sys.argv[2]; video=sys.argv[3]; procs=int(sys.argv[4])
AS,R,doc=mod.main(outdir,video)
NF=len(R.fr)
def fr(i):
    acc,n=lay.play_frame(AS,doc,i); return (np.clip(acc,0,1)*255+0.5).astype(np.uint8).tobytes(), n
if __name__=="__main__":
    from multiprocessing import Pool
    ff=subprocess.Popen(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","rgb24","-s","1280x720","-r","30","-i","-","-c:v","libx264","-preset","medium","-crf","16","-pix_fmt","yuv420p",video],stdin=subprocess.PIPE)
    t0=time.time(); mx=0
    with Pool(procs) as p:
        for i,(b,n) in enumerate(p.imap(fr,range(NF),chunksize=4)):
            ff.stdin.write(b); mx=max(mx,n)
            if i%120==0: print(i,NF,round(time.time()-t0,1),flush=True)
    ff.stdin.close(); ff.wait(); print("done",NF,"max_layers_on_screen",mx,round(time.time()-t0,1),flush=True)
