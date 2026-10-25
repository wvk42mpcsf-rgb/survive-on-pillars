
import sys, shutil, json, time, traceback
from gradio_client import Client, handle_file
job=sys.argv[1]; img=sys.argv[2]; outp=sys.argv[3]
t=time.time()
def log(*a): print(f"[{time.time()-t:6.1f}s]",*a,flush=True)
try:
    if job=="t2":
        c=Client("microsoft/TRELLIS.2",verbose=False)
        try: c.predict(api_name="/start_session"); log("session")
        except Exception as e: log("start_session err",e)
        pre=c.predict(handle_file(img),api_name="/preprocess_image"); log("pre",pre)
        shutil.copy(pre if isinstance(pre,str) else pre["path"], outp+"-pre.png")
        h=c.predict(handle_file(pre if isinstance(pre,str) else pre["path"]),0,"1024",api_name="/image_to_3d"); log("i23d done",str(h)[:200])
        r=c.predict(60000,1024,api_name="/extract_glb"); log("glb",r)
        p=r[1] if isinstance(r,(list,tuple)) else r
        shutil.copy(p,outp+".glb"); log("saved")
    elif job=="t1":
        c=Client("trellis-community/TRELLIS",verbose=False)
        try: c.predict(api_name="/start_session"); log("session")
        except Exception as e: log("start_session err",e)
        pre=c.predict(handle_file(img),api_name="/preprocess_image"); log("pre",pre)
        shutil.copy(pre, outp+"-pre.png")
        r=c.predict(handle_file(pre),[],0,7.5,12,3.0,12,"stochastic",0.9,1024,api_name="/generate_and_extract_glb"); log("res",r)
        shutil.copy(r[2] if r[2] else r[1],outp+".glb"); log("saved")
    elif job=="hy":
        c=Client("tencent/Hunyuan3D-2",verbose=False)
        f,b,l=img.split(",")
        r=c.predict(None,None,handle_file(f),handle_file(b),handle_file(l),None,30,5.0,1234,256,True,8000,False,api_name="/generation_all"); log("res",r)
        shutil.copy(r[0],outp+"-shape.glb"); shutil.copy(r[1],outp+"-tex.glb"); log("saved", r[3])
    elif job=="hy1":
        c=Client("tencent/Hunyuan3D-2",verbose=False)
        r=c.predict(None,handle_file(img),None,None,None,None,30,5.0,1234,256,True,8000,False,api_name="/generation_all"); log("res",r)
        shutil.copy(r[0],outp+"-shape.glb"); shutil.copy(r[1],outp+"-tex.glb"); log("saved", r[3])
except Exception as e:
    log("FAIL",type(e).__name__,str(e)[:1500]); traceback.print_exc()
log("END")
