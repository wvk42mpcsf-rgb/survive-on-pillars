-- apply_v20.luau (Tab, Oct 10 2026): Settings restyle on TEST = v19. Adds SettingsGUI.SettingsView; SettingsController untouched.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local g = game:GetService("StarterGui"):FindFirstChild("SettingsGUI")
assert(g and g:FindFirstChild("SettingsController") and g:FindFirstChild("Holder"), "SettingsGUI shape changed")
local v = g:FindFirstChild("SettingsView")
if not v then v = roblox.Instance.new("LocalScript") v.Name = "SettingsView" v.Parent = g end
v.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v20/SettingsView.lua")
v.Disabled = false
for _, c in g:GetChildren() do print(c.ClassName, c.Name, c:IsA("LuaSourceContainer") and c.Disabled) end
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
