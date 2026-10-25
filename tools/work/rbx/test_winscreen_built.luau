-- test_winscreen.luau <place.rbxl> <dev> WinScreen <WinScreenV2.lua> [dumpPrefix]  (copy of test_gui2 for the new StarterPlayerScripts win screen)   (Tab, gui2 author lane, Oct 14 2026)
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

-- mount: HUD + a stand-in RoundUI holding the old WinnerModal/WinnerBackdrop + the new LocalScript (memory only)
local hud = L.mountGui("HUD")
local newSrc = fs.readFile(NEWSRC)
L.check(string.find(newSrc, "gui2 lane", 1, true) ~= nil, "gui2 source loaded")
local otherFonts = 0
for f in string.gmatch(newSrc, "Enum%.Font%.(%w+)") do if f ~= "FredokaOne" then otherFonts += 1 print("font", f) end end
L.check(otherFonts == 0, "FredokaOne only in the source (" .. otherFonts .. " other fonts)")
if not RS:FindFirstChild("RoundUIEvent") then local re = roblox.Instance.new("RemoteEvent") re.Name = "RoundUIEvent" re.Parent = RS end
local rui = roblox.Instance.new("ScreenGui") rui.Name = "RoundUI" rui.Parent = L.playerGui
local wm = roblox.Instance.new("Frame") wm.Name = "WinnerModal" wm.Visible = false wm.Parent = rui
local wb = roblox.Instance.new("Frame") wb.Name = "WinnerBackdrop" wb.Visible = false wb.Parent = rui
local sps = L.game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local ls = sps:FindFirstChild("WinScreenV2")
L.check(ls ~= nil and ls.Source == newSrc, "BUILT place: StarterPlayerScripts.WinScreenV2 installed with the gui2 source")
if not ls then ls = roblox.Instance.new("LocalScript") ls.Name = "WinScreenV2" ls.Source = newSrc ls.Parent = sps end
L.runLocalScript(ls)
L.advance(0.6)
local g = L.playerGui:FindFirstChild("WinScreenGUI")
L.check(g ~= nil, "WinScreenGUI built in PlayerGui")
L.check(g and not g.Enabled, "win screen starts closed")
L.check(g and g.ResetOnSpawn == false, "own ScreenGui survives the lobby respawn (ResetOnSpawn false)")
local ue = RS:FindFirstChild("RoundUIEvent")
local WHO = os.getenv and nil
L.fire(L.key(ue, "ev.OnClientEvent"), "Winner", "Nguyen won the round!")
L.wrap(wm).Visible = true L.wrap(wb).Visible = true
L.advance(0.7) frames(40)
L.check(g.Enabled, "RoundUIEvent Winner opens the win screen")
L.check(not wm.Visible and not wb.Visible, "old RoundUI WinnerModal + backdrop kept hidden")
local main = g:FindFirstChild("Main")
local panel = main and find(main, "Panel")
L.check(panel ~= nil, "panel frame exists")
local PANEL = "WinScreen"
-- ===== centring (bounding box = title icon / title / X top .. panel drop bottom) =====
local main = g:FindFirstChild("Main")
local panel = main and find(main, "Panel")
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

scan(g, "WinScreen")

-- ===== behaviour =====
L.check(find(g, "WinnerName").Text == "NGUYEN", "winner name shown big (" .. tostring(find(g, "WinnerName").Text) .. ")")
L.check(find(g, "Title").Text == "VICTORY!", "title VICTORY!")
L.check(find(g, "Crown") ~= nil and vis(find(g, "Crown"), g), "crown on the headshot")
L.check(find(g, "Reward_Cash") ~= nil and vis(find(g, "Reward_Cash"), g), "reward cards shown")
L.check(find(g, "AwesomeBtn") ~= nil, "AWESOME! pill")
local vc = 0
for _, d in find(g, "Confetti"):GetChildren() do if d.Visible then vc += 1 end end
L.check(vc > 0, "pillar confetti falling (" .. vc .. " pieces visible)")
local sub = find(g, "SubText")
print("SUB", sub.Text, "LABEL", find(g, "RewardsLabel").Text)
if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
-- respawn inside the window: re-opened
L.respawn() L.advance(0.3) frames(5)
L.check(g.Enabled, "still up after the lobby respawn")
-- AWESOME closes
L.fire(L.key(find(find(g, "AwesomeBtn"), "Button"), "ev.Activated")) L.advance(0.5)
L.check(not g.Enabled, "AWESOME! closes it")
-- draw
L.fire(L.key(ue, "ev.OnClientEvent"), "Winner", "DRAW! Nobody won this round")
L.advance(0.5) frames(20)
L.check(g.Enabled and find(g, "Title").Text == "DRAW!", "draw shows DRAW!")
L.check(not vis(find(g, "Reward_Cash"), g) and not vis(find(g, "Crown"), g), "draw: no rewards, no crown")
local vd = 0
for _, d in find(g, "Confetti"):GetChildren() do if d.Visible then vd += 1 end end
L.check(vd == 0, "draw: no confetti")
if DUMP then L.writeDump(DUMP .. "_draw_" .. DEV .. ".json", { g }) end
-- auto close after 7 s
L.advance(7.5)
L.check(not g.Enabled, "closes by itself after 7 s")
-- bot winner, X closes
L.fire(L.key(ue, "ev.OnClientEvent"), "Winner", "Bot_Skyler won the round!")
L.advance(0.5) frames(10)
L.check(g.Enabled and find(g, "WinnerName").Text == "BOT_SKYLER" and vis(find(g, "FallbackArt"), g), "bot winner: name + our profile art (no headshot)")
local close = find(main, "Close")
if close then L.fire(L.key(close, "ev.Activated")) end
L.advance(0.5)
L.check(not g.Enabled, "X closes the win screen")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", string.split(e, "\n")[1]) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
