import json,os,sys,time,requests
W=json.load(open('/home/user/tab/.wallet-capability.json'))
v=requests.post(W['base_url']+'/capabilities/wallet',headers={'authorization':'Bearer '+W['token']},json={"action":"vault.value","task_id":os.environ['TASK'],"arguments":{"handle":"credential:31635586-4ecd-489e-a2f8-b1faa10d1ee2","site":"https://create.roblox.com","purpose":"upload Chronos face texture cleanup v3 (SOP Test private) to SOP Test via Open Cloud"}},timeout=30).json()['result']['value']
KEY=v.get('password') or v.get('value') if isinstance(v,dict) else v
H={'x-api-key':KEY}
out=sys.argv[1]
res=json.load(open(out)) if os.path.exists(out) else {}
ops={}
for kv in sys.argv[2:]:
    k,typ,p=kv.split('=',2)
    if res.get(k,{}).get('id'): continue
    ct={'Image':'image/png','Model':'model/fbx','Animation':'model/x-rbxm','Audio':'audio/ogg'}[typ]
    req={"assetType":typ,"displayName":k,"description":"Survive On Pillars Chronos blessing ("+k+")","creationContext":{"creator":{"userId":"681077373"}}}
    r=requests.post('https://apis.roblox.com/assets/v1/assets',headers=H,files={'request':(None,json.dumps(req),'application/json'),'fileContent':(os.path.basename(p),open(p,'rb'),ct)},timeout=180)
    if r.status_code>=300: print(k,'UPLOAD FAIL',r.status_code,r.text[:300],flush=True); continue
    ops[k]=(r.json().get('path'),p)
for k,(op,p) in ops.items():
    aid=None; j={}
    for _ in range(90):
        j=requests.get('https://apis.roblox.com/assets/v1/'+op,headers=H,timeout=30).json()
        if j.get('done'): aid=j.get('response',{}).get('assetId'); break
        time.sleep(3)
    res[k]={'path':p,'id':aid,'op':op}
    print(k,aid, '' if aid else str(j)[:300],flush=True)
json.dump(res,open(out,'w'),indent=1)
for _ in range(40):
    pend=0
    for k,a in res.items():
        if a.get('id') and a.get('moderation')!='Approved':
            j=requests.get('https://apis.roblox.com/assets/v1/assets/'+str(a['id']),headers=H,params={'readMask':'moderationResult'},timeout=30).json()
            a['moderation']=(j.get('moderationResult') or {}).get('moderationState')
            if a['moderation']!='Approved': pend+=1
    json.dump(res,open(out,'w'),indent=1)
    if pend==0: break
    time.sleep(10)
print('DONE',{k:(a['id'],a.get('moderation')) for k,a in res.items()},flush=True)
