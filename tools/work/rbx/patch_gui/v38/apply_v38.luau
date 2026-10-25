-- apply_v38.luau (Tab, Oct 10 2026): Roll v38 (centring, teasing filler, odds toggle, 3.0/2.0 s reel). TEST = v37.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local rui = game:GetService("StarterGui").RollUI
local v = rui:FindFirstChild("RollView")
assert(v and v.Source == fs.readFile("/home/user/tab/work/rbx/patch_gui/v37/RollView.lua"), "RollView changed")
assert(not rui:FindFirstChild("RollViewV37"), "already applied")
local old = v:Clone()
old.Name = "RollViewV37"
old.Disabled = true
old.Parent = rui
v.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v38/RollView.lua")
print(v:GetFullName(), #v.Source, "v37 kept disabled:", old.Disabled, "v36:", rui:FindFirstChild("RollViewV36") and rui.RollViewV36.Disabled)
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
