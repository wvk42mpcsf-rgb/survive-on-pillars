-- DailyView v2 (Tab, gui2 lane, Oct 14 2026): FULL redesign of the Daily Rewards panel.
-- Look: a wall calendar of 7 tear-off pages (ring binding, perforation, reward art on rays), today's page lifted on a
-- slowly turning gold sunbeam, a STREAK flame meter with 7 week pips, a UTC countdown chip, one big CLAIM pill.
-- Signature: on claim today's page TEARS OFF (tilts 25 deg, drops 120 px, fades in 0.35 s) and a check stamp thumps in.
-- Same behaviour as v22/v48: the HUD "31" button still toggles HUD.DailyRewards.Visible (this script takes that over),
-- same attributes (DailyRewardStreak / DailyRewardLastClaimDate), same day math (missed day = day 1), same UTC midnight
-- countdown, same remote (ClaimDailyReward:FireServer(), its "Claimed" answer). No DataStore code here.
-- Custom icons only (night/ICON-IDS.json). FredokaOne only (SopUI). Centred by SopUI's panel fit (AnchorPoint 0.5, bbox).
-- ROLLBACK: put the previous DailyView back (ServerStorage.SOPvNNN_Removed.DailyView_vNNN) or disable this one.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local INK = hex("15131F")
local GOLD = hex("FFD43B")
local otext, frame, corner, stroke, img, hit, new, ptext = K.otext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new, K.ptext
local ICON = {
	cur_cash_stack = "rbxassetid://113864524578585",
	cur_cash_pile = "rbxassetid://94656890437978",
	cur_roll = "rbxassetid://132034209438504",
	cur_roll2 = "rbxassetid://133169358013720",
	cur_roll3 = "rbxassetid://116623951073670",
	pot_legendary = "rbxassetid://130084341271003",
	pot_mythic = "rbxassetid://80367979447570",
	hud_streak = "rbxassetid://72559710570962",
	hud_timer = "rbxassetid://80031726661097",
	ui_ribbon = "rbxassetid://119576936164896",
	ui_lock = "rbxassetid://73745952581785",
	ui_check = "rbxassetid://130526356070677",
}

-- the server's REWARDS (ServerScriptService.DailyRewardManager), same order
local DAYS = {
	{ big = "250", small = "Cash", art = ICON.cur_cash_stack, pal = "green" },
	{ big = "10", small = "Rolls", art = ICON.cur_roll, pal = "blue" },
	{ big = "x1", small = "Legendary Potion", short = "Legendary", art = ICON.pot_legendary, pal = "orange" },
	{ big = "25", small = "Rolls", art = ICON.cur_roll2, pal = "teal" },
	{ big = "500", small = "Cash", art = ICON.cur_cash_pile, pal = "green" },
	{ big = "50", small = "Rolls", art = ICON.cur_roll3, pal = "blue" },
	{ big = "x1", small = "Mythic Potion", short = "Mythic", art = ICON.pot_mythic, pal = "purple" },
}
local claimEvent = RS:WaitForChild("ClaimDailyReward", 5)

local function today() return os.date("!%Y-%m-%d", os.time()) end
local function claimedToday() return player:GetAttribute("DailyRewardLastClaimDate") == today() end
local function streakBroken()
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	if type(last) ~= "string" or last == "" then return false end
	return last ~= today() and last ~= os.date("!%Y-%m-%d", os.time() - 86400)
end
local function dayInCycle()
	local streak = player:GetAttribute("DailyRewardStreak") or 0
	if not claimedToday() and streakBroken() then streak = 0 end
	local shown = claimedToday() and streak or (streak + 1)
	return ((math.max(shown, 1) - 1) % 7) + 1, math.max(shown, 1)
end
local function timeUntilMidnight() return 86400 - (os.time() % 86400) end
local function hms(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
end

-- ===== layout =====
local PHONE = DP.IsPhone
local W = PHONE and 960 or 1080
local H = PHONE and 396 or 566
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "Daily Rewards!", icon = ART.ic_daily, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 78, displayOrder = 194, lobbyOnly = true })
local panel = ctx.panel
local IW = W - 10 -- the panel's inner width

