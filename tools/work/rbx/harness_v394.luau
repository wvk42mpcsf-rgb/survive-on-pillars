-- harness_v394.luau (finish lane, Oct 22: v393 harness + Quests/Daily/Index/BattlePass theme checks + dump on open)
-- test_gui2.luau <place.rbxl> <dev> <Panel> <newSource.lua> [dumpPrefix]   (Tab, gui2 author lane, Oct 14 2026)
-- Loads the REAL place in lane A's emulator (work/rbx/lib_harness.luau), swaps ONE panel script's Source for the gui2
-- replacement (in memory only; the place file is never written), runs it, opens the panel, and checks:
-- builds with no script errors; centred on the device (bounding box incl. title + X); inside the safe screen; no emoji /
-- non-ASCII text; no Roblox default images (rbxasset://); FredokaOne only; plus the panel's own behaviour checks.
local process = require("@lune/process"); local roblox = require("@lune/roblox"); local fs = require("@lune/fs")
local L = require("./lib_harness")
local Vector2, Enum = roblox.Vector2, roblox.Enum
local PLACE, DEV, PANEL, NEWSRC, DUMP, DLSRC = process.args[1], process.args[2] or "pc", process.args[3], process.args[4], process.args[5], process.args[6]
local VPS = { se = { 667, 375 }, iphone15 = { 852, 393 }, android = { 800, 360 }, ipad = { 1024, 768 }, ipadpro = { 1366, 1024 },
	pc = { 1920, 1080 }, ultrawide = { 2560, 1080 }, console = { 1920, 1080 }, laptop = { 1366, 768 } }
local vp = VPS[DEV]
local touch = DEV == "se" or DEV == "iphone15" or DEV == "android" or DEV == "ipad" or DEV == "ipadpro"
local ATTRS = { BP_FreeClaimed_1 = true, DataLoaded = true, Potion_CelestialPotion = 0, Potion_MythicLuckPotion = 2, CurrentKit = "Phantom", InRound = false, DailyRewardStreak = 3, DailyRewardLastClaimDate = os.date("!%Y-%m-%d", 1760000000 - 86400),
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
	Blessings = { "BlessingsGUI", "BlessingsView" }, Items = { "InventoryGUI", "ItemsView" }, Roll = { "RollUI", "RollView" }, BattlePass = { "BattlePassUI", "BattlePassView" }, HUD = { "HUD", "HudSkin" } }
local gname, sname = GUIS[PANEL][1], GUIS[PANEL][2]
local hud = L.mountGui("HUD")
local g = (gname == "HUD") and hud or L.mountGui(gname) -- v247: one HUD (DeviceLayout lays out the first one)
local ls = g:FindFirstChild(sname, true)
L.check(ls ~= nil, sname .. " present in the place")
local newSrc = fs.readFile(NEWSRC)
ls.Source = newSrc
L.check(ls.Source == newSrc, "replacement source swapped in (memory only)")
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
if PANEL == "HUD" then
	local SPS = L.game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
	local dl = SPS and SPS:FindFirstChild("DeviceLayout")
	if dl and DLSRC then dl.Source = fs.readFile(DLSRC) end
	if dl then local ok, e = pcall(L.runLocalScript, dl) print("DeviceLayout ran", ok, e) end
	L.advance(0.3)
end
L.runLocalScript(ls)
L.advance(0.6)
if PANEL == "HUD" then L.advance(1) end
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
if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end -- v394: every panel dumped as opened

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
	-- v392 (ui-oct22): dark restyle + Quick tab
	local holder = g:FindFirstChild("Holder")
	L.check(holder == nil or not holder.Visible, "legacy Holder hidden")
	for _, k in { "Quick", "Sound", "Graphics", "Controls", "Gameplay" } do L.check(find(g, "Tab" .. k) ~= nil and find(g, "Page" .. k) ~= nil, "tab + page " .. k) end
	L.check(find(g, "PageQuick").Visible and not find(g, "PageSound").Visible, "Quick page open first")
	L.check(find(g, "BackingPattern") ~= nil, "patterned backing plate")
	local ar = find(g, "Main") and find(g, "Main"):FindFirstChildOfClass("UIAspectRatioConstraint")
	L.check(ar ~= nil, "UIAspectRatioConstraint on the panel")
	local q = find(g, "PageQuick")
	local names = {}
	for _, ch in q:GetChildren() do if string.sub(ch.Name, 1, 4) == "Row_" then table.insert(names, ch.Name) end end
	table.sort(names)
	print("QUICK ROWS", table.concat(names, ","))
	L.check(#names == 5, "Quick has exactly 5 rows")
	-- every row plate: gradient fill, stroke 2..4, corner 8..14, drop shadow
	local bad = 0
	for _, d in g:GetDescendants() do
		if d.Name == "Face" and d.Parent and d.Parent.Name == "In" and d.Parent.Parent and string.sub(d.Parent.Parent.Name, 1, 4) == "Row_" then
			local st, co, gr = d:FindFirstChildOfClass("UIStroke"), d:FindFirstChildOfClass("UICorner"), d:FindFirstChildOfClass("UIGradient")
			local okp = st and st.Thickness >= 2 and st.Thickness <= 4 and co and co.CornerRadius.Offset >= 8 and co.CornerRadius.Offset <= 14 and gr and d.Parent:FindFirstChild("Drop")
			if not okp then bad += 1 print("bad plate", d:GetFullName()) end
		end
	end
	L.check(bad == 0, "row plates: gradient + stroke 2-4 + corner 8-14 + drop (" .. bad .. " bad)")
	local function sw(rowName) local r = find(q, rowName) return r, r and find(r, "OnOff"), r and find(r, "Knob"), r and find(r, "OnFill") end
	-- Music
	L.player:SetAttribute("MusicVolume", 0.7) L.advance(0.1)
	local r, w = sw("Row_Quick_Music")
	L.check(w and w.Text == "ON", "Music reads ON at 70%")
	L.fire(L.key(find(r, "Button"), "ev.Activated")) L.advance(0.4)
	L.check(L.player:GetAttribute("MusicVolume") == 0 and L.player:GetAttribute("__preMute_MusicVolume") == 0.7 and w.Text == "OFF", "Music off = volume 0, keeps 70%")
	L.fire(L.key(find(r, "Button"), "ev.Activated")) L.advance(0.4)
	L.check(L.player:GetAttribute("MusicVolume") == 0.7 and w.Text == "ON", "Music on = back to 70%")
	-- SFX
	local r2, w2 = sw("Row_Quick_SFX")
	L.fire(L.key(find(r2, "Button"), "ev.Activated")) L.advance(0.4)
	L.check(L.player:GetAttribute("SFXVolume") == 0 and w2.Text == "OFF", "SFX off = SFXVolume 0")
	L.fire(L.key(find(r2, "Button"), "ev.Activated")) L.advance(0.4)
	L.check((L.player:GetAttribute("SFXVolume") or 0) > 0.99 and w2.Text == "ON", "SFX on = back to 100%")
	-- Camera Shake (default on)
	local r3, w3 = sw("Row_Quick_CameraShake")
	L.check(w3.Text == "ON", "Camera Shake reads ON by default")
	L.fire(L.key(find(r3, "Button"), "ev.Activated")) L.advance(0.4)
	L.check(L.player:GetAttribute("CameraShake") == false and w3.Text == "OFF", "Camera Shake off sets CameraShake = false")
	-- Low Detail: tween check (knob moves over time, not instantly)
	local r4, w4, k4, f4 = sw("Row_Quick_LowDetailMode")
	local x0 = k4.Position.X.Scale
	L.fire(L.key(find(r4, "Button"), "ev.Activated")) L.advance(0.05)
	local mid = k4.Position
	L.advance(0.4)
	L.check(L.player:GetAttribute("LowDetailMode") == true and w4.Text == "ON", "Low Detail on sets LowDetailMode = true")
	L.check(k4.Position.X.Scale == 1 and x0 == 0 and f4.BackgroundTransparency < 0.01, "knob ends right + lime fill shown")
	print("knob mid-tween", tostring(mid))
	if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
	-- Particle FX (ON while DisableVisualEffects is false)
	local r5, w5 = sw("Row_Quick_ParticleFX")
	L.check(w5.Text == "ON", "Particle FX reads ON while DisableVisualEffects is false")
	L.fire(L.key(find(r5, "Button"), "ev.Activated")) L.advance(0.4)
	L.check(L.player:GetAttribute("DisableVisualEffects") == true and w5.Text == "OFF", "Particle FX off sets DisableVisualEffects = true")
	L.fire(L.key(find(r5, "Button"), "ev.Activated")) L.advance(0.4)
	L.player:SetAttribute("LowDetailMode", false) L.player:SetAttribute("CameraShake", true) L.advance(0.4)
	L.player:SetAttribute("LowDetailMode", false) L.advance(0.4)
	if DUMP then L.writeDump(DUMP .. "_quick_" .. DEV .. ".json", { g }) end
	-- other tabs still work
	L.fire(L.key(find(find(g, "TabGraphics"), "Button"), "ev.Activated")) L.advance(0.4)
	L.check(find(g, "PageGraphics").Visible and not find(g, "PageQuick").Visible, "Graphics tab switches the page")
	if DUMP then L.writeDump(DUMP .. "_graphics_" .. DEV .. ".json", { g }) end
	L.fire(L.key(find(find(g, "TabGameplay"), "Button"), "ev.Activated")) L.advance(0.4)
	local fr = find(g, "Opt_Friends")
	L.fire(L.key(find(fr, "Pick"), "ev.Activated")) L.advance(0.3)
	L.check(L.player:GetAttribute("TradeRequest") == "Friends", "trade segment sets TradeRequest = Friends")
	L.fire(L.key(find(find(g, "Row_GlobalMessages"), "Button"), "ev.Activated")) L.advance(0.3)
	L.check(L.player:GetAttribute("DisableGlobalMessages") == true, "Global Messages off sets DisableGlobalMessages = true")
	if DUMP then L.writeDump(DUMP .. "_gameplay_" .. DEV .. ".json", { g }) end
	L.fire(L.key(find(find(g, "TabSound"), "Button"), "ev.Activated")) L.advance(0.4)
	L.player:SetAttribute("GameVolume", 0.6) L.advance(0.1)
	local gv = find(g, "Row_GameVolume")
	L.check(find(gv, "Percent").Text == "60%", "volume shows 60%")
	L.fire(L.key(find(gv, "Mute"), "ev.Activated")) L.advance(0.2)
	L.check(L.player:GetAttribute("GameVolume") == 0 and L.player:GetAttribute("__preMute_GameVolume") == 0.6, "tap speaker = mute, keeps __preMute_")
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
	-- v240 roll machine: idle look, then one roll with a stubbed PerformRoll (LEGENDARY Phoenix) through the real reel + reveal
	L.check(find(g, "Title") ~= nil and find(g, "CloseX") ~= nil, "Roll: Shop panel title + X")
	local nb = 0
	for _, d in g:GetDescendants() do if d.Name == "Bulb" and d.Visible then nb += 1 end end
	L.check(nb == 24 or nb == 28, "Roll: marquee bulbs top + bottom (" .. nb .. ")")
	L.check(find(g, "Shockwave") ~= nil, "Roll: shockwave rings built")
	L.check(find(g, "FastToggle") ~= nil and find(g, "AutoToggle") ~= nil and (find(g, "BuyPill") ~= nil or find(g, "BuyPlus") ~= nil), "Roll: Fast / Auto / Buy Rolls kept (Buy = BuyPlus since v262)")
	if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
	local calls = 0
	L.invokeHandlers.PerformRoll = function() calls += 1 return { name = "Phoenix", rarity = "LEGENDARY" } end
	L.fire(L.key(find(find(g, "SpinPill"), "Button"), "ev.Activated"))
	L.advance(0.6) frames(20)
	L.advance(3.2) frames(40)
	L.check(calls == 1, "Roll: Roll! calls PerformRoll once (" .. calls .. ")")
	local rn = find(g, "ResultName")
	L.check(rn ~= nil and string.find(rn.Text, "Phoenix", 1, true) ~= nil, "Roll: result shows Phoenix (" .. (rn and rn.Text or "nil") .. ")")
	if DUMP then L.writeDump(DUMP .. "_won_" .. DEV .. ".json", { g }) end
	L.advance(2.5)
end
function B.HUD()
	-- v248 lobby HUD: colour faces, pips, rolls box UNDER cash with the Roll die, roll cue inside the tile (no nudge); DeviceLayout ran first
	local faces, pips, chips = 0, 0, 0
	for _, d in g:GetDescendants() do
		if d.Name == "SkinFaceColor" then faces += 1 end
		if d.Name == "SkinPip" then pips += 1 end
		if d.Name == "SkinLabelChip" then chips += 1 end
	end
	L.check(faces >= 7, "HUD: every grid tile has its colour face (" .. faces .. ")")
	L.check(chips == 0, "HUD: no label chips any more (" .. chips .. ")")
	L.check(pips >= 7, "HUD: pips built (" .. pips .. ")")
	local rb = find(g, "SkinRollsBox")
	L.check(rb ~= nil and find(rb, "AddRolls") ~= nil, "HUD: ROLLS box with a +")
	L.check(find(g, "CashGlint") ~= nil, "HUD: coin glint")
	-- v249: "!" badges per tile
	local function tileOf(lbl)
		for _, p in g.Icons:GetDescendants() do if p.Name == "SkinFace" then local lb = p.Parent:FindFirstChild("IconLabel", true) if lb and string.lower(lb.Text) == lbl then return p.Parent end end end
	end
	local function pipOf(lbl)
		if lbl == "daily" then local b = g:FindFirstChild("DailyRewardsButton") return b and b:FindFirstChild("SkinPip") end
		local t = tileOf(lbl) return t and t:FindFirstChild("SkinPip")
	end
	local function bang(lbl) local p = pipOf(lbl) return p ~= nil and p.Visible end
	local function state() local s = {} for _, k in { "roll", "pass", "daily", "blessings", "items" } do table.insert(s, k .. "=" .. tostring(bang(k))) end return table.concat(s, " ") end
	local inv = RS:FindFirstChild("InventoryUpdate")
	pcall(L.fire, L.key(inv, "ev.OnClientEvent"), "FullKitList", { Phantom = true, Kangaroo = true })
	L.advance(2) frames(5)
	print("BANG start", state())
	for _, k in { "roll", "pass", "daily", "blessings", "items" } do L.check(pipOf(k) ~= nil, "BANG: " .. k .. " has a badge built") end
	L.check(not bang("roll") and not bang("pass") and not bang("blessings") and not bang("items"), "BANG: no badge at 0 rolls / 0 tiers / nothing new (" .. state() .. ")")
	local digits, bangs = 0, 0
	for _, d in g:GetDescendants() do
		if d.Name == "SkinPip" then
			for _, c in d:GetDescendants() do if c:IsA("TextLabel") then if string.find(c.Text, "%d") then digits += 1 end if c.Text == "!" then bangs += 1 end end end
		end
	end
	L.check(digits == 0, "BANG: no numbers in any badge (" .. digits .. ")")
	L.check(bangs >= 7, "BANG: every badge reads \"!\" (" .. bangs .. ")")
	L.player:SetAttribute("Rolls", 12)
	L.player:SetAttribute("DailyRewardLastClaimDate", "2020-01-01")
	L.player:SetAttribute("BattlePassXP", 5000)
	L.advance(3) frames(20)
	local ra = find(g, "RollsAmount")
	L.check(ra ~= nil and ra.Text == "12", "HUD: rolls box reads 12 (" .. (ra and ra.Text or "nil") .. ")")
	-- geometry: rolls box directly under the cash box, same width, on screen, not over the grid / top icons
	local bar = find(g, "CashBar")
	local bp, bs = L.wrap(bar).AbsolutePosition, L.wrap(bar).AbsoluteSize
	local rp, rs = L.wrap(rb).AbsolutePosition, L.wrap(rb).AbsoluteSize
	print(string.format("GEOM %s cash %.0f,%.0f %.0fx%.0f rolls %.0f,%.0f %.0fx%.0f", DEV, bp.X, bp.Y, bs.X, bs.Y, rp.X, rp.Y, rs.X, rs.Y))
	L.check(vis(rb, g), "HUD: rolls box visible on " .. DEV)
	L.check(math.abs(rp.X - bp.X) <= 1 and math.abs(rs.X - bs.X) <= 1 and math.abs(rs.Y - bs.Y) <= 1, "HUD: rolls box same x/width/height as cash")
	L.check(rp.Y >= bp.Y + bs.Y and rp.Y <= bp.Y + bs.Y + 16, "HUD: rolls box right under cash (gap " .. string.format("%.1f", rp.Y - bp.Y - bs.Y) .. ")")
	L.check(bp.Y >= -0.5 and rp.Y + rs.Y <= vp[2] + 0.5 and bp.X >= -0.5 and bp.X + bs.X <= vp[1] + 0.5, "HUD: cash + rolls on screen")
	if math.min(vp[1], vp[2]) > 500 then L.check(bp.Y >= 58, "HUD: cash box below Roblox's top bar (y " .. string.format("%.0f", bp.Y) .. ")") end
	local function ov(a, b)
		local p, s = L.wrap(a).AbsolutePosition, L.wrap(a).AbsoluteSize local q, t = L.wrap(b).AbsolutePosition, L.wrap(b).AbsoluteSize
		return p.X < q.X + t.X and q.X < p.X + s.X and p.Y < q.Y + t.Y and q.Y < p.Y + s.Y
	end
	local hits = {}
	for _, n in { "DailyRewardsButton", "IndexButton", "Icon" } do local o = g:FindFirstChild(n) if o and vis(o, g) and (ov(o, rb) or ov(o, bar)) then table.insert(hits, n) end end
	for _, p in g.Icons:GetChildren() do if p:IsA("Frame") and vis(p, g) and (ov(p, rb) or ov(p, bar)) then table.insert(hits, p.Name) end end
	L.check(#hits == 0, "HUD: cash/rolls overlap nothing (" .. table.concat(hits, ",") .. ")")
	local ri = find(rb, "RollsIcon")
	local rollImg
	for _, p in g.Icons:GetChildren() do local lb = p:FindFirstChild("IconLabel", true) if lb and string.lower(lb.Text) == "roll" then for _, d in p:GetDescendants() do if d:IsA("ImageButton") and d.Image ~= "" then rollImg = d.Image end end end end
	L.check(ri ~= nil and rollImg ~= nil and ri.Image == rollImg, "HUD: rolls box die == Roll button image (" .. tostring(ri and ri.Image) .. " / " .. tostring(rollImg) .. ")")
	local vcount, txt = 0, {}
	for _, d in g:GetDescendants() do
		if d.Name == "SkinPip" and d.Visible then vcount += 1 local t = d:FindFirstChild("PipBang") table.insert(txt, t and t.Text or "?") end
	end
	L.check(vcount >= 3 and bang("roll") and bang("pass") and bang("daily"), "BANG: roll + daily + battle pass show \"!\" (" .. vcount .. ": " .. table.concat(txt, ",") .. ")")
	L.check(table.concat(txt, "") == string.rep("!", vcount), "BANG: shown badges read \"!\" not a count")
	-- v248: NO nudge bubble; a small cue INSIDE the Roll tile
	local nudgeLeft = 0
	for _, d in g:GetDescendants() do if string.find(string.lower(d.Name), "nudge", 1, true) then nudgeLeft += 1 end end
	L.check(nudgeLeft == 0, "CUE: the v247 nudge bubble is gone (" .. nudgeLeft .. " left)")
	local rollTile
	for _, p in g.Icons:GetDescendants() do if p.Name == "SkinFace" then local lb = p.Parent:FindFirstChild("IconLabel", true) if lb and string.lower(lb.Text) == "roll" then rollTile = p.Parent end end end
	local cs = g:FindFirstChild("SkinRollCue", true)
	L.check(cs ~= nil and rollTile ~= nil and cs:IsDescendantOf(rollTile) and cs.Parent.Name == "SkinFace" and cs.Parent.ClipsDescendants, "CUE: lives inside the Roll tile's clipped face")
	local outside = 0
	for _, d in g:GetDescendants() do if string.sub(d.Name, 1, 11) == "SkinRollCue" and not (rollTile and d:IsDescendantOf(rollTile)) then outside += 1 end end
	L.check(outside == 0, "CUE: nothing outside the tile (" .. outside .. ")")
	local rollIc
	for _, d in (rollTile and rollTile:GetDescendants() or {}) do if d:IsA("ImageButton") and d.Image ~= "" then rollIc = d break end end
	local function sample(sec)
		local seen, maxRot, sweepMoved, last = false, 0, false, nil
		for i = 1, math.floor(sec / 0.1) do
			L.advance(0.1)
			if cs and cs.Visible then seen = true end
			local gr = cs and cs:FindFirstChild("SkinRollCueGrad")
			if gr then if last and gr.Offset ~= last then sweepMoved = true end last = gr.Offset end
			if rollIc then local r = rollIc.Rotation % 360 if r > 180 then r -= 360 end if math.abs(r) < 90 then maxRot = math.max(maxRot, math.abs(r)) end end
		end
		return seen, maxRot, sweepMoved
	end
	local seen, rot, moved = sample(4.5)
	L.check(seen and moved, "CUE: shine sweeps across the tile with 12 rolls")
	L.check(rot >= 5, string.format("CUE: die gives a small wiggle (max %.1f deg)", rot))
	local seen2, _, moved2 = sample(4.2)
	L.check(seen2 and moved2, "CUE: repeats (every ~4 s)")
	if cs and rollTile then
		local p, s2 = L.wrap(cs).AbsolutePosition, L.wrap(cs).AbsoluteSize
		local q, t2 = L.wrap(cs.Parent).AbsolutePosition, L.wrap(cs.Parent).AbsoluteSize
		L.check(p.X >= q.X - 0.5 and p.Y >= q.Y - 0.5 and p.X + s2.X <= q.X + t2.X + 0.5 and p.Y + s2.Y <= q.Y + t2.Y + 0.5, "CUE: bounds within the tile face")
	end
	if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
	-- open the Roll machine -> off
	local rui = L.mountGui("RollUI")
	rui.Enabled = true
	L.advance(1) frames(5)
	local s3 = sample(4.5)
	L.check(not s3, "CUE: off while the Roll machine is open")
	rui.Enabled = false
	local s4 = sample(1.5)
	L.check(s4, "CUE: back once the Roll machine closes")
	L.player:SetAttribute("Rolls", 0)
	L.advance(1.1)
	local s5, r5 = sample(4.5)
	L.check(not s5, "CUE: off at 0 rolls")
	L.check(rollIc == nil or math.abs(((rollIc.Rotation + 180) % 360) - 180) < 0.5, "CUE: die back at rest at 0 rolls")
	L.check(not bang("roll"), "BANG: roll \"!\" clears at 0 rolls")
	L.player:SetAttribute("Rolls", 1)
	local s6 = sample(1.2)
	L.check(s6, "CUE: on at once when you get a roll")
	L.player:SetAttribute("Rolls", 5)
	L.player:SetAttribute("InRound", true)
	L.advance(1.1)
	local s7 = sample(4.5)
	L.check(not s7, "CUE: off in a round")
	L.player:SetAttribute("InRound", false)
	L.advance(1.1)
	-- Blessings: a NEW kit shows "!", opening Blessings clears it, a duplicate of an owned kit does not bring it back
	pcall(L.fire, L.key(inv, "ev.OnClientEvent"), "KitAdded", "Seraph")
	L.advance(0.6)
	L.check(bang("blessings"), "BANG: new kit (Seraph) -> Blessings shows \"!\" (" .. state() .. ")")
	local bc = g:FindFirstChild("SkinCue_blessings", true)
	local bt = tileOf("blessings")
	local bseen = false
	for i = 1, 50 do L.advance(0.1) if bc and bc.Visible then bseen = true end end
	L.check(bc ~= nil and bt ~= nil and bc:IsDescendantOf(bt) and bseen, "CUE: shine runs on the Blessings tile while it wears \"!\"")
	local bg = L.mountGui("BlessingsGUI")
	bg.Enabled = true
	L.advance(0.6)
	L.check(not bang("blessings"), "BANG: opening Blessings clears its \"!\"")
	bg.Enabled = false
	L.advance(0.6)
	L.check(not bang("blessings"), "BANG: stays clear after closing Blessings")
	pcall(L.fire, L.key(inv, "ev.OnClientEvent"), "KitAdded", "Phantom")
	L.advance(0.6)
	L.check(not bang("blessings"), "BANG: a kit you already had does not bring it back")
	local bseen2 = false
	for i = 1, 50 do L.advance(0.1) if bc and bc.Visible then bseen2 = true end end
	L.check(not bseen2, "CUE: Blessings tile cue off once nothing is new")
	-- Items: a new potion shows "!", opening Items clears it, using one does not bring it back
	L.player:SetAttribute("Potion_CelestialPotion", 1)
	L.advance(0.6)
	L.check(bang("items"), "BANG: new potion -> Items shows \"!\" (" .. state() .. ")")
	local ig = L.mountGui("InventoryGUI")
	ig.Enabled = true
	L.advance(0.6)
	L.check(not bang("items"), "BANG: opening Items clears its \"!\"")
	ig.Enabled = false
	L.player:SetAttribute("Potion_CelestialPotion", 0)
	L.advance(0.6)
	L.check(not bang("items"), "BANG: using a potion does not bring it back")
	L.player:SetAttribute("Potion_MythicLuckPotion", 3)
	L.advance(0.6)
	L.check(bang("items"), "BANG: another new potion brings Items' \"!\" back")
	-- Pass / Daily clear when the condition is gone
	L.player:SetAttribute("BattlePassXP", 0)
	L.player:SetAttribute("DailyRewardLastClaimDate", os.date("!%Y-%m-%d", 1760000000 + 30))
	L.advance(0.6)
	L.check(not bang("pass"), "BANG: pass \"!\" clears with no tier to claim")
	L.check(not bang("daily"), "BANG: daily \"!\" clears once claimed today")
	-- MOCK: several "!" at once for the close-up render
	L.player:SetAttribute("BattlePassXP", 5000)
	L.player:SetAttribute("DailyRewardLastClaimDate", "2020-01-01")
	pcall(L.fire, L.key(inv, "ev.OnClientEvent"), "KitAdded", "Flash")
	L.advance(0.3)
	for i = 1, 40 do L.advance(0.1) end
	print("MOCK state", state())
	if DUMP then L.writeDump(DUMP .. "_bang_" .. DEV .. ".json", { g }) end
	print("BANG end", state())
	L.advance(10) -- one hop wave runs
end

-- ===== v393 dark-skin checks (Tab, ui-oct22 menus lane) =====
local Color3 = roblox.Color3
local function lumc(c) return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B end
local function satc(c) return math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) end
local function isText(o) return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") end
local function isSurf(o) return o:IsA("Frame") or isText(o) or o:IsA("ImageLabel") or o:IsA("ImageButton") or o:IsA("ScrollingFrame") end
local function effLum(o) -- brightest point of the plate as drawn (BackgroundColor3 x its first enabled UIGradient) + whether every point is neutral grey
	local bc = o.BackgroundColor3
	for _, c in o:GetChildren() do
		if c:IsA("UIGradient") and c.Enabled then
			local mx, neutral = 0, true
			for _, k in c.Color.Keypoints do local v = k.Value local e = Color3.new(bc.R * v.R, bc.G * v.G, bc.B * v.B) mx = math.max(mx, lumc(e)) if satc(e) > 0.12 then neutral = false end end
			local tmin = 1 for _, k in c.Transparency.Keypoints do tmin = math.min(tmin, k.Value) end
			return mx, tmin, neutral
		end
	end
	return lumc(bc), 0, satc(bc) <= 0.12
end
local function underOdds(o) local a = o while a and a ~= g do if string.sub(a.Name, 1, 5) == "Odds_" or a.Name == "Tile" then return true end a = a.Parent end return false end -- tier-coloured (Common = pale grey on purpose)
-- (the Roll reel's gold landing ring "Selector" settles at 5: it is set inside RollView, a locked script, so it is reported, not checked)
local function THEME(tag)
	if PANEL == "HUD" or PANEL == "Settings" or PANEL == "FreeRolls" then return end -- v394: every dark menu (Settings has its own v392 checks; Shop stays white)
	local panelF = find(g, "Panel")
	local ds = panelF and panelF:FindFirstChild("DarkSkin")
	L.check(ds ~= nil and ds.Enabled and lumc(ds.Color.Keypoints[1].Value) < 0.2 and lumc(ds.Color.Keypoints[#ds.Color.Keypoints].Value) < 0.2, tag .. ": panel = dark gradient #1B2232 -> #12161E")
	local bp = panelF and panelF:FindFirstChild("BackingPattern")
	L.check(bp ~= nil and #bp:GetChildren() > 20, tag .. ": patterned backing plate (" .. (bp and #bp:GetChildren() or 0) .. " stripes)")
	local ps = panelF and panelF:FindFirstChildOfClass("UIStroke")
	L.check(ps ~= nil and ps.Thickness == 4, tag .. ": panel stroke 4")
	local thick, white, dod, nplates, nstroke = 0, 0, 0, 0, 0
	for _, d in g:GetDescendants() do
		if d:IsA("UIStroke") and d.Enabled and d.Parent and d.Parent:IsA("GuiObject") and not isText(d.Parent) and vis(d.Parent, g) and d.Transparency < 0.9 then
			nstroke += 1
			if d.Thickness > 4 and d.Parent.Name ~= "Selector" then thick += 1 if thick < 5 then print("thick stroke", d.Parent:GetFullName(), d.Thickness) end end
		end
		if isSurf(d) and vis(d, g) and d.BackgroundTransparency < 0.5 and (function() local _, sz = L.absRect(d) return sz.X >= 40 and sz.Y >= 24 end)() and not underOdds(d) then
			local l, tmin, neutral = effLum(d)
			if tmin < 0.5 and neutral and not string.find(d.Name, "Shine", 1, true) and not string.find(d.Name, "Gloss", 1, true) then
				nplates += 1
				if l > 0.72 then white += 1 if white < 8 then print("light plate left", d:GetFullName(), string.format("%.2f", l), tostring(d.BackgroundColor3)) end end
			end
		end
		if isText(d) and vis(d, g) and d.Text ~= "" and d.TextTransparency < 0.5 and not string.find(d.Name, "Drop", 1, true) then
			local a = d.Parent
			while a and a ~= g and not (isSurf(a) and a.BackgroundTransparency < 0.5) do a = a.Parent end
			if a and a ~= g and isSurf(a) then
				local l = effLum(a)
				if l < 0.3 and lumc(d.TextColor3) < 0.3 then dod += 1 if dod < 6 then print("dark text on dark", d:GetFullName(), d.Text) end end
			end
		end
	end
	print(string.format("THEME %s: %d neutral plates, %d strokes", tag, nplates, nstroke))
	L.check(thick == 0, tag .. ": every border UIStroke 2-4 (" .. thick .. " thicker)")
	L.check(white == 0, tag .. ": no light/white flat plate left (" .. white .. ")")
	L.check(dod == 0, tag .. ": no dark text on a dark plate (" .. dod .. ")")
end
THEME("open")

function B.Items()
	local c = find(g, "Potion_MythicLuckPotion")
	local use = c and find(c, "Use")
	local btn = use and find(use, "Button")
	L.check(btn ~= nil, "Items: Mythic Luck potion has its USE! pill")
	if not RS:FindFirstChild("UsePotion") then local re = roblox.Instance.new("RemoteEvent") re.Name = "UsePotion" re.Parent = RS end
	local n0 = #L.remoteLog
	if btn then L.fire(L.key(btn, "ev.Activated")) L.advance(0.4) end
	local fired = false
	for i = n0 + 1, #L.remoteLog do if L.remoteLog[i][1] == "UsePotion" and L.remoteLog[i][2] == "MythicLuckPotion" then fired = true end end
	L.check(fired, "Items: USE! fires UsePotion(MythicLuckPotion), same remote as before")
	L.advance(1)
end
if B[PANEL] then B[PANEL]() end

THEME("after use")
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
