-- DailyView (Tab, Oct 10 2026, SOP Test v22): the Daily Rewards calendar in the shop's look, on ReplicatedStorage.SopUI.
-- LOOK-ONLY restyle of HUD.DailyRewards: the HUD's "31" button still toggles HUD.DailyRewards.Visible (OpenDailyRewards is
-- untouched); this script sees that, hides the old frame again and opens this panel instead. Same data (the
-- DailyRewardStreak / DailyRewardLastClaimDate attributes, the same day-in-cycle math and midnight countdown as
-- DailyRewardHandler), same remote (ClaimDailyReward:FireServer(), its "Claimed" answer). Rewards are the server's 7-day list.
-- The old "Claim All!" button carried a decorative "80" price; claiming was always free, and this panel says so.
-- ROLLBACK: StarterGui.DailyRewardsGUI.DailyView.Disabled = true (the old frame opens again).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local K = require(RS:WaitForChild("SopUI"))
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local otext, frame, corner, stroke, img, hit, new = K.otext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new

-- the server's REWARDS (ServerScriptService.DailyRewardManager), same order
local DAYS = {
	{ big = "250", small = "Cash", art = ART.cash2 or K.Icon.cash, pal = "mint" },
	{ big = "10", small = "Rolls", art = ART.roll2 or K.Icon.roll, pal = "sky" },
	{ big = "x1", small = "Legendary Potion", art = "rbxassetid://94358824811080", pal = "orange" },
	{ big = "25", small = "Rolls", art = ART.roll3 or ART.roll2 or K.Icon.roll, pal = "blue" },
	{ big = "500", small = "Cash", art = ART.cash3 or ART.cash2 or K.Icon.cash, pal = "green" },
	{ big = "50", small = "Rolls", art = ART.roll4 or ART.roll3 or K.Icon.roll, pal = "purple" },
	{ big = "x1", small = "Mythic Potion", art = "rbxassetid://90860521627194", pal = "pink" },
}
local claimEvent = RS:WaitForChild("ClaimDailyReward", 5)

local function today() return os.date("!%Y-%m-%d") end
local function claimedToday() return player:GetAttribute("DailyRewardLastClaimDate") == today() end
-- DailyRewardHandler's math: the day shown is the streak (claimed today) or streak + 1
local function dayInCycle()
	local streak = player:GetAttribute("DailyRewardStreak") or 0
	local shown = claimedToday() and streak or (streak + 1)
	return ((math.max(shown, 1) - 1) % 7) + 1, math.max(shown, 1)
