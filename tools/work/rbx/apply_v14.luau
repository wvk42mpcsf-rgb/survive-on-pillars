-- apply_v14.luau (Tab, Oct 10 2026): shop v14 (fit below top bar + banner) on top of TEST = published v13.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local P = "/home/user/tab/work/rbx/patch_shop/v14/"
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local RS = game:GetService("ReplicatedStorage"); local SG = game:GetService("StarterGui")
local function set(inst, file) assert(inst, file) inst.Source = fs.readFile(P .. file) print("set", inst:GetFullName()) end
set(RS:FindFirstChild("ShopConfig"), "ShopConfig.lua")
set(SG:FindFirstChild("ShopGui"):FindFirstChild("ShopView"), "ShopView.lua")
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
