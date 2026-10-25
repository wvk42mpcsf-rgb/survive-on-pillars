
import sys, shutil, time, traceback
from gradio_client import Client, handle_file
img=sys.argv[1]; outp=sys.argv[2]; res=sys.argv[3]; steps=int(sys.argv[4])
t=time.time()
def log(*a): print(f"[{time.time()-t:6.1f}s]",*a,flush=True)
try:
    c=Client("microsoft/TRELLIS.2",verbose=False)
    c.predict(api_name="/start_session")
    pre=c.predict(handle_file(img),api_name="/preprocess_image"); log("pre",pre)
    p=pre if isinstance(pre,str) else pre["path"]; shutil.copy(p,outp+"-pre.png")
    h=c.predict(handle_file(p),0,res,7.5,0.7,steps,5.0,7.5,0.5,steps,3.0,1.0,0.0,steps,3.0,api_name="/image_to_3d"); log("i23d",str(h)[:300])
    r=c.predict(60000,1024,api_name="/extract_glb"); log("glb",r)
    p=r[1] if isinstance(r,(list,tuple)) else r
    shutil.copy(p,outp+".glb"); log("saved")
except Exception as e:
    log("FAIL",type(e).__name__,str(e)[:800])
log("END")
