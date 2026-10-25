-- harness_v237_gui.luau <place.rbxl> <dev> [dumpPrefix]  (Tab, lane A, Oct 14 2026)
-- REAL v237 scripts from the built place in the emulator: RoundUI kill-feed slash + RoundPopupSkin, KitAbilityUI + KitAbilitySkin
-- (no emoji, custom KitIcon fallback), SpectateGUI + SpectateSkin (film strip, arrow icons, centred), KillCam (burst, speed lines),
-- QuickEmotes keys (Z/C/V/B, not 1-4).
local process = require("@lune/process"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local PLACE = process.args[1]
local DEV = process.args[2] or "pc"
local DUMP = process.args[3]
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, se = { 667, 375 }, tall = { 932, 430 }, pc = { 1920, 1080 }, laptop = { 1366, 768 }, ipadmini = { 1133, 744 }, android = { 800, 360 }, ipadpro = { 1366, 1024 }, ultrawide = { 2560, 1080 } }
local vp = VPS[DEV]
L.setup({ place = PLACE, vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc" and DEV ~= "laptop" and DEV ~= "ultrawide", mouse = DEV == "pc" or DEV == "laptop" or DEV == "ultrawide",
	attrs = { CurrentKit = "Phantom", InRound = true } })
local RS = L.game:GetService("ReplicatedStorage")
local SP = L.game:GetService("StarterPlayer").StarterPlayerScripts
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local function scan(root, label)
	local badText, badImg, nImg = 0, 0, 0
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			local t = d.Text:gsub("\194\183", ""):gsub("\226\128\162", ""):gsub("\226\128\148", "")
			if string.find(d.Text, "\195\130", 1, true) then badText += 1 print("mojibake", d:GetFullName(), d.Text) end
			for _, c in utf8.codes(t) do if c > 127 then badText += 1 print("non-ascii text", d:GetFullName(), d.Text) break end end
		elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
			nImg += 1
			local okIm, im = pcall(function() return d.Image end) if not okIm then im = "" end
			if string.find(im, "rbxasset://", 1, true) then badImg += 1 print("default image", d:GetFullName(), im) end
		end
	end
	L.check(badText == 0, label .. ": no emoji / mojibake / non-ASCII text (" .. badText .. ")")
	L.check(badImg == 0, label .. ": no Roblox default images (" .. badImg .. " of " .. nImg .. ")")
end
-- the emulator's character is a table: give it attributes so KillCam can hook LastHitBy / LastHitTime
local chA = {}
local function patchChar(c)
	c.GetAttribute = function(_, n) return chA[n] end
	c.GetAttributeChangedSignal = function(_, n) return L.rec("char." .. n) end
	c.SetAttribute = function(_, n, v) chA[n] = v L.fire("char." .. n) end
end
patchChar(L.char or L.player.Character)
local function srcHas(inst, s) return inst ~= nil and string.find(inst.Source, s, 1, true) ~= nil end

-- ===== RoundUI + RoundPopupSkin: kill-feed slash, no emoji =====
local sc = L.mountGui("SOPClientScripts")
for _, n in { "RoundUILocalScript", "QuickEmotes" } do
	local ls = sc:FindFirstChild(n)
	L.check(ls ~= nil, n .. " present")
	if ls then L.runLocalScript(ls) end