end
local function timeUntilMidnight()
	-- v46: the server resets at midnight UTC, so count down to UTC midnight (was the phone's local midnight)
	return 86400 - (os.time() % 86400)
end
local function hms(sec)
	sec = math.max(0, math.floor(sec))
	return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
end

local ctx = K.panel(gui, { W = 1004, H = 620, phoneH = 370, title = "Daily Rewards!", icon = ART.ic_daily, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 78, displayOrder = 194, lobbyOnly = true })
local panel = ctx.panel
local PHONE = ctx.DP.IsPhone
local DH = (PHONE and 370 or 620) - 10
local TOPY = PHONE and 40 or 50
local BOTH = PHONE and 70 or 92
local GH = DH - TOPY - BOTH - 26 -- the calendar's height
local CW = 196
local RH = math.floor((GH - 12) / 2)
local X0 = 20
local D7X = X0 + 3 * CW + 2 * 12 + 16
local D7W = 994 - D7X - 20


local tiles = {}
local claim -- forward
local function fitSize(s, size, maxW) local w = K.textW(s, size) return w > maxW and math.floor(size * maxW / w) or size end
for d = 1, 7 do
	local def = DAYS[d]
	local x, y, w, h
	if d <= 6 then
		x, y, w, h = X0 + ((d - 1) % 3) * (CW + 12), TOPY + math.floor((d - 1) / 3) * (RH + 12), CW, RH
	else
		x, y, w, h = D7X, TOPY, D7W, GH
	end
	local hero = d == 7
	local c = ctx.card(panel, x, y, w, h, def.pal, { name = "Day" .. d, hero = hero })
	local fw, fh = w - 8, h - 8
	local icS = hero and (PHONE and 110 or 190) or (PHONE and 54 or 92)
	local cy = hero and math.floor(fh * 0.42) or math.floor(fh * 0.45)
	ctx.art(c, fw / 2, cy, icS * 1.9, hero and 0.55 or 0.4, icS * 1.4, { fw / 2 - icS / 2, cy - icS / 2, icS, icS }, def.art)
	otext(c.face, { name = "DayText", text = "Day " .. d .. "!", x = 0, y = PHONE and 2 or 6, w = fw, h = PHONE and 22 or 30, size = hero and (PHONE and 22 or 30) or (PHONE and 17 or 24),
		sw = 7, sh = 3, z = 10 })
	local bigS = hero and (PHONE and 30 or 44) or (PHONE and 20 or 30)
	local by = cy + icS / 2 + (PHONE and -2 or 2)
	otext(c.face, { name = "Big", text = def.big, x = 0, y = by, w = fw, h = bigS + 4, size = bigS, sw = 9, sh = 3, z = 10 })
	local sS = fitSize(def.small, hero and (PHONE and 18 or 24) or (PHONE and 13 or 18), fw - 14)
	local sl, _, sd = otext(c.face, { name = "Small", text = def.small, x = 0, y = by + bigS + (PHONE and 0 or 2), w = fw, h = sS + 4, size = sS, sw = 5, sh = 2, z = 10 })
	local dim = frame(c.face, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("15131F"), BackgroundTransparency = 1, ZIndex = 24 })
	corner(dim, 18)
	local lock = img(c.face, ART.ic_lock or "", { Name = "Lock", Position = UDim2.fromOffset(fw - (PHONE and 30 or 42), 4), Size = UDim2.fromOffset(PHONE and 26 or 38, PHONE and 26 or 38), ZIndex = 26, Visible = false })
	local check = img(c.face, ART.ic_check or "", { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(fw / 2, cy),
		Size = UDim2.fromOffset(icS * 0.85, icS * 0.85), ZIndex = 26, Visible = false })
	local tagW, tagH = PHONE and 84 or 112, PHONE and 28 or 38
	local tag = frame(c.slot, { Name = "ClaimTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -math.floor(tagH / 2) + 6), Size = UDim2.fromOffset(tagW, tagH),
		BackgroundColor3 = WHITE, ZIndex = 30, Visible = false })
	corner(tag, tagH / 2) stroke(tag, 4)
	K.grad(tag, "lime")
	K.gloss(tag, tagH, tagH / 2, 30)
	otext(tag, { name = "ClaimText", text = "Claim!", x = 0, y = -1, w = tagW, h = tagH, size = PHONE and 17 or 23, sw = 7, sh = 2, z = 31 })
	local ts = new("UIScale", { Scale = 1 }, tag)
	ctx.fx:pillPulse(ts, nil, nil, c.g)
	local b = hit(c.slot, "Button", 40)
	local e = { c = c, d = d, dim = dim, lock = lock, check = check, tag = tag, small = sl, smallDrop = sd }
	ctx.wire(c, b, function() claim(e) end)
	tiles[d] = e
end

-- bottom bar: countdown + Claim!
local bar = ctx.card(panel, X0, DH - BOTH - 14, 994 - 2 * X0, BOTH, "dark", { name = "StatusBar", noShine = true, noCascade = false })
-- v46: the bar now holds the daily Free Roll too (left: next-reward line + streak line, then Free Roll!, then Claim!)
local pillW = PHONE and 200 or 240
local frW = PHONE and 180 or 208
local claimX = 994 - 2 * X0 - 8 - pillW - 10
local frX = claimX - 12 - frW
local textW = frX - 22 - 12
local _, setNext = otext(bar.face, { name = "NextText", text = "", x = 22, y = PHONE and 2 or 4, w = textW, h = PHONE and 34 or 44, size = PHONE and 22 or 28, sw = 8, sh = 3, z = 10,
	alignX = Enum.TextXAlignment.Left })
local _, setStreak = otext(bar.face, { name = "StreakText", text = "", x = 22, y = PHONE and 34 or 46, w = textW, h = PHONE and 26 or 34, size = PHONE and 18 or 22, sw = 7, sh = 2, z = 10,
	alignX = Enum.TextXAlignment.Left, color = K.GOLD })
