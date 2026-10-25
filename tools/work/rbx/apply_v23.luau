-- apply_v23.luau (Tab, Oct 10 2026): Index restyle on TEST = v22 + console B closes DailyRewardsGUI (DeviceLayout lists).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local g = game:GetService("StarterGui"):FindFirstChild("IndexGUI")
local legacy = g:FindFirstChild("IndexBuilderLegacy") or g:FindFirstChild("IndexBuilder")
assert(legacy, "no IndexBuilder")
legacy.Name = "IndexBuilderLegacy"
legacy.Disabled = true
local v = g:FindFirstChild("IndexView")
if not v then v = roblox.Instance.new("LocalScript") v.Name = "IndexView" v.Parent = g end
v.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v23/IndexView.lua")
v.Disabled = false
for _, c in g:GetChildren() do print(c.ClassName, c.Name, c:IsA("LuaSourceContainer") and c.Disabled) end
-- DeviceLayout: add the v22 DailyRewardsGUI to the console menu lists (B closes it via its DP_CloseHook, selection lands inside)
local dl = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("DeviceLayout")
local src = dl.Source
local n1, n2
src, n1 = string.gsub(src, 'local menuNames = {"ShopGui", ', 'local menuNames = {"DailyRewardsGUI", "ShopGui", ', 1)
src, n2 = string.gsub(src, 'local closable = {"RollUI", ', 'local closable = {"DailyRewardsGUI", "RollUI", ', 1)
assert(n1 == 1 and n2 == 1, "DeviceLayout lists not found")
dl.Source = src
print("DeviceLayout lists patched")
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