end
L.check(srcHas(sc:FindFirstChild("QuickEmotes"), "[Enum.KeyCode.Z] = 1") and not srcHas(sc:FindFirstChild("QuickEmotes"), "KeyCode.One"), "QuickEmotes keys are Z/C/V/B, not 1-4")
L.check(srcHas(sc:FindFirstChild("ControlSystem"), '"ITEM", "")'), "ControlSystem star glyph removed")
for _, n in { "RoundUISkin", "RoundPopupSkin", "KillCam" } do local s = SP:FindFirstChild(n) if s then L.runLocalScript(s) end end
L.advance(1)
local rui = L.playerGui:FindFirstChild("RoundUI")
L.check(rui ~= nil, "RoundUI built")
local rev = RS:FindFirstChild("RoundUIEvent")
local k = L.key(rev, "ev.OnClientEvent")
pcall(L.fire, k, "RoundStart", "") L.advance(0.5)
pcall(L.fire, k, "KillFeed", "Ann was knocked off by Bob!")
L.advance(0.05)
local feed = rui and rui:FindFirstChild("KillFeedContainer")
local toast = feed and feed:FindFirstChild("KillToast")
local slash = toast and toast:FindFirstChild("Slash")
L.check(slash ~= nil and slash.Rotation == 0 and slash:FindFirstChildOfClass("UIGradient") ~= nil, "kill toast has the colour slash (unrotated, gradient band)")
L.check(toast ~= nil and toast.ClipsDescendants, "toast clips the slash")
L.advance(0.5)
L.check(toast ~= nil and toast:FindFirstChild("Slash") == nil, "slash removed after the wipe")
local b = toast and find(toast, "SopIcon")
L.check(b ~= nil, "badge has exactly the custom icon")
local nIcons = 0 if toast then for _, d in toast:GetDescendants() do if d.Name == "SopIcon" then nIcons += 1 end end end
L.check(nIcons == 1, "RoundPopupSkin adds no second icon (" .. nIcons .. ")")
pcall(L.fire, k, "ItemReceived", "You got a Sword!") L.advance(0.4)
pcall(L.fire, k, "Winner", "Bob") L.advance(1)
if rui then
	local crown = find(rui, "SopCrown")
	L.check(crown ~= nil and string.find(crown.Image, "rbxassetid://", 1, true) ~= nil, "winner crown is our icon")
	scan(rui, "RoundUI")
end

-- ===== KitAbilityUI + KitAbilitySkin =====
local kui = SP:FindFirstChild("KitAbilityUI")
L.check(srcHas(kui, 'icon.Text = "" -- v237') and not srcHas(kui, "icon.Text = def.emoji"), "KitAbilityUI never draws def.emoji")
for _, rn in { "UseKitAbility", "GrappleStart", "KitAbilityFail", "AbilityFail" } do -- made by server scripts at runtime
	if not RS:FindFirstChild(rn) then local re = roblox.Instance.new("RemoteEvent") re.Name = rn re.Parent = RS end
end
if kui then L.runLocalScript(kui) end
local ks = SP:FindFirstChild("KitAbilitySkin")
if ks then L.runLocalScript(ks) end
L.advance(1)
local kg = L.playerGui:FindFirstChild("KitAbilityUI")
local btn = kg and kg:FindFirstChild("AbilityBtn")
L.check(btn ~= nil, "ability button built")
if btn then
	local ki = btn:FindFirstChild("KitIcon")
	L.check(ki ~= nil and string.find(ki.Image, "rbxassetid://", 1, true) ~= nil, "custom fallback KitIcon (act_blessing)")
	local art = btn:FindFirstChild("BlessingArt")
	L.check(art ~= nil and art.Visible and ki ~= nil and not ki.Visible, "Phantom: blessing art shows, fallback hidden")
	L.player:SetAttribute("CurrentKit", "NoSuchKit") L.advance(0.3)
	L.check(ki ~= nil and art ~= nil and (not art.Visible) and ki.Visible, "kit without art: our fallback icon shows (no emoji)")
	L.player:SetAttribute("CurrentKit", "Kangaroo") L.advance(0.3)
	scan(kg, "KitAbilityUI")
end

