#!/usr/bin/env python3
"""mcp_call.py — call Roblox Studio MCP tools on this box.
usage: mcp_call.py list | mcp_call.py <tool> '<json args>'   (studio_id auto-filled from list_roblox_studios)
Images from screen_capture are saved to files/game/studio-live/cap-<ts>.png"""
import json,subprocess,sys,time,base64,os
W='/home/user/tab/files/game/studio-live/studio-mcp-wrapper.sh'
p=subprocess.Popen([W],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,start_new_session=True)
i=0
def rpc(m,params=None,notify=False):
    global i
    msg={"jsonrpc":"2.0","method":m}
    if params is not None: msg["params"]=params
    if not notify: i+=1; msg["id"]=i
    p.stdin.write((json.dumps(msg)+"\n").encode()); p.stdin.flush()
    if notify: return None
    while True:
        line=p.stdout.readline()
        if not line: raise SystemExit("proxy closed")
        try: r=json.loads(line)
        except Exception: continue
        if r.get("id")==i: return r
try:
    rpc("initialize",{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"tab","version":"1"}})
    rpc("notifications/initialized",{},notify=True); time.sleep(6)
    if sys.argv[1]=="list":
        for t in rpc("tools/list",{})["result"]["tools"]: print(t["name"])
    else:
        args=json.loads(sys.argv[2]) if len(sys.argv)>2 else {}
        if "studio_id" not in args and sys.argv[1] not in ("list_roblox_studios",):
            st=json.loads(rpc("tools/call",{"name":"list_roblox_studios","arguments":{}})["result"]["content"][0]["text"])["studios"]
            if st: args["studio_id"]=st[0]["id"]
        r=rpc("tools/call",{"name":sys.argv[1],"arguments":args})
        for c in r.get("result",{}).get("content",[]):
            if c["type"]=="image":
                fn=f"/home/user/tab/files/game/studio-live/cap-{int(time.time())}.png"; open(fn,"wb").write(base64.b64decode(c["data"])); print("image:",fn)
            else: print(c.get("text"))
        if "error" in r: print(r["error"])
finally:
    os.killpg(p.pid,9)
