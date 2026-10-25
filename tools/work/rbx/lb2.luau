local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
for _,f in {"ORIGINAL-oct9","TEST-v5backup"} do
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-"..f..".rbxl"))
local ws=game:GetService("Workspace")
local d=ws.LeaderboardHub.Leaderboard_MostWins.DisplayBoard
local m=ws.LobbyHub.MainPlatform
print(f, d.CFrame.Position, m.CFrame.Position, m.Size, m.Material, m.Transparency)
end
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local ws=game:GetService("Workspace")
local mn,mx=Vector3.new(1e9,1e9,1e9),Vector3.new(-1e9,-1e9,-1e9)
local near={}
for _,p in ws:GetDescendants() do
  if p:IsA("BasePart") and not p:IsDescendantOf(ws.LeaderboardHub) then
    local q=p.CFrame.Position
    mn=Vector3.new(math.min(mn.X,q.X),math.min(mn.Y,q.Y),math.min(mn.Z,q.Z)); mx=Vector3.new(math.max(mx.X,q.X),math.max(mx.Y,q.Y),math.max(mx.Z,q.Z))
    if q.Y>440 and q.Y<540 and math.abs(q.X-200)<90 and math.abs(q.Z)<90 then table.insert(near,p:GetFullName().." "..tostring(q).." "..tostring(p.Size)) end
  end
end
print("bounds",mn,mx)
for i,n in near do if i<40 then print(n) end end
print(#near)
local sp=ws.LobbyHub.LobbySpawn; print(sp.CFrame)
for _,a in ws.Arena:GetChildren() do print(a.ClassName,a.Name) end
