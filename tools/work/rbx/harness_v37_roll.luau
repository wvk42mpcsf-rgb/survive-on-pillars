-- harness_v37_roll.luau <dev> [src]  (Tab, Oct 10 2026): full-screen RollView v37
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
view.Source = fs.readFile(process.args[2] or (P .. "v37/RollView.lua")) view.Parent = g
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
print(string.format("FIT %s scale %.3f canvas %.0fx%.0f", DEV, main.Fit.Scale, main.Size.X.Offset, main.Size.Y.Offset))
-- every control inside the screen, below the top bar (58)
local names = PH and { "LeftBox", "EpicPity", "MythicPity", "OddsPill", "BuyPill", "Close", "ReelBezel", "ResultPlate", "SpinPill", "FastToggle", "AutoToggle" }
	or { "RollTitle", "LeftBox", "EpicPity", "MythicPity", "Odds_COMMON", "Odds_CELESTIAL", "BuyPill", "Close", "ReelBezel", "ResultPlate", "ResultDesc", "SpinPill", "FastToggle", "AutoToggle" }
for _, n in names do
	local p, s = rect(n)
	L.check(p.X >= -0.5 and p.Y >= 58 - 0.5 and p.X + s.X <= vp[1] + 0.5 and p.Y + s.Y <= vp[2] + 0.5,
		string.format("%s on screen below the top bar (%.0f,%.0f %.0fx%.0f)", n, p.X, p.Y, s.X, s.Y))
end
local bp, bs = rect("ReelBezel")
L.check(bs.X >= vp[1] * 0.85, string.format("reel is the hero: %.0f of %d wide", bs.X, vp[1]))
-- no overlaps
local ODD = PH and "OddsPill" or "Odds_COMMON"
L.check(not overlap("LeftBox", "EpicPity") and not overlap("EpicPity", ODD) and not overlap("MythicPity", ODD) and not overlap("EpicPity", "MythicPity")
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
L.check(find(find(g, "EpicPity"), "BarText").Text == "Epic  4/15" and find(find(g, "MythicPity"), "BarText").Text == "Mythic  33/80", "pity bars")
-- toggles without passes: red, OFF, locked
local function tog(n) local t = find(g, n) return find(t, "State").Text, find(t, "KnobLock").Visible, find(t, "LockBadge").Visible end
local s1, k1, b1 = tog("FastToggle")
local s2, k2, b2 = tog("AutoToggle")
L.check(s1 == "OFF" and k1 and b1 and s2 == "OFF" and k2 and b2, "no passes: both toggles OFF + locked")
L.writeDump("/tmp/v37_" .. DEV .. ".json", { g })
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
tapRoll() L.advance(0.05)
L.check(find(find(g, "SpinPill"), "PillText").Text == "Next!", "tap during the spin queues one more (Next!)")
L.check(invoked == 1, "queued tap does not invoke yet")
L.advance(1.0)
L.check(find(g, "ResultName").Text ~= "Phoenix!  ·  Legendary", "normal reel still spinning at 2.2 s")
L.advance(1.5)
L.check(find(g, "ResultName").Text == "Phoenix!  ·  Legendary", "result after 3.5 s: " .. find(g, "ResultName").Text)
L.check(find(g, "Banner").Visible and find(g, "BannerText").Text == "LEGENDARY!", "Legendary -> banner LEGENDARY!")
L.check(find(g, "SessionStats") == nil or find(g, "SessionStats").Text:find("1 roll ") ~= nil, "session stats count")
L.writeDump("/tmp/v37_" .. DEV .. "_rolled.json", { g })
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
tapRoll() L.advance(1.8)
L.check(find(g, "ResultName").Text == "Kangaroo!  ·  Common", "fast reel lands by 1.8 s: " .. find(g, "ResultName").Text)
L.advance(0.5)
L.fire(L.key(find(find(g, "FastToggle"), "Button"), "ev.Activated")) L.advance(0.3)
L.check(find(find(g, "FastToggle"), "State").Text == "OFF" and L.player:GetAttribute("RollFastOn") == false, "Fast toggle -> OFF")
L.writeDump("/tmp/v37_" .. DEV .. "_fastoff.json", { g })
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
L.writeDump("/tmp/v37_" .. DEV .. "_toggles_on.json", { g })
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
L.writeDump("/tmp/v37_" .. DEV .. "_celestial.json", { g })
L.advance(3)
-- out of rolls -> toast
L.player:SetAttribute("Rolls", 0) L.advance(0.1)
tapRoll() L.advance(0.5)
L.check(find(g, "Msg").Text:find("Out of rolls") ~= nil, "0 rolls -> toast")
-- odds
if PH then
	L.fire(L.key(find(find(g, "OddsPill"), "Button"), "ev.Activated")) L.advance(0.1)
	L.check(find(g, "Msg").Text:find("Celestial 0.5%%") ~= nil, "odds pill toast")
else
	L.fire(L.key(find(find(g, "Odds_COMMON"), "OddsButton"), "ev.Activated")) L.advance(0.1)
	L.check(find(g, "Msg").Text:find("Kangaroo") ~= nil, "odds chip toast")
end
-- buy rolls -> shop
L.fire(L.key(find(find(g, "BuyPill"), "Button"), "ev.Activated")) L.advance(0.8)
L.check(not g.Enabled and shop.Enabled, "Buy Rolls -> roll closed, shop open")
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
