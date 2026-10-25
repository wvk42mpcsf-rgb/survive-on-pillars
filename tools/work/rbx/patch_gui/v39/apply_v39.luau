-- apply_v39.luau (Tab, Oct 10 2026): pity 50/100/250 (+ Legendary pity), highlight only on landing, Buy Rolls -> Cash & Rolls. TEST = v38.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local S, P = "/home/user/tab/work/rbx/src39/", "/home/user/tab/work/rbx/patch_gui/v39/"
local game = roblox.deserializePlace(fs.readFile(FILE))
local SG, SSS = game:GetService("StarterGui"), game:GetService("ServerScriptService")
local rui = SG.RollUI
assert(not rui:FindFirstChild("RollViewV38"), "already applied")
local targets = {
	{ SSS.KitHandler, "ServerScriptService.KitHandler.lua", "KitHandler.lua" },
	{ SSS.DataManager, "ServerScriptService.DataManager.lua", "DataManager.lua" },
	{ SG.ShopGui.ShopView, "StarterGui.ShopGui.ShopView.lua", "ShopView.lua" },
	{ SG.HUD.HudSkin, "StarterGui.HUD.HudSkin.lua", "HudSkin.lua" },
	{ rui.RollView, "StarterGui.RollUI.RollView.lua", "RollView.lua" },
}
for _, t in targets do assert(t[1].Source == fs.readFile(S .. t[2]), t[2] .. " changed since the dump") end
local old = rui.RollView:Clone() old.Name = "RollViewV38" old.Disabled = true old.Parent = rui
for _, t in targets do t[1].Source = fs.readFile(P .. t[3]) print(t[1]:GetFullName(), #t[1].Source) end
fs.writeFile(FILE, roblox.serializePlace(game))
print("written; v38 kept disabled:", old.Disabled)
