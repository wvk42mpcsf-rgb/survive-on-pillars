-- harness_v26_roll.luau <dev> [src]
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = { Rolls = 7, EpicPityCounter = 4, MythicPityCounter = 33 } })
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
if not RS:FindFirstChild("ClaimDailyRoll") then local e = roblox.Instance.new("RemoteEvent") e.Name = "ClaimDailyRoll" e.Parent = RS end
if not RS:FindFirstChild("PerformRoll") then local e = roblox.Instance.new("RemoteFunction") e.Name = "PerformRoll" e.Parent = RS end
local invoked = 0
L.invokeHandlers.PerformRoll = function()
	invoked += 1
	L.player:SetAttribute("RollLuck", nil)
	local n = L.player:GetAttribute("Rolls") or 0
	if n <= 0 then return nil end
	L.player:SetAttribute("Rolls", n - 1)
	return { name = "Phoenix", rarity = "LEGENDARY" }
end
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local shop = roblox.Instance.new("ScreenGui") shop.Name = "ShopGui" shop.Enabled = false shop.Parent = L.playerGui
local g = L.mountGui("RollUI")
for _, c in g:GetChildren() do if c:IsA("LocalScript") then c.Parent = nil end end
local view = roblox.Instance.new("LocalScript") view.Name = "RollView"
view.Source = fs.readFile(process.args[2] or (P .. "v36/RollView.lua")) view.Parent = g
L.runLocalScript(view)
L.advance(0.2)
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
local function inside(name)
	local o = find(g, name)
	local p, s = L.absRect(o)
	return p.X >= pp.X - 0.5 and p.Y >= pp.Y - 0.5 and p.X + s.X <= pp.X + ps.X + 0.5 and p.Y + s.Y <= pp.Y + ps.Y + 0.5, p, s
end
local PH = DEV == "phone"
local names = PH and { "LeftBox", "EpicPity", "MythicPity", "OddsPill", "Reel", "SpinPill", "FastPill", "AutoPill", "FreePill", "BuyPill", "ResultName" }
	or { "LeftBox", "EpicPity", "MythicPity", "Odds_COMMON", "Odds_CELESTIAL", "Reel", "SpinPill", "FastPill", "AutoPill", "FreePill", "BuyPill", "ResultDesc" }
for _, n in names do
	L.check((inside(n)), n .. " inside the panel")
end
-- no overlaps in the top row / bottom row
local function rect(n) local p, s = L.absRect(find(g, n)) return p, s end
local function overlap(a, b) local ap, as = rect(a) local bp, bs = rect(b) return ap.X < bp.X + bs.X and bp.X < ap.X + as.X and ap.Y < bp.Y + bs.Y and bp.Y < ap.Y + as.Y end
local ODD = PH and "OddsPill" or "Odds_COMMON"
local ODD2 = PH and "OddsPill" or "Odds_LEGENDARY"
L.check(not overlap("LeftBox", "EpicPity") and not overlap("EpicPity", ODD) and not overlap("MythicPity", ODD2) and not overlap("EpicPity", "MythicPity"), "top row: no overlaps")
L.check(not overlap("ResultName", "SpinPill") and not overlap("ResultName", "Reel"), "result line clear of reel + pills")
-- smallest on-screen text (pt) among visible labels in the panel
local minPt, minName = 999, ""
for _, d in main.Pop.Panel:GetDescendants() do
	if d:IsA("TextLabel") and d.Text ~= "" and not d.Name:find("Drop$") then
		local vis = true
		local q = d
		while q and q ~= g do if q:IsA("GuiObject") and not q.Visible then vis = false break end q = q.Parent end
		if vis then
			local _, _, k = L.absRect(d)
			local pt = d.TextSize * k
			if pt < minPt then minPt, minName = pt, d.Name .. ":" .. d.Text end
		end
	end
end
print(string.format("MINTEXT %s %.1f pt (%s)", DEV, minPt, minName))
L.check(minPt >= 10.9, string.format("every text >= 11 pt (min %.1f, %s)", minPt, minName))
L.check(not overlap("AutoPill", "SpinPill") and not overlap("SpinPill", "FreePill") and not overlap("FreePill", "BuyPill") and not overlap("FastPill", "AutoPill"), "button row: no overlaps")
L.check(not overlap("Reel", "SpinPill") and not overlap("Reel", ODD2) and not overlap("Reel", "MythicPity"), "reel clear of rows")
L.check(find(g, "LeftNum").Text == (PH and "7 Rolls" or "7"), "rolls left = 7: " .. find(g, "LeftNum").Text)
L.check(find(find(g, "EpicPity"), "BarText").Text == "Epic  4/15" and find(find(g, "MythicPity"), "BarText").Text == "Mythic  33/80", "pity bars")
L.check(find(find(g, "FastPill"), "LockBadge").Visible and find(find(g, "AutoPill"), "LockBadge").Visible, "locks shown without passes")
L.writeDump("/tmp/v26_" .. DEV .. ".json", { g })
-- odds chip -> toast lists the blessings
if PH then
	L.fire(L.key(find(find(g, "OddsPill"), "Button"), "ev.Activated")) L.advance(0.1)
	L.check(find(g, "Msg").Text:find("Celestial 0.5%%") ~= nil, "odds pill toast: " .. find(g, "Msg").Text)
