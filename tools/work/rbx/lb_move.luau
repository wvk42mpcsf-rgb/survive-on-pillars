local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local CFrame=roblox.CFrame
local path="/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game=roblox.deserializePlace(fs.readFile(path))
local ws=game:GetService("Workspace")
local plat=ws.LobbyHub.MainPlatform
local top=plat.CFrame.Position.Y+plat.Size.Y/2
-- lowest point of the boards
local low=1e9
for _,p in ws.LeaderboardHub:GetDescendants() do if p:IsA("BasePart") then low=math.min(low,p.CFrame.Position.Y-p.Size.Y/2) end end
local dy=top-low
local c=plat.CFrame.Position
local T=CFrame.new(0,dy,0)*CFrame.new(c.X,0,c.Z)*CFrame.Angles(0,math.pi,0)*CFrame.new(-c.X,0,-c.Z)
local n=0
for _,p in ws.LeaderboardHub:GetDescendants() do if p:IsA("BasePart") then p.CFrame=T*p.CFrame; n+=1 end end
print("moved",n,"dy",dy,"top",top)
for _,m in ws.LeaderboardHub:GetChildren() do local d=m.DisplayBoard; print(m.Name,d.CFrame.Position,d.CFrame.LookVector) end
fs.writeFile(path,roblox.serializePlace(game))
