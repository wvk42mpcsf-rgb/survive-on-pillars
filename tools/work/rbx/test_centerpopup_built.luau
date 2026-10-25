-- test_centerpopup.luau <place.rbxl> <dev> CenterPopup <CenterPopupV2.lua> [dumpPrefix]  (copy of test_gui2 for the round centre popups)   (Tab, gui2 author lane, Oct 14 2026)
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


local newSrc = fs.readFile(NEWSRC)
L.check(string.find(newSrc, "gui2 lane", 1, true) ~= nil, "gui2 source loaded")
local otherFonts = 0
for f in string.gmatch(newSrc, "Enum%.Font%.(%w+)") do if f ~= "FredokaOne" then otherFonts += 1 print("font", f) end end
L.check(otherFonts == 0, "FredokaOne only in the source (" .. otherFonts .. " other fonts)")
-- a stand-in RoundUI build: CenterPopup + PopupText + PopupSubText + Sunburst (what RoundUILocalScript builds)
local function buildRoundUI(wrapped)
	local rui = roblox.Instance.new("ScreenGui") rui.Name = "RoundUI"
	local cp = roblox.Instance.new("Frame") cp.Name = "CenterPopup" cp.Visible = false cp.Parent = rui
	local sb = roblox.Instance.new("ImageLabel") sb.Name = "Sunburst" sb.Visible = false sb.Parent = cp
	local tx = roblox.Instance.new("TextLabel") tx.Name = "PopupText" tx.Text = "" tx.Font = Enum.Font.FredokaOne tx.Parent = cp
	local st = roblox.Instance.new("TextLabel") st.Name = "PopupSubText" st.Text = "" st.Visible = false st.Font = Enum.Font.FredokaOne st.Parent = cp
	if wrapped then L.wrap(rui).Parent = L.playerGui else rui.Parent = L.playerGui end
	return rui, cp, tx, st, sb
end
local rui, cp, tx, st, sb = buildRoundUI()
local sps = L.game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local ls = sps:FindFirstChild("CenterPopupV2")
L.check(ls ~= nil and ls.Source == newSrc, "BUILT place: StarterPlayerScripts.CenterPopupV2 installed with the gui2 source")
if not ls then ls = roblox.Instance.new("LocalScript") ls.Name = "CenterPopupV2" ls.Source = newSrc ls.Parent = sps end
L.runLocalScript(ls)
L.advance(0.5)
local g = L.playerGui:FindFirstChild("CenterPopupGUI")
L.check(g ~= nil and g.ResetOnSpawn == false, "CenterPopupGUI built (ResetOnSpawn false)")
local pop = find(g, "Popup")
L.check(pop and not pop.Visible, "starts hidden")
local function trigger(word, sub, keepVisible)
	L.wrap(st).Text = sub or "" L.wrap(st).Visible = sub ~= nil and sub ~= ""
	L.wrap(tx).Text = word
	L.wrap(sb).Visible = true
	L.wrap(cp).Visible = true
	L.advance(0.35) frames(12)
end
local function centreCheck(label)
	local pp, ps = L.absRect(pop)
	local cx, cy = pp.X + ps.X / 2, pp.Y + ps.Y / 2
	print(string.format("FIT CenterPopup %s %s centre %.1f,%.1f want %.1f,%.1f size %.0fx%.0f", label, DEV, cx, cy, vp[1] / 2, vp[2] * 0.38, ps.X, ps.Y))
	L.check(math.abs(cx - vp[1] / 2) <= 2, label .. string.format(": centred left/right (%.1f vs %.1f)", cx, vp[1] / 2))
	L.check(math.abs(cy - vp[2] * 0.38) <= 2, label .. ": at RoundUI's popup height (38 %)")
	-- the visible art (ribbon incl. tails / badge) inside the screen
	local l, rgt = 1e9, -1e9
	for _, n in { "TailL", "TailR", "Face", "Outer", "IconL", "IconR" } do
		local o = find(pop, n)
		if o and vis(o, g) then local op, os_ = L.absRect(o) l = math.min(l, op.X) rgt = math.max(rgt, op.X + os_.X) end
	end
	L.check(l >= -0.5 and rgt <= vp[1] + 0.5, label .. string.format(": inside the screen %.1f..%.1f", l, rgt))
