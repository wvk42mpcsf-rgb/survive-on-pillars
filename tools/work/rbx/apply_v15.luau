-- apply_v15.luau (Tab, Oct 10 2026): shop v15 (PanelHud: all other GUI off, one stable fit below the top bar) on TEST = v14.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local P = "/home/user/tab/work/rbx/patch_gui/v15/"
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local RS = game:GetService("ReplicatedStorage"); local SG = game:GetService("StarterGui")
local function set(inst, file) assert(inst, file) inst.Source = fs.readFile(P .. file) print("set", inst:GetFullName()) end
local ph = RS:FindFirstChild("PanelHud")
if not ph then ph = roblox.Instance.new("ModuleScript") ph.Name = "PanelHud" ph.Parent = RS end
set(ph, "PanelHud.lua")
set(RS:FindFirstChild("ShopConfig"), "ShopConfig.lua")
set(SG:FindFirstChild("ShopGui"):FindFirstChild("ShopView"), "ShopView.lua")
set(SG:FindFirstChild("HUD"):FindFirstChild("LobbyHUDVisibility"), "LobbyHUDVisibility.lua")
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