else
	L.fire(L.key(find(find(g, "Odds_COMMON"), "OddsButton"), "ev.Activated")) L.advance(0.1)
	L.check(find(g, "Msg").Text:find("Kangaroo") ~= nil, "odds chip toast: " .. find(g, "Msg").Text)
end
-- fast roll without the pass -> pass prompt, no roll
L.prompts = {}
L.fire(L.key(find(find(g, "FastPill"), "Button"), "ev.Activated")) L.advance(0.1)
L.check(invoked == 0 and #L.prompts == 1 and L.prompts[1][1] == "pass", "Fast Roll w/o pass -> pass prompt only")
-- v36: a waiting luck potion shows on the result line
L.player:SetAttribute("RollLuck", "MYTHICAL") L.advance(0.1)
L.check(find(g, "ResultName").Text == "Luck: Mythical+ next roll!", "v36 luck shown: " .. find(g, "ResultName").Text)
-- normal roll
L.fire(L.key(find(find(g, "SpinPill"), "Button"), "ev.Activated")) L.advance(0.2)
L.check(invoked == 1 and find(find(g, "SpinPill"), "PillText").Text == "Rolling...", "Roll! -> PerformRoll, pill says Rolling...")
L.advance(5)
L.check(find(g, "ResultName").Text == "Phoenix!  ·  Legendary", "result: " .. find(g, "ResultName").Text)
L.check(L.player:GetAttribute("RollLuck") == nil, "v36: server cleared the luck during the roll, result not overwritten")
L.check(find(g, "LeftNum").Text == (PH and "6 Rolls" or "6"), "rolls left 6 after roll")
L.check(find(find(g, "SpinPill"), "PillText").Text == "Roll!", "pill back to Roll!")
-- the winning tile sits under the marker
local mp, ms = rect("Marker")
local mx = mp.X + ms.X / 2
local hit
for _, t in find(g, "Strip"):GetChildren() do
	local tp2, ts = L.absRect(t)
	if mx >= tp2.X and mx <= tp2.X + ts.X then hit = t end
end
L.check(hit and hit:FindFirstChild("TileName").Text == "Phoenix", "Phoenix tile under the marker")
L.writeDump("/tmp/v26_" .. DEV .. "_rolled.json", { g })
-- auto roll with the pass: stops on EPIC+ (Phoenix = LEGENDARY) after one roll
L.player:SetAttribute("Pass_AutoRoll", true) L.advance(0.1)
L.check(not find(find(g, "AutoPill"), "LockBadge").Visible, "auto lock hidden with the pass")
L.fire(L.key(find(find(g, "AutoPill"), "Button"), "ev.Activated")) L.advance(0.2)
L.check(find(find(g, "AutoPill"), "PillText").Text == "Stop Auto", "auto -> Stop Auto")
L.advance(4)
L.check(invoked == 2 and find(find(g, "AutoPill"), "PillText").Text == "Auto Roll", "auto stopped on Legendary")
-- free roll
L.remoteLog = {}
L.fire(L.key(find(find(g, "FreePill"), "Button"), "ev.Activated")) L.advance(0.3)
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "ClaimDailyRoll", "Free Roll! -> ClaimDailyRoll")
L.player:SetAttribute("DailyRollClaimedDate", os.date("%Y-%m-%d")) L.advance(0.1)
L.check(find(find(g, "FreePill"), "PillText").Text == "Claimed!", "free -> Claimed!")
-- out of rolls -> toast
L.player:SetAttribute("Rolls", 0) L.advance(0.1)
L.fire(L.key(find(find(g, "SpinPill"), "Button"), "ev.Activated")) L.advance(0.5)
L.check(find(g, "Msg").Text:find("Out of rolls") ~= nil, "0 rolls -> toast")
-- buy rolls -> shop opens, roll closes, HUD stays off for the shop handoff only through ShopGui
L.fire(L.key(find(find(g, "BuyPill"), "Button"), "ev.Activated")) L.advance(0.8)
L.check(not g.Enabled and shop.Enabled, "Buy Rolls -> roll closed, shop open")
L.check(hud.Enabled and round.Enabled, "close: HUD + RoundUI back (shop mock has no PanelHud)")
-- reopen + X close
G.Enabled = true L.advance(1)
L.check(not hud.Enabled, "reopen hides HUD")
L.fire(L.key(find(g, "Close"), "ev.Activated")) L.advance(0.6)
L.check(not g.Enabled and hud.Enabled and round.Enabled, "X close: HUD + RoundUI back")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
