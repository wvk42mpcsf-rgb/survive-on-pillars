-- apply_v40.luau (Tab, Oct 10 2026): equipping a blessing no longer resets pity (KitHandler only). TEST = v39.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local kh = game:GetService("ServerScriptService").KitHandler
assert(kh.Source == fs.readFile("/home/user/tab/work/rbx/patch_gui/v39/KitHandler.lua"), "KitHandler is not v39")
kh.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v40/KitHandler.lua")
fs.writeFile(FILE, roblox.serializePlace(game))
print("written", #kh.Source)
