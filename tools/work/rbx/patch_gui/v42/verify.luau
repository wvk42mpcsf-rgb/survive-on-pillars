local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local A=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST-pre-v42.rbxl"))
local B=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local ok=true
for _,p in A.Workspace.Arena.ArenaBarrier:GetChildren() do local q=B.Workspace.Arena.ArenaBarrier:FindFirstChild(p.Name)
  for _,k in {"CFrame","Size","CanCollide","Transparency","Anchored","CanQuery","CanTouch"} do if tostring(p[k])~=tostring(q[k]) then ok=false print("DIFF",p.Name,k) end end
  if not q:HasTag("SOP_Barrier") then ok=false print("notag",p.Name) end end
print("physics identical:",ok)
local ls=B.StarterPlayer.StarterPlayerScripts.BarrierProximity print("LS",ls.ClassName,ls:GetAttribute("FullDist"),ls:GetAttribute("FadeDist"),#ls.Source,"old disabled",B.StarterGui.BarrierAlert.Disabled)
local na,nb=#A:GetDescendants(),#B:GetDescendants() print("descendants",na,nb)
