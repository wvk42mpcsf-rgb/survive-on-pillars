-- apply_v17.luau (Tab, Oct 10 2026): Battle Pass restyle on TEST = v16.
-- Adds ReplicatedStorage.SopUI (+ FX), BattlePassUI.BattlePassView; keeps BuilderV5 as BuilderV5Legacy (disabled).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local P = "/home/user/tab/work/rbx/patch_gui/v17/"
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local RS = game:GetService("ReplicatedStorage")
assert(RS:FindFirstChild("PanelHud"), "PanelHud missing (v15)")
local sop = RS:FindFirstChild("SopUI")
if not sop then sop = roblox.Instance.new("ModuleScript") sop.Name = "SopUI" sop.Parent = RS end
sop.Source = fs.readFile(P .. "SopUI.lua")
local fx = sop:FindFirstChild("FX")
if not fx then fx = roblox.Instance.new("ModuleScript") fx.Name = "FX" fx.Parent = sop end
fx.Source = fs.readFile(P .. "SopUI.FX.lua")
local bp = game:GetService("StarterGui"):FindFirstChild("BattlePassUI")
assert(bp, "no BattlePassUI")
local legacy = bp:FindFirstChild("BuilderV5Legacy") or bp:FindFirstChild("BuilderV5")
assert(legacy, "no BuilderV5")
legacy.Name = "BuilderV5Legacy"
legacy.Disabled = true
local v = bp:FindFirstChild("BattlePassView")
if not v then v = roblox.Instance.new("LocalScript") v.Name = "BattlePassView" v.Parent = bp end
v.Source = fs.readFile(P .. "BattlePassView.lua")
v.Disabled = false
for _, c in bp:GetChildren() do print(c.ClassName, c.Name, c:IsA("LuaSourceContainer") and c.Disabled) end
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
