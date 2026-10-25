-- apply_v37.luau (Tab, Oct 10 2026): full-screen Roll. TEST = v36. Old view kept as RollUI.RollViewV36 (disabled).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local rui = game:GetService("StarterGui").RollUI
local v = rui:FindFirstChild("RollView")
assert(v and v.Source == fs.readFile("/home/user/tab/work/rbx/patch_gui/v36/RollView.lua"), "RollView changed")
assert(not rui:FindFirstChild("RollViewV36"), "already applied")
local old = v:Clone()
old.Name = "RollViewV36"
old.Disabled = true
old.Parent = rui
v.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v37/RollView.lua")
local bl = rui:FindFirstChild("BuilderLegacy")
print(v:GetFullName(), #v.Source, "v36 kept disabled:", old.Disabled, "BuilderLegacy disabled:", bl and bl.Disabled)
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
