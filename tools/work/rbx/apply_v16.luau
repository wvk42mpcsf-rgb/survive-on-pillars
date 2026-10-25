-- apply_v16.luau (Tab, Oct 10 2026): lobby HUD skin (HUD.HudSkin) on TEST = v15.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local P = "/home/user/tab/work/rbx/patch_gui/v16/"
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local hud = game:GetService("StarterGui"):FindFirstChild("HUD")
local s = hud:FindFirstChild("HudSkin")
if not s then s = roblox.Instance.new("LocalScript") s.Name = "HudSkin" s.Parent = hud end
s.Source = fs.readFile(P .. "HudSkin.lua")
print("set", s:GetFullName())
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
