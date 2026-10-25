local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local ws=game:GetService("Workspace")
for _,d in ws.Arena.ArenaBarrier:GetChildren() do if d:IsA("BasePart") then
 local ok,cg=pcall(function() return d.CollisionGroup end)
 print(d.Name,"cg",ok and cg,"anch",d.Anchored,"canquery",d.CanQuery,"cantouch",d.CanTouch, "class", d.ClassName, "rot", d.CFrame.UpVector)
 for k,v in d:GetAttributes() do print("  attr",k,v) end
 for _,t in d:GetTags() do print("  tag",t) end
end end
local main=ws.LobbyHub.MainPlatform
print("main cg", main.CollisionGroup, main.CFrame, main.Shape)
