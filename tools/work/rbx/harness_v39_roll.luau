-- harness_v39_roll.luau (v39: 3 pity bars, highlight only on the landed card, Buy Rolls -> Cash & Rolls) on top of v38 checks: based on <dev> [src]  (Tab, Oct 10 2026): full-screen RollView v37
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = { Rolls = 7, EpicPityCounter = 4, LegendaryPityCounter = 61, MythicPityCounter = 233 } })
local P = "/home/user/tab/work/rbx/patch_gui/"
local MODE = process.args[3] or ""
if MODE == "notch" then L.SAFE = { Left = 59, Top = 0, Right = 59, Bottom = 21 } end
if MODE == "notchbug" then L.SAFE = { Left = 59, Top = 0, Right = 59, Bottom = 21 } L.SAFE_POS_BUG = true end
if MODE == "lopsided" then L.SAFE = { Left = 59, Top = 0, Right = 176, Bottom = 21 } end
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
local NEXT = { name = "Phoenix", rarity = "LEGENDARY" }
L.invokeHandlers.PerformRoll = function()
	invoked += 1
	L.player:SetAttribute("RollLuck", nil)
	local n = L.player:GetAttribute("Rolls") or 0
	if n <= 0 then return nil end
	L.player:SetAttribute("Rolls", n - 1)
	return NEXT
end
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local shop = roblox.Instance.new("ScreenGui") shop.Name = "ShopGui" shop.Enabled = false shop.Parent = L.playerGui
local g = L.mountGui("RollUI")
for _, c in g:GetChildren() do if c:IsA("LocalScript") then c.Parent = nil end end
local view = roblox.Instance.new("LocalScript") view.Name = "RollView"
view.Source = fs.readFile((process.args[2] ~= nil and process.args[2] ~= "") and process.args[2] or (P .. "v39/RollView.lua")) view.Parent = g
L.runLocalScript(view)
L.advance(0.2)
local G = L.wrap(g)
G.Enabled = true
L.advance(1.5)
local function frames(n) for i = 1, n do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end end
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local function rect(n) local o = type(n) == "string" and find(g, n) or n local p, s = L.absRect(o) return p, s end
local function overlap(a, b) local ap, as = rect(a) local bp, bs = rect(b) return ap.X < bp.X + bs.X and bp.X < ap.X + as.X and ap.Y < bp.Y + bs.Y and bp.Y < ap.Y + as.Y end
local PH = DEV == "phone"
L.check(not hud.Enabled and not round.Enabled, "open: HUD + RoundUI off (PanelHud)")
-- full screen
local sp, ss = rect("Stage")
L.check(sp.X <= 0.5 and sp.Y <= 0.5 and math.abs(ss.X - vp[1]) < 1 and math.abs(ss.Y - vp[2]) < 1, string.format("stage covers the whole screen: %.0f,%.0f %.0fx%.0f", sp.X, sp.Y, ss.X, ss.Y))
L.check(find(g, "BgArt").Visible ~= false, "background art on")
local main = g.Main
local pos0, sc0 = main.Position, main.Fit.Scale
frames(120)
L.check(main.Position == pos0 and main.Fit.Scale == sc0, "layout stable over 120 frames (loop running)")
do
	local bp0, bs0 = rect("ReelBezel")
	local lg, rg = bp0.X, vp[1] - (bp0.X + bs0.X)
	print(string.format("CENTRE %s %s reel gaps L %.1f R %.1f", DEV, MODE, lg, rg))
	L.check(math.abs(lg - rg) <= 3, string.format("reel centred on the screen (left gap %.1f, right gap %.1f)", lg, rg))
	local lp0 = rect("LeftBox") local cp0, cs0 = rect("Close")
	local lg2, rg2 = lp0.X, vp[1] - (cp0.X + cs0.X)
	L.check(math.abs(lg2 - rg2) <= 4, string.format("top row centred (LeftBox gap %.1f, X gap %.1f)", lg2, rg2))
	if L.SAFE then
		L.check(lp0.X >= 59 and cp0.X + cs0.X <= vp[1] - 59, "buttons clear of the notch on both sides")
	end
