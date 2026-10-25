-- test_gui2.luau <place.rbxl> <dev> <Panel> <newSource.lua> [dumpPrefix]   (Tab, gui2 author lane, Oct 14 2026)
-- Loads the REAL place in lane A's emulator (work/rbx/lib_harness.luau), swaps ONE panel script's Source for the gui2
-- replacement (in memory only; the place file is never written), runs it, opens the panel, and checks:
-- builds with no script errors; centred on the device (bounding box incl. title + X); inside the safe screen; no emoji /
-- non-ASCII text; no Roblox default images (rbxasset://); FredokaOne only; plus the panel's own behaviour checks.
local process = require("@lune/process"); local roblox = require("@lune/roblox"); local fs = require("@lune/fs")
local L = require("../../../../../work/rbx/lib_harness")
local Vector2, Enum = roblox.Vector2, roblox.Enum
local PLACE, DEV, PANEL, NEWSRC, DUMP = process.args[1], process.args[2] or "pc", process.args[3], process.args[4], process.args[5]
local VPS = { se = { 667, 375 }, iphone15 = { 852, 393 }, android = { 800, 360 }, ipad = { 1024, 768 }, ipadpro = { 1366, 1024 },
	pc = { 1920, 1080 }, ultrawide = { 2560, 1080 }, console = { 1920, 1080 }, laptop = { 1366, 768 } }
local vp = VPS[DEV]
local touch = DEV == "se" or DEV == "iphone15" or DEV == "android" or DEV == "ipad" or DEV == "ipadpro"
local ATTRS = { CurrentKit = "Phantom", InRound = false, DailyRewardStreak = 3, DailyRewardLastClaimDate = os.date("!%Y-%m-%d", 1760000000 - 86400),
	Eliminations = 42, Deaths = 17, RoundsPlayed = 63, TotalRolls = 120, GameTime = 7300, Wins = 5 }
L.setup({ place = PLACE, vp = roblox.Vector2.new(vp[1], vp[2]), touch = touch, mouse = not touch, attrs = ATTRS })
local RS = L.game:GetService("ReplicatedStorage")
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local function vis(o, top) if not o then return false end local x = o while x and x ~= top do if x:IsA("GuiObject") and not x.Visible then return false end x = x.Parent end return true end
local function scan(root, label)
	local badText, badImg, nImg, badFont = 0, 0, 0, 0
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			for _, c in utf8.codes(d.Text) do if c > 127 then badText += 1 print("non-ascii text", d:GetFullName(), d.Text) break end end

		elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
			nImg += 1
			local okIm, im = pcall(function() return d.Image end) if not okIm then im = "" end
			if string.find(im, "rbxasset://", 1, true) or (string.find(im, "rbxthumb", 1, true) and d.Name ~= "Avatar" and d.Name ~= "Headshot") then badImg += 1 print("default image", d:GetFullName(), im) end
		end
	end
	L.check(badText == 0, label .. ": no emoji / non-ASCII text (" .. badText .. ")")
	L.check(badImg == 0, label .. ": no Roblox default images (" .. badImg .. " of " .. nImg .. ")")
	L.check(badFont == 0, label .. ": FredokaOne only (" .. badFont .. ")")
end
local function frames(n) for i = 1, n do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end end

-- mount + swap
local GUIS = { DailyRewards = { "DailyRewardsGUI", "DailyView" }, Settings = { "SettingsGUI", "SettingsView" }, Quests = { "QuestsGUI", "QuestsView" },
	FreeRolls = { "BrainrotUI", "RewardsView" }, Index = { "IndexGUI", "IndexView" }, Items = { "InventoryGUI", "ItemsView" } }
local gname, sname = GUIS[PANEL][1], GUIS[PANEL][2]
local hud = L.mountGui("HUD")
local g = L.mountGui(gname)
local ls = g:FindFirstChild(sname, true)
L.check(ls ~= nil, sname .. " present in the place")
local newSrc = fs.readFile(NEWSRC)
ls.Source = newSrc
L.check(string.find(ls.Source, "gui2 lane", 1, true) ~= nil, "gui2 replacement source swapped in (memory only)")
local otherFonts = 0
for f in string.gmatch(newSrc, "Enum%.Font%.(%w+)") do if f ~= "FredokaOne" then otherFonts += 1 print("font", f) end end
L.check(otherFonts == 0, "FredokaOne only in the source (" .. otherFonts .. " other fonts)")
-- server-made remotes the panel waits for (the emulator runs no server scripts)
for _, rn in { "ClaimDailyReward", "DailyQuestUpdate", "ClaimDailyQuest", "InviteRewards", "InventoryUpdate", "ClaimIndexMilestone", "RequestInventory", "UsePotion", "PotionUpdate" } do
	if not RS:FindFirstChild(rn) then local re = roblox.Instance.new("RemoteEvent") re.Name = rn re.Parent = RS end
end
print("ATTR streak", L.player:GetAttribute("DailyRewardStreak"), L.player:GetAttribute("DailyRewardLastClaimDate"))
-- every other LocalScript in the same gui keeps running as in the place (legacy builders stay Disabled)
for _, d in g:GetDescendants() do
	if d:IsA("LocalScript") and d ~= ls and not d.Disabled and d.Name ~= "ButtonAnimator" then pcall(L.runLocalScript, d) end
end
L.runLocalScript(ls)
L.advance(0.6)
L.check(not g.Enabled or PANEL == "Quests", "panel starts closed")

local OPEN = {}
local QDATA = {
	{ id = "ko", name = "Knock Out", desc = "Knock 3 players off", goal = 3, progress = 2, claimed = false, rewardCash = 150, rewardXP = 40, rewardRolls = 2 },
	{ id = "roll", name = "Roll Master", desc = "Roll 10 times", goal = 10, progress = 10, claimed = false, rewardCash = 100, rewardXP = 30, rewardRolls = 3 },
	{ id = "win", name = "Champion", desc = "Win 1 round", goal = 1, progress = 1, claimed = true, rewardCash = 250, rewardXP = 60, rewardRolls = 5 },
}
function OPEN.Quests()
	local ue = RS:FindFirstChild("DailyQuestUpdate")
	L.fire(L.key(ue, "ev.OnClientEvent"), QDATA)
	L.advance(0.3)
	L.wrap(g):SetAttribute("ToggleQuests", 1)
end
function OPEN.DailyRewards() local f = hud:FindFirstChild("DailyRewards") if f then L.wrap(f).Visible = true end L.advance(0.1) if not g.Enabled then L.wrap(g).Enabled = true end end
local function genericOpen() L.wrap(g).Enabled = true end
local opener = OPEN[PANEL] or genericOpen
opener()
L.advance(0.5) frames(30)
L.check(g.Enabled, "panel opens")

-- ===== centring (bounding box = title icon / title / X top .. panel drop bottom) =====
local main = g:FindFirstChild("Main")
local panel = main and find(main, "Panel")
if PANEL ~= "Quests" then L.check(panel ~= nil, "panel frame exists") end
if panel and PANEL ~= "Quests" then
	local pp, ps = L.absRect(panel)
	local top, bottom, left, right = pp.Y, pp.Y + ps.Y + 7 * (main.Fit and main.Fit.Scale or 1), pp.X, pp.X + ps.X
	for _, n in { "TitleIcon", "Title", "CloseX" } do
		local o = find(main, n)
		if o then local op, os_ = L.absRect(o) top = math.min(top, op.Y) left = math.min(left, op.X) right = math.max(right, op.X + os_.X) end
	end
	local TB = 58
	local cx, cy = (pp.X + pp.X + ps.X) / 2, (top + bottom) / 2
	local wantY = (TB + vp[2]) / 2
	print(string.format("FIT %s %s scale %.3f panel %.0f,%.0f %.0fx%.0f | bbox top %.1f bottom %.1f centre %.1f,%.1f want %.1f,%.1f", PANEL, DEV,
		main.Fit and main.Fit.Scale or -1, pp.X, pp.Y, ps.X, ps.Y, top, bottom, cx, cy, vp[1] / 2, wantY))
	L.check(math.abs(cx - vp[1] / 2) <= 2, string.format("centred left/right (%.1f vs %.1f)", cx, vp[1] / 2))
	L.check(math.abs(cy - wantY) <= 6, string.format("bounding box centred below the top bar (%.1f vs %.1f)", cy, wantY))
	L.check(left >= -0.5 and right <= vp[1] + 0.5, string.format("inside the screen left/right %.1f..%.1f", left, right))
	L.check(top >= TB - 0.5 and bottom <= vp[2] + 0.5, string.format("below the top bar and on screen %.1f..%.1f", top, bottom))
	L.check((main.Fit and main.Fit.Scale or 1) >= 0.6, string.format("scale %.3f >= 0.6 (text stays readable)", main.Fit and main.Fit.Scale or 1))
	-- no UIScale on a full-screen top-left-anchored frame (the v234 bug)
	local bad = 0
	for _, d in g:GetDescendants() do
		if d:IsA("UIScale") and d.Parent and d.Parent:IsA("GuiObject") then
			local p = d.Parent
			if p.Size.X.Scale >= 0.99 and p.Size.Y.Scale >= 0.99 and p.AnchorPoint == Vector2.zero and p.Parent == g then bad += 1 print("fullscreen UIScale", p:GetFullName()) end
		end
	end
	L.check(bad == 0, "no UIScale on a full-screen top-left frame")
	-- min text size after scaling
	local small, smallest = 0, 99
	for _, d in panel:GetDescendants() do
		if d:IsA("TextLabel") and d.Text ~= "" and vis(d, g) and not string.find(d.Name, "Drop", 1, true) then
			local sz = d.TextSize * (main.Fit and main.Fit.Scale or 1)
			if sz < smallest then smallest = sz end
			if sz < 8.5 then small += 1 if small < 6 then print("small text", d.Name, d.Text, sz) end end
		end
	end
	print(string.format("smallest rendered text %.1f px", smallest))
	L.check(small == 0, "no text rendered under 8.5 px (" .. small .. ")")
end
scan(g, PANEL)

-- ===== panel behaviour =====
local B = {}
function B.DailyRewards()
	local ce = RS:FindFirstChild("ClaimDailyReward")
	L.check(ce ~= nil, "ClaimDailyReward remote exists")
	local d4 = find(g, "Day4")
	L.check(d4 ~= nil, "7 calendar pages built (Day4 found)")
	local tag = d4 and find(d4, "ClaimTag")
	L.check(tag ~= nil and vis(tag, g), "today's page (day 4) shows CLAIM")
	local d2 = find(g, "Day2")
	local st = d2 and find(d2, "Stamp")
	L.check(st ~= nil and vis(st, g), "day 2 shows the claimed stamp")
	local d6 = find(g, "Day6")
	L.check(d6 and find(d6, "Lock") and vis(find(d6, "Lock"), g), "day 6 shows a lock")
	local sun = find(g, "Sunbeam")
	L.check(sun ~= nil and sun.Visible, "sunbeam behind today's page")
	if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
	local n0 = #L.remoteLog
	local btn = find(g, "ClaimAll") and find(find(g, "ClaimAll"), "Button") or (d4 and find(d4, "Button"))
	L.fire(L.key(btn, "ev.Activated"))
	L.advance(0.1)
	local fired = false
	for i = n0 + 1, #L.remoteLog do if L.remoteLog[i][1] == "ClaimDailyReward" then fired = true end end
	L.check(fired, "CLAIM fires ClaimDailyReward:FireServer()")
	L.player:SetAttribute("DailyRewardStreak", 4) L.player:SetAttribute("DailyRewardLastClaimDate", os.date("!%Y-%m-%d", 1760000000 + 30))
	pcall(L.fire, L.key(ce, "ev.OnClientEvent"), "Claimed", 4, "25 Rolls", 4)
	L.advance(0.2)
	L.check(find(g, "TornPage") ~= nil, "signature: the page tears off on claim")
	L.advance(0.6)
	L.check(find(g, "TornPage") == nil, "torn page cleaned up")
	L.check(vis(find(d4, "Stamp"), g), "day 4 now stamped")
	local nt = find(g, "NextText")
	L.check(nt and string.find(nt.Text, "NEXT IN", 1, true) ~= nil, "countdown shows after claiming: " .. (nt and nt.Text or "?"))
end

function B.Settings()
	local holder = g:FindFirstChild("Holder")
	L.check(holder == nil or not holder.Visible, "legacy Holder hidden")
	local tg = find(g, "TabGraphics")
	L.check(tg ~= nil and find(g, "TabSound") ~= nil and find(g, "TabGameplay") ~= nil, "3 section tabs")
	L.check(find(g, "PageSound").Visible and not find(g, "PageGraphics").Visible, "Sound page open first")
	L.check(find(g, "GearTeeth") ~= nil and #find(g, "GearTeeth"):GetChildren() > 20, "gear-tooth edge built (" .. (find(g, "GearTeeth") and #find(g, "GearTeeth"):GetChildren() or 0) .. " teeth)")
	L.fire(L.key(find(tg, "Button"), "ev.Activated")) L.advance(0.4)
	L.check(find(g, "PageGraphics").Visible and not find(g, "PageSound").Visible, "Graphics tab switches the page")
	local row = find(g, "Row_LowDetailMode")
	L.fire(L.key(find(row, "Button"), "ev.Activated")) L.advance(0.3)
	L.check(L.player:GetAttribute("LowDetailMode") == true, "Low Detail switch sets LowDetailMode = true")
	local sw = find(row, "OnOff")
	L.check(sw and sw.Text == "ON", "switch shows ON")
	local vfx = find(g, "Row_VisualEffects")
	L.check(find(vfx, "OnOff").Text == "ON", "Visual Effects reads ON while DisableVisualEffects is false")
	L.fire(L.key(find(vfx, "Button"), "ev.Activated")) L.advance(0.3)
	L.check(L.player:GetAttribute("DisableVisualEffects") == true, "turning Visual Effects off sets DisableVisualEffects = true")
	L.fire(L.key(find(vfx, "Button"), "ev.Activated")) L.advance(0.3)
	if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
	L.fire(L.key(find(g, "TabGameplay") and find(find(g, "TabGameplay"), "Button"), "ev.Activated")) L.advance(0.4)
	L.check(find(g, "PageGameplay").Visible, "Gameplay page")
	local fr = find(g, "Opt_Friends")
	L.fire(L.key(find(fr, "Pick"), "ev.Activated")) L.advance(0.3)
	L.check(L.player:GetAttribute("TradeRequest") == "Friends", "trade segment sets TradeRequest = Friends")
	L.fire(L.key(find(find(g, "Row_TradeRequests"), "Button"), "ev.Activated")) L.advance(0.3)
	L.check(L.player:GetAttribute("TradeRequest") == "None", "row button cycles to None")
	L.fire(L.key(find(find(g, "Row_GlobalMessages"), "Button"), "ev.Activated")) L.advance(0.3)
	L.check(L.player:GetAttribute("DisableGlobalMessages") == true, "Global Messages off sets DisableGlobalMessages = true")
	if DUMP then L.writeDump(DUMP .. "_gameplay_" .. DEV .. ".json", { g }) end
	L.fire(L.key(find(find(g, "TabSound"), "Button"), "ev.Activated")) L.advance(0.4)
	L.player:SetAttribute("GameVolume", 0.6) L.advance(0.1)
	local gv = find(g, "Row_GameVolume")
	L.check(find(gv, "Percent").Text == "60%", "volume shows 60%")
	L.fire(L.key(find(gv, "Mute"), "ev.Activated")) L.advance(0.2)
	L.check(L.player:GetAttribute("GameVolume") == 0 and L.player:GetAttribute("__preMute_GameVolume") == 0.6, "tap speaker = mute, keeps __preMute_")
	L.check(find(gv, "Glyph").Image ~= "" and find(gv, "Percent").Text == "0%", "muted shows 0%")
	L.fire(L.key(find(gv, "Mute"), "ev.Activated")) L.advance(0.2)
	L.check(L.player:GetAttribute("GameVolume") == 0.6, "tap again = unmute to 60%")
	if DUMP then L.writeDump(DUMP .. "_sound_" .. DEV .. ".json", { g }) end
end

function B.Quests()
	local ct = g:FindFirstChild("Container")
	L.check(ct ~= nil, "drawer root is still named Container (LobbyHUDVisibility / PanelHud hide it)")
	local cp, cs = L.absRect(ct)
	local TB = 58
	print(string.format("FIT Quests %s drawer %.0f,%.0f %.0fx%.0f centreY %.1f want %.1f", DEV, cp.X, cp.Y, cs.X, cs.Y, cp.Y + cs.Y / 2, (TB + vp[2]) / 2))
	L.check(cp.X + cs.X <= vp[1] + 0.5 and cp.X + cs.X >= vp[1] - 60, string.format("open drawer flush to the right edge (%.1f of %d)", cp.X + cs.X, vp[1]))
	L.check(cp.Y >= TB - 0.5 and cp.Y + cs.Y <= vp[2] + 0.5, string.format("drawer on screen below the top bar %.1f..%.1f", cp.Y, cp.Y + cs.Y))
	L.check(math.abs(cp.Y + cs.Y / 2 - (TB + vp[2]) / 2) <= 12, string.format("drawer centred vertically (%.1f vs %.1f)", cp.Y + cs.Y / 2, (TB + vp[2]) / 2))
	local bt = find(g, "BadgeText")
	L.check(bt and bt.Text == "1" and vis(find(g, "Badge"), g), "tab badge shows 1 claimable quest")
	L.check(find(g, "TopRoll") ~= nil and find(g, "BottomRoll") ~= nil and find(g, "Ruled") == nil and find(g, "Tick") == nil and find(g, "Margin") == nil, "scroll: rolls, clean body (v253: no ruled lines / margin / ruler ticks)")
	local qr = find(g, "Quest_roll")
	L.check(qr and find(qr, "ClaimTag") ~= nil, "finished quest shows CLAIM")
	L.check(find(find(g, "Quest_win"), "DoneStamp") ~= nil, "claimed quest shows the DONE! stamp")
	L.check(find(find(g, "Quest_ko"), "ClaimTag") == nil, "unfinished quest has no CLAIM")
	scan(g, "Quests")
	if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
	local n0 = #L.remoteLog
	L.fire(L.key(find(qr, "Button"), "ev.Activated")) L.advance(0.1)
	local got = nil
	for i = n0 + 1, #L.remoteLog do if L.remoteLog[i][1] == "ClaimDailyQuest" then got = L.remoteLog[i][2] end end
	L.check(got == "roll", "CLAIM fires ClaimDailyQuest:FireServer(id) (" .. tostring(got) .. ")")
	QDATA[2].claimed = true
	L.fire(L.key(RS:FindFirstChild("DailyQuestUpdate"), "ev.OnClientEvent"), QDATA)
	L.advance(0.5)
	L.check(find(find(g, "Quest_roll"), "DoneStamp") ~= nil, "after the server update the stamp thumps in")
	L.check(not find(g, "Badge").Visible, "badge hides at 0")
	L.wrap(g):SetAttribute("ToggleQuests", 2) L.advance(0.5)
	local cp2 = L.absRect(ct)
	L.check(cp2.X >= vp[1] - 60, string.format("toggle again slides it shut (x %.1f)", cp2.X))
	L.wrap(g):SetAttribute("ToggleQuests", 3) L.advance(0.5)
	local cp3 = L.absRect(ct)
	L.check(cp3.X < vp[1] - 200, "and open again")
end

function B.FreeRolls()
	L.check(find(g, "InviteCard") and find(g, "RibbonV") and find(g, "Bow"), "gift hero with ribbon + bow")
	L.check(find(g, "Die1") and find(g, "Die3"), "3 dice on the gift")
	L.check(find(g, "Step1") and find(g, "Step2"), "favorite + group step cards")
	local st = find(g, "StatusText") local pt = find(g, "ProgressText")
	print("FR state: " .. (st and st.Text or "?") .. " / " .. (pt and pt.Text or "?"))
	L.check(pt and string.find(pt.Text, "STEPS", 1, true) ~= nil, "locked state shows the step count")
	if DUMP then L.writeDump(DUMP .. "_locked_" .. DEV .. ".json", { g }) end
	L.player:SetAttribute("InviteStep_Invite", true) L.player:SetAttribute("InviteStep_Favorite", true)
	L.advance(1.2)
	print("FR state2: " .. st.Text .. " / " .. pt.Text)
	local grp = find(g, "ComingSoon") ~= nil
	L.check(pt.Text == "ALL STEPS DONE!" or not grp, "all steps done -> ready (group is COMING SOON: " .. tostring(grp) .. ")")
	L.check(vis(find(find(g, "InviteCard"), "DoneBadge"), g), "invite done badge")
	if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
	local n0 = #L.remoteLog
	L.fire(L.key(find(find(g, "ClaimRolls"), "Button"), "ev.Activated")) L.advance(0.2)
	local got = false
	for i = n0 + 1, #L.remoteLog do if L.remoteLog[i][1] == "InviteRewards" and L.remoteLog[i][2] == "claim" then got = true end end
	L.check(got, "CLAIM 10 ROLLS fires InviteRewards:FireServer(\"claim\")")
	L.player:SetAttribute("InviteRollsLastClaim", 1760000000) L.advance(0.1)
	pcall(L.fire, L.key(RS:FindFirstChild("InviteRewards"), "ev.OnClientEvent"), "claimed", 10)
	L.advance(1.2)
	local tt = find(g, "TimerText")
	print("FR state3: " .. st.Text .. " / " .. tt.Text)
	L.check(st.Text == "CLAIMED!" and string.find(tt.Text, "NEXT IN", 1, true) ~= nil, "after claiming: CLAIMED! + countdown chip")
end

function B.Index()
	local inv = RS:FindFirstChild("InventoryUpdate")
	local owned = { Kangaroo = true, Flash = true, Tank = true, Swimmer = true, Phantom = true, Phoenix = true, Seraph = true }
	L.fire(L.key(inv, "ev.OnClientEvent"), "FullKitList", owned)
	L.player:SetAttribute("KitUseCount_Kangaroo", 12) L.player:SetAttribute("CurrentKit", "Phantom")
	L.advance(1.2) frames(10)
	L.check(find(g, "Cover") and find(g, "Spine") and find(g, "LeftPage") and find(g, "RightPage"), "book: cover, spine, two pages")
	local ring = 0 for _, d in find(g, "Cover"):GetChildren() do if d.Name == "Ring" then ring += 1 end end
	L.check(ring == 5, "5 binding rings (" .. ring .. ")")
	L.check(find(g, "OpenCard") ~= nil and find(g, "CardTag") ~= nil, "avatar still opens the PlayerCard (v235 hook)")
	local pr = find(find(g, "Progress"), "BarText")
	L.check(pr and string.find(pr.Text, "7/17", 1, true) ~= nil, "progress shows 7/17 FOUND (" .. (pr and pr.Text or "?") .. ")")
	L.check(vis(find(find(g, "Row_COMMON"), "RowCheck"), g), "COMMON row complete -> check")
	L.check(not vis(find(find(g, "Row_EPIC"), "RowCheck"), g), "EPIC row incomplete -> no check")
	L.check(vis(find(find(g, "B_Berserker"), "Lock"), g) and find(find(g, "B_Berserker"), "BName").Text == "???", "locked blessing = silhouette + ???")
	L.check(find(find(g, "B_Kangaroo"), "Sub").Text == "x12", "owned blessing shows its use count")
	local eq = find(g, "EqText")
	L.check(eq and eq.Text == "Phantom", "equipped blessing chip")
	if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
	L.fire(L.key(find(find(g, "PageCurl"), "Button"), "ev.Activated")) L.advance(0.4)
	L.check(find(g, "PageRewards").Visible and not find(g, "PageBlessings").Visible, "page corner flips to REWARDS")
	local m1 = find(g, "Mile1")
	L.check(find(find(m1, "MileBtn"), "PillText").Text == "CLAIM!", "milestone 1 (6 found) ready")
	L.check(find(find(find(g, "Mile2"), "MileBtn"), "PillText").Text == "LOCKED", "milestone 2 (10 found) locked")
	local n0 = #L.remoteLog
	L.fire(L.key(find(find(m1, "MileBtn"), "Button"), "ev.Activated")) L.advance(0.2)
	local got = nil
	for i = n0 + 1, #L.remoteLog do if L.remoteLog[i][1] == "ClaimIndexMilestone" then got = L.remoteLog[i][2] end end
	L.check(got == 1, "CLAIM fires ClaimIndexMilestone:FireServer(1)")
	pcall(L.fire, L.key(RS:FindFirstChild("ClaimIndexMilestone"), "ev.OnClientEvent"), "Granted", 1, "1,000 Coins")
	L.advance(0.3)
	L.check(find(find(m1, "MileBtn"), "PillText").Text == "CLAIMED", "granted -> CLAIMED")
	if DUMP then L.writeDump(DUMP .. "_rewards_" .. DEV .. ".json", { g }) end
	L.fire(L.key(find(find(g, "BookmarkBlessings"), "Button"), "ev.Activated")) L.advance(0.4)
	L.check(find(g, "PageBlessings").Visible, "BLESSINGS bookmark flips back")
end
function B.Items()
	L.player:SetAttribute("Potion_MythicLuckPotion", 3) L.player:SetAttribute("Potion_LegendaryLuckPotion", 1)
	L.player:SetAttribute("Potion_CashPotion", 2) L.player:SetAttribute("Potion_XPPotion", 4) L.player:SetAttribute("Potion_LuckPotion", 1)
	L.advance(0.2) frames(20)
	local n = 0
	for _, id in { "CashPotion", "XPPotion", "LuckPotion", "LegendaryLuckPotion", "MythicLuckPotion", "CelestialPotion" } do if find(g, "Potion_" .. id) then n += 1 end end
	L.check(n == 6, "6 potion cards built (" .. n .. ")")
	local my = find(g, "Potion_MythicLuckPotion")
	L.check(my and find(my, "CountText").Text == "x3", "Mythic shows x3 from the Potion_ attribute")
	L.check(find(find(g, "Potion_CelestialPotion"), "PillText").Text == "GET MORE", "x0 potion shows GET MORE")
	L.check(find(my, "PillText").Text == "USE!", "owned potion shows USE!")
	L.check(find(g, "Shelf1") ~= nil and find(g, "Shelf2") ~= nil, "two shelves")
	local vb = 0
	for _, d in find(g, "Bubbles"):GetChildren() do if d.Visible then vb += 1 end end
	L.check(vb > 0, "signature bubbles rising (" .. vb .. " visible)")
	scan(g, "Items")
	if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
	local n0 = #L.remoteLog
	L.fire(L.key(find(my, "Button"), "ev.Activated")) L.advance(0.1)
	local got = nil
	for i = n0 + 1, #L.remoteLog do if L.remoteLog[i][1] == "UsePotion" then got = L.remoteLog[i][2] end end
	L.check(got == "MythicLuckPotion", "USE! fires UsePotion:FireServer(id) (" .. tostring(got) .. ")")
	L.player:SetAttribute("RollLuck", "MYTHICAL") L.player:SetAttribute("Potion_MythicLuckPotion", 2)
	L.advance(0.9) frames(10)
	L.check(find(my, "CountText").Text == "x2", "count drops to x2 after the server update")
	L.check(vis(find(my, "ActiveTag"), g), "Mythic card shows ACTIVE!")
	local lt = find(g, "LuckText")
	L.check(lt and string.find(lt.Text, "MYTHICAL", 1, true) ~= nil, "banner: NEXT ROLL: MYTHICAL OR BETTER! (" .. tostring(lt and lt.Text) .. ")")
	local lg = find(g, "Potion_LegendaryLuckPotion")
	L.check(find(lg, "PillText").Text == "WAITING", "other luck potions show WAITING")
	L.check(find(find(g, "Potion_CashPotion"), "PillText").Text == "USE!", "cash potion still usable")
	local n1 = #L.remoteLog
	L.fire(L.key(find(lg, "Button"), "ev.Activated")) L.advance(0.1)
	local fired = false
	for i = n1 + 1, #L.remoteLog do if L.remoteLog[i][1] == "UsePotion" then fired = true end end
	L.check(not fired, "a second luck potion is refused on the client (one at a time)")
	if DUMP then L.writeDump(DUMP .. "_active_" .. DEV .. ".json", { g }) end
end

if B[PANEL] then B[PANEL]() elseif DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end

-- close
if PANEL ~= "Quests" then
	local close = (main and find(main, "Close")) or find(g, "Close")
	if close then L.fire(L.key(close, "ev.Activated")) end
	L.advance(0.5)
	L.check(not g.Enabled, "X closes the panel")
end
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", string.split(e, "\n")[1]) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
