#!/usr/bin/env python3
# usage: TASK=<task id> python3 run_luau.py script.luau [version]   (key fetched by vault handle, never printed)
import json,os,sys,time,requests
W=json.load(open('/home/user/tab/.wallet-capability.json'))
v=requests.post(W['base_url']+'/capabilities/wallet',headers={'authorization':'Bearer '+W['token']},json={"action":"vault.value","task_id":os.environ['TASK'],"arguments":{"handle":"credential:31635586-4ecd-489e-a2f8-b1faa10d1ee2","site":"https://create.roblox.com","purpose":"Luau execution test on SOP Test"}},timeout=30).json()['result']['value']
KEY=v.get('password') or v.get('value') if isinstance(v,dict) else v
H={'x-api-key':KEY,'Content-Type':'application/json'}
ver=sys.argv[2] if len(sys.argv)>2 else None
url="https://apis.roblox.com/cloud/v2/universes/10770059892/places/124238640493920"+(f"/versions/{ver}" if ver else "")+"/luau-execution-session-tasks"
t=requests.post(url,headers=H,json={"script":open(sys.argv[1]).read(),"timeout":os.environ.get("TO","120")+"s"},timeout=60).json()
_dl=time.time()+int(os.environ.get('TO','120'))+90
while t.get('state') not in ('COMPLETE','FAILED','CANCELLED') and time.time()<_dl:
    time.sleep(2); t=requests.get("https://apis.roblox.com/cloud/v2/"+t['path'],headers=H,timeout=30).json()
print(t.get('state'),t.get('error'),json.dumps(t.get('output')))
l=requests.get("https://apis.roblox.com/cloud/v2/"+t['path']+"/logs?view=STRUCTURED",headers=H,timeout=30).json()
for e in l.get('luauExecutionSessionTaskLogs',[]):
    for m in e.get('structuredMessages',[]): print(m['messageType'],m['message'])
