-- apply_v41.luau (Tab, Oct 10 2026): /resetdata locked to UserId 681077373 (DataManager only). TEST = v40.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local dm = game:GetService("ServerScriptService").DataManager
assert(dm.Source == fs.readFile("/home/user/tab/work/rbx/patch_gui/v41/DataManager.v40.lua"), "DataManager is not v40")
dm.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v41/DataManager.lua")
fs.writeFile(FILE, roblox.serializePlace(game))
print("written", #dm.Source)
