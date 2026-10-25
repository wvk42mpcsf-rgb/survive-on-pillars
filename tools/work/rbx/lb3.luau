local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local ws=game:GetService("Workspace")
local near=0
local ymin,ymax=1e9,-1e9
for _,p in ws:GetDescendants() do
  if p:IsA("BasePart") and not p:IsDescendantOf(ws.LeaderboardHub) then
    local q=p.CFrame.Position
    if not p:IsDescendantOf(ws.LobbyHub) then ymin=math.min(ymin,q.Y); ymax=math.max(ymax,q.Y) end
    if q.Y>440 and math.abs(q.X-200)<100 and math.abs(q.Z)<100 then near+=1; if near<30 then print(p:GetFullName(),q,p.Size) end end
  end
end
print("arena y range",ymin,ymax,"near lobby",near)
print(ws.LobbyHub.LobbySpawn.CFrame)
for _,a in ws.Arena:GetChildren() do print(a.ClassName,a.Name, a:IsA("BasePart") and a.CFrame.Position or "") end
for _,s in {"ServerScriptService","StarterPlayer","ReplicatedStorage"} do end
