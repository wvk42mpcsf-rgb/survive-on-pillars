local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local sg=game:GetService("StarterGui")
print(pcall(function() return sg.ResetPlayerGuiOnSpawn end))
