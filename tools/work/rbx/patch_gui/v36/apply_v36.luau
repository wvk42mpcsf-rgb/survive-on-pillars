-- apply_v36.luau (Tab, Oct 10 2026): Roll panel shows a waiting luck potion. TEST = v35.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local v = game:GetService("StarterGui").RollUI:FindFirstChild("RollView")
assert(v and v.Source == fs.readFile("/home/user/tab/work/rbx/src32/StarterGui.RollUI.RollView.lua"), "RollView changed")
v.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v36/RollView.lua")
print(v:GetFullName(), #v.Source)
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