-- looping motion (tweens with RepeatCount -1): played while open, parked when closed / reduced motion
local loops = {}
local function loop(obj, prop, from, to, t, style, rev)
	table.insert(loops, { obj = obj, prop = prop, from = from, to = to, t = t, style = style or Enum.EasingStyle.Linear, rev = rev or false })
end
local function stopLoops() for _, l in ipairs(loops) do if l.tw then l.tw:Cancel() l.tw = nil end l.obj[l.prop] = l.from end end
local function startLoops()
	stopLoops()
	if K.reduced() then return end
	for _, l in ipairs(loops) do
		l.obj[l.prop] = l.from
		l.tw = TweenService:Create(l.obj, TweenInfo.new(l.t, l.style, Enum.EasingDirection.InOut, -1, l.rev), { [l.prop] = l.to })
		l.tw:Play()
	end
end

-- white balance chip (Shop balance-box look): icon overhanging the left edge, NAVY text
local function chip(parent, x, y, w, h, icon, name)
	local slot = frame(parent, { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = 6 })
	local d = frame(slot, { Name = "Drop", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.6, ZIndex = 6 })
	corner(d, 14)
	local f = frame(slot, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 7 })
	corner(f, 14) stroke(f, 4)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("F3F5FA")) }, f)
	local isz = math.floor(h * 1.15)
	local iw = K.shadowedImg(slot, icon, -math.floor(isz * 0.35), math.floor((h - isz) / 2), isz, isz, 9, 3, 0.55, "ChipIcon")
	return slot, f, iw
end

-- ===== header row: STREAK meter + countdown chip =====
local HY = PHONE and 48 or 58
local HH = PHONE and 48 or 56
local SW = PHONE and 456 or 520
local streakChip, streakFace, flame = chip(panel, PHONE and 30 or 40, HY, SW, HH, ICON.hud_streak, "StreakMeter")
loop(flame, "Rotation", -6, 6, 0.55, Enum.EasingStyle.Sine, true)
local _, setStreak = otext(streakFace, { name = "StreakText", text = "STREAK 1", x = PHONE and 36 or 46, y = 0, w = 200, h = HH, size = PHONE and 24 or 28, sw = 0, sh = 0, z = 9,
	alignX = Enum.TextXAlignment.Left, color = NAVY })
local pips = {}
local PIP = PHONE and 26 or 30
for i = 1, 7 do
	local px = SW - 14 - (8 - i) * (PIP + 6)
	local p = frame(streakFace, { Name = "Pip" .. i, Position = UDim2.fromOffset(px, math.floor((HH - PIP) / 2)), Size = UDim2.fromOffset(PIP, PIP), BackgroundColor3 = hex("DCE1EC"), ZIndex = 9 })
	corner(p, PIP) stroke(p, 3)
	local pg2 = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("grey"), { 0, 0.55, 1 }) }, p)
	local n = ptext(p, { name = "N", text = tostring(i), x = 0, y = 0, w = PIP, h = PIP, size = PHONE and 17 or 16, z = 10, color = NAVY })
	local ps = new("UIScale", { Scale = 1 }, p)
	pips[i] = { f = p, g = pg2, n = n, s = ps }
end
local TW = PHONE and 410 or 420
local timerChip, timerFace, clock = chip(panel, IW - TW - (PHONE and 24 or 34), HY, TW, HH, ICON.hud_timer, "TimerChip")
local _, setNext = otext(timerFace, { name = "NextText", text = "", x = PHONE and 34 or 44, y = 0, w = TW - (PHONE and 44 or 56), h = HH, size = PHONE and 22 or 26, sw = 0, sh = 0, z = 9,
	alignX = Enum.TextXAlignment.Center, color = NAVY })
