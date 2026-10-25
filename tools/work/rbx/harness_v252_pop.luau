-- harness_v252_pop.luau <place.rbxl> <dev> [dumpPrefix]  (Tab, lane A, Oct 14 2026)
-- v252 reward pop (StarterPlayerScripts.HudFeel v252) on the BUILT place in lane A's emulator: the real HUD (HudSkin +
-- DeviceLayout lay out the cash box + ROLLS box), then HudFeel. Checks: +cash pop (canonical bill, FredokaOne, ink outline)
-- beside the cash box on its open side, inside the screen, not over the cash box / ROLLS box; +XP pop beside ROLLS; no pop
-- in a round (it waits and pops once back in the lobby); waits while the cash box is hidden (panel); shows on the win
-- screen; Reduced Motion = no rise / no bounce; quick payouts add up in one pop; stale (>40 s) dropped; no script errors.
local process = require("@lune/process"); local roblox = require("@lune/roblox"); local fs = require("@lune/fs")
local L = require("./lib_harness")
local PLACE, DEV, DUMP = process.args[1], process.args[2] or "pc", process.args[3]
local VPS = { se = { 667, 375 }, iphone15 = { 852, 393 }, android = { 800, 360 }, ipad = { 1024, 768 }, ipadpro = { 1366, 1024 },
	pc = { 1920, 1080 }, ultrawide = { 2560, 1080 }, console = { 1920, 1080 }, laptop = { 1366, 768 } }
local vp = VPS[DEV]
local touch = DEV == "se" or DEV == "iphone15" or DEV == "android" or DEV == "ipad" or DEV == "ipadpro"
local ATTRS = { DataLoaded = true, InRound = false, BattlePassXP = 400, Rolls = 3, CurrentKit = "Phantom", ReducedMotion = false }
L.setup({ place = PLACE, vp = roblox.Vector2.new(vp[1], vp[2]), touch = touch, mouse = not touch, attrs = ATTRS })
local RS = L.game:GetService("ReplicatedStorage")
for _, rn in { "ClaimDailyReward", "DailyQuestUpdate", "ClaimDailyQuest", "HudSeen" } do
	if not RS:FindFirstChild(rn) then local re = roblox.Instance.new("RemoteEvent") re.Name = rn re.Parent = RS end
end
local hud = L.mountGui("HUD")
for _, d in hud:GetDescendants() do
	if d:IsA("LocalScript") and not d.Disabled and d.Name ~= "ButtonAnimator" then pcall(L.runLocalScript, d) end
end
local SPS = L.game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local dl = SPS:FindFirstChild("DeviceLayout")
if dl then pcall(L.runLocalScript, dl) end
L.advance(1.5)
local win = roblox.Instance.new("ScreenGui") win.Name = "WinScreenGUI" win.Enabled = false win.Parent = L.playerGui
local feel = SPS:FindFirstChild("HudFeel")
L.check(feel ~= nil and string.find(feel.Source, "HudFeel v252", 1, true) ~= nil, "HudFeel v252 in the built place")
local errs0 = #L.errors
L.runLocalScript(feel)
L.advance(4)
local coins = L.playerFolder:FindFirstChild("leaderstats"):FindFirstChild("Coins")
local function setCash(v) coins.Value = v L.fire(L.key(coins, "ev.Changed"), v) end
local function addCash(d) setCash(coins.Value + d) end
local function addXP(d) L.player:SetAttribute("BattlePassXP", (L.player:GetAttribute("BattlePassXP") or 0) + d) end
local layer = L.playerGui:FindFirstChild("RewardPopGUI")
L.check(layer ~= nil and layer.DisplayOrder > 55 and layer:GetAttribute("PanelHudKeep") == true, "pop layer above the win screen, kept through panels")
local function pops(name) local n = 0 for _, c in layer:GetChildren() do if c.Name == name then n += 1 end end return n end
local function popOf(name) return layer:FindFirstChild(name) end
local cc = hud:FindFirstChild("CurrencyContainer")
local bar = cc:FindFirstChild("CashBar")
local rolls = bar:FindFirstChild("SkinRollsBox")
local bp, bs = L.absRect(bar)
local inset = 0 -- the pop layer copies the HUD's inset settings: same screen space
local cashR = { bp.X, bp.Y + inset, bs.X, bs.Y }
local rp, rs = L.absRect(rolls)
local rollR = { rp.X, rp.Y + inset, rs.X, rs.Y }
print(string.format("cash box %d,%d %dx%d  rolls %d,%d %dx%d", cashR[1], cashR[2], cashR[3], cashR[4], rollR[1], rollR[2], rollR[3], rollR[4]))
local function overlap(a, b) return a[1] < b[1] + b[3] - 1 and b[1] < a[1] + a[3] - 1 and a[2] < b[2] + b[4] - 1 and b[2] < a[2] + a[4] - 1 end
local function rectOf(o) local p, s = L.absRect(o) return { p.X, p.Y, s.X, s.Y } end