end
local function textMin(label)
	local s = find(pop, "HudScale").Scale
	local small = 99
	for _, d in pop:GetDescendants() do
		if d:IsA("TextLabel") and d.Text ~= "" and vis(d, g) and not string.find(d.Name, "Drop", 1, true) then small = math.min(small, d.TextSize * s) end
	end
	print("smallest", label, small)
	L.check(small >= 11, label .. string.format(": text >= 11 px (%.1f)", small))
end
-- 1. countdown 3
trigger("3")
L.check(pop.Visible and vis(find(pop, "CountBadge"), g) and find(pop, "CountText").Text == "3", "3: count badge with 3")
L.check(not tx.Visible and not sb.Visible, "RoundUI's own popup word + rays kept hidden")
centreCheck("count")
textMin("count")
if DUMP then L.writeDump(DUMP .. "_count_" .. DEV .. ".json", { g }) end
-- 2. FIGHT! (word changes while the frame is up)
L.wrap(tx).Text = "FIGHT!" L.advance(0.35) frames(12)
L.check(vis(find(pop, "Ribbon"), g) and not vis(find(pop, "CountBadge"), g) and find(pop, "WordText").Text == "FIGHT!", "FIGHT!: ribbon")
L.check(vis(find(pop, "Burst"), g), "FIGHT!: comic burst behind")
centreCheck("fight")
textMin("fight")
if DUMP then L.writeDump(DUMP .. "_fight_" .. DEV .. ".json", { g }) end
-- 3. RoundUI hides it -> ours goes
L.wrap(cp).Visible = false L.advance(0.4)
L.check(not pop.Visible, "hides when RoundUI's popup ends")
-- 4. WATER IS RISING! fits
trigger("WATER IS RISING!")
L.check(find(pop, "WordText").TextSize >= 26, "long word fits the ribbon (" .. find(pop, "WordText").TextSize .. ")")
centreCheck("water")
if DUMP then L.writeDump(DUMP .. "_water_" .. DEV .. ".json", { g }) end
L.wrap(cp).Visible = false L.advance(0.4)
-- 5. ELIMINATED! with placing
trigger("ELIMINATED!", "#4 OF 12")
L.check(vis(find(pop, "SubChip"), g) and find(pop, "SubText").Text == "#4 OF 12", "ELIMINATED!: placing chip #4 OF 12")
centreCheck("elim")
textMin("elim")
scan(g, "CenterPopup")
if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
-- 6. RoundUI rebuild (respawn) with its carry-over: not re-slammed, still up
print("PRE", pop.Visible, find(pop, "PopScale").Scale)
pcall(function() L.wrap(rui):Destroy() end)
L.advance(0.3)
print("POSTDESTROY", pop.Visible)
local rui2, cp2, tx2, st2, sb2 = buildRoundUI(true)
L.advance(0.1)
L.wrap(st2).Text = "#4 OF 12" L.wrap(tx2).Text = "ELIMINATED!" L.wrap(cp2).Visible = true
L.advance(0.05)
print("CARRY", pop.Visible, find(pop, "PopScale").Scale)
L.check(pop.Visible and find(pop, "PopScale").Scale == 1, "carried over the rebuild without a second slam")
L.check(not tx2.Visible, "the rebuilt RoundUI's word is hidden too")
L.wrap(cp2).Visible = false L.advance(2.0)
L.check(not pop.Visible, "and hides when the rebuilt popup ends")
-- 7. GO! after the rebuild still works
L.wrap(tx2).Text = "GO!" L.wrap(st2).Text = "" L.wrap(cp2).Visible = true L.advance(0.35)
L.check(pop.Visible and find(pop, "CountText").Text == "GO!", "GO! on the rebuilt RoundUI")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", string.split(e, "\n")[1]) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
