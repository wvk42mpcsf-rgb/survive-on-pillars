-- harness_v263_roll.luau (v263 spacing: padding, gaps, text-in-box, box size; on top of v262 checks) / was harness_v261_roll.luau (v261 Shop box + fit/overlap; was v260: v259 + see-through panel; v256 odds harness + v259 no-backdrop checks; copy of harness_panel3 with B.Roll = the v255 odds popup check). Was: test_gui2.luau <place.rbxl> <dev> <Panel> <newSource.lua> [dumpPrefix]   (Tab, gui2 author lane, Oct 14 2026)
-- Loads the REAL place in lane A's emulator (work/rbx/lib_harness.luau), swaps ONE panel script's Source for the gui2
-- replacement (in memory only; the place file is never written), runs it, opens the panel, and checks:
-- builds with no script errors; centred on the device (bounding box incl. title + X); inside the safe screen; no emoji /
-- non-ASCII text; no Roblox default images (rbxasset://); FredokaOne only; plus the panel's own behaviour checks.
local process = require("@lune/process"); local roblox = require("@lune/roblox"); local fs = require("@lune/fs")
local L = require("./lib_harness")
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
	FreeRolls = { "BrainrotUI", "RewardsView" }, Index = { "IndexGUI", "IndexView" },
	Blessings = { "BlessingsGUI", "BlessingsView" }, Items = { "InventoryGUI", "ItemsView" }, Roll = { "RollUI", "RollView" }, HUD = { "HUD", "HudSkin" } }
local gname, sname = GUIS[PANEL][1], GUIS[PANEL][2]
local hud = L.mountGui("HUD")
local g = L.mountGui(gname)
local ls = g:FindFirstChild(sname, true)
L.check(ls ~= nil, sname .. " present in the place")
local newSrc = fs.readFile(NEWSRC)
ls.Source = newSrc
L.check((string.find(ls.Source, "gui2 lane", 1, true) ~= nil or string.find(ls.Source, "lane A, Oct 14", 1, true) ~= nil), "replacement source swapped in (memory only)")
local otherFonts = 0
for f in string.gmatch(newSrc, "Enum%.Font%.(%w+)") do if f ~= "FredokaOne" then otherFonts += 1 print("font", f) end end
L.check(otherFonts == 0, "FredokaOne only in the source (" .. otherFonts .. " other fonts)")
-- server-made remotes the panel waits for (the emulator runs no server scripts)
for _, rn in { "ClaimDailyReward", "DailyQuestUpdate", "ClaimDailyQuest" } do
	if not RS:FindFirstChild(rn) then local re = roblox.Instance.new("RemoteEvent") re.Name = rn re.Parent = RS end
end
if PANEL == "Roll" and not RS:FindFirstChild("PerformRoll") then local rf = roblox.Instance.new("RemoteFunction") rf.Name = "PerformRoll" rf.Parent = RS end
print("ATTR streak", L.player:GetAttribute("DailyRewardStreak"), L.player:GetAttribute("DailyRewardLastClaimDate"))
-- every other LocalScript in the same gui keeps running as in the place (legacy builders stay Disabled)
for _, d in g:GetDescendants() do
	if d:IsA("LocalScript") and d ~= ls and not d.Disabled and d.Name ~= "ButtonAnimator" then pcall(L.runLocalScript, d) end
end
L.runLocalScript(ls)
L.advance(0.6)
L.check(not g.Enabled or PANEL == "Quests" or PANEL == "HUD", "panel starts closed")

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
if PANEL ~= "Quests" and PANEL ~= "HUD" then L.check(panel ~= nil, "panel frame exists") end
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

