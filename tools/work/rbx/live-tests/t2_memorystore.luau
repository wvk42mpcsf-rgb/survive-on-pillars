
local RS=game:GetService("ReplicatedStorage")
local SSS=game:GetService("ServerScriptService")
local MSS=game:GetService("MemoryStoreService")
local MS=game:GetService("MessagingService")
local Config=require(RS.ShopConfig)
local GL=Config.GlobalLuck
local origKey, origTopic = GL.MemoryKey, GL.Topic
local TKEY, TTOPIC = "GlobalLuckEnd_TEST", "GlobalLuck_TEST"
local map=MSS:GetSortedMap(GL.MemoryMap)
local function snap(k) local ok,v=pcall(function() return map:GetAsync(k) end); return ok, v end
local okR, realBefore = snap(origKey)
print("REAL key before:", okR, realBefore==nil and "nil" or ("endsAt="..tostring(realBefore.endsAt)))
-- load a fresh copy of the REAL GlobalLuckService code bound to the TEST key/topic
GL.MemoryKey, GL.Topic = TKEY, TTOPIC
local clone=SSS.GlobalLuckService:Clone(); clone.Name="GlobalLuckService_TABTEST"; clone.Parent=SSS
local okL, S = pcall(require, clone)
GL.MemoryKey, GL.Topic = origKey, origTopic   -- restore config immediately
print("loaded test copy", okL, okL and "" or S, "config restored:", GL.MemoryKey, GL.Topic)
pcall(function() map:RemoveAsync(TKEY) end)
-- listen on the test topic to catch the service's own broadcast
local got = {}
local conn = MS:SubscribeAsync(TTOPIC, function(msg) table.insert(got, {data=msg.Data, sent=msg.Sent, at=os.clock()}) end)
task.wait(1)
local t0=DateTime.now().UnixTimestamp
local e1, a1 = S.extend("tabtest-A-"..t0, 3600, nil)
print(string.format("buy #1 (tabtest-A): newEnd=%d already=%s  newEnd-now=%d (expect ~3600)", e1, tostring(a1), e1-t0))
local e2, a2 = S.extend("tabtest-B-"..t0, 3600, nil)
print(string.format("buy #2 (tabtest-B): newEnd=%d already=%s  newEnd-now=%d (expect ~7200)", e2, tostring(a2), e2-t0))
local e3, a3 = S.extend("tabtest-A-"..t0, 3600, nil)
print(string.format("dup  (tabtest-A again): newEnd=%d already=%s  added=%d (expect 0)", e3, tostring(a3), e3-e2))
local okb, back = snap(TKEY)
print("read back TEST key:", okb, back and ("endsAt="..tostring(back.endsAt).." ids="..table.concat(back.ids or {}, ","))) 
print("service state: S.endsAt", S.endsAt, "active", S.active(), "remaining", S.remaining())
print("PASS stacking", (e2-t0)>=7199 and (e2-t0)<=7202, "PASS dup", a3==true and e3==e2, "PASS readback", back and back.endsAt==e2)
task.wait(3)
print("broadcasts received on test topic:", #got)
for i,g in ipairs(got) do print("  msg", i, "endsAt", g.data and g.data.endsAt, "by", g.data and g.data.by) end
-- poll path: a second fresh copy (= a newly started server) picks the running hour up from the store
GL.MemoryKey, GL.Topic = TKEY, TTOPIC
local clone2=SSS.GlobalLuckService:Clone(); clone2.Name="GlobalLuckService_TABTEST2"; clone2.Parent=SSS
local S2=require(clone2)
GL.MemoryKey, GL.Topic = origKey, origTopic
S2.poll()
print("new-server poll: S2.endsAt", S2.endsAt, "matches", S2.endsAt==e2)
-- cleanup
pcall(function() conn:Disconnect() end)
local okd = pcall(function() map:RemoveAsync(TKEY) end)
local oka, after = snap(TKEY)
print("TEST key removed:", okd, "now:", after==nil and "nil" or tostring(after))
S.endsAt=0; S.refresh(); S2.endsAt=0
clone:Destroy(); clone2:Destroy()
local okR2, realAfter = snap(origKey)
print("REAL key after:", okR2, realAfter==nil and "nil" or ("endsAt="..tostring(realAfter.endsAt)))
print("workspace GlobalLuck2x after cleanup:", workspace:GetAttribute("GlobalLuck2x"), "config key:", Config.GlobalLuck.MemoryKey, "topic:", Config.GlobalLuck.Topic)