-- 1) lobby cash payout
addCash(120)
L.advance(0.3)
local cp = popOf("CashPop")
L.check(cp ~= nil and pops("CashPop") == 1, "lobby +cash: one pop")
if cp then
	local lab, icon = cp:FindFirstChild("Amount"), cp:FindFirstChild("Icon")
	L.check(lab and lab.Text == "+120", "pop reads +120 (" .. tostring(lab and lab.Text) .. ")")
	L.check(icon and icon.Image == "rbxassetid://89949741033281", "canonical green cash bill (ICON-IDS cur_cash)")
	L.check(lab and lab.Font == roblox.Enum.Font.FredokaOne and lab:FindFirstChildOfClass("UIStroke") ~= nil, "FredokaOne + ink outline")
	local r = rectOf(cp)
	print(string.format("cash pop %d,%d %dx%d", r[1], r[2], r[3], r[4]))
	L.check(r[1] >= 0 and r[2] >= 0 and r[1] + r[3] <= vp[1] and r[2] + r[4] <= vp[2], "cash pop inside the screen")
	L.check(not overlap(r, cashR) and not overlap(r, rollR), "cash pop clear of the cash box and the ROLLS box")
	local cy = cashR[2] + cashR[4] / 2
	L.check(math.abs((r[2] + r[4] / 2) - cy) <= cashR[4] * 0.6, "cash pop level with the cash box")
	local right = cashR[1] + cashR[3] / 2 < vp[1] / 2
	L.check(right and r[1] >= cashR[1] + cashR[3] or (not right and r[1] + r[3] <= cashR[1]), "on the open side (" .. (right and "right" or "left") .. ")")
end
-- 2) XP payout beside ROLLS
addXP(250)
L.advance(0.3)
local xp = popOf("XPPop")
L.check(xp ~= nil, "lobby +XP: pop")
if xp then
	local lab, icon = xp:FindFirstChild("Amount"), xp:FindFirstChild("Icon")
	L.check(lab and lab.Text == "+250 XP", "XP pop reads +250 XP (" .. tostring(lab and lab.Text) .. ")")
	L.check(icon and icon.Image == "rbxassetid://89540706322663", "canonical XP icon")
	local r = rectOf(xp)
	print(string.format("xp pop %d,%d %dx%d", r[1], r[2], r[3], r[4]))
	L.check(r[1] >= 0 and r[2] >= 0 and r[1] + r[3] <= vp[1] and r[2] + r[4] <= vp[2], "XP pop inside the screen")
	L.check(not overlap(r, cashR) and not overlap(r, rollR), "XP pop clear of the cash box and the ROLLS box")
	L.check(math.abs((r[2] + r[4] / 2) - (rollR[2] + rollR[4] / 2)) <= rollR[4] * 0.6, "XP pop level with the ROLLS box")
	if cp then L.check(not overlap(r, rectOf(cp)), "XP pop and cash pop don't overlap") end
