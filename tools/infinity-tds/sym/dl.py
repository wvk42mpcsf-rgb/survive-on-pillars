import json,os,sys,requests
W=json.load(open('/home/user/tab/.wallet-capability.json'))
v=requests.post(W['base_url']+'/capabilities/wallet',headers={'authorization':'Bearer '+W['token']},json={"action":"vault.value","task_id":os.environ['TASK'],"arguments":{"handle":"credential:31635586-4ecd-489e-a2f8-b1faa10d1ee2","site":"https://create.roblox.com","purpose":"download the uploaded Infinity v464 symbol-fix model"}},timeout=30).json()['result']['value']
KEY=v.get('password') or v.get('value') if isinstance(v,dict) else v
for kv in sys.argv[1:]:
    aid,dst=kv.split('=',1)
    j=requests.get('https://apis.roblox.com/asset-delivery-api/v1/assetId/'+aid,headers={'x-api-key':KEY},timeout=30)
    if j.status_code>=300: print(aid,'FAIL',j.status_code,j.text[:200]); continue
    loc=j.json().get('location'); b=requests.get(loc,timeout=60).content
    open(dst,'wb').write(b); print(aid,len(b),b[:12])