loop(clock, "Rotation", -8, 8, 1, Enum.EasingStyle.Sine, true)

-- ===== the 7 calendar pages =====
local tiles = {}
local claim -- forward
local function fitSize(s, size, maxW) local w = K.textW(s, size) return w > maxW and math.floor(size * maxW / w) or size end
local GAP = PHONE and 14 or 12
local X0 = PHONE and 22 or 26
local CW, CH, Y1, Y2
if PHONE then
	CW = math.floor((IW - 2 * X0 - 3 * GAP) / 4) CH = 132 Y1 = 108 Y2 = 108 + CH + 14
else
	CW = math.floor((IW - 2 * X0 - 6 * GAP) / 8) CH = 300 Y1 = 140
end
-- sunbeam behind today's page (one, moved to whichever page is today)
local beam = img(panel, ART.rays_card, { Name = "Sunbeam", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(PHONE and 380 or 500, PHONE and 380 or 500),
	ImageColor3 = hex("FFD21F"), ImageTransparency = 0.05, ScaleType = Enum.ScaleType.Stretch, ZIndex = 4, Visible = false })
loop(beam, "Rotation", 0, 360, 22)
local beamGlow = img(panel, ART.fx_softglow, { Name = "SunGlow", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(PHONE and 220 or 260, PHONE and 220 or 260),
	ImageColor3 = hex("FFF3A6"), ImageTransparency = 0.2, ScaleType = Enum.ScaleType.Stretch, ZIndex = 4, Visible = false })

local function rings(holder, fw)
	for _, fx in ipairs({ 0.3, 0.7 }) do
		local r = frame(holder, { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(math.floor(fw * fx) + 4, 6), Size = UDim2.fromOffset(16, 22),
			BackgroundColor3 = hex("F4F6FB"), ZIndex = 40 })
		corner(r, 8) stroke(r, 3)
	end
end
local function perforation(face, fw, y)
	local n = math.floor((fw - 16) / 12)
	for i = 0, n - 1 do
		local d = frame(face, { Name = "Perf", Position = UDim2.fromOffset(10 + i * 12, y), Size = UDim2.fromOffset(7, 3), BackgroundColor3 = WHITE, BackgroundTransparency = 0.25, ZIndex = 10 })
		corner(d, 2)
	end
end

