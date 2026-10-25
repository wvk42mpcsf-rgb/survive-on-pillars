#!/usr/bin/env python3
# upload_audio.py (Tab, Oct 24 2026; from upload_images.py): Open Cloud AUDIO upload for SOP Test art. usage: TASK=<id> python3 upload_images.py <out.json> key=path [key=path ...]
# Key fetched by vault handle, never printed. Polls the operation, then moderation; writes {key: {file, path, id, moderation}}.
import json,os,sys,time,requests
W=json.load(open('/home/user/tab/.wallet-capability.json'))
v=requests.post(W['base_url']+'/capabilities/wallet',headers={'authorization':'Bearer '+W['token']},json={"action":"vault.value","task_id":os.environ['TASK'],"arguments":{"handle":"credential:31635586-4ecd-489e-a2f8-b1faa10d1ee2","site":"https://create.roblox.com","purpose":"upload SOP Test Infinity cutscene original audio via Open Cloud"}},timeout=30).json()['result']['value']
KEY=v.get('password') or v.get('value') if isinstance(v,dict) else v
H={'x-api-key':KEY}
out=sys.argv[1]
res=json.load(open(out)) if os.path.exists(out) else {"assets":{}}
ops={}
for kv in sys.argv[2:]:
    k,p=kv.split('=',1)
    if k in res['assets'] and res['assets'][k].get('id'): continue
    req={"assetType":"Audio","displayName":"SOP Infinity "+k,"description":"Survive On Pillars Infinity cutscene original audio ("+k+")","creationContext":{"creator":{"userId":"681077373"}}}
    r=requests.post('https://apis.roblox.com/assets/v1/assets',headers=H,files={'request':(None,json.dumps(req),'application/json'),'fileContent':(os.path.basename(p),open(p,'rb'),'audio/ogg')},timeout=90)
    if r.status_code>=300: print(k,'UPLOAD FAIL',r.status_code,r.text[:300]); continue
    ops[k]=(r.json().get('path'),p)
for k,(op,p) in ops.items():
    aid=None
    for _ in range(40):
        j=requests.get('https://apis.roblox.com/assets/v1/'+op,headers=H,timeout=30).json()
        if j.get('done'): aid=j.get('response',{}).get('assetId'); break
        time.sleep(2)
    res['assets'][k]={'file':os.path.basename(p),'path':p,'id':aid,'moderation':None}
    print(k,aid)
json.dump(res,open(out,'w'),indent=1)
# moderation
for _ in range(90):
    pend=0
    for k,a in res['assets'].items():
        if a.get('id') and a.get('moderation')!='Approved':
            j=requests.get('https://apis.roblox.com/assets/v1/assets/'+str(a['id']),headers=H,params={'readMask':'moderationResult'},timeout=30).json()
            a['moderation']=(j.get('moderationResult') or {}).get('moderationState')
            if a['moderation']!='Approved': pend+=1
    json.dump(res,open(out,'w'),indent=1)
    if pend==0: break
    time.sleep(10)
print({k:(a['id'],a['moderation']) for k,a in res['assets'].items()})
