local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
for _,d in game:GetDescendants() do if d.Name:lower():find("lobby") and not d:IsA("LuaSourceContainer") and d.Parent and not d.Parent.Name:lower():find("lobby") then
 local p=d:IsA("BasePart") and d.CFrame.Position or (d:FindFirstChildWhichIsA("BasePart",true) and d:FindFirstChildWhichIsA("BasePart",true).CFrame.Position)
 print(d:GetFullName(),d.ClassName,p) end end
print(game.StarterPlayer.StarterPlayerScripts:GetChildren()[1] and #game.StarterPlayer.StarterPlayerScripts:GetChildren())
for _,c in game.StarterPlayer.StarterPlayerScripts:GetChildren() do print(" SPS",c.Name,c.ClassName) end