local claimPill = ctx.pill(bar.face, claimX, 6, pillW, BOTH - 20, "Claim!", { pal = "lime", size = PHONE and 26 or 34, name = "ClaimAll", noCascade = true, pulse = true, z = 12 })
local freeRollPill = ctx.pill(bar.face, frX, 6, frW, BOTH - 20, "Free Roll!", { pal = "pink", size = PHONE and 22 or 28, name = "FreeRoll", noCascade = true, z = 12 })
local dailyRollEvent = RS:WaitForChild("ClaimDailyRoll", 5)
local function rollClaimedToday() return player:GetAttribute("DailyRollClaimedDate") == os.date("!%Y-%m-%d") end

local function refresh()
	local cur, shown = dayInCycle()
	local done = claimedToday()
	for d, e in ipairs(tiles) do
		local state = (d < cur or (d == cur and done)) and "claimed" or ((d == cur) and "ready" or "locked")
		e.dim.BackgroundTransparency = state == "claimed" and 0.45 or (state == "locked" and 0.6 or 1)
		e.check.Visible = state == "claimed"
		e.lock.Visible = state == "locked"
		e.tag.Visible = state == "ready"
		e.small.Visible = state ~= "ready"
		if e.smallDrop then e.smallDrop.Visible = state ~= "ready" end
		e.c.ring.Thickness = state == "ready" and 5 or 0
		e.c.ring.Transparency = state == "ready" and 0 or 1
		e.state = state
	end
	setStreak("Streak " .. shown .. "!")
	local rolled = rollClaimedToday()
	ctx.setPal(freeRollPill, rolled and "grey" or "pink")
	freeRollPill.set(rolled and "Rolled!" or "Free Roll!")
	ctx.setPal(claimPill, done and "grey" or "lime")
	claimPill.set(done and "Claimed!" or "Claim!")
	if done then setNext("Next reward in " .. hms(timeUntilMidnight())) else setNext("Your Day " .. cur .. " reward is ready!") end
end

local pending = false
function claim(e)
	if e and e.state ~= "ready" then
		if e.state == "locked" then ctx.toast("Come back on Day " .. e.d .. "!", NAVY) end
		return
	end
	if claimedToday() then ctx.toast("Come back in " .. hms(timeUntilMidnight()) .. "!", NAVY) return end
	if pending or not claimEvent then return end
	pending = true
	claimPill.set("...")
	claimEvent:FireServer()
	task.delay(2, function() if pending then pending = false refresh() end end)
end
claimPill.btn.Activated:Connect(function() claim(nil) end)
if claimEvent then
	claimEvent.OnClientEvent:Connect(function(action, dayIndex, rewardLabel, streak)
		if action ~= "Claimed" then return end
		pending = false
		K.sfx("Claim", 0.6)
		ctx.toast("Day " .. tostring(dayIndex) .. ": " .. tostring(rewardLabel) .. "!", hex("1FAA50"))
		local t = tiles[tonumber(dayIndex) or 0]
		if t and not K.reduced() then
			local ap, as = t.c.slot.AbsolutePosition, t.c.slot.AbsoluteSize
			ctx.fx:burst(ctx.overlay, ART.fx_sparkle, ap + as / 2, ctx.fitScale.Scale)
		end
		refresh()
	end)
end
-- v46: daily Free Roll (server: KitHandler ClaimDailyRoll, one per UTC day, +1 Roll)
local rollPending = false
freeRollPill.btn.Activated:Connect(function()
	if rollClaimedToday() then ctx.toast("Free roll again in " .. hms(timeUntilMidnight()) .. "!", NAVY) return end
	if rollPending or not dailyRollEvent then return end
	rollPending = true
	freeRollPill.set("...")
	dailyRollEvent:FireServer()
	task.delay(3, function() if rollPending then rollPending = false refresh() end end)
end)
player:GetAttributeChangedSignal("DailyRollClaimedDate"):Connect(function()
	if rollPending and rollClaimedToday() then
		rollPending = false
		K.sfx("Claim", 0.6)
		ctx.toast("+1 Roll! Spend it in Roll!", hex("1FAA50"))
	end
	refresh()
end)
player:GetAttributeChangedSignal("DailyRewardStreak"):Connect(refresh)
player:GetAttributeChangedSignal("DailyRewardLastClaimDate"):Connect(refresh)

-- live countdown while open
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled then return end
	task.spawn(function()
		while gui.Enabled do
			if claimedToday() then setNext("Next reward in " .. hms(timeUntilMidnight())) end
			task.wait(1)
		end
	end)
end)

-- the HUD's "31" button toggles HUD.DailyRewards.Visible; take that over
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

ctx.opts.onOpen = function() refresh() end
refresh()
ctx.ready()
