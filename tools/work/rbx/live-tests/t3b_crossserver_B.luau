
local RS=game:GetService("ReplicatedStorage"); local SSS=game:GetService("ServerScriptService")
local Config=require(RS.ShopConfig); local GL=Config.GlobalLuck; local ok0,ot0=GL.MemoryKey,GL.Topic
local map=game:GetService("MemoryStoreService"):GetSortedMap(GL.MemoryMap)
pcall(function() map:RemoveAsync("GlobalLuckEnd_XTEST") end)
GL.MemoryKey, GL.Topic = "GlobalLuckEnd_XTEST", "GlobalLuck_XTEST"
local c=SSS.GlobalLuckService:Clone(); c.Name="GL_X_B"; c.Parent=SSS
local S=require(c)
GL.MemoryKey, GL.Topic = ok0, ot0
print("SERVER B JobId", game.JobId)
task.wait(12)
local before=DateTime.now().UnixTimestampMillis
local e,a=S.extend("tabtest-x-"..before, 3600, nil)
local after=DateTime.now().UnixTimestampMillis
print("SERVER B bought: newEnd", e, "already", a, "write+publish started ms", before, "returned ms", after)
task.wait(15)
pcall(function() map:RemoveAsync("GlobalLuckEnd_XTEST") end)
print("SERVER B cleanup: XTEST key now", map:GetAsync("GlobalLuckEnd_XTEST"), "REAL key", map:GetAsync("GlobalLuckEnd"))
S.endsAt=0; S.refresh()
return {before, after, e}
