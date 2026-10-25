-- harness_v19_items.luau <dev> [src]
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = { Potion_MythicLuckPotion = 2 } })
local P = "/home/user/tab/work/rbx/patch_gui/"
local RS = L.game:GetService("ReplicatedStorage")
local function module(parent, name, file)
	local m = parent:FindFirstChild(name) or roblox.Instance.new("ModuleScript")
	m.Name = name m.Source = fs.readFile(file) m.Parent = parent
	return m
end
module(RS, "PanelHud", P .. "v15/PanelHud.lua")
local sop = module(RS, "SopUI", P .. "v17/SopUI.lua")
module(sop, "FX", P .. "v17/SopUI.FX.lua")
for _, n in { "PotionUpdate", "UsePotion" } do if not RS:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = RS end end
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local g = L.mountGui("InventoryGUI")
for _, c in g:GetChildren() do if c:IsA("LocalScript") then c.Parent = nil end end
local view = roblox.Instance.new("LocalScript") view.Name = "ItemsView"
view.Source = fs.readFile(process.args[2] or (P .. "v35/ItemsView.lua")) view.Parent = g
L.runLocalScript(view)
L.advance(0.2)
L.fire(L.key(RS.PotionUpdate, "ev.OnClientEvent"), { { id = "CashPotion", count = 2 }, { id = "LuckPotion", count = 3 }, { id = "CelestialPotion", count = 1 } })
local G = L.wrap(g)
G.Enabled = true
L.advance(1.5)
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
L.check(not hud.Enabled and not round.Enabled, "open: HUD + RoundUI off (PanelHud)")
local main = g.Main
local pos0, sc0 = main.Position, main.Fit.Scale
for i = 1, 120 do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end
L.check(main.Position == pos0 and main.Fit.Scale == sc0, "stable over 120 frames")
local pp, ps = L.absRect(main.Pop.Panel)
L.check(math.abs(pp.X + ps.X / 2 - vp[1] / 2) <= 4, "centred horizontally")
local tp = L.absRect(main.Pop.TitleIcon)
L.check(tp.Y >= 58 + 6 - 0.5, string.format("title icon below the top bar: %.1f", tp.Y))
L.check(pp.Y + ps.Y <= vp[2] + 0.5, "panel bottom on screen")
print(string.format("FIT %s %.3f panel %.0f,%.0f %.0fx%.0f", DEV, main.Fit.Scale, pp.X, pp.Y, ps.X, ps.Y))
L.check(find(g, "Potion_MythicLuckPotion"):FindFirstChild("CountText", true).Text == "x2", "count read from the Potion_ attribute before any PotionUpdate")
L.check(find(g, "PotionCount").Text == "8 potions", "count: " .. find(g, "PotionCount").Text)
L.check(find(g, "Potion_LuckPotion"):FindFirstChild("CountText", true).Text == "x3", "Luck x3")
L.check(find(g, "Potion_XPPotion"):FindFirstChild("Dim", true).BackgroundTransparency < 1, "XP (x0) dimmed")
for _, id in { "CashPotion", "CelestialPotion" } do
	local cp, cs = L.absRect(find(g, "Potion_" .. id))
	L.check(cp.X >= pp.X and cp.X + cs.X <= pp.X + ps.X + 0.5 and cp.Y + cs.Y <= pp.Y + ps.Y + 0.5, id .. " card inside the panel")
	local up, us = L.absRect(find(g, "Potion_" .. id):FindFirstChild("Use", true))
	L.check(up.Y + us.Y <= cp.Y + cs.Y + 0.5, id .. " Use! inside its card")
