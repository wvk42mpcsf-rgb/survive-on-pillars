-- harness_v264_bp.luau: copy of harness_v237_bp.luau on the 8 standard devices (v264 panel audit dumps)
-- harness_v233_bp.luau <place.rbxl> <dev> [dumpPrefix]  (Tab, lane A, Oct 14 2026)
-- The REAL v233 BattlePassView (from the built place, with its real SopUI, BattlePassData, SOPIcons, DeviceProfile) in the emulator.
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local PLACE = process.args[1]
local DEV = process.args[2] or "pc"
local DUMP = process.args[3]
local VPS = { se = { 667, 375 }, iphone15 = { 852, 393 }, android = { 800, 360 }, ipad = { 1024, 768 }, ipadpro = { 1366, 1024 }, pc = { 1920, 1080 }, ultrawide = { 2560, 1080 }, console = { 1920, 1080 }, phone = { 844, 390 }, laptop = { 1366, 768 } }
local vp = VPS[DEV]
-- tier 7 + a bit (new curve): reach[7] = 6600+... computed from the place's BattlePassData below
L.setup({ place = PLACE, vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc" and DEV ~= "laptop" and DEV ~= "ultrawide" and DEV ~= "console", mouse = DEV == "pc" or DEV == "laptop" or DEV == "ultrawide" or DEV == "console", attrs = { BattlePassPremium = false, BP_FreeClaimed_1 = true, BP_FreeClaimed_3 = true } })
local RS = L.game:GetService("ReplicatedStorage")
-- BattlePassData from the place, evaluated here for the expected numbers
local bpSrc = RS:FindFirstChild("BattlePassData").Source
local BP = require("@lune/luau").load(bpSrc)()
local XP7 = BP:xpToReach(7) + 400
L.player:SetAttribute("BattlePassXP", XP7)
for _, n in { "BattlePassClaim", "BattlePassPurchase", "BattlePassClaimAll", "BattlePassClaimed", "SelectKit" } do
	if not RS:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = RS end
end
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local bpGui = L.mountGui("BattlePassUI")
local view = bpGui:FindFirstChild("BattlePassView")
L.check(view ~= nil and string.find(view.Source, "BattlePassView v233", 1, true) ~= nil, "v233 BattlePassView in the place")
local legacy = bpGui:FindFirstChild("BuilderV5Legacy")
L.check(legacy == nil or legacy.Disabled, "legacy builder stays disabled")
L.runLocalScript(view)
L.advance(0.3)
local G = L.wrap(bpGui)
G.Enabled = true
L.advance(1.5)
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local function vis(o) if not o then return false end local x = o while x and x ~= bpGui do if x:IsA("GuiObject") and not x.Visible then return false end x = x.Parent end return true end
local function textOf(o) return o and o.Text or "?" end
L.check(not hud.Enabled and not round.Enabled, "open: HUD + RoundUI off (PanelHud)")
local main = bpGui.Main
for i = 1, 120 do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end
local pos0, sc0 = main.Position, main.Fit.Scale
for i = 1, 30 do L.fire("RenderStepped", 1/60) L.advance(1/60) end
L.check(main.Position == pos0 and main.Fit.Scale == sc0, "panel stable over frames")
local pp, ps = L.absRect(main.Pop.Panel)
local cx, cy = pp.X + ps.X / 2, pp.Y + ps.Y / 2
L.check(math.abs(cx - vp[1] / 2) <= 4, string.format("centred horizontally %.1f vs %.1f", cx, vp[1] / 2))
L.check(pp.X >= 0 and pp.X + ps.X <= vp[1] + 0.5, "panel inside the screen left/right")
local tp = L.absRect(main.Pop.TitleIcon)
L.check(tp.Y >= 0, string.format("title icon on screen: %.1f", tp.Y))
L.check(pp.Y + ps.Y <= vp[2] + 0.5, string.format("panel bottom on screen %.1f <= %d", pp.Y + ps.Y, vp[2]))
print(string.format("FIT %s %.3f panel %.0f,%.0f %.0fx%.0f centre %.1f,%.1f", DEV, main.Fit.Scale, pp.X, pp.Y, ps.X, ps.Y, cx, cy))
-- structure
local sp = find(bpGui, "SeraphPanel")
L.check(sp ~= nil and vis(sp), "Seraph panel on the right")
do local a = L.absRect(sp) L.check(a.X > cx, "Seraph panel is right of centre") end
L.check(find(sp, "RibbonText") and find(sp, "RibbonText").Text == "TIER 25", "TIER 25 ribbon")
L.check(find(sp, "SeraphName") and find(sp, "SeraphName").Text == "SERAPH", "SERAPH name")
L.check(find(sp, "CelText") ~= nil, "CELESTIAL chip")
L.check(find(sp, "SeraphView") ~= nil and find(find(sp, "SeraphView"), "Portrait") ~= nil, "Seraph view (portrait fallback without BPPreview)")
-- the 25 tiers: free on odd 1..23 + 25, premium on all 25
local freeOK, premOK = true, true
for t = 1, 25 do
	local f = find(bpGui, "Free" .. t)
	if (t % 2 == 1) ~= (f ~= nil) then freeOK = false print("free slot mismatch", t) end
	if not find(bpGui, "Premium" .. t) then premOK = false end
end
L.check(freeOK and find(bpGui, "Empty2") ~= nil, "free row: cards on 1,3,...,25 only, dotted rings on even tiers")
L.check(premOK, "premium row: 25 cards")
L.check(find(find(bpGui, "Premium25"), "Big") and find(find(bpGui, "Premium25"), "Big").Text == "SERAPH", "Premium 25 card = SERAPH")
L.check(find(find(bpGui, "Free25"), "Small") and string.find(find(find(bpGui, "Free25"), "Small").Text, "MYTHIC", 1, true) ~= nil, "Free 25 card = Mythic Potion")
-- state at tier 7
L.check(textOf(find(bpGui, "TierNum")) == "7", "tier badge shows 7 (" .. textOf(find(bpGui, "TierNum")) .. ")")
local _, into, need = BP:progress(XP7)
local barT = textOf(find(find(bpGui, "SeasonCard"), "BarText"))
L.check(barT == (BP and (string.format("%s / %s XP", tostring(into), tostring(need)))) or (string.find(barT, "/", 1, true) ~= nil and string.find(barT, " XP", 1, true) ~= nil), "XP bar text: " .. barT)
L.check(find(bpGui, "Free1"):FindFirstChild("Check", true).Visible == true, "Free 1 claimed: check stamp")
L.check(find(bpGui, "Free5"):FindFirstChild("ClaimTag", true).Visible == true, "Free 5 claimable: CLAIM! tag")
L.check(find(bpGui, "Free9"):FindFirstChild("Lock", true).Visible == true, "Free 9 locked (tier 7)")
L.check(find(bpGui, "Premium2"):FindFirstChild("PremiumLock", true).Visible == true, "Premium 2: premium lock (no pass)")
L.check(textOf(find(bpGui, "PipNum")) == "2", "CLAIM ALL pip = 2 (" .. textOf(find(bpGui, "PipNum")) .. ")")
L.check(textOf(find(find(bpGui, "SeraphBtn"), "PillText")) == "UNLOCK PREMIUM", "Seraph button: UNLOCK PREMIUM (pass id set)")
-- no emoji / default icons anywhere in the battle pass
local badText, badImg, nImg = 0, 0, 0
for _, d in bpGui:GetDescendants() do
	if d:IsA("TextLabel") or d:IsA("TextButton") then
		local t = d.Text:gsub("\194\183", "")
		for _, c in utf8.codes(t) do if c > 127 then badText += 1 print("non-ascii text", d:GetFullName(), d.Text) break end end
	elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
		nImg += 1
		local im = d.Image
		if string.find(im, "rbxasset://", 1, true) or string.find(im, "rbxthumb", 1, true) then badImg += 1 print("default image", d:GetFullName(), im) end
	end
end
L.check(badText == 0, "no emoji/non-ASCII text (" .. badText .. ")")
L.check(badImg == 0, "no Roblox default images (" .. badImg .. " of " .. nImg .. ")")
if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { bpGui }) end
-- claim Free 5
L.remoteLog = {}
L.fire(L.key(find(bpGui, "Free5"):FindFirstChild("Button"), "ev.Activated"))
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "BattlePassClaim" and L.remoteLog[1][2] == "Free" and L.remoteLog[1][3] == 5, "tap Free 5 -> BattlePassClaim(Free, 5)")
L.player:SetAttribute("BP_FreeClaimed_5", true)
L.fire(L.key(RS.BattlePassClaimed, "ev.OnClientEvent"), { { track = "Free", tier = 5, reward = BP.Free[5], featured = false } })
L.advance(0.5)
L.check(find(bpGui, "Free5"):FindFirstChild("Check", true).Visible == true, "claimed event + flag -> Free 5 shows claimed")
L.check(string.find(textOf(find(bpGui, "Toast"):FindFirstChild("Msg")), "Cash Potion", 1, true) ~= nil, "toast names the reward: " .. textOf(find(bpGui, "Toast"):FindFirstChild("Msg")))
L.check(textOf(find(bpGui, "PipNum")) == "1", "pip -> 1")
-- claim all: one server call, debounced
L.remoteLog = {}
L.fire(L.key(find(bpGui, "ClaimAll"), "ev.Activated"))
L.fire(L.key(find(bpGui, "ClaimAll"), "ev.Activated"))
L.advance(0.3)
local nAll = 0 for _, r in L.remoteLog do if r[1] == "BattlePassClaimAll" then nAll += 1 end end
L.check(nAll == 1 and #L.remoteLog == 1, "CLAIM ALL = exactly one BattlePassClaimAll (" .. #L.remoteLog .. " calls)")
L.player:SetAttribute("BP_FreeClaimed_7", true)
L.fire(L.key(RS.BattlePassClaimed, "ev.OnClientEvent"), { { track = "Free", tier = 7, reward = BP.Free[7], featured = false } })
L.advance(0.5)
L.check(textOf(find(find(bpGui, "ClaimAllCard"), "ClaimText")) == "ALL CLAIMED", "nothing left -> ALL CLAIMED")
-- locked card -> preview popover
L.fire(L.key(find(bpGui, "Free9"):FindFirstChild("Button"), "ev.Activated"))
L.advance(0.2)
local pv = find(bpGui, "Preview")
L.check(pv and pv.Visible and textOf(find(pv, "PillText")) == "REACH TIER 9", "locked card -> preview: REACH TIER 9")
-- premium on: premium cards claimable, Seraph shows the tier progress
L.player:SetAttribute("BattlePassPremium", true) L.advance(1.6)
L.check(find(bpGui, "Premium2"):FindFirstChild("ClaimTag", true).Visible == true, "with the pass: Premium 2 claimable")
L.check(vis(find(bpGui, "SeraphProgress")) and textOf(find(find(bpGui, "SeraphProgress"), "BarText")) == "TIER 7 / 25", "Seraph panel: TIER 7 / 25 progress")
-- max tier: CLAIM SERAPH, claim -> celestial reveal -> EQUIP NOW
L.player:SetAttribute("BattlePassXP", BP:xpToReach(25) + 10) L.advance(0.3)
L.check(textOf(find(find(bpGui, "SeraphBtn"), "PillText")) == "CLAIM SERAPH!", "tier 25: CLAIM SERAPH!")
L.check(string.find(textOf(find(find(bpGui, "SeasonCard"), "BarText")), "MAX", 1, true) ~= nil, "tier 25: MAX TIER bar")
L.remoteLog = {}
L.fire(L.key(find(find(bpGui, "SeraphBtn"), "Button"), "ev.Activated"))
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "BattlePassClaim" and L.remoteLog[1][2] == "Premium" and L.remoteLog[1][3] == 25, "CLAIM SERAPH -> BattlePassClaim(Premium, 25)")
L.player:SetAttribute("BP_PremiumClaimed_25", true)
L.fire(L.key(RS.BattlePassClaimed, "ev.OnClientEvent"), { { track = "Premium", tier = 25, reward = BP.Premium[25], featured = true } })
for i = 1, 150 do L.fire("RenderStepped", 1/60) L.advance(1/60) end
local rv = find(bpGui, "Reveal")
L.check(rv and rv.Visible, "Seraph claim -> celestial reveal shows")
L.check(textOf(find(rv, "RevealTitle")) == "SERAPH UNLOCKED!", "reveal title: " .. textOf(find(rv, "RevealTitle")))
L.remoteLog = {}
L.fire(L.key(find(find(rv, "RevealEquip"), "Button"), "ev.Activated"))
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "SelectKit" and L.remoteLog[1][2] == "Seraph", "EQUIP NOW -> SelectKit(Seraph)")
L.check(not rv.Visible, "reveal closes")
L.advance(0.3)
L.check(textOf(find(find(bpGui, "SeraphBtn"), "PillText")) == "EQUIP SERAPH", "claimed -> EQUIP SERAPH")
-- eye -> preview reveal, no claim
L.fire(L.key(find(bpGui, "Preview", true) and find(find(bpGui, "SeraphPanel"), "Preview"), "ev.Activated"))
L.advance(0.3)
L.check(rv.Visible and textOf(find(rv, "RevealTitle")) == "SERAPH  ·  TIER 25", "eye -> Seraph preview")
L.fire(L.key(find(find(rv, "RevealLater"), "Button"), "ev.Activated"))
L.check(not rv.Visible, "LATER closes")
-- premium off + id 0: never prompts
L.player:SetAttribute("BattlePassPremium", false) L.advance(0.5)
L.remoteLog = {}
L.fire(L.key(find(find(bpGui, "SeraphBtn"), "Button"), "ev.Activated"))
L.check(L.remoteLog[1] ~= nil and L.remoteLog[1][1] == "BattlePassPurchase", "pass id set: UNLOCK PREMIUM fires BattlePassPurchase")
do local m = L.game:GetService("ReplicatedStorage"):FindFirstChild("BattlePassData") L.check(m ~= nil and string.find(m.Source, "PremiumGamePassId = 2036528368", 1, true) ~= nil, "BattlePassData.PremiumGamePassId = 2036528368") end
-- close restores the HUD; reopen clean
L.fire(L.key(find(bpGui, "Close"), "ev.Activated"))
L.advance(0.6)
L.check(not bpGui.Enabled and hud.Enabled and round.Enabled, "close: HUD + RoundUI back")
G.Enabled = true L.advance(1.5)
for i = 1, 30 do L.fire("RenderStepped", 1/60) L.advance(1/60) end
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", string.split(e, "\n")[1]) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
