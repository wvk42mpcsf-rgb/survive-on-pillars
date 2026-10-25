-- apply_v28.luau (Tab, Oct 10 2026): RoundUI skin (StarterPlayerScripts.RoundUISkin). TEST = v27.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local sps = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local s = sps:FindFirstChild("RoundUISkin")
if not s then s = roblox.Instance.new("LocalScript") s.Name = "RoundUISkin" s.Parent = sps end
s.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v28/RoundUISkin.lua")
s.Disabled = false
print(s:GetFullName(), #s.Source)
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
