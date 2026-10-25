-- apply_v35.luau (Tab, Oct 10 2026): one luck potion at a time (PotionManager refuses a 2nd; ItemsView says why). TEST = v34.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local P = "/home/user/tab/work/rbx/patch_gui/"
local game = roblox.deserializePlace(fs.readFile(FILE))
local pm = game:GetService("ServerScriptService"):FindFirstChild("PotionManager")
assert(pm and pm.Source == fs.readFile("/home/user/tab/work/rbx/src32/ServerScriptService.PotionManager.lua"), "PotionManager changed")
pm.Source = fs.readFile(P .. "v35/PotionManager.lua")
local iv = game:GetService("StarterGui").InventoryGUI:FindFirstChild("ItemsView")
assert(iv and iv.Source == fs.readFile(P .. "v34/ItemsView.lua"), "ItemsView is not v34")
iv.Source = fs.readFile(P .. "v35/ItemsView.lua")
print(pm:GetFullName(), #pm.Source, iv:GetFullName(), #iv.Source)
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
