
import json,os,sys,time,requests
W=json.load(open('/home/user/tab/.wallet-capability.json'))
v=requests.post(W['base_url']+'/capabilities/wallet',headers={'authorization':'Bearer '+W['token']},json={"action":"vault.value","task_id":os.environ['TASK'],"arguments":{"handle":"credential:31635586-4ecd-489e-a2f8-b1faa10d1ee2","site":"https://create.roblox.com","purpose":"upload SOP Test ItemsV2 item meshes (lane B models) via Open Cloud"}},timeout=30).json()['result']['value']
KEY=v.get('password') or v.get('value') if isinstance(v,dict) else v
H={'x-api-key':KEY}
out=sys.argv[1]
res=json.load(open(out)) if os.path.exists(out) else {}
ops={}
for kv in sys.argv[2:]:
    k,typ,p=kv.split('=',2)
    if res.get(k,{}).get('id'): continue
    ct={'Image':'image/png','Model':'model/fbx'}[typ]
    req={"assetType":typ,"displayName":"SOP ItemsV2 "+k,"description":"Survive On Pillars item model ("+k+")","creationContext":{"creator":{"userId":"681077373"}}}
    for att in range(3):
        try:
            r=requests.post('https://apis.roblox.com/assets/v1/assets',headers=H,files={'request':(None,json.dumps(req),'application/json'),'fileContent':(os.path.basename(p),open(p,'rb'),ct)},timeout=240)
            break
        except Exception as e: print(k,'post err',e); time.sleep(5); r=None
    if r is None or r.status_code>=300: print(k,'UPLOAD FAIL',getattr(r,'status_code',None),(r.text[:300] if r is not None else '')); continue
    ops[k]=(r.json().get('path'),p)
for k,(op,p) in ops.items():
    aid=None; j={}
    for _ in range(100):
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
            if a['moderation'] not in ('Approved','Rejected'): pend+=1
    json.dump(res,open(out,'w'),indent=1)
    if pend==0: break
    time.sleep(10)
# download rbxm for approved models
for k,a in res.items():
    if k.endswith('_mdl') and a.get('id') and a.get('moderation')=='Approved' and not os.path.exists(a['path'][:-4]+'.rbxm'):
        for att in range(5):
            j=requests.get('https://apis.roblox.com/asset-delivery-api/v1/assetId/'+str(a['id']),headers=H,timeout=30)
            if j.status_code<300 and j.json().get('location'):
                b=requests.get(j.json()['location'],timeout=60).content; open(a['path'][:-4]+'.rbxm','wb').write(b); print(k,'rbxm',len(b)); break
            time.sleep(6)
print('FINAL',{k:(a['id'],a.get('moderation')) for k,a in res.items()})
