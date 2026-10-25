local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
for _,c in game:GetService("StarterGui"):GetChildren() do print(c.ClassName,c.Name,#c:GetDescendants()) end
