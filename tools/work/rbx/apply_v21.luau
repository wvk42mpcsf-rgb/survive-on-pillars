-- apply_v21.luau (Tab, Oct 10 2026): Items fix on TEST = v20 (+ Legendary Potion, attribute counts). InventoryGUI.ItemsView; InventoryUISetup kept as InventoryUISetupLegacy (disabled).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local g = game:GetService("StarterGui"):FindFirstChild("InventoryGUI")
local legacy = g:FindFirstChild("InventoryUISetupLegacy") or g:FindFirstChild("InventoryUISetup")
assert(legacy, "no InventoryUISetup")
legacy.Name = "InventoryUISetupLegacy"
legacy.Disabled = true
local v = g:FindFirstChild("ItemsView")
if not v then v = roblox.Instance.new("LocalScript") v.Name = "ItemsView" v.Parent = g end
v.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v21/ItemsView.lua")
v.Disabled = false
for _, c in g:GetChildren() do print(c.ClassName, c.Name, c:IsA("LuaSourceContainer") and c.Disabled) end
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
