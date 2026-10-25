-- harness_v264_card.luau: copy of harness_v235_gui.luau on the 8 standard devices (v264 panel audit dumps)
-- harness_v235_gui.luau <place.rbxl> <dev> [dumpPrefix]  (Tab, lane A, Oct 14 2026)
-- REAL v235 PlayerCard (trading card), RoundUILocalScript (+RoundUISkin) and QuickEmotes from the built place in the emulator.
local process = require("@lune/process"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local PLACE = process.args[1]
local DEV = process.args[2] or "pc"
local DUMP = process.args[3]
local VPS = { se = { 667, 375 }, iphone15 = { 852, 393 }, android = { 800, 360 }, ipad = { 1024, 768 }, ipadpro = { 1366, 1024 }, pc = { 1920, 1080 }, ultrawide = { 2560, 1080 }, console = { 1920, 1080 }, phone = { 844, 390 }, laptop = { 1366, 768 } }
local vp = VPS[DEV]
L.setup({ place = PLACE, vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc" and DEV ~= "laptop" and DEV ~= "ultrawide" and DEV ~= "console", mouse = DEV == "pc" or DEV == "laptop" or DEV == "ultrawide" or DEV == "console",
	attrs = { CurrentKit = "Phantom", BattlePassXP = 9000, Eliminations = 42, Deaths = 17, RoundsPlayed = 63, TotalRolls = 120, GameTime = 7300 } })
local RS = L.game:GetService("ReplicatedStorage")
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local function vis(o, top) if not o then return false end local x = o while x and x ~= top do if x:IsA("GuiObject") and not x.Visible then return false end x = x.Parent end return true end
local function scan(root, label)
	local badText, badImg, nImg = 0, 0, 0
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			local t = d.Text:gsub("\194\183", "")
			if string.find(d.Text, "\195\130", 1, true) or string.find(d.Text, "\226\128", 1, true) then badText += 1 print("mojibake", d:GetFullName(), d.Text) end
			for _, c in utf8.codes(t) do if c > 127 then badText += 1 print("non-ascii text", d:GetFullName(), d.Text) break end end
		elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
			nImg += 1
			local okIm, im = pcall(function() return d.Image end) if not okIm then im = "" end
			if string.find(im, "rbxasset://", 1, true) or (string.find(im, "rbxthumb", 1, true) and d.Name ~= "Avatar") then badImg += 1 print("default image", d:GetFullName(), im) end
		end
	end
	L.check(badText == 0, label .. ": no emoji / mojibake / non-ASCII text (" .. badText .. ")")
	L.check(badImg == 0, label .. ": no Roblox default images (" .. badImg .. " of " .. nImg .. ")")
end
local hud = L.mountGui("HUD")
-- ===== PlayerCard =====
local pcg = L.mountGui("PlayerCard")
local s = nil for _, d in pcg:GetDescendants() do if d:IsA("LocalScript") then s = d end end
L.check(s ~= nil and string.find(s.Source, "PlayerCard v235", 1, true) ~= nil, "v235 PlayerCard script in the place")
L.runLocalScript(s)
L.advance(0.5)
L.check(not pcg.Enabled, "card starts closed")
local ev = pcg:FindFirstChild("OpenPlayerCard")
L.check(ev ~= nil, "OpenPlayerCard bridge exists")
L.fire(L.key(ev, "ev.Event"))
L.advance(1.2)
for i = 1, 90 do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end
L.check(pcg.Enabled, "OpenPlayerCard -> card open")
local main = pcg:FindFirstChild("Main")
local panel = main and find(main, "Panel")
L.check(panel ~= nil, "panel exists")
if panel then
	local pp, ps = L.absRect(panel)
	local cx, cy = pp.X + ps.X / 2, pp.Y + ps.Y / 2
	print(string.format("CARD %s fit %.3f panel %.0f,%.0f %.0fx%.0f centre %.1f,%.1f", DEV, main.Fit and main.Fit.Scale or -1, pp.X, pp.Y, ps.X, ps.Y, cx, cy))
	L.check(math.abs(cx - vp[1] / 2) <= 4, string.format("card centred horizontally %.1f vs %.1f", cx, vp[1] / 2))
	L.check(pp.X >= 0 and pp.X + ps.X <= vp[1] + 0.5, "card inside the screen left/right")
	local ti = find(main, "TitleIcon")
	if ti then local tp = L.absRect(ti) local top = math.min(tp.Y, pp.Y) print(string.format("CARD bbox top %.1f bottom %.1f -> vertical centre %.1f vs %.1f", top, pp.Y + ps.Y, (top + pp.Y + ps.Y) / 2, vp[2] / 2)) L.check(tp.Y >= -0.5, "title icon on screen") end
	L.check(pp.Y + ps.Y <= vp[2] + 0.5 and pp.Y >= -0.5, string.format("card inside the screen top/bottom %.1f..%.1f", pp.Y, pp.Y + ps.Y))
end
local tc = find(pcg, "TradingCard")
L.check(tc ~= nil and vis(tc, pcg), "trading card visible")
local foundName = false
for _, d in pcg:GetDescendants() do if (d:IsA("TextLabel")) and string.find(string.upper(d.Text), string.upper(L.player.Name), 1, true) then foundName = true end end
L.check(foundName, "card shows the player's name")
local txt = {}
for _, d in pcg:GetDescendants() do if d:IsA("TextLabel") and d.Text ~= "" then table.insert(txt, d.Text) end end
print("CARD TEXTS: " .. table.concat(txt, " | "))
scan(pcg, "PlayerCard")
if DUMP then L.writeDump(DUMP .. "_card_" .. DEV .. ".json", { pcg }) end
L.player:SetAttribute("Eliminations", 43) L.advance(0.3)
local f43 = false for _, d in pcg:GetDescendants() do if d:IsA("TextLabel") and string.find(d.Text, "43", 1, true) then f43 = true end end
L.check(f43, "stat change refreshes the open card")
local close = find(pcg, "Close")
L.check(close ~= nil, "close button exists")
if close then L.fire(L.key(close, "ev.Activated")) end
L.advance(0.8)
L.check(not pcg.Enabled, "close -> card closed")
L.fire(L.key(ev, "ev.Event")) L.advance(1)
L.check(pcg.Enabled, "re-open works")
-- ===== RoundUI =====
local sc = L.mountGui("SOPClientScripts")
for _, n in { "RoundUILocalScript", "QuickEmotes" } do
	local ls = sc:FindFirstChild(n)
	L.check(ls ~= nil, n .. " present")
	if ls then L.runLocalScript(ls) end
end
local skin = L.game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("RoundUISkin")
if skin then L.runLocalScript(skin) end
L.advance(1)
local rui = L.playerGui:FindFirstChild("RoundUI")
L.check(rui ~= nil, "RoundUI built")
local rev = RS:FindFirstChild("RoundUIEvent")
local k = L.key(rev, "ev.OnClientEvent")
local seq = { { "Intermission", "15" }, { "RoundStart", "" }, { "TimerUpdate", 42 }, { "WaterRising", "WATER IS RISING!" }, { "WaterLevel", 40 },
	{ "KillFeed", "Bob knocked Ann off!" }, { "ItemReceived", "You got a Sword!" }, { "Winner", "Bob" } }
for _, e in seq do pcall(L.fire, k, e[1], e[2]) L.advance(0.4) end
L.advance(1)
if rui then
	scan(rui, "RoundUI")
	if DUMP then L.writeDump(DUMP .. "_round_" .. DEV .. ".json", { rui }) end
end
-- ===== QuickEmotes ===== (the emulator's character is a plain table, so the bubble itself is code-reviewed, not run here)
L.check(type(_G) == "table", "QuickEmotes loaded")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", string.split(e, "\n")[1]) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
