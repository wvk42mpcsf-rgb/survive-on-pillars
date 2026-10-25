
local RS=game:GetService("ReplicatedStorage"); local SSS=game:GetService("ServerScriptService")
local Config=require(RS.ShopConfig); local GL=Config.GlobalLuck; local ok0,ot0=GL.MemoryKey,GL.Topic
GL.MemoryKey, GL.Topic, GL.PollSeconds = "GlobalLuckEnd_XTEST", "GlobalLuck_XTEST", 600  -- long poll so only the broadcast can deliver it fast
local c=SSS.GlobalLuckService:Clone(); c.Name="GL_X_A"; c.Parent=SSS
local S=require(c)
S.start()
GL.MemoryKey, GL.Topic, GL.PollSeconds = ok0, ot0, 30
print("SERVER A JobId", game.JobId, "started test copy; endsAt", S.endsAt, "at ms", DateTime.now().UnixTimestampMillis)
local t0=os.clock()
local seen=nil
while os.clock()-t0<50 do
  if S.endsAt>0 then seen=DateTime.now().UnixTimestampMillis break end
  task.wait(0.05)
end
print("SERVER A saw endsAt", S.endsAt, "at ms", seen, "GlobalLuck2x attr", workspace:GetAttribute("GlobalLuck2x"), "RS.GlobalLuckEndsAt", RS.GlobalLuckEndsAt.Value)
S.endsAt=0; S.refresh()
return {seen, S.endsAt}