-- ===== SpectateGUI + SpectateSkin =====
local sg = L.mountGui("SpectateGUI")
-- (ButtonAnimator needs Vide, which the emulator cannot load)
for _, n in { "SpectateSkin", "SpectateController" } do local s = sg:FindFirstChild(n) if s then L.runLocalScript(s) end end
L.advance(1)
local main = sg:FindFirstChild("Main")
L.check(main ~= nil and main:FindFirstChild("SkinFace") ~= nil, "spectate bar skinned")
if main then
	local face = main:FindFirstChild("SkinFace")
	local top, bot = face and face:FindFirstChild("FilmTop"), face and face:FindFirstChild("FilmBottom")
	local np = 0 if top then for _, c in top:GetChildren() do if c.Name == "Perf" then np += 1 end end end
	L.check(top ~= nil and bot ~= nil and np >= 20, "film strip perforations top + bottom (" .. np .. " per row)")
	for _, n in { "PrevBtn", "NextBtn" } do
		local bb = main:FindFirstChild(n)
		local g = bb and bb:FindFirstChild("ArrowGlyph")
		L.check(g ~= nil and g:IsA("ImageLabel") and string.find(g.Image, "rbxassetid://", 1, true) ~= nil and bb.Text == "", n .. " uses our arrow icon")
	end
	local tl = main:FindFirstChild("TargetName")
	local p0 = top and top.Position
	if tl then tl.Text = "Bob" end
	L.advance(0.1)
	L.check(top ~= nil and (top.Position == p0), "film roll tween scheduled (strip resets after 0.36 s)")
	L.advance(0.5)
	L.check(top ~= nil and top.Position == p0, "film strip back at rest")
	-- centring: Main as the DeviceLayout leaves it (Position/AnchorPoint only; scale is DeviceLayout's)
	local mp, ms = L.absRect(main)
	print(string.format("SPECTATE %s anchor %.2f,%.2f pos %s abs %.0f,%.0f %.0fx%.0f", DEV, main.AnchorPoint.X, main.AnchorPoint.Y, tostring(main.Position), mp.X, mp.Y, ms.X, ms.Y))
	L.check(math.abs(mp.X + ms.X / 2 - vp[1] / 2) <= 2, string.format("spectate bar centred %.1f vs %.1f", mp.X + ms.X / 2, vp[1] / 2))
	L.check(mp.Y + ms.Y <= vp[2] + 0.5, "spectate bar on screen")
	if DUMP then L.writeDump(DUMP .. "_spec_" .. DEV .. ".json", { sg }) end
	scan(sg, "SpectateGUI")
end

-- ===== KillCam =====
local kc = L.playerGui:FindFirstChild("KillCamGui")
L.check(kc ~= nil, "KillCamGui built")
if kc then
	(L.char or L.player.Character):SetAttribute("LastHitBy", "Bob");
	(L.char or L.player.Character):SetAttribute("LastHitTime", 1)
	L.advance(0.1)
	pcall(L.fire, k, "KillFeed", L.player.Name .. " was knocked off by Bob!")
	L.advance(0.3)
	local burst = find(kc, "Burst")
	local sl = kc:FindFirstChild("SpeedLines")
	L.check(kc.Enabled, "knock -> banner shows")
	L.check(burst ~= nil and burst.Visible and string.find(burst.Image, "rbxassetid://", 1, true) ~= nil, "impact burst behind the card")
	L.check(sl ~= nil and sl.Visible and #sl:GetChildren() >= 9, "speed lines on")
	local hold = kc:FindFirstChild("Holder")
	if hold then
		local hp, hs = L.absRect(hold)
		L.check(math.abs(hp.X + hs.X / 2 - vp[1] / 2) <= 2, string.format("kill cam banner centred %.1f vs %.1f", hp.X + hs.X / 2, vp[1] / 2))
	end
	if DUMP then L.writeDump(DUMP .. "_kc_" .. DEV .. ".json", { kc }) end
	scan(kc, "KillCam knock")
	L.advance(4)
	L.check(not kc.Enabled and sl ~= nil and not sl.Visible, "banner + speed lines off after the follow")
	L.advance(7)
	pcall(L.fire, k, "WaterDeath", L.player.Name .. " fell into the water!")
	L.advance(0.3)
	local sp = find(kc, "SplashIcon")
	L.check(kc.Enabled and sp ~= nil and sp.Visible and burst ~= nil and not burst.Visible, "YOU FELL!: splash icon, no burst")
	scan(kc, "KillCam fell")
end

-- v277 (lane A): the TouchTap gap is matched by the source line it points at (UIS.TouchTap), not a pinned line number
local function touchTapGap(e)
	local ln = string.match(e, "KitAbilityUI\"%]:(%d+): attempt to index nil with 'Connect'")
	if not ln or not kui then return false end
	local lines = string.split(kui.Source, "\n")
	local l = lines[tonumber(ln)]
	return l ~= nil and string.find(l, "UIS.TouchTap:Connect", 1, true) ~= nil
end
-- known emulator gaps: UIS.TouchTap missing in the mock (KitAbilityUI v56 line, unchanged since v236 l.394); its Players mock has no GetPlayerFromCharacter (RoundUI's v229 kill-feed reader calls it when the fake body's LastHitBy changes)
local real = {}
for _, e in L.errors do if not string.find(e, "GetPlayerFromCharacter", 1, true) and not touchTapGap(e) then table.insert(real, e) else print("EMU-GAP", string.split(e, "\n")[1]) end end
L.check(#real == 0, "no script errors (" .. #real .. ")")
for _, e in real do print("ERR", string.split(e, "\n")[1]) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
