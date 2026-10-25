-- apply_v33.luau (Tab, Oct 10 2026): luck potions now affect the next roll (KitHandler reads RollLuck). TEST = v32.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local kh = game:GetService("ServerScriptService"):FindFirstChild("KitHandler")
assert(kh and kh:IsA("Script") and kh.Source:find("rollWithPityServer") and not kh.Source:find("RollLuck"), "unexpected KitHandler")
kh.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v33/KitHandler.lua")
print(kh:GetFullName(), #kh.Source)
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
