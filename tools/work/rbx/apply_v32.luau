-- apply_v32.luau (Tab, Oct 10 2026): ability button skin (StarterPlayerScripts.KitAbilitySkin). TEST = v31.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local sps = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local s = sps:FindFirstChild("KitAbilitySkin")
if not s then s = roblox.Instance.new("LocalScript") s.Name = "KitAbilitySkin" s.Parent = sps end
s.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v32/KitAbilitySkin.lua")
s.Disabled = false
print(s:GetFullName(), #s.Source)
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
