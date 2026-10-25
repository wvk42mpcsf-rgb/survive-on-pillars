local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local ws=game:GetService("Workspace")
for _,d in ws.Arena.ArenaBarrier:GetChildren() do if d:IsA("BasePart") then print(d.Name,d.CFrame.Position,d.Size,"cc",d.CanCollide,"tr",d.Transparency) else print(d.ClassName,d.Name) end end
for _,d in ws.LeaderboardHub:GetDescendants() do if d:IsA("BasePart") then print(d:GetFullName(),d.CFrame.Position,d.Size,"rotY?",d.CFrame.LookVector,"cc",d.CanCollide) end end
