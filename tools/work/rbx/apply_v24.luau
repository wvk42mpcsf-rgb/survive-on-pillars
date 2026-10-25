-- apply_v24.luau (Tab, Oct 10 2026) on TEST = v23: BrainrotUI.RewardsView (favorite-for-reward + invite friends) and the
-- Blessings/Index "Found" counters unified on BlessingCatalog (root steer).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local P = "/home/user/tab/work/rbx/patch_gui/v24/"
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local SG = game:GetService("StarterGui")
local b = SG:FindFirstChild("BrainrotUI")
assert(b and b:FindFirstChild("LikeFrame"), "BrainrotUI.LikeFrame missing")
local v = b:FindFirstChild("RewardsView")
if not v then v = roblox.Instance.new("LocalScript") v.Name = "RewardsView" v.Parent = b end
v.Source = fs.readFile(P .. "RewardsView.lua") v.Disabled = false
local bv = SG.BlessingsGUI:FindFirstChild("BlessingsView") assert(bv, "no BlessingsView")
bv.Source = fs.readFile(P .. "BlessingsView.lua")
local iv = SG.IndexGUI:FindFirstChild("IndexView") assert(iv, "no IndexView")
iv.Source = fs.readFile(P .. "IndexView.lua")
for _, c in b:GetChildren() do print(c.ClassName, c.Name) end
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
