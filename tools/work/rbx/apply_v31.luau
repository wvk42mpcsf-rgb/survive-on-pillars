-- apply_v31.luau (Tab, Oct 10 2026): ProcessReceipt guard for save-blocked sessions. TEST = v30.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local lb = game:GetService("ServerScriptService"):FindFirstChild("LeaderboardManager")
assert(lb and lb.Source:find("THE ONLY ProcessReceipt"), "unexpected LeaderboardManager")
lb.Source = fs.readFile("/home/user/tab/work/rbx/patch_save/v31/LeaderboardManager.lua")
print(lb:GetFullName(), #lb.Source)
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
