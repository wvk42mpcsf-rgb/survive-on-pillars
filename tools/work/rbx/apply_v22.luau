-- apply_v22.luau (Tab, Oct 10 2026): Daily Rewards restyle on TEST = v21. New StarterGui.DailyRewardsGUI with DailyView;
-- HUD.DailyRewards, its handler and OpenDailyRewards untouched.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local SG = game:GetService("StarterGui")
assert(SG:FindFirstChild("HUD") and SG.HUD:FindFirstChild("DailyRewards"), "HUD.DailyRewards missing")
local g = SG:FindFirstChild("DailyRewardsGUI")
if not g then g = roblox.Instance.new("ScreenGui") g.Name = "DailyRewardsGUI" g.Parent = SG end
g.Enabled = false g.ResetOnSpawn = false g.IgnoreGuiInset = true g.DisplayOrder = 194
local v = g:FindFirstChild("DailyView")
if not v then v = roblox.Instance.new("LocalScript") v.Name = "DailyView" v.Parent = g end
v.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v22/DailyView.lua")
v.Disabled = false
for _, c in g:GetChildren() do print(c.ClassName, c.Name) end
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
