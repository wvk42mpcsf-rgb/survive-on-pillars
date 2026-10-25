
local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-ORIGINAL-oct9.rbxl"))
fs.writeFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl", roblox.serializePlace(game))
local g2=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
print("roundtrip", #game:GetDescendants(), #g2:GetDescendants())