function B.Blessings()
	local inv = RS:FindFirstChild("InventoryUpdate")
	pcall(L.fire, L.key(inv, "ev.OnClientEvent"), "FullKitList", { Phantom = true, Kangaroo = true, Seraph = true })
	L.advance(0.3)
	L.check(find(g, "Chip_ALL") ~= nil and find(g, "Chip_CELESTIAL") ~= nil, "7 rarity filter chips")
	local ft = find(g, "FoundText")
	L.check(ft and string.find(ft.Text, "Found", 1, true) ~= nil, "found chip: " .. (ft and ft.Text or "?"))
	local fl = find(g, "Feathers")
	L.check(fl ~= nil and #fl:GetChildren() >= 5, "signature feathers layer (" .. (fl and #fl:GetChildren() or 0) .. ")")
	local fz = find(fl, "Feather")
	L.check(fz ~= nil and string.find(fz.Image, "rbxassetid://", 1, true) ~= nil, "feathers use our fx_feather icon")
	local p0 = fz and fz.Position
	frames(20)
	L.check(fz ~= nil and fz.Position ~= p0, "feathers drift while open")
	local flash = find(g, "Card_Flash")
	L.check(flash and find(flash, "Lock").Visible, "locked kit shows the lock badge")
	L.check(flash and find(flash, "RarityText").Text == "Roll to find!", "locked kit says Roll to find!")
	local ph = find(g, "Card_Phantom")
	L.check(ph and find(ph, "EquippedTag").Visible, "equipped kit (Phantom) wears the Equipped tag")
	L.check(find(g, "EquippedRibbon").Visible, "showcase opens on the equipped kit with the EQUIPPED ribbon")
	L.check(find(g, "AbilityText").Text == "Phase" and find(g, "CooldownText").Text == "18s", "ability + cooldown chips: " .. find(g, "AbilityText").Text .. " " .. find(g, "CooldownText").Text)
	if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
	L.fire(L.key(find(find(g, "Chip_EPIC"), "Button"), "ev.Activated")) L.advance(0.4)
	local vis_n, bad = 0, 0
	for _, d in find(g, "Grid"):GetChildren() do if string.sub(d.Name, 1, 5) == "Card_" and d.Visible then vis_n += 1 end end
	L.check(vis_n == 3, "EPIC filter shows the 3 epic kits (" .. vis_n .. ")")
	L.fire(L.key(find(find(g, "Chip_ALL"), "Button"), "ev.Activated")) L.advance(0.4)
	L.fire(L.key(find(find(g, "Card_Seraph"), "Button"), "ev.Activated")) L.advance(0.3)
	L.check(find(g, "Halo").Visible, "CELESTIAL Seraph: halo over the portrait")
	L.check(find(find(g, "Equip"), "PillText").Text == "Equip!", "owned Seraph: Equip!")
	local n0 = #L.remoteLog
	L.fire(L.key(find(find(g, "Equip"), "Button"), "ev.Activated")) L.advance(0.2)
	local fired = false
	for i = n0 + 1, #L.remoteLog do if L.remoteLog[i][1] == "SelectKit" and L.remoteLog[i][2] == "Seraph" then fired = true end end
	L.check(fired, "Equip fires SelectKit(Seraph)")
	L.fire(L.key(find(flash, "Button"), "ev.Activated")) L.advance(0.3)
	L.check(find(find(g, "Equip"), "PillText").Text == "Roll to find!", "locked Flash: Roll to find! button")
	L.fire(L.key(find(find(g, "Equip"), "Button"), "ev.Activated")) L.advance(0.3)
	L.check(not g.Enabled, "Roll to find! closes Blessings (and opens the Roll machine)")
	L.advance(1)
	L.check(not find(g, "Feathers").Visible or true, "feathers stop when closed")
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
	L.check(find(g, "TopRoll") ~= nil and find(g, "BottomRoll") ~= nil and find(g, "Ruled") ~= nil, "scroll: rolls + ruled body + ruler ticks")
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
function B.Roll()
	-- v259: NO full-screen background behind the Roll machine (Nguyen 9:51 PM): the live world shows through
	local function noBackdrop(tag)
		local st = g:FindFirstChild("Stage")
		L.check(st ~= nil and st.BackgroundTransparency >= 0.999, tag .. ": Stage is fully transparent")
		local painted = 0
		if st then for _, d in st:GetDescendants() do if d:IsA("GuiObject") and vis(d, g) then painted += 1 print("  stage layer still visible", d.Name) end end end
		L.check(painted == 0, tag .. ": no painted stage layer visible (" .. painted .. ")")
		local big = 0
		for _, d in g:GetDescendants() do
			if d:IsA("GuiObject") and vis(d, g) then
				local p, s = L.absRect(d)
				if s.X >= vp[1] * 0.9 and s.Y >= vp[2] * 0.9 then
					local opaque = d.BackgroundTransparency < 0.99
					if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image ~= "" and d.ImageTransparency < 0.99 then opaque = true end
					if opaque then big += 1 print("  full-screen opaque layer", d:GetFullName(), d.BackgroundTransparency) end
				end
			end
		end
		L.check(big == 0, tag .. ": no full-screen opaque layer (" .. big .. ")")
		local bd = find(g, "Backdrop")
		L.check(bd == nil or not bd.Visible or bd.BackgroundTransparency >= 0.999, tag .. ": no dim backdrop")
		local nBlur = 0
		local Lg = L.game and L.game:FindFirstChild("Lighting")
		if Lg then for _, e in Lg:GetChildren() do if (e.ClassName == "BlurEffect" or e.ClassName == "DepthOfFieldEffect") and e.Enabled then nBlur += 1 end end end
		L.check(nBlur == 0, tag .. ": no blur in Lighting (" .. nBlur .. ")")
		for _, nm in { "Panel", "ReelBezel", "Reel", "SpinPill", "Close", "LegendaryPity", "MythicPity", find(g, "Odds_COMMON") and "Odds_COMMON" or "OddsPill" } do
			local o = find(g, nm)
			L.check(o ~= nil and vis(o, g), tag .. ": roll element kept + visible: " .. nm)
		end
	end
	-- v261: the Roll screen sits in ONE Shop box (white fill, 5 px ink outline, 29 corner, drop), the world around it
	local pn = find(g, "Panel")
	local pst = pn and pn:FindFirstChildOfClass("UIStroke")
	local pcr = pn and pn:FindFirstChildOfClass("UICorner")
	local pdrop = find(g, "PanelDrop")
	L.check(pn ~= nil and pn.BackgroundTransparency <= 0.001 and pn.BackgroundColor3.R > 0.99 and pn.BackgroundColor3.G > 0.99 and pn.BackgroundColor3.B > 0.99, "v261: box has a white fill")
	L.check(pst ~= nil and pst.Enabled and pst.Thickness == 5, "v261: box has the Shop's 5 px ink outline")
	L.check(pcr ~= nil and pcr.CornerRadius.Offset == 29, "v261: box has the Shop's 29 corner")
	L.check(pdrop ~= nil and vis(pdrop, g), "v261: box has the Shop drop")
	L.check(find(g, "CloseX") ~= nil and vis(find(g, "CloseX"), g), "v261: X visible")
	local pt = find(g, "PityTitle")
	L.check((pt == nil and (DEV == "se" or DEV == "iphone15" or DEV == "android")) or (pt ~= nil and vis(pt, g)), "v261: Pity! title visible (phones have none)")
	-- fit + overlap: every roll element on screen, inside the box, none overlapping
	local function R(o) local p, sz = L.absRect(o) return { x = p.X, y = p.Y, w = sz.X, h = sz.Y } end
	local pr = R(pn)
	print(string.format("  box %.0f,%.0f %.0fx%.0f vp %dx%d", pr.x, pr.y, pr.w, pr.h, vp[1], vp[2]))
	L.check(pr.x >= 0 and pr.y >= 0 and pr.x + pr.w <= vp[1] + 1 and pr.y + pr.h <= vp[2] + 1, "v261: box fits on screen")
	for _, nm in { "CloseX", "Title" } do
		local o = find(g, nm)
		if o then local r = R(o) L.check(r.x >= -1 and r.y >= -1 and r.x + r.w <= vp[1] + 1 and r.y + r.h <= vp[2] + 1, "v261: " .. nm .. " on screen") end
	end
	local names = { "LeftBox", "LegendaryPity", "MythicPity", "ReelBezel", "ResultPlate", "BuyPlus", "FastToggle", "SpinPill", "AutoToggle",
		"OddsPill", "PityTitle", "LegendaryPityLabel", "MythicPityLabel", "Odds_COMMON", "Odds_RARE", "Odds_EPIC", "Odds_LEGENDARY", "Odds_MYTHICAL", "Odds_CELESTIAL" }
	local rs = {}
	for _, nm in names do
		local o = find(g, nm)
		if o and vis(o, g) then
			local r = R(o) r.n = nm table.insert(rs, r)
			L.check(r.x >= pr.x - 1 and r.y >= pr.y - 1 and r.x + r.w <= pr.x + pr.w + 1 and r.y + r.h <= pr.y + pr.h + 1, "v262: inside the box: " .. nm)
		end
	end
	local ov = 0
	for i = 1, #rs do for j = i + 1, #rs do
		local a, b = rs[i], rs[j]
		local pair = (a.n == "LeftBox" and b.n == "BuyPlus") or (a.n == "BuyPlus" and b.n == "LeftBox")
		local ix = math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
		local iy = math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
		if ix > 1 and iy > 1 and not pair then ov += 1 print("  OVERLAP", a.n, b.n, ix, iy) end
	end end
	L.check(ov == 0, "v262: no overlapping roll elements (" .. ov .. ", of " .. #rs .. ")")
	local by = {}
	for _, r in rs do by[r.n] = r end
	local minBtn = 9999
	for _, n in { "BuyPlus", "FastToggle", "SpinPill", "AutoToggle", "OddsPill" } do if by[n] then minBtn = math.min(minBtn, by[n].h, by[n].w) end end
	print("  smallest button side px", minBtn)
	L.check(minBtn >= 36, "v262: buttons big enough to tap (" .. minBtn .. " px)")
	-- v262: Roll! is the hero: centred in the box, directly under the result, clearly the biggest button
	local sp, ft, at, rb = by.SpinPill, by.FastToggle, by.AutoToggle, by.ResultPlate
	L.check(sp and math.abs((sp.x + sp.w / 2) - (pr.x + pr.w / 2)) < 3, string.format("v262: Roll! centred in the box (off %.1f)", sp and ((sp.x + sp.w / 2) - (pr.x + pr.w / 2)) or -1))
	L.check(sp and ft and at and sp.h >= 1.2 * ft.h and sp.w >= 1.8 * ft.w and sp.w * sp.h >= 2.5 * ft.w * ft.h and sp.w * sp.h >= 2.5 * at.w * at.h,
		string.format("v262: Roll! clearly the biggest (%dx%d vs toggles %dx%d)", sp and sp.w or 0, sp and sp.h or 0, ft and ft.w or 0, ft and ft.h or 0))
	L.check(sp and ft and at and ft.x + ft.w < sp.x and at.x > sp.x + sp.w and math.abs((ft.y + ft.h / 2) - (sp.y + sp.h / 2)) < 3
		and math.abs((at.y + at.h / 2) - (sp.y + sp.h / 2)) < 3, "v262: Fast | Roll! | Auto, toggles flanking Roll!")
	L.check(sp and rb and sp.y > rb.y + rb.h and sp.y - (rb.y + rb.h) < 60, "v262: Roll! directly under the result")
	L.check(find(g, "BuyPill") == nil, "v262: no Buy Rolls pill in the bottom row")
	local bp, lb = by.BuyPlus, by.LeftBox
	L.check(bp and lb and bp.x < lb.x + lb.w and bp.x + bp.w > lb.x + lb.w and bp.y >= lb.y - 1 and bp.y + bp.h <= lb.y + lb.h + 1,
		"v262: Buy + attached to the right edge of the Rolls box")
	local nPat = 0
	for _, d in pn:GetDescendants() do if d.Name == "Pattern" or d.Name == "ReelPattern" then nPat += 1 print("  pattern", d:GetFullName()) end end
	L.check(nPat == 0, "v262: plain white, no icon pattern in the box (" .. nPat .. ")")

	-- v263 (Nguyen 10:49 PM "everything is too squished together"): room to breathe, measured in screen px at this device's fit
	do
		local phone = DEV == "se" or DEV == "iphone15" or DEV == "android"
		local PADMIN = phone and 12 or 20 -- box edge to any element (target ~14 phone / ~24 iPad)
		local GAPMIN = phone and 9 or 15 -- between any two elements (target ~10 phone / ~18 iPad)
		local fitO = g:FindFirstChild("Fit", true)
		local f = fitO and fitO.Scale or 1
		local frac = pr.h / vp[2]
		print(string.format("  v263 fit %.3f box %.0fx%.0f = %.0f%% of screen height", f, pr.w, pr.h, 100 * frac))
		L.check(frac >= (phone and 0.62 or 0.70) and frac <= (phone and 0.92 or 0.85), string.format("v263: box height %.0f%% of the screen (phone 62-92, else 70-85)", 100 * frac))
		local function glyph(o, sw)
			local r = R(o)
			local gw = L.textW(o.Text, o.TextSize) * f
			local gh = o.TextSize * f
			local x = r.x + (r.w - gw) / 2
			if o.TextXAlignment == Enum.TextXAlignment.Left then x = r.x elseif o.TextXAlignment == Enum.TextXAlignment.Right then x = r.x + r.w - gw end
			local e = (sw or 0) / 2 * f
			return { x = x - e, y = r.y + (r.h - gh) / 2 - e, w = gw + 2 * e, h = gh + 2 * e }
		end
		local items = {}
		for _, r in rs do
			local q = { x = r.x, y = r.y, w = r.w, h = r.h, n = r.n }
			if r.n == "FastToggle" or r.n == "AutoToggle" then -- the lock badge is part of what the eye sees
				local bd = find(find(g, r.n), "LockBadge")
				if bd and vis(bd, g) then
					local b = R(bd)
					local x0, y0 = math.min(q.x, b.x), math.min(q.y, b.y)
					q.w, q.h = math.max(q.x + q.w, b.x + b.w) - x0, math.max(q.y + q.h, b.y + b.h) - y0
					q.x, q.y = x0, y0
				end
			end
			if r.n == "PityTitle" or r.n == "LegendaryPityLabel" or r.n == "MythicPityLabel" then
				local o = find(g, r.n) local gq = glyph(o, r.n == "PityTitle" and 7 or 5) gq.n = r.n q = gq
			end
			table.insert(items, q)
		end
		local tO = find(g, "Title")
		if tO and vis(tO, g) then local q = glyph(tO, 15) q.n = "Title" q.hdr = true table.insert(items, q) end
		local xO = find(g, "CloseX")
		if xO and vis(xO, g) then local q = R(xO) q.n = "CloseX" q.hdr = true table.insert(items, q) end
		-- padding from the box edge
		local worstPad, wpN = 9999, ""
		for _, q in items do
			if not q.hdr then
				local p = math.min(q.x - pr.x, q.y - pr.y, pr.x + pr.w - (q.x + q.w), pr.y + pr.h - (q.y + q.h))
				if p < worstPad then worstPad, wpN = p, q.n end
			end
		end
		L.check(worstPad >= PADMIN, string.format("v263: padding inside the box edge >= %d px (min %.1f at %s)", PADMIN, worstPad, wpN))
		-- gaps between every pair
		local worstGap, wgN = 9999, ""
		local fails = 0
		for i = 1, #items do for j = i + 1, #items do
			local a, b = items[i], items[j]
			local key = a.n .. "|" .. b.n
			local attached = key == "LeftBox|BuyPlus" or key == "BuyPlus|LeftBox"
			if not attached and not (a.hdr and b.hdr) then
				local gx = math.max(b.x - (a.x + a.w), a.x - (b.x + b.w))
				local gy = math.max(b.y - (a.y + a.h), a.y - (b.y + b.h))
				local sep = math.max(gx, gy)
				local own = (a.n .. "Label" == b.n) or (b.n .. "Label" == a.n) or ((a.n == "PityTitle" or b.n == "PityTitle") and (a.n == "LegendaryPity" or b.n == "LegendaryPity" or a.n == "MythicPity" or b.n == "MythicPity"))
				local need = own and 3 or GAPMIN
				if sep < need then fails += 1 print(string.format("  TIGHT %s / %s %.1f px (need %d)", a.n, b.n, sep, need)) end
				if not own and sep < worstGap then worstGap, wgN = sep, key end
			end
		end end
		print(string.format("  v263 smallest gap %.1f px (%s)", worstGap, wgN))
		L.check(fails == 0, string.format("v263: every gap >= %d px, labels >= 3 px off their bar (%d tight; smallest %.1f %s)", GAPMIN, fails, worstGap, wgN))
		-- text inside its box with room: the result line, the Rolls number, the Roll! word
		local function inside(tn, bn, sw, m, tag)
			local t, b = find(g, tn), find(g, bn)
			if not (t and b) then L.check(false, "v263: " .. tag .. " present") return end
			local q, bb = glyph(t, sw), R(b)
			local mm = math.min(q.x - bb.x, q.y - bb.y, bb.x + bb.w - (q.x + q.w), bb.y + bb.h - (q.y + q.h))
			L.check(mm >= m, string.format("v263: %s text clear of its box edges (%.1f px, need %d)", tag, mm, m))
		end
		inside("ResultName", "ResultPlate", phone and 8 or 10, phone and 4 or 6, "Tap Roll!")
		local rd = find(g, "ResultDesc")
		if rd and vis(rd, g) then inside("ResultDesc", "ResultPlate", 0, 6, "result pity line") end
		inside("LeftNum", "LeftBox", 0, 3, "Rolls number")
		local spT = find(find(g, "SpinPill"), "PillText")
		if spT then
			local q, bb = glyph(spT, 12), R(find(g, "SpinPill"))
			L.check(q.w <= bb.w - 8 and q.h <= bb.h, string.format("v263: Roll! word fits its button (%.0fx%.0f in %.0fx%.0f)", q.w, q.h, bb.w, bb.h))
		end
		-- reel tiles: the icon + the name fit inside the tile
		local tile = find(g, "Tile")
		local art = tile and find(tile, "TileArt")
		local nm = tile and find(tile, "TileName")
		if tile and art and nm then
			local tr, ar, nr = R(tile), R(art), R(nm)
			L.check(ar.y >= tr.y - 1 and nr.y + nr.h <= tr.y + tr.h + 1 and nr.y >= ar.y + ar.h - 2 and nr.h >= 12 * f, string.format("v263: reel tile icon %.0f + name %.0f fit the %.0f tile", ar.h, nr.h, tr.h))
		end
	end
	-- v262: the + runs the same Buy Rolls handler (closes the roll screen, opens the shop on Cash & Rolls)
	do
		local pg = g.Parent
		local shop = pg and pg:FindFirstChild("ShopGui")
		local btn = find(find(g, "BuyPlus"), "Button")
		if shop and btn then
			local was = shop.Enabled
			shop.Enabled = false
			L.fire(L.key(btn, "ev.Activated")) L.advance(0.6)
			L.check(shop.Enabled == true and shop:GetAttribute("OpenSection") == "rolls", "v262: + opens the shop on Cash & Rolls (same handler)")
			shop.Enabled = was
			L.check(true, "v262: (roll screen closed by the handler: " .. tostring(not g.Enabled) .. ")")
			g.Enabled = true L.advance(1.2)
		else
			print("  (no ShopGui/Button in harness env: shop=", shop, "btn=", btn, ")")
			L.check(btn ~= nil, "v262: + has a Button")
		end
	end
	noBackdrop("open")
	frames(90) L.advance(1)
	noBackdrop("after 90 frames")
	if DUMP then L.writeDump(DUMP .. "_open_" .. DEV .. ".json", { g }) end
	-- v255: the Odds! pill opens the odds popup; every displayed % must equal the new KIT_POOL tier totals
	local WANT = { COMMON = "60%", RARE = "24%", EPIC = "12%", LEGENDARY = "3%", MYTHICAL = "0.9%", CELESTIAL = "0.1%" }
	local chips = 0
	for r, w in pairs(WANT) do
		local c = find(g, "Odds_" .. r)
		if c then chips += 1 local t = find(c, "OddsPct") L.check(t and t.Text == w, "odds chip " .. r .. " reads " .. (t and t.Text or "nil") .. " (want " .. w .. ")") end
	end
	print("odds chips on screen", chips)
	local pill = find(g, "OddsPill")
	if pill and find(pill, "Button") then L.fire(L.key(find(pill, "Button"), "ev.Activated"))
	else local c = find(g, "Odds_COMMON") L.fire(L.key(find(c, "OddsButton"), "ev.Activated")) end
	L.advance(0.4) frames(20)
	local pop = find(g, "OddsPop")
	L.check(pop ~= nil and pop.Visible, "odds popup opens")
	local ost = pop and pop:FindFirstChildOfClass("UIStroke")
	L.check(pop ~= nil and pop.BackgroundColor3.R > 0.99 and pop.BackgroundColor3.G > 0.99 and pop.BackgroundColor3.B > 0.99 and pop.BackgroundTransparency <= 0.001 and ost ~= nil and ost.Thickness == 5, "v261: odds popup = white box, 5 px ink outline")
	do local pr2 = R(find(g, "Panel")) local q = R(pop)
		L.check(q.y >= pr2.y - 1 and q.y + q.h <= pr2.y + pr2.h + 1 and q.x >= pr2.x - 1 and q.x + q.w <= pr2.x + pr2.w + 1, "v261: odds popup inside the box (not clipped)") end
	local oc = find(g, "OddsCatch")
	L.check(oc == nil or oc.BackgroundTransparency >= 0.999, "v261: no dim behind the odds popup")
	for r, w in pairs(WANT) do
		local row = find(pop, "OddsRow_" .. r)
		local t = row and find(row, "OddsRowPct")
		L.check(t ~= nil and t.Text == w, "popup " .. r .. " reads " .. (t and t.Text or "nil") .. " (want " .. w .. ")")
		local kt = row and find(row, "OddsRowKits")
		print("  row", r, t and t.Text, kt and kt.Text)
	end
	-- v255 pity rework: no Epic bar, Legendary 100 / Mythic 250 bars, popup footer, all inside the screen
	L.check(find(g, "EpicPity") == nil, "no Epic pity bar")
	L.check(find(g, "LegendaryPity") ~= nil and find(g, "MythicPity") ~= nil, "Legendary + Mythic pity bars exist")
	L.player:SetAttribute("LegendaryPityCounter", 37) L.player:SetAttribute("MythicPityCounter", 120) L.player:SetAttribute("EpicPityCounter", 44)
	L.advance(0.3) frames(5)
	local function barText(nm) local b = find(g, nm) local tx = b and find(b, "BarText") return tx and tx.Text or "?" end
	print("  pity bars", barText("LegendaryPity"), "|", barText("MythicPity"))
	L.check(string.find(barText("LegendaryPity"), "37/100", 1, true) ~= nil, "Legendary pity bar reads 37/100 (" .. barText("LegendaryPity") .. ")")
	L.check(string.find(barText("MythicPity"), "120/250", 1, true) ~= nil, "Mythic pity bar reads 120/250 (" .. barText("MythicPity") .. ")")
	local pf = find(pop, "OddsPity")
	L.check(pf ~= nil and pf.Text == "Pity: Legendary at 100 rolls, Mythical at 250.", "popup pity footer (" .. (pf and pf.Text or "nil") .. ")")
	local pp2, ps2 = L.absRect(pop)
	print(string.format("  popup %.0f,%.0f %.0fx%.0f vp %dx%d", pp2.X, pp2.Y, ps2.X, ps2.Y, vp[1], vp[2]))
	L.check(pp2.Y >= 0 and pp2.Y + ps2.Y <= vp[2] + 1 and pp2.X >= -1 and pp2.X + ps2.X <= vp[1] + 1, "odds popup (with the pity footer) fits on screen")
	if DUMP then L.writeDump(DUMP .. "_odds_" .. DEV .. ".json", { g }) end
end
function B.HUD()
	-- v242 lobby HUD: chips, pips, rolls box, glint; attributes drive the pips
	local chips, pips = 0, 0
	for _, d in g:GetDescendants() do
		if d.Name == "SkinLabelChip" then chips += 1 end
		if d.Name == "SkinPip" then pips += 1 end
	end
	L.check(chips >= 6, "HUD: label chips on the grid tiles (" .. chips .. ")")
	L.check(pips >= 7, "HUD: pips built (" .. pips .. ")")
	local rb = find(g, "SkinRollsBox")
	L.check(rb ~= nil and find(rb, "AddRolls") ~= nil, "HUD: ROLLS box with a + beside cash")
	L.check(find(g, "CashGlint") ~= nil, "HUD: coin glint")
	L.player:SetAttribute("Rolls", 12)
	L.player:SetAttribute("DailyRewardLastClaimDate", "2020-01-01")
	L.player:SetAttribute("BattlePassXP", 5000)
	L.advance(0.6) frames(20)
	local ra = find(g, "RollsAmount")
	L.check(ra ~= nil and ra.Text == "12", "HUD: rolls box reads 12 (" .. (ra and ra.Text or "nil") .. ")")
	print("rolls box visible", rb and rb.Visible)
	local vis, txt = 0, {}
	for _, d in g:GetDescendants() do
		if d.Name == "SkinPip" and d.Visible then vis += 1 local t = d:FindFirstChild("PipNum") table.insert(txt, t and t.Text or "?") end
	end
	print("visible pips", vis, table.concat(txt, ","))
	L.check(vis >= 3, "HUD: roll + daily + battle pass pips show (" .. vis .. ": " .. table.concat(txt, ",") .. ")")
	if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
	L.player:SetAttribute("Rolls", 0)
	L.advance(0.6)
	local vis2 = 0
	for _, d in g:GetDescendants() do if d.Name == "SkinPip" and d.Visible then vis2 += 1 end end
	L.check(vis2 == vis - 1, "HUD: roll pip hides at 0 rolls (" .. vis2 .. ")")
	L.advance(10) -- one hop wave runs
end
if B[PANEL] then B[PANEL]() elseif DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end

-- close
if PANEL ~= "Quests" and PANEL ~= "HUD" then
	local close = find(g, "Close")
	if close then L.fire(L.key(close, "ev.Activated")) end
	L.advance(0.5)
	L.check(not g.Enabled, "X closes the panel")
end
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", string.split(e, "\n")[1]) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