end
L.writeDump("/tmp/v35_" .. DEV .. ".json", { g })
L.remoteLog = {}
L.fire(L.key(find(g, "Potion_LuckPotion"):FindFirstChild("Use", true):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "UsePotion" and L.remoteLog[1][2] == "LuckPotion", "Use! -> UsePotion(LuckPotion)")
L.fire(L.key(RS.PotionUpdate, "ev.OnClientEvent"), { { id = "CashPotion", count = 2 }, { id = "LuckPotion", count = 2 }, { id = "CelestialPotion", count = 1 } }) L.advance(0.1)
L.check(find(g, "Potion_LuckPotion"):FindFirstChild("CountText", true).Text == "x2" and find(g, "Msg").Text == "Luck Potion used!", "server count -> x2 + toast")
L.fire(L.key(RS.PotionUpdate, "ev.OnClientEvent"), "LuckConsumed") L.advance(0.1)
L.check(find(g, "Potion_LegendaryLuckPotion") ~= nil, "Legendary Potion card exists (v21)")
L.player:SetAttribute("Potion_LegendaryLuckPotion", 4) L.advance(0.1)
L.check(find(g, "Potion_LegendaryLuckPotion"):FindFirstChild("CountText", true).Text == "x4", "Potion_ attribute -> Legendary x4")
for _, id in { "CashPotion", "LegendaryLuckPotion", "CelestialPotion" } do
	local cp, cs = L.absRect(find(g, "Potion_" .. id))
	L.check(cp.X >= pp.X and cp.X + cs.X <= pp.X + ps.X + 0.5, id .. " inside the panel width")
end
L.remoteLog = {}
L.fire(L.key(find(g, "Potion_XPPotion"):FindFirstChild("Use", true):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
L.check(#L.remoteLog == 0, "x0 Use! fires nothing")
L.check(find(g, "Msg").Text == "No XP Potions yet!", "v34: XP x0 toast = 'No XP Potions yet!' (got " .. tostring(find(g, "Msg").Text) .. ")")
for _, id in { "CashPotion", "XPPotion", "LuckPotion", "LegendaryLuckPotion", "MythicLuckPotion", "CelestialPotion" } do L.player:SetAttribute("Potion_" .. id, 0) end
L.fire(L.key(RS.PotionUpdate, "ev.OnClientEvent"), { { id = "CashPotion", count = 0 }, { id = "LuckPotion", count = 0 }, { id = "CelestialPotion", count = 0 }, { id = "MythicLuckPotion", count = 0 }, { id = "LegendaryLuckPotion", count = 0 } }) L.advance(0.1)
local function hasText(root, t) for _, x in root:GetDescendants() do if x:IsA("TextLabel") and x.Text == t then return true end end return false end
L.check(hasText(g, "Daily Rewards + Pass!"), "v34: empty header hint = 'Daily Rewards + Pass!'")
L.check(not hasText(g, "Find potions in rounds!"), "v34: no 'in rounds' text anywhere")
for id, want in pairs({ LuckPotion = "Earn Luck Potions in the Battle Pass!", LegendaryLuckPotion = "Earn Legendary Potions from Daily Rewards!", MythicLuckPotion = "Earn Mythic Potions from Daily Rewards!", CelestialPotion = "Celestial Potions come from the Battle Pass!" }) do
	L.remoteLog = {}
	L.fire(L.key(find(g, "Potion_" .. id):FindFirstChild("Use", true):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
	L.check(#L.remoteLog == 0 and find(g, "Msg").Text == want, "v34: " .. id .. " x0 toast = '" .. want .. "' (got " .. tostring(find(g, "Msg").Text) .. ")")
end
L.fire(L.key(find(g, "Close"), "ev.Activated"))
L.advance(0.6)
L.check(not g.Enabled and hud.Enabled and round.Enabled, "close: HUD + RoundUI back")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
-- v35: a luck potion already waiting -> no fire, toast
do
	local g2 = g
	L.player:SetAttribute("Potion_LuckPotion", 3) L.player:SetAttribute("RollLuck", "MYTHICAL") L.advance(0.1)
	L.remoteLog = {}
	L.fire(L.key(find(g2, "Potion_LuckPotion"):FindFirstChild("Use", true):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
	L.check(#L.remoteLog == 0 and find(g2, "Msg").Text == "Your next roll already has a luck potion!", "v35: luck active -> no UsePotion + toast")
	L.player:SetAttribute("RollLuck", nil) L.advance(0.1)
	L.remoteLog = {}
	L.fire(L.key(find(g2, "Potion_LuckPotion"):FindFirstChild("Use", true):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
	L.check(L.remoteLog[1] and L.remoteLog[1][2] == "LuckPotion", "v35: no luck active -> UsePotion(LuckPotion) fires")
end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
