
import sys,json,time,base64,requests,os
B,T,model,payload,outp=sys.argv[1],sys.argv[2],sys.argv[3],sys.argv[4],sys.argv[5]
H={"Authorization":"Bearer "+T,"content-type":"application/json","x-tab-task":os.environ.get("TAB_TASK_ID","")}
def du(p): return "data:image/png;base64,"+base64.b64encode(open(p,"rb").read()).decode()
pl=json.loads(payload)
for k,v in list(pl.items()):
    if isinstance(v,str) and v.startswith("file:"): pl[k]=du(v[5:])
    if isinstance(v,list): pl[k]=[du(x[5:]) if isinstance(x,str) and x.startswith("file:") else x for x in v]
t=time.time()
def log(*a): print(f"[{time.time()-t:6.1f}s]",*a,flush=True)
r=requests.post(f"{B}/fal-queue/{model}",headers=H,json=pl,timeout=90); log("submit",r.status_code,r.text[:500])
j=r.json(); su=j["status_url"].replace("https://queue.fal.run",B+"/fal-queue"); ru=j["response_url"].replace("https://queue.fal.run",B+"/fal-queue")
while time.time()-t<1400:
    s=requests.get(su,headers=H,timeout=60).json(); st=s.get("status")
    if st=="COMPLETED": break
    if st not in ("IN_QUEUE","IN_PROGRESS"): log("status",s); break
    time.sleep(6)
res=requests.get(ru,headers=H,timeout=90); log("result",res.status_code,res.text[:1500])
out=res.json(); json.dump(out,open(outp+"-result.json","w"),indent=1)
def walk(o,path=""):
    if isinstance(o,dict):
        if "url" in o and isinstance(o["url"],str) and o["url"].startswith("http"):
            yield path,o["url"],o.get("file_name") or o.get("content_type","")
        for k,v in o.items(): yield from walk(v,path+"."+k)
    elif isinstance(o,list):
        for i,v in enumerate(o): yield from walk(v,path+f"[{i}]")
for path,u,fn in walk(out):
    ext=(fn.rsplit(".",1)[-1] if "." in str(fn) else u.split("?")[0].rsplit(".",1)[-1])[:5]
    dst=f"{outp}{path.replace('.','_').replace('[','_').replace(']','')}.{ext}"
    b=requests.get(u,timeout=120).content; open(dst,"wb").write(b); log("saved",dst,len(b))
log("END")