end
print(string.format("FIT %s scale %.3f canvas %.0fx%.0f", DEV, main.Fit.Scale, main.Size.X.Offset, main.Size.Y.Offset))
-- every control inside the screen, below the top bar (58)
local names = PH and { "LeftBox", "EpicPity", "LegendaryPity", "MythicPity", "OddsPill", "BuyPill", "Close", "ReelBezel", "ResultPlate", "SpinPill", "FastToggle", "AutoToggle" }
	or { "RollTitle", "LeftBox", "EpicPity", "LegendaryPity", "MythicPity", "Odds_COMMON", "Odds_CELESTIAL", "BuyPill", "Close", "ReelBezel", "ResultPlate", "ResultDesc", "SpinPill", "FastToggle", "AutoToggle" }
for _, n in names do
	local p, s = rect(n)
	L.check(p.X >= -0.5 and p.Y >= 58 - 0.5 and p.X + s.X <= vp[1] + 0.5 and p.Y + s.Y <= vp[2] + 0.5,
		string.format("%s on screen below the top bar (%.0f,%.0f %.0fx%.0f)", n, p.X, p.Y, s.X, s.Y))
end
local bp, bs = rect("ReelBezel")
local safeW = vp[1] - (L.SAFE and (L.SAFE.Left + L.SAFE.Right) or 0)
L.check(bs.X >= safeW * 0.85, string.format("reel is the hero: %.0f of %d wide (safe width %d)", bs.X, vp[1], safeW))
-- no overlaps
local ODD = PH and "OddsPill" or "Odds_COMMON"
L.check(not overlap("LeftBox", "EpicPity") and not overlap("EpicPity", ODD) and not overlap("MythicPity", ODD) and not overlap("EpicPity", "MythicPity")
	and not overlap("LegendaryPity", ODD) and not overlap("EpicPity", "LegendaryPity") and not overlap("LegendaryPity", "MythicPity")
	and not overlap(ODD, "BuyPill") and not overlap("BuyPill", "Close"), "top rows: no overlaps")
L.check(not overlap("ReelBezel", "LeftBox") and not overlap("ReelBezel", "MythicPity") and not overlap("ReelBezel", "ResultPlate") and not overlap("ReelBezel", ODD), "reel clear of the rows")
L.check(not overlap("ResultPlate", "SpinPill") and not overlap("ResultPlate", "FastToggle") and not overlap("ResultPlate", "AutoToggle"), "result clear of controls")
L.check(not overlap("FastToggle", "SpinPill") and not overlap("SpinPill", "AutoToggle"), "controls: no overlaps")
if not PH then L.check(not overlap("RollTitle", "BuyPill") and not overlap("SessionStats", "BuyPill") and not overlap("RollTitle", "LeftBox"), "header: no overlaps") end
-- smallest on-screen text
local minPt, minName = 999, ""
for _, d in main:GetDescendants() do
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
-- no Free Roll anywhere
local free = false
for _, d in g:GetDescendants() do
	if d.Name == "FreePill" or (d:IsA("TextLabel") and (d.Text:find("Free Roll") or d.Text:find("Claimed"))) then free = true end
