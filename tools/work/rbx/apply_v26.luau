-- apply_v26.luau (Tab, Oct 10 2026): Roll restyle on TEST = v25. RollUI.RollView; Builder kept as BuilderLegacy (disabled).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local g = game:GetService("StarterGui"):FindFirstChild("RollUI")
local legacy = g:FindFirstChild("BuilderLegacy") or g:FindFirstChild("Builder")
assert(legacy, "no Builder")
legacy.Name = "BuilderLegacy"
legacy.Disabled = true
local v = g:FindFirstChild("RollView")
if not v then v = roblox.Instance.new("LocalScript") v.Name = "RollView" v.Parent = g end
v.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v26/RollView.lua")
v.Disabled = false
for _, c in g:GetChildren() do print(c.ClassName, c.Name, c:IsA("LuaSourceContainer") and c.Disabled) end
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
