-- harness_v23_index.luau <dev>
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc",
	attrs = { CurrentKit = "Phoenix", BattlePassXP = 19500, GameTime = 7384, Eliminations = 42, Deaths = 20, Losses = 9, RoundsPlayed = 31, KitUseCount_Phoenix = 12 } })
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
for _, n in { "InventoryUpdate", "RequestInventory", "ClaimIndexMilestone" } do if not RS:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = RS end end
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local g = L.mountGui("IndexGUI")
for _, c in g:GetChildren() do if c:IsA("LocalScript") then c.Parent = nil end end
local view = roblox.Instance.new("LocalScript") view.Name = "IndexView"
view.Source = fs.readFile(P .. "v23/IndexView.lua") view.Parent = g
L.remoteLog = {}
L.runLocalScript(view)
L.advance(0.2)
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "RequestInventory", "asks for the kit list")
local owned = { Kangaroo = true, Flash = true, Tank = true, Swimmer = true, Phantom = true, Phoenix = true }
L.fire(L.key(RS.InventoryUpdate, "ev.OnClientEvent"), "FullKitList", owned)
L.fire(L.key(RS.ClaimIndexMilestone, "ev.OnClientEvent"), "Milestones", {})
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
L.check(find(g, "Stat_level"):FindFirstChild("StatValue", true).Text == "7", "level 7 (19500 / 3000 + 1, same as the battle pass)")
L.check(find(g, "Stat_kd"):FindFirstChild("StatValue", true).Text == "2.10", "K/D 2.10")
L.check(find(g, "Stat_play"):FindFirstChild("StatValue", true).Text == "2h 3m", "playtime 2h 3m")
L.check(find(g, "EqText").Text == "Phoenix", "equipped Phoenix")
L.check(find(g, "Progress"):FindFirstChild("BarText", true).Text == "6 / 17 Found!", "progress: " .. find(g, "Progress"):FindFirstChild("BarText", true).Text)
L.check(find(g, "B_Phoenix"):FindFirstChild("Sub", true).Text == "Used 12x", "Phoenix used 12x")
L.check(find(g, "B_Seraph"):FindFirstChild("BName", true).Text == "???", "Seraph unknown ???")
L.check(find(g, "Mile1"):FindFirstChild("PillText", true).Text == "Claim 1,000 Coins!", "milestone 1 ready: " .. find(g, "Mile1"):FindFirstChild("PillText", true).Text)
L.check(find(g, "Mile2"):FindFirstChild("PillText", true).Text == "10 Blessings: 10 Rolls", "milestone 2 locked")
for _, n in { "ProfileCard", "Stat_rounds", "Progress", "Mile2", "B_Kangaroo", "B_Swimmer" } do
	local cp, cs = L.absRect(find(g, n))
	L.check(cp.X >= pp.X and cp.X + cs.X <= pp.X + ps.X + 0.5, n .. " inside the panel width")
end
L.writeDump("/tmp/v23_" .. DEV .. ".json", { g })
L.remoteLog = {}
L.fire(L.key(find(g, "Mile2"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
L.check(#L.remoteLog == 0, "locked milestone fires nothing")
L.fire(L.key(find(g, "Mile1"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "ClaimIndexMilestone" and L.remoteLog[1][2] == 1, "claim milestone 1 -> ClaimIndexMilestone(1)")
L.fire(L.key(RS.ClaimIndexMilestone, "ev.OnClientEvent"), "Granted", 1, "1,000 Coins") L.advance(0.1)
L.check(find(g, "Mile1"):FindFirstChild("PillText", true).Text == "Claimed 1,000 Coins!", "granted -> Claimed")
L.fire(L.key(RS.InventoryUpdate, "ev.OnClientEvent"), "KitAdded", "Seraph") L.advance(0.1)
L.check(find(g, "B_Seraph"):FindFirstChild("BName", true).Text == "Seraph", "KitAdded Seraph revealed")
L.fire(L.key(find(g, "Close"), "ev.Activated"))
L.advance(0.6)
L.check(not g.Enabled and hud.Enabled and round.Enabled, "close: HUD + RoundUI back")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
