local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local dm = game:GetService("ServerScriptService").DataManager
fs.writeFile("/home/user/tab/work/rbx/patch_gui/v41/DataManager.v40.lua", dm.Source)
for _, d in game:GetDescendants() do if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction") or d:IsA("BindableEvent")) and string.find(string.lower(d.Name),"reset",1,true) then print("REMOTE", d:GetFullName()) end end