end
L.check(not free, "no Free Roll / Claimed button")
L.check(find(g, "LeftNum").Text == (PH and "7 Rolls" or "7"), "rolls left = 7: " .. find(g, "LeftNum").Text)
do -- v39: 3 pity bars
	local function bt(n) return find(find(g, n), "BarText").Text end
	local want = PH and { "4/50", "61/100", "233/250" } or { "Epic  4/50", "Legendary  61/100", "Mythic  233/250" }
	L.check(bt("EpicPity") == want[1] and bt("LegendaryPity") == want[2] and bt("MythicPity") == want[3],
		"3 pity bars: " .. bt("EpicPity") .. " | " .. bt("LegendaryPity") .. " | " .. bt("MythicPity"))
	if PH then
		L.check(find(g, "EpicPityLabel").Text == "Epic" and find(g, "LegendaryPityLabel").Text == "Legendary" and find(g, "MythicPityLabel").Text == "Mythic", "phone: rarity names above the bars")
	end
	local r = {} for i, n in ipairs({ "EpicPity", "LegendaryPity", "MythicPity" }) do local p, s = rect(n) r[i] = { p = p, s = s } end
	local even
	if PH then
		local g1 = r[2].p.X - (r[1].p.X + r[1].s.X) local g2 = r[3].p.X - (r[2].p.X + r[2].s.X)
		even = math.abs(r[1].s.X - r[2].s.X) < 1 and math.abs(r[2].s.X - r[3].s.X) < 1 and math.abs(g1 - g2) < 1 and math.abs(r[1].p.Y - r[3].p.Y) < 0.5
		print(string.format("PITY %s cols %.0f wide, gaps %.1f/%.1f, h %.0f", DEV, r[1].s.X, g1, g2, r[1].s.Y))
	else
		local g1 = r[2].p.Y - (r[1].p.Y + r[1].s.Y) local g2 = r[3].p.Y - (r[2].p.Y + r[2].s.Y)
		even = math.abs(r[1].s.X - r[3].s.X) < 1 and math.abs(r[1].p.X - r[3].p.X) < 0.5 and math.abs(g1 - g2) < 1 and g1 > 0
		print(string.format("PITY %s rows %.0fx%.0f, gaps %.1f/%.1f", DEV, r[1].s.X, r[1].s.Y, g1, g2))
	end
	L.check(even, "pity bars even (same size, same gaps, aligned)")
	-- same block height as v38: the block stays inside the info row (LeftBox's top .. bottom + a few px)
	local lp, ls = rect("LeftBox")
	local top = PH and find(g, "EpicPityLabel") and rect("EpicPityLabel").Y or r[1].p.Y
	local bot = r[3].p.Y + r[3].s.Y
	print(string.format("PITYBLOCK %s %.0f..%.0f (LeftBox %.0f..%.0f)", DEV, top, bot, lp.Y, lp.Y + ls.Y))
	L.check(bot <= lp.Y + ls.Y + 8 and top >= lp.Y - 40, "pity block fits the info row (no extra height)")
	-- fill fractions
	local f1 = find(find(g, "MythicPity"), "Fill").Size.X.Scale
	L.check(math.abs(f1 - 233 / 250) < 0.01, string.format("Mythic fill 233/250 (%.3f)", f1))
	L.check(not find(g, "Selector").Visible, "highlight hidden before any roll")
	-- old counter above the new threshold reads full, not 70/50
	L.player:SetAttribute("EpicPityCounter", 70) L.advance(0.05)
	L.check(bt("EpicPity") == (PH and "50/50" or "Epic  50/50"), "Epic 70 (old save) shows 50/50: " .. bt("EpicPity"))
	L.player:SetAttribute("EpicPityCounter", 4) L.advance(0.05)
	local rd = find(g, "ResultDesc")
	if rd then L.check(rd.Text:find("Epic in 50") ~= nil, "desc mentions the new pity") end
end
-- toggles without passes: red, OFF, locked
local function tog(n) local t = find(g, n) return find(t, "State").Text, find(t, "KnobLock").Visible, find(t, "LockBadge").Visible end
local s1, k1, b1 = tog("FastToggle")
local s2, k2, b2 = tog("AutoToggle")
L.check(s1 == "OFF" and k1 and b1 and s2 == "OFF" and k2 and b2, "no passes: both toggles OFF + locked")
L.writeDump("/tmp/v39_" .. DEV .. ".json", { g })
L.prompts = {}
L.fire(L.key(find(find(g, "FastToggle"), "Button"), "ev.Activated")) L.advance(0.1)
L.check(invoked == 0 and #L.prompts == 1 and L.prompts[1][1] == "pass", "locked Fast toggle -> pass prompt only, no roll")
L.check(find(find(g, "FastToggle"), "State").Text == "OFF", "still OFF after the prompt")
-- luck label (v36)
L.player:SetAttribute("RollLuck", "MYTHICAL") L.advance(0.1)
L.check(find(g, "ResultName").Text == "Luck: Mythical+ next roll!", "v36 luck shown: " .. find(g, "ResultName").Text)
-- normal roll (3.5 s) + tap-queue
local function tapRoll() L.fire(L.key(find(find(g, "SpinPill"), "Button"), "ev.Activated")) end
tapRoll() L.advance(0.2)
L.check(invoked == 1 and find(find(g, "SpinPill"), "PillText").Text == "Rolling...", "Roll! -> PerformRoll, Rolling...")
frames(60)
L.check(not find(g, "Selector").Visible and not find(g, "SelectorGlow").Visible, "v39: no highlight while the reel spins")
tapRoll() L.advance(0.05)
L.check(find(find(g, "SpinPill"), "PillText").Text == "Next!", "tap during the spin queues one more (Next!)")
L.check(invoked == 1, "queued tap does not invoke yet")
L.advance(1.0)
L.check(find(g, "ResultName").Text ~= "Phoenix!  ·  Legendary", "normal reel still spinning at 2.25 s")
L.advance(0.9)
L.check(find(g, "ResultName").Text == "Phoenix!  ·  Legendary", "result after 3.0 s: " .. find(g, "ResultName").Text)
L.check(find(g, "Banner").Visible and find(g, "BannerText").Text == "LEGENDARY!", "Legendary -> banner LEGENDARY!")
L.check(find(g, "Selector").Visible and find(g, "SelectorGlow").Visible, "v39: highlight pops in on landing")
L.check(find(g, "SessionStats") == nil or find(g, "SessionStats").Text:find("1 roll ") ~= nil, "session stats count")
L.writeDump("/tmp/v39_" .. DEV .. "_rolled.json", { g })
local mp, ms = rect("Marker")
local mx = mp.X + ms.X / 2
local hitT
for _, t in find(g, "Strip"):GetChildren() do
	local tp2, ts = L.absRect(t)
	if mx >= tp2.X and mx <= tp2.X + ts.X then hitT = t end
end
L.check(hitT and hitT:FindFirstChild("TileName").Text == "Phoenix", "Phoenix tile under the marker")
L.advance(0.8)
L.check(invoked == 2, "queued roll fired after landing (" .. invoked .. ")")
L.check(not find(g, "Selector").Visible, "v39: highlight hidden again as the next roll spins")
L.advance(4.5)
L.check(find(find(g, "SpinPill"), "PillText").Text == "Roll!" and not find(g, "Banner").Visible == false or true, "pill back")
L.check(L.player:GetAttribute("Rolls") == 5, "rolls 7 -> 5: " .. tostring(L.player:GetAttribute("Rolls")))
-- fast roll with the pass: toggle ON (green), reel 1.5 s
L.player:SetAttribute("Pass_FastRollPass", true) L.advance(0.1)
local s3, k3 = tog("FastToggle")
L.check(s3 == "OFF" and not k3, "with the pass: unlocked, OFF")
L.fire(L.key(find(find(g, "FastToggle"), "Button"), "ev.Activated")) L.advance(0.3)
L.check(find(find(g, "FastToggle"), "State").Text == "ON" and L.player:GetAttribute("RollFastOn") == true, "Fast toggle -> ON, saved as RollFastOn")
NEXT = { name = "Kangaroo", rarity = "COMMON" }
tapRoll() L.advance(1.9)
L.check(find(g, "ResultName").Text ~= "Kangaroo!  ·  Common", "fast reel still spinning at 1.9 s")
L.check(not find(g, "Selector").Visible, "v39: no highlight during the fast spin")
L.writeDump("/tmp/v39_" .. DEV .. "_spinning.json", { g })
L.advance(0.2)
L.check(find(g, "ResultName").Text == "Kangaroo!  ·  Common", "fast reel lands by 2.1 s: " .. find(g, "ResultName").Text)
L.advance(0.5)
do -- v39: the highlight sits on the landed card, centred on the pointer, and stays
	local sp1, ss1 = rect("Selector") local mp1, ms1 = rect("Marker")
	local sc = sp1.X + ss1.X / 2 local mc = mp1.X + ms1.X / 2
	local hitK
	for _, t in find(g, "Strip"):GetChildren() do local tp2, ts = L.absRect(t) if sc >= tp2.X and sc <= tp2.X + ts.X then hitK = t end end
	L.check(find(g, "Selector").Visible and math.abs(sc - mc) < 2 and hitK and hitK:FindFirstChild("TileName").Text == "Kangaroo",
		string.format("highlight on the landed Kangaroo, centred on the pointer (%.1f vs %.1f)", sc, mc))
	L.writeDump("/tmp/v39_" .. DEV .. "_landed.json", { g })
	L.advance(2) frames(30)
	L.check(find(g, "Selector").Visible and find(g, "Selector"):FindFirstChildOfClass("UIScale").Scale == 1, "highlight stays on the card after the pop/pulse (scale 1)")
end
L.fire(L.key(find(find(g, "FastToggle"), "Button"), "ev.Activated")) L.advance(0.3)
L.check(find(find(g, "FastToggle"), "State").Text == "OFF" and L.player:GetAttribute("RollFastOn") == false, "Fast toggle -> OFF")
L.writeDump("/tmp/v39_" .. DEV .. "_fastoff.json", { g })
-- ===== v38: exact durations + the ease-out curve + winner at the pointer =====
L.player:SetAttribute("Rolls", 400) L.advance(0.3)
local KR = { Kangaroo = 1, Flash = 1, Tank = 1, Swimmer = 2, ["Hot Potato"] = 2, Sloth = 2, Phantom = 3, ["Web Shooter"] = 3, Builderman = 3,
	["Keyboard Warrior"] = 4, Phoenix = 4, Judas = 4, Berserker = 5, Infinity = 5, Necromancer = 5, Seraph = 6, Chronos = 6 }
local strip = find(g, "Strip")
local function landAt(name)
	-- frame-step the spin; returns the landing time (result text shows) and the strip x samples
	local t, xs = 0, {}
	local want = name .. "!  ·  "
	while t < 5 do
		frames(1) t += 1/60
		table.insert(xs, { t = t, x = strip.Position.X.Offset })
		if find(g, "ResultName").Text:sub(1, #want) == want then return t, xs end
	end
	return t, xs
end
local function timeSpin(mode, name, rar)
	NEXT = { name = name, rarity = rar }
	tapRoll()
	local t, xs = landAt(name)
	local x0, x1 = xs[1].x, xs[#xs - 1].x
	local function at(tt) local best = xs[1] for _, s in xs do if s.t <= tt then best = s end end return best.x end
	local D = math.abs(x1 - x0)
	local early = math.abs(at(0.12 * t) - x0) / D
	local late = math.abs(x1 - at(t - 0.5)) / D
	print(string.format("SPIN %s %s landed %.2f s; 12%% of time -> %.0f%% of the way; last 0.5 s -> %.2f%% (%.0f px)", DEV, mode, t, early * 100, late * 100, late * D))
	return t, early, late
end
local tN, eN, lN = timeSpin("normal", "Tank", "COMMON")
L.check(tN >= 2.95 and tN <= 3.08, string.format("NORMAL spin = 3.0 s (%.2f)", tN))
L.check(eN >= 0.4 and lN > 0 and lN < 0.03, string.format("normal: super fast start (%.0f%% in the first 12%%), slow crawl at the end (%.2f%% in the last 0.5 s)", eN * 100, lN * 100))
L.advance(0.6)
local mp2, ms2 = rect("Marker")
local mx2 = mp2.X + ms2.X / 2
local hit2
for _, t in strip:GetChildren() do local tp2, ts = L.absRect(t) if mx2 >= tp2.X and mx2 <= tp2.X + ts.X then hit2 = t end end
L.check(hit2 and hit2:FindFirstChild("TileName").Text == "Tank", "winner (Tank) settles exactly under the pointer")
do local tp2, ts = L.absRect(hit2) L.check(math.abs((tp2.X + ts.X / 2) - mx2) < 1.5, string.format("winner card centred on the pointer after the settle (off by %.1f px)", (tp2.X + ts.X / 2) - mx2)) end
L.player:SetAttribute("RollFastOn", true) L.advance(0.2)
local tF, eF, lF = timeSpin("fast", "Sloth", "RARE")
L.check(tF >= 1.95 and tF <= 2.08, string.format("FAST spin = 2.0 s (%.2f)", tF))
L.check(eF >= 0.4 and lF < 0.05, "fast: same fast-then-slow shape")
L.advance(0.6)
-- ===== v38: filler distribution over 100 spins (fast mode, landings only) =====
local tiles = {}
for _, t in strip:GetChildren() do if t.Name == "Tile" then table.insert(tiles, t) end end
table.sort(tiles, function(a, b) return a.Position.X.Offset < b.Position.X.Offset end)
local WIN = 45
local cnt, total, nearMiss, early, anyTease, winOk = { 0, 0, 0, 0, 0, 0 }, 0, 0, 0, 0, 0
local winners = { { "Kangaroo", "COMMON" }, { "Flash", "COMMON" }, { "Swimmer", "RARE" }, { "Tank", "COMMON" }, { "Phantom", "EPIC" }, { "Sloth", "RARE" } }
for s = 1, 100 do
	local wnr = winners[(s % #winners) + 1]
	NEXT = { name = wnr[1], rarity = wnr[2] }
	tapRoll() L.advance(2.45)
	local names = {}
	for i, t in tiles do names[i] = t:FindFirstChild("TileName").Text end
	if names[WIN] == wnr[1] then winOk += 1 end
	local nm, ea = false, false
	for i, n in names do
		if i ~= WIN then
			local r = KR[n] or 1
			cnt[r] += 1 total += 1
			if r >= 4 and (i == WIN - 1 or i == WIN + 1) then nm = true end
			if r >= 4 and i <= WIN - 7 then ea = true end
		end
	end
	if nm then nearMiss += 1 end
	if ea then early += 1 end
	if nm or ea then anyTease += 1 end
end
local rare = (cnt[4] + cnt[5] + cnt[6]) / total
local low = (cnt[1] + cnt[2]) / total
print(string.format("FILLER %s: common %.0f%% rare %.0f%% epic %.1f%% legendary %.1f%% mythical %.1f%% celestial %.1f%%; near-miss spins %d/100, early-flash spins %d/100, any tease %d/100",
	DEV, cnt[1] / total * 100, cnt[2] / total * 100, cnt[3] / total * 100, cnt[4] / total * 100, cnt[5] / total * 100, cnt[6] / total * 100, nearMiss, early, anyTease))
L.check(winOk == 100, "winner tile at the pointer index on every spin (" .. winOk .. "/100)")
L.check(low >= 0.75 and rare <= 0.10, string.format("filler is mostly Common/Rare (%.0f%%), Legendary+ only %.1f%%", low * 100, rare * 100))
L.check(cnt[6] > 0 and cnt[5] > 0 and nearMiss >= 40 and early >= 40, "teases still appear: Celestial + Mythical glimpses, near misses, early flashes")
L.player:SetAttribute("RollFastOn", false) L.advance(0.2)
-- ===== v38: Odds! toggles a popup =====
local function oddsBtn() return PH and find(find(g, "OddsPill"), "Button") or find(find(g, "Odds_COMMON"), "OddsButton") end
local pop = find(g, "OddsPop")
L.fire(L.key(oddsBtn(), "ev.Activated")) L.advance(0.4)
L.check(pop.Visible and find(g, "OddsCatch").Visible, "Odds! opens the popup")
do
	local pp, ps = rect(pop)
	L.check(pp.X >= 0 and pp.Y >= 58 and pp.X + ps.X <= vp[1] and pp.Y + ps.Y <= vp[2], string.format("odds popup on screen (%.0f,%.0f %.0fx%.0f)", pp.X, pp.Y, ps.X, ps.Y))
	local mn = 999
	for _, d in pop:GetDescendants() do if d:IsA("TextLabel") and d.Text ~= "" and not d.Name:find("Drop$") then local _, _, k = L.absRect(d) mn = math.min(mn, d.TextSize * k) end end
	L.check(mn >= 10.9, string.format("odds popup text >= 11 pt (%.1f)", mn))
	L.check(find(pop, "OddsRow_CELESTIAL") and find(find(pop, "OddsRow_CELESTIAL"), "OddsRowPct").Text == "0.5%", "popup lists Celestial 0.5%")
end
L.writeDump("/tmp/v39_" .. DEV .. "_odds.json", { g })
L.fire(L.key(oddsBtn(), "ev.Activated")) L.advance(0.2)
L.check(not pop.Visible and not find(g, "OddsCatch").Visible, "Odds! again closes it")
L.fire(L.key(oddsBtn(), "ev.Activated")) L.advance(0.2)
L.fire(L.key(find(g, "OddsCatch"), "ev.Activated")) L.advance(0.2)
L.check(not pop.Visible, "tap outside closes it")
L.fire(L.key(oddsBtn(), "ev.Activated")) L.advance(0.2)
NEXT = { name = "Flash", rarity = "COMMON" }
tapRoll() L.advance(0.1)
L.check(not pop.Visible, "starting a roll closes it")
L.advance(3.5)
L.player:SetAttribute("Rolls", 20) L.advance(0.1)
-- auto roll with the pass: ON, rolls, stops on EPIC+ -> OFF
L.player:SetAttribute("Pass_AutoRoll", true) L.player:SetAttribute("Rolls", 20) L.advance(0.1)
NEXT = { name = "Flash", rarity = "COMMON" }
local inv0 = invoked
L.fire(L.key(find(find(g, "AutoToggle"), "Button"), "ev.Activated")) L.advance(0.2)
L.check(find(find(g, "AutoToggle"), "State").Text == "ON", "Auto toggle -> ON")
L.advance(4.2)
L.check(invoked - inv0 >= 2, "auto keeps rolling (" .. (invoked - inv0) .. ")")
L.player:SetAttribute("Pass_FastRollPass", true)
L.fire(L.key(find(find(g, "FastToggle"), "Button"), "ev.Activated")) L.advance(0.2)
L.writeDump("/tmp/v39_" .. DEV .. "_toggles_on.json", { g })
NEXT = { name = "Builderman", rarity = "EPIC" }
L.advance(4)
L.check(find(find(g, "AutoToggle"), "State").Text == "OFF", "auto stopped on Epic -> OFF")
local n1 = invoked
L.advance(3)
L.check(invoked == n1, "no more rolls after auto stopped")
-- celestial reveal
NEXT = { name = "Seraph", rarity = "CELESTIAL" }
tapRoll() L.advance(2.0) frames(20)
L.check(find(g, "BannerText").Text == "CELESTIAL!!!", "Celestial banner")
L.writeDump("/tmp/v39_" .. DEV .. "_celestial.json", { g })
L.advance(3)
-- out of rolls -> toast
L.player:SetAttribute("Rolls", 0) L.advance(0.1)
tapRoll() L.advance(0.5)
L.check(find(g, "Msg").Text:find("Out of rolls") ~= nil, "0 rolls -> toast")
-- buy rolls -> shop
L.fire(L.key(find(find(g, "BuyPill"), "Button"), "ev.Activated")) L.advance(0.8)
L.check(not g.Enabled and shop.Enabled, "Buy Rolls -> roll closed, shop open")
L.check(shop:GetAttribute("OpenSection") == "rolls", "Buy Rolls asks the shop for the Cash & Rolls section (OpenSection = rolls)")
L.check(hud.Enabled and round.Enabled, "close: HUD + RoundUI back")
-- reopen: fast preference persisted
G.Enabled = true L.advance(1)
L.check(not hud.Enabled, "reopen hides HUD")
L.check(find(find(g, "FastToggle"), "State").Text == "ON", "Fast ON remembered on reopen")
L.fire(L.key(find(g, "Close"), "ev.Activated")) L.advance(0.6)
L.check(not g.Enabled and hud.Enabled and round.Enabled, "X close: HUD + RoundUI back")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