end
if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { hud, layer }, {}) print("dump", DUMP .. "_" .. DEV .. ".json") end
L.advance(2.5)
L.check(pops("CashPop") == 0 and pops("XPPop") == 0, "pops clean up after ~1.2 s")
-- 3) quick payouts add up
addCash(10) L.advance(0.1) addCash(15) L.advance(0.1)
L.check(pops("CashPop") == 1 and popOf("CashPop"):FindFirstChild("Amount").Text == "+25", "two quick payouts = one +25 pop")
L.advance(2.5)
-- 4) in a round: nothing; back in the lobby: one pop with the total
L.player:SetAttribute("InRound", true)
addCash(30) addXP(40) L.advance(0.2) addCash(20) addXP(20)
L.advance(3)
L.check(pops("CashPop") == 0 and pops("XPPop") == 0, "no pop during a round's action")
L.player:SetAttribute("InRound", false)
L.advance(0.6)
L.check(pops("CashPop") == 1 and popOf("CashPop"):FindFirstChild("Amount").Text == "+50", "back in the lobby: one +50 pop (round total)")
L.check(pops("XPPop") == 1 and popOf("XPPop"):FindFirstChild("Amount").Text == "+60 XP", "back in the lobby: one +60 XP pop")
L.advance(2.5)
-- 5) cash box hidden (a panel slid it away): waits, then pops when it's back
cc.Visible = false
addCash(500) L.advance(1)
L.check(pops("CashPop") == 0, "no pop while the cash box is hidden (panel open)")
cc.Visible = true
L.advance(0.6)
L.check(pops("CashPop") == 1 and popOf("CashPop"):FindFirstChild("Amount").Text == "+500", "pops +500 once the cash box is back")
L.advance(2.5)
-- 6) win screen: in a round with the HUD hidden, the win screen up -> pops (near where the cash box sits)
L.player:SetAttribute("InRound", true)
cc.Visible = false
win.Enabled = true
addCash(100) addXP(250)
L.advance(0.5)
L.check(pops("CashPop") == 1 and popOf("CashPop"):FindFirstChild("Amount").Text == "+100", "win screen: +100 pop")
L.check(pops("XPPop") == 1, "win screen: +XP pop")
if popOf("CashPop") then local r = rectOf(popOf("CashPop")) L.check(r[1] >= 0 and r[1] + r[3] <= vp[1] and r[2] >= 0 and r[2] + r[4] <= vp[2], "win screen pop inside the screen") end
L.advance(2.5)
win.Enabled = false
-- 7) stale: earned in a round, lobby only after 45 s -> dropped
addCash(7) L.advance(45)
L.player:SetAttribute("InRound", false) cc.Visible = true
L.advance(1)
L.check(pops("CashPop") == 0, "a payout older than 40 s is dropped (no late pop)")
-- 8) Reduced Motion: no rise, no bounce
L.player:SetAttribute("ReducedMotion", true)
addCash(5) L.advance(0.05)
local rp0 = popOf("CashPop")
local pos0 = rp0 and rp0.Position
local sc0 = rp0 and rp0:FindFirstChildOfClass("UIScale")
L.check(rp0 ~= nil and sc0 and sc0.Scale == 1, "Reduced Motion: pop at full size (no bounce)")
L.advance(0.7)
L.check(rp0 ~= nil and rp0.Parent ~= nil and rp0.Position == pos0, "Reduced Motion: pop doesn't move")
L.advance(2)
L.check(pops("CashPop") == 0, "Reduced Motion pop cleans up")
L.player:SetAttribute("ReducedMotion", false)
-- 9) cash going down never pops
addCash(-300) L.advance(0.5)
L.check(pops("CashPop") == 0, "spending cash: no pop")
local se = #L.errors - errs0
for i = errs0 + 1, #L.errors do print("ERR", tostring(L.errors[i])) end
L.check(se == 0, "no script errors (" .. se .. ")")
print(L.fails == 0 and "ALL PASS" or ("FAILS " .. L.fails))