for d = 1, 7 do
	local def = DAYS[d]
	local hero = d == 7
	local x, y, w, h
	if PHONE then
		local row = d <= 4 and 0 or 1
		local col = d <= 4 and (d - 1) or (d - 5)
		x, y, w, h = X0 + col * (CW + GAP), row == 0 and Y1 or Y2, hero and (2 * CW + GAP) or CW, CH
	else
		x, y, w, h = X0 + (d - 1) * (CW + GAP), Y1, hero and (2 * CW + GAP) or CW, CH
	end
	local c = ctx.card(panel, x, y, w, h, def.pal, { name = "Day" .. d, hero = hero })
	local fw, fh = w - 8, h - 8
	rings(c.face.Parent, fw)
	local e = { c = c, d = d, x = x, y = y, w = w, h = h, def = def }
	local icS, cx, cy
	if PHONE then
		otext(c.face, { name = "DayText", text = "DAY " .. d, x = 10, y = 14, w = fw - 20, h = 24, size = hero and 22 or 19, sw = 6, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left })
		perforation(c.face, fw, 42)
		icS = hero and 82 or 58
		cx, cy = (hero and 62 or 40), 84
		e.iconC = Vector2.new(cx, cy)
		local _, _, rays = ctx.art(c, cx, cy, icS * 1.9, hero and 0.5 or 0.35, icS * 1.4, { cx - icS / 2, cy - icS / 2, icS, icS }, def.art)
		e.rays, e.rayA = rays, rays.ImageTransparency
		local tx = hero and 120 or 76
		local bigS = hero and 38 or 28
		otext(c.face, { name = "Big", text = def.big, x = tx, y = 50, w = fw - tx - 6, h = bigS + 4, size = bigS, sw = 8, sh = 3, z = 12, alignX = Enum.TextXAlignment.Left })
		local lbl = def.short or def.small
		local sS = math.max(15, fitSize(lbl, hero and 20 or 17, fw - tx - 8))
		local sl, _, sd = otext(c.face, { name = "Small", text = lbl, x = tx, y = 52 + bigS + 2, w = fw - tx - 6, h = sS + 4, size = sS, sw = 5, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left })
		e.small, e.smallDrop = sl, sd
	else
		otext(c.face, { name = "DayText", text = "DAY " .. d, x = 0, y = 12, w = fw, h = 30, size = hero and 30 or 24, sw = 7, sh = 3, z = 12 })
		perforation(c.face, fw, 50)
		icS = hero and 128 or 76
		cx, cy = fw / 2, hero and 132 or 116
		e.iconC = Vector2.new(cx, cy)
		local _, _, rays = ctx.art(c, cx, cy, icS * 2.3, hero and 0.55 or 0.4, icS * 1.4, { cx - icS / 2, cy - icS / 2, icS, icS }, def.art)
		e.rays, e.rayA = rays, rays.ImageTransparency
		local bigS = hero and 46 or 34
		local by = cy + icS / 2 + (hero and 2 or 6)
		otext(c.face, { name = "Big", text = def.big, x = 0, y = by, w = fw, h = bigS + 4, size = bigS, sw = 9, sh = 3, z = 12 })
		local lbl = hero and def.small or (def.short or def.small)
		local sS = fitSize(lbl, hero and 22 or 17, fw - 12)
		local sl, _, sd = otext(c.face, { name = "Small", text = lbl, x = 0, y = by + bigS + 2, w = fw, h = sS + 4, size = sS, sw = 5, sh = 2, z = 12 })
		e.small, e.smallDrop = sl, sd
	end
	if hero then
		-- "BEST!" tag pinned to the mythic page's corner, swinging a little
		local bw, bh = PHONE and 78 or 92, PHONE and 30 or 34
		local tagB = frame(c.face.Parent, { Name = "BestTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -bw / 2 + 10, 0, PHONE and 2 or 4),
			Size = UDim2.fromOffset(bw, bh), BackgroundColor3 = WHITE, Rotation = 10, ZIndex = 44 })
		corner(tagB, 10) stroke(tagB, 3)
		K.grad(tagB, "pink")
		K.gloss(tagB, bh, 10, 44)
		otext(tagB, { name = "BestText", text = "BEST!", x = 0, y = -1, w = bw, h = bh, size = PHONE and 18 or 20, sw = 5, sh = 2, z = 45 })
		loop(tagB, "Rotation", 6, 14, 0.9, Enum.EasingStyle.Sine, true)
	end
	-- state layers
	e.wash = frame(c.face, { Name = "FutureWash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 24 })
	corner(e.wash, 18)
	e.lock = img(c.face, ICON.ui_lock, { Name = "Lock", AnchorPoint = Vector2.new(hero and 0 or 1, 0), Position = hero and UDim2.new(0, 10, 0, PHONE and 46 or 58) or UDim2.new(1, -6, 0, PHONE and 6 or 56), Size = UDim2.fromOffset(PHONE and 30 or 34, PHONE and 30 or 34), ZIndex = 26, Visible = false })
	local stS = math.floor(icS * (hero and 0.9 or 1.05))
	e.stamp = img(c.face, ICON.ui_check, { Name = "Stamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(stS, stS), Rotation = -12, ZIndex = 27, Visible = false })
	e.stampScale = new("UIScale", { Scale = 1 }, e.stamp)
	local tagW, tagH = PHONE and (hero and 120 or 96) or (hero and 150 or 100), PHONE and 32 or 40
	e.tag = frame(c.face.Parent, { Name = "ClaimTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = PHONE and UDim2.new(1, -tagW / 2 - 6, 1, -tagH / 2 - 2) or UDim2.new(0.5, 0, 1, -tagH / 2 - 10),
		Size = UDim2.fromOffset(tagW, tagH), BackgroundColor3 = WHITE, ZIndex = 42, Visible = false })
	corner(e.tag, tagH / 2) stroke(e.tag, 4)
	K.grad(e.tag, "lime")
	K.gloss(e.tag, tagH, tagH / 2, 42)
	otext(e.tag, { name = "ClaimText", text = "CLAIM!", x = 0, y = -1, w = tagW, h = tagH, size = PHONE and 18 or 22, sw = 6, sh = 2, z = 43 })
	ctx.fx:pillPulse(new("UIScale", { Scale = 1 }, e.tag), nil, nil, c.g)
	local b = hit(c.slot, "Button", 45)
	ctx.wire(c, b, function() claim(e) end)
	e.btn = b
	tiles[d] = e
end

-- ===== big CLAIM pill (PC / tablet; on phones the page's own CLAIM tag is the button) =====
local claimPill
if not PHONE then
	local pw, ph = 380, 78
	claimPill = ctx.pill(panel, math.floor((IW - pw) / 2), H - 10 - ph - 22, pw, ph, "CLAIM!", { pal = "lime", size = 34, name = "ClaimAll", noCascade = true, pulse = true, z = 12 })
	claimPill.btn.Activated:Connect(function() claim(nil) end)
end

-- ===== refresh =====
local current = 1
local function refresh()
	local cur, shown = dayInCycle()
	current = cur
	local done = claimedToday()
	for d, e in ipairs(tiles) do
		local state = (d < cur or (d == cur and done)) and "claimed" or ((d == cur) and "ready" or "locked")
		e.state = state
		ctx.setPal(e.c, state == "claimed" and "grey" or (state == "ready" and "gold" or e.def.pal))
		e.wash.BackgroundTransparency = state == "locked" and 0.5 or 1
		e.stamp.Visible = state == "claimed"
		e.lock.Visible = state == "locked"
		e.tag.Visible = state == "ready"
		if PHONE and e.small then e.small.Visible = state ~= "ready" if e.smallDrop then e.smallDrop.Visible = state ~= "ready" end end
		if e.rays then e.rays.ImageTransparency = state == "ready" and 0 or e.rayA end
		e.c.ring.Thickness = state == "ready" and 5 or 0
		e.c.ring.Transparency = state == "ready" and 0 or 1
		e.c.slot.Position = UDim2.fromOffset(e.x, e.y - (state == "ready" and 8 or 0))
		e.c.slot.ZIndex = state == "ready" and 6 or 5
		if state == "ready" then
			local p = UDim2.fromOffset(e.x + e.w / 2, e.y - 8 + e.h / 2)
			beam.Position, beamGlow.Position = p, p
		end
	end
	local readyShown = not done
	beam.Visible, beamGlow.Visible = readyShown, readyShown
	setStreak("STREAK " .. shown)
	for i, p in ipairs(pips) do
		local st = (i < cur or (i == cur and done)) and "done" or ((i == cur) and "ready" or "todo")
		p.g.Color = K.seq(K.cols3(st == "done" and "gold" or (st == "ready" and "lime" or "grey")), { 0, 0.55, 1 })
		p.n.TextColor3 = st == "todo" and hex("8A90A6") or NAVY
		p.s.Scale = st == "ready" and 1.12 or 1
	end
	if claimPill then
		ctx.setPal(claimPill, done and "grey" or "lime")
		claimPill.set(done and "COME BACK TOMORROW" or ("CLAIM DAY " .. cur .. "!"))
	end
	if done then setNext("NEXT IN " .. hms(timeUntilMidnight())) else setNext("DAY " .. cur .. " IS READY!") end
end

-- ===== signature: the page tears off =====
local function tearOff(e)
	if K.reduced() then return end
	local holder = e.c.face.Parent
	local fw, fh = e.w - 8, e.h - 8
	local sheet = frame(holder, { Name = "TornPage", Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(fw, fh), BackgroundColor3 = WHITE, ZIndex = 50 })
	corner(sheet, 18)
	local st = stroke(sheet, 4)
	new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("gold"), { 0, 0.55, 1 }) }, sheet)
	local l1 = ptext(sheet, { name = "TornDay", text = "DAY " .. e.d, x = 0, y = 0, w = fw, h = fh, size = PHONE and 30 or 36, color = WHITE, z = 51 })
	local ls = new("UIStroke", { Thickness = 3.5, Color = INK }, l1)
	local ti = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(sheet, ti, { Position = UDim2.fromOffset(4 + 18, 4 + 120), Rotation = 25, BackgroundTransparency = 1 }):Play()
	TweenService:Create(st, ti, { Transparency = 1 }):Play()
	TweenService:Create(ls, ti, { Transparency = 1 }):Play()
	TweenService:Create(l1, ti, { TextTransparency = 1 }):Play()
	task.delay(0.4, function() sheet:Destroy() end)
	e.stampScale.Scale = 1.6
	task.delay(0.2, function() TweenService:Create(e.stampScale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play() end)
end

local pending = false
function claim(e)
	if e and e.state ~= "ready" then
		if e.state == "locked" then ctx.toast("Come back on Day " .. e.d .. "!", NAVY)
		else ctx.toast("Already claimed!", NAVY) end
		return
	end
	if claimedToday() then ctx.toast("Come back in " .. hms(timeUntilMidnight()) .. "!", NAVY) return end
	if pending or not claimEvent then return end
	pending = true
	if claimPill then claimPill.set("...") end
	claimEvent:FireServer()
	task.delay(2, function() if pending then pending = false refresh() end end)
end
if claimEvent then
	claimEvent.OnClientEvent:Connect(function(action, dayIndex, rewardLabel, streak)
		if action ~= "Claimed" then return end
		pending = false
		K.sfx("Claim", 0.6)
		ctx.toast("Day " .. tostring(dayIndex) .. ": " .. tostring(rewardLabel) .. "!", hex("1FAA50"))
		local t = tiles[tonumber(dayIndex) or 0]
		refresh()
		if t then
			tearOff(t)
			if not K.reduced() then
				local ap, as = t.c.slot.AbsolutePosition, t.c.slot.AbsoluteSize
				ctx.fx:burst(ctx.overlay, ART.fx_sparkle, ap + as / 2, ctx.fitScale.Scale)
			end
		end
	end)
end
player:GetAttributeChangedSignal("DailyRewardStreak"):Connect(refresh)
player:GetAttributeChangedSignal("DailyRewardLastClaimDate"):Connect(refresh)

-- live countdown while open
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled then return end
	task.spawn(function()
		while gui.Enabled do
			if claimedToday() then setNext("NEXT IN " .. hms(timeUntilMidnight())) end
			task.wait(1)
		end
	end)
end)

-- the HUD's "31" button toggles HUD.DailyRewards.Visible; take that over (unchanged from v22)
local function bindHud(hud)
	local f = hud and hud:WaitForChild("DailyRewards", 10)
	if not f then return end
	f.Visible = false
	f:GetPropertyChangedSignal("Visible"):Connect(function()
		if f.Visible then
			f.Visible = false
			gui.Enabled = not gui.Enabled
		end
	end)
end
task.spawn(bindHud, pg:FindFirstChild("HUD") or pg:WaitForChild("HUD", 10))
pg.ChildAdded:Connect(function(c) if c.Name == "HUD" then task.spawn(bindHud, c) end end)

ctx.opts.onOpen = function()
	refresh()
	startLoops()
	if DP.IsConsole then
		local t = tiles[current]
		pcall(function() GuiService.SelectedObject = (claimPill and claimPill.btn) or (t and t.btn) end)
	end
end
ctx.opts.onClose = function() stopLoops() end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function() if gui.Enabled then startLoops() end end)
refresh()
ctx.ready()
