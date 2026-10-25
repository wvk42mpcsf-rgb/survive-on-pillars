-- BattlePassView v233 (Tab, lane A, Oct 14 2026): Season 1 battle pass to night/BATTLE-PASS-SPEC.md, built on ReplicatedStorage.SopUI
-- (the Shop's look family: white pattern panel, ink outlines, FredokaOne, glossy gradient cards).
-- Signature: rising 4-point star motes behind the track (double, teal-tinted inside the Seraph panel) + slow celestial rays.
-- Data/remotes: ReplicatedStorage.BattlePassData (levelFromXP / progress / claimable), BattlePassClaim(track, tier),
-- BattlePassClaimAll(), server->client BattlePassClaimed(list), BattlePassPurchase (only when PremiumGamePassId > 0),
-- SelectKit(name) to equip, RS.BPPreview.Seraph (cloned by ServerScriptService.BPPreviewSetup) for the 3D Seraph.
-- Icons: ReplicatedStorage.SOPIcons (lane B's custom set). No Roblox emoji, no default icons.
-- ROLLBACK: the v231 view is ServerStorage.SOPv233_Removed.BattlePassView_v231 (copy it back over this script's Source).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local MPS = game:GetService("MarketplaceService")

local K = require(RS:WaitForChild("SopUI"))
local BP = require(RS:WaitForChild("BattlePassData", 10))
local DP = require(RS:WaitForChild("DeviceProfile"))
local okI, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 10)) end)
local function ic(n) if okI and Icons then return Icons.get(n) end return "" end
local pl = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end
local ART = K.Art
local hex, WHITE, INK, NAVY, GOLD = K.hex, K.WHITE, K.INK, K.NAVY, K.GOLD
local otext, ptext, frame, corner, stroke, img, hit, new, tween = K.otext, K.ptext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new, K.tween
local TIERS = BP.TIERS
local function fmt(n) return K.format(n) end

-- kit portraits (same art as BlessingsView)
local PORTRAIT = {
	Phantom = "rbxassetid://102891831496924", Judas = "rbxassetid://101033657750349",
	Necromancer = "rbxassetid://103610917447037", Seraph = "rbxassetid://102557917513927",
}
local POTION = {
	CashPotion = { icon = "pot_cash", pal = "gold", desc = "+500 Cash the moment you drink it." },
	XPPotion = { icon = "pot_xp", pal = "purple", desc = "+300 Battle Pass XP." },
	LuckPotion = { icon = "pot_luck", pal = "mint", desc = "Your next roll is EPIC or better." },
	LegendaryLuckPotion = { icon = "pot_legendary", pal = "orange", desc = "Your next roll is LEGENDARY or better." },
	MythicLuckPotion = { icon = "pot_mythic", pal = "pink", desc = "Your next roll is MYTHICAL or better." },
	CelestialLuckPotion = { icon = "pot_celestial", pal = "teal", desc = "Your next roll is CELESTIAL." },
}
local KITDESC = {
	Phantom = "Phase through danger. Go invisible for a moment.", Judas = "Blink straight behind the enemy you aim at.",
	Necromancer = "Raise skeletons that fight beside you.", Seraph = "Angelic wings: glide and slow your fall.",
}

-- ===== layout (design px; one UIScale fits it, centred) =====
local PHONE = DP.IsPhone == true
local L = PHONE and {
	W = 1000, H = 460, season = { 16, 30, 440, 84 }, ca = { 468, 30, 248, 84 }, seraph = { 728, 14, 250, 424 },
	track = { 16, 122, 700, 326 }, label = 80, pitch = 108, cw = 100, ch = 128, tierH = 46, freeY = 50, premY = 186,
	badge = 40, vpW = 226, vpH = 140, vpY = 72, name = 34, icon = 56, motes = 14, artY = 42, bigY = 68, smallY = 94, btnH = 52,
} or {
	W = 1180, H = 640, season = { 22, 26, 560, 100 }, ca = { 594, 26, 210, 100 }, seraph = { 820, 18, 338, 600 },
	track = { 22, 136, 782, 470 }, label = 92, pitch = 124, cw = 112, ch = 176, tierH = 56, freeY = 64, premY = 256,
	badge = 50, vpW = 310, vpH = 230, vpY = 100, name = 56, icon = 80, motes = 22, artY = 60, bigY = 102, smallY = 134, btnH = 70,
}

local ctx = K.panel(gui, { W = L.W, H = L.H, phoneH = L.H, title = "Battle Pass!", icon = ART.ic_pass, iconSize = 150, iconRot = -12,
	titleX = 146, titleSize = 82, displayOrder = 193 })
local panel = ctx.panel
local fx = ctx.fx

local function premium() return pl:GetAttribute("BattlePassPremium") == true end
local function xpNow() return tonumber(pl:GetAttribute("BattlePassXP")) or 0 end
local function tierNow() return BP:levelFromXP(xpNow()) end
local function reward(track, t) return BP:getReward(track, t) end
local function claimed(track, t) return pl:GetAttribute(BP:flag(track, t)) == true end
local function claimState(track, t)
	if not reward(track, t) then return "empty" end
	if claimed(track, t) then return "claimed" end
	if track == "Premium" and not premium() then return "premium" end
	if tierNow() >= t then return "claimable" end
	return "locked"
end
local function rewardLook(r)
	-- icon asset, palette, big text, small text
	if r.type == "cash" then
		local n = r.amt or 0
		return ic(n <= 500 and "cur_cash" or (n <= 1250 and "cur_cash_stack" or "cur_cash_pile")), "gold", fmt(n), "Cash"
	elseif r.type == "rolls" then
		local n = r.amt or 0
		return ic(n <= 1 and "cur_roll" or (n <= 5 and "cur_roll2" or "cur_roll3")), "blue", "x" .. n, n == 1 and "Roll" or "Rolls"
	elseif r.type == "potion" then
		local p = POTION[r.id] or { icon = "pot_luck", pal = "pink" }
		local nm = (r.id == "LegendaryLuckPotion" and "Legendary Potion") or (r.id == "MythicLuckPotion" and "Mythic Potion")
			or (r.id == "CashPotion" and "Cash Potion") or (r.id == "XPPotion" and "XP Potion") or (r.id == "LuckPotion" and "Luck Potion") or (r.name or "Potion")
		return ic(p.icon), p.pal, "x" .. tostring(r.amount or 1), nm
	elseif r.type == "kit" then
		return PORTRAIT[r.kit] or ic("act_blessing"), K.RARITY[r.rarity or "EPIC"] or "purple", string.upper(r.kit or r.name or ""), r.rarity or "EPIC"
	end
	return ic("hud_gift"), "grey", "", r.name or "Reward"
end
local function rewardDesc(r)
	if r.type == "cash" then return "+" .. fmt(r.amt) .. " Cash to spend in the Shop." end
	if r.type == "rolls" then return "+" .. r.amt .. (r.amt == 1 and " Roll" or " Rolls") .. " for the blessing machine." end
	if r.type == "potion" then return (POTION[r.id] and POTION[r.id].desc or "A potion.") .. ((r.amount or 1) > 1 and (" (x" .. r.amount .. ")") or "") end
	if r.type == "kit" then
		local d = BP.DupeCash and BP.DupeCash[r.rarity or "EPIC"]
		return (KITDESC[r.kit] or "A blessing.") .. (d and ("  Own it already? You get " .. fmt(d) .. " Cash instead.") or "")
	end
	return ""
end
local function fitSize(s, size, maxW) local w = K.textW(s, size) return w > maxW and math.max(10, math.floor(size * maxW / w)) or size end

-- ===== signature: rising star motes =====
local moteSets = {}
local function makeMotes(layer, n, w, h, tint, zi, alphaMul)
	if K.lowGfx() then n = math.max(4, math.floor(n / 2)) end
	local set = { list = {}, w = w, h = h }
	local rnd = Random.new(n * 7 + w)
	for k = 1, n do
		local e = img(layer, ic("fx_star4"), { Name = "Mote", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = zi or 1, ImageColor3 = tint,
			ScaleType = Enum.ScaleType.Stretch })
		local m = { e = e, x = rnd:NextNumber(0, w), y = rnd:NextNumber(0, h), sp = rnd:NextNumber(18, 40), sw = rnd:NextNumber(6, 16),
			ph = rnd:NextNumber(0, 6.28), sz = rnd:NextNumber(10, 22), a = rnd:NextNumber(0.4, 0.75) * (alphaMul or 1), tw = rnd:NextNumber(1.6, 3.2) }
		e.Size = UDim2.fromOffset(m.sz, m.sz)
		e.ImageTransparency = 1 - m.a
		table.insert(set.list, m)
	end
	table.insert(moteSets, set)
	return set
end
local function stepMotes(dt, t)
	for _, set in ipairs(moteSets) do
		for _, m in ipairs(set.list) do
			m.y -= m.sp * dt
			if m.y < -20 then m.y = set.h + 20 m.x = math.random() * set.w end
			local s = 0.8 + 0.3 * (0.5 + 0.5 * math.sin(t * 6.28 / m.tw + m.ph))
			m.e.Position = UDim2.fromOffset(m.x + m.sw * math.sin(t * 0.9 + m.ph), m.y)
			m.e.Size = UDim2.fromOffset(m.sz * s, m.sz * s)
			m.e.Rotation = (t * 20 + m.ph * 50) % 360
		end
	end
end

-- ===== season card (purple): SEASON chip, name, timer, tier badge, XP bar, info =====
local SC = L.season
local season = ctx.card(panel, SC[1], SC[2], SC[3], SC[4], "purple", { name = "SeasonCard" })
local sf = season.face
local SW, SH = SC[3] - 8, SC[4] - 8
local bS = PHONE and 64 or 84
local badgeW = K.shadowedImg(sf, ic("bp_tier_badge"), 8, (SH - bS) / 2, bS, bS, 8, 4, 0.6, "TierBadge")
local _, setTierNum = otext(badgeW, { name = "TierNum", text = "1", x = 0, y = -bS * 0.06, w = bS, h = bS, size = PHONE and 32 or 40, sw = 9, sh = 3, z = 12 })
local tx = bS + 18
local chip = frame(sf, { Name = "SeasonChip", Position = UDim2.fromOffset(tx, PHONE and 7 or 12), Size = UDim2.fromOffset(PHONE and 84 or 96, 26), BackgroundColor3 = WHITE, ZIndex = 10 })
corner(chip, 13) stroke(chip, 3)
ptext(chip, { text = "SEASON " .. tostring(BP.SeasonNumber or 1), x = 0, y = 0, w = PHONE and 84 or 96, h = 26, size = PHONE and 14 or 16, color = INK, z = 11 })
otext(sf, { name = "SeasonName", text = string.upper(BP.SeasonName or "Season"), x = tx + (PHONE and 92 or 106), y = PHONE and 0 or 2, w = 260, h = 40,
	size = PHONE and 22 or 30, sw = 8, sh = 3, z = 10, alignX = Enum.TextXAlignment.Left })
local timerChip = frame(sf, { Name = "TimerChip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(SW - 10, PHONE and 8 or 10), Size = UDim2.fromOffset(PHONE and 118 or 136, 30),
	BackgroundColor3 = hex("2A2747"), ZIndex = 10, Visible = false })
corner(timerChip, 15) stroke(timerChip, 3)
img(timerChip, ic("hud_timer"), { Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(26, 26), ZIndex = 11 })
local _, setTimer = otext(timerChip, { name = "TimerText", text = "", x = 30, y = 0, w = (PHONE and 118 or 136) - 36, h = 30, size = PHONE and 15 or 17, sw = 5, sh = 2, z = 11 })
local barW = SW - tx - (PHONE and 48 or 54)
local xpBar = ctx.bar(sf, tx, PHONE and 40 or 52, barW, PHONE and 26 or 32, { z = 10, size = PHONE and 16 or 19, pal = { "FF9FDA", "C06BF5", "8240E8" } })
do -- moving shine on the XP fill
	local sh = frame(xpBar.fill, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 11 })
	corner(sh, 16)
	local g = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 0.85), NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(0.58, 0.85), NumberSequenceKeypoint.new(1, 1) }) }, sh)
	fx:shine(g, season.g, 2.8, 0.9, 0.4)
end
local infoWrap = K.shadowedImg(sf, ic("ui_info"), tx + barW + 8, PHONE and 38 or 50, PHONE and 30 or 36, PHONE and 30 or 36, 10, 3, 0.6, "InfoBtn")
local infoBtn = hit(infoWrap, "Info", 40)

-- XP sheet (popover under the season card)
local sheet = frame(panel, { Name = "XPSheet", Position = UDim2.fromOffset(SC[1] + 40, SC[2] + SC[4] + 6), Size = UDim2.fromOffset(PHONE and 400 or 470, PHONE and 268 or 300),
	BackgroundColor3 = WHITE, ZIndex = 80, Visible = false })
corner(sheet, 22) stroke(sheet, 4)
do
	local d = frame(sheet, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.7, ZIndex = 79 })
	corner(d, 22)
	otext(sheet, { name = "SheetTitle", text = "How to earn XP", x = 0, y = 4, w = PHONE and 400 or 470, h = 40, size = PHONE and 24 or 28, sw = 7, sh = 3, z = 82 })
	local X = BP.XP or {}
	local rows = {
		{ "hud_alive", "Play a round", "+" .. (X.RoundPlayed or 60) },
		{ "hud_timer", "Stay alive (every " .. (X.SurvivalEvery or 5) .. " s)", "+1" },
		{ "hud_ko", "Knock someone off", "+" .. (X.KnockOff or 30) },
		{ "hud_trophy", "Win a round", "+250" },
		{ "hud_crown", "First win of the day", "+" .. (X.FirstWinOfDay or 250) },
		{ "ui_scroll", "Daily quests", "+200-500" },
		{ "pot_xp", "XP Potion", "+300" },
	}
	local rh = PHONE and 30 or 34
	for i, r in ipairs(rows) do
		local y = 46 + (i - 1) * rh
		img(sheet, ic(r[1]), { Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(rh - 4, rh - 4), ZIndex = 82 })
		ptext(sheet, { text = r[2], x = 16 + rh + 4, y = y, w = 260, h = rh - 4, size = PHONE and 17 or 19, alignX = Enum.TextXAlignment.Left, z = 82 })
		otext(sheet, { name = "XPAmt", text = r[3] .. " XP", x = (PHONE and 400 or 470) - 150, y = y - 2, w = 136, h = rh, size = PHONE and 17 or 19, sw = 5, sh = 2, z = 82,
			color = hex("D98CFF"), alignX = Enum.TextXAlignment.Right })
	end
end
local sheetHit = hit(sheet, "CloseSheet", 90)
sheetHit.Activated:Connect(function() sheet.Visible = false end)
infoBtn.Activated:Connect(function() K.sfx("Click", 0.4) sheet.Visible = not sheet.Visible end)

-- ===== CLAIM ALL card (gold) =====
local CA = L.ca
local caCard = ctx.card(panel, CA[1], CA[2], CA[3], CA[4], "gold", { name = "ClaimAllCard", hero = true })
local caW, caH = CA[3] - 8, CA[4] - 8
local caIconWrap, caIcon = K.shadowedImg(caCard.face, ic("bp_claim_all"), 6, (caH - 64) / 2 - 2, 64, 64, 8, 4, 0.6, "ClaimIcon")
fx:bob(caIconWrap, caCard.g, { ay = 2, py = 2.2, ar = 5, pr = 2.8 })
local caText, setCaText, caDrop = otext(caCard.face, { name = "ClaimText", text = "CLAIM ALL!", x = 70, y = 0, w = caW - 76, h = caH, size = fitSize("CLAIM ALL!", 26, caW - 84), sw = 8, sh = 3, z = 10 })
local caPip = frame(caCard.slot, { Name = "Pip", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(38, 38),
	BackgroundColor3 = hex("F2423C"), ZIndex = 40 })
corner(caPip, 19) stroke(caPip, 3)
local _, setPip = otext(caPip, { name = "PipNum", text = "0", x = 0, y = -1, w = 38, h = 38, size = 20, sw = 6, sh = 2, z = 41 })
local caPulse = new("UIScale", { Scale = 1 }, caCard.pop)
local caBtn = hit(caCard.slot, "ClaimAll", 40)

-- ===== the track =====
local TR = L.track
local PITCH, CW, CH = L.pitch, L.cw, L.ch
local LW = L.label
-- signature motes behind the track (panel layer, under the cards)
do
local moteLayer = frame(panel, { Name = "Motes", Position = UDim2.fromOffset(TR[1], TR[2]), Size = UDim2.fromOffset(TR[3], TR[4]), ZIndex = 4, ClipsDescendants = true })
makeMotes(moteLayer, L.motes, TR[3], TR[4], hex("FFE9A8"), 4, 0.7)
end
do
local function rowLabel(y, text, pal, icon)
	local c = ctx.card(panel, TR[1], TR[2] + y, LW, CH, pal, { name = text .. "Label" })
	local iw = K.shadowedImg(c.face, icon, (LW - 8) / 2 - (PHONE and 28 or 32), PHONE and 22 or 26, PHONE and 56 or 64, PHONE and 56 or 64, 8, 4, 0.6, "LabelIcon")
	fx:bob(iw, c.g, { ay = 2, py = 2.6, ar = 4, pr = 3.0, ph1 = y })
	otext(c.face, { name = "LabelText", text = text, x = 0, y = CH - (PHONE and 64 or 70), w = LW - 8, h = 40, size = fitSize(text, PHONE and 18 or 20, LW - 18), sw = 7, sh = 3, z = 10 })
	return c
end
rowLabel(L.freeY, "FREE", "grey", ic("bp_free"))
rowLabel(L.premY, "PREMIUM", { "D98CFF", "A95CF5", "FFC23B" }, ic("bp_premium"))
end
local SX = TR[1] + LW + 8
local SWID = TR[3] - LW - 8
local CANVAS = TIERS * PITCH + 12
local scroll = new("ScrollingFrame", { Name = "TierScroll", Position = UDim2.fromOffset(SX, TR[2]), Size = UDim2.fromOffset(SWID, TR[4]),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = hex("A95CF5"), ScrollBarImageTransparency = 0.1,
	ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.fromOffset(CANVAS, 0), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
	ZIndex = 5, Selectable = false, ClipsDescendants = true, HorizontalScrollBarInset = Enum.ScrollBarInset.None }, panel)
-- the bar's track (custom: INK .2 under the native thumb)
do
local barTrack = frame(panel, { Name = "ScrollTrack", Position = UDim2.fromOffset(SX, TR[2] + TR[4] - 8), Size = UDim2.fromOffset(SWID, 8), BackgroundColor3 = INK, BackgroundTransparency = 0.8, ZIndex = 4 })
corner(barTrack, 4)
end
local function colX(t) return (t - 1) * PITCH + 6 + PITCH / 2 end
-- milestone strips (5,10,15,20,25)
for t = 5, TIERS, 5 do
	local s = frame(scroll, { Name = "Milestone" .. t, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(colX(t), L.freeY - 6),
		Size = UDim2.fromOffset(CW + 10, L.premY + CH - L.freeY + 12), BackgroundColor3 = t == TIERS and hex("7FF0E0") or GOLD, BackgroundTransparency = 0.78, ZIndex = 5 })
	corner(s, 24)
end
-- progress rail
local rail = frame(scroll, { Name = "Rail", Position = UDim2.fromOffset(colX(1), L.tierH / 2 - 5), Size = UDim2.fromOffset((TIERS - 1) * PITCH, 10),
	BackgroundColor3 = INK, BackgroundTransparency = 0.8, ZIndex = 6 })
corner(rail, 5)
local railFill = frame(rail, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = 7 })
corner(railFill, 5) stroke(railFill, 2)
K.grad(railFill, "purple", 0)
-- tier badges
local badges = {}
for t = 1, TIERS do
	local milestone = (t % 5 == 0)
	local bsz = (t == TIERS and L.badge + 14) or (milestone and L.badge + 8) or L.badge
	local asset = (t == TIERS and ic("bp_tier_celestial")) or (milestone and ic("bp_tier_gold")) or ic("bp_tier_badge")
	local wrap = frame(scroll, { Name = "Tier" .. t, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(colX(t), L.tierH / 2), Size = UDim2.fromOffset(bsz, bsz), ZIndex = 8 })
	local ring = frame(wrap, { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(bsz * 0.9, bsz * 0.9), ZIndex = 8, Visible = false })
	corner(ring, bsz) local rs = stroke(ring, 4, WHITE)
	local ringScale = new("UIScale", { Scale = 1 }, ring)
	local im = img(wrap, asset, { Name = "Badge", Size = UDim2.fromScale(1, 1), ZIndex = 9 })
	local _, setN = otext(wrap, { name = "Num", text = tostring(t), x = 0, y = -bsz * 0.07, w = bsz, h = bsz, size = math.floor(bsz * 0.46), sw = 7, sh = 2, z = 11 })
	badges[t] = { wrap = wrap, img = im, ring = ring, ringStroke = rs, ringScale = ringScale, milestone = milestone }
end
-- cards
local slots = { Free = {}, Premium = {} }
local hidePreviewRef -- set once the preview popover exists
local claimOne -- forward
local preview -- forward
for t = 1, TIERS do
	for _, track in ipairs({ "Free", "Premium" }) do
		local r = reward(track, t)
		local y = track == "Free" and L.freeY or L.premY
		local x = colX(t) - CW / 2
		if not r then
			-- empty free slot: a faint dotted ring keeps the rhythm
			local holder = frame(scroll, { Name = "Empty" .. t, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(CW, CH), ZIndex = 6 })
			for k = 0, 11 do
				local a = k / 12 * math.pi * 2
				local d = frame(holder, { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2 + math.cos(a) * 28, CH / 2 + math.sin(a) * 28),
					Size = UDim2.fromOffset(6, 6), BackgroundColor3 = INK, BackgroundTransparency = 0.85, ZIndex = 6 })
				corner(d, 3)
			end
		else
			local asset, pal, big, small = rewardLook(r)
			if r.kit == "Seraph" then pal = "teal" end
			local c = ctx.card(scroll, x, y, CW, CH, pal, { name = track .. t, hero = r.milestone == true })
			local fw = CW - 8
			local isz = L.icon
			ctx.art(c, fw / 2, L.artY, isz * 2.3, r.milestone and 0.55 or 0.4, isz * 1.7, { (fw - isz) / 2, L.artY - isz / 2, isz, isz }, asset)
			otext(c.face, { name = "Big", text = big, x = 0, y = L.bigY, w = fw, h = 34, size = fitSize(big, PHONE and 20 or 26, fw - 14), sw = 8, sh = 3, z = 10 })
			local smallL, _, smallD = otext(c.face, { name = "Small", text = string.upper(small), x = 0, y = L.smallY, w = fw, h = 22,
				size = fitSize(string.upper(small), PHONE and 12 or 14, fw - 12), sw = 5, sh = 2, z = 10 })
			local e = { c = c, r = r, track = track, t = t, small = smallL, smallD = smallD }
			e.dim = frame(c.face, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 24 })
			corner(e.dim, 18)
			e.whiten = frame(c.face, { Name = "Whiten", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 24 })
			corner(e.whiten, 18)
			e.lock = img(c.slot, ic("ui_lock"), { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -18, 1, -20), Size = UDim2.fromOffset(36, 36), ZIndex = 32, Visible = false })
			e.plock = img(c.slot, ic("bp_lock_premium"), { Name = "PremiumLock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -20, 1, -22), Size = UDim2.fromOffset(42, 42), ZIndex = 32, Visible = false })
			e.plockScale = new("UIScale", { Scale = 1 }, e.plock)
			e.check = img(c.slot, ic("ui_check"), { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW / 2, L.artY + 2), Size = UDim2.fromOffset(isz * 0.95, isz * 0.95),
				Rotation = -12, ZIndex = 32, Visible = false })
			local TGH = PHONE and 26 or 32
			local tag = frame(c.slot, { Name = "ClaimTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, PHONE and -14 or -18), Size = UDim2.fromOffset(CW - 18, TGH),
				BackgroundColor3 = WHITE, ZIndex = 33, Visible = false })
			corner(tag, TGH / 2) stroke(tag, 3)
			K.grad(tag, "lime") K.gloss(tag, TGH, TGH / 2, 33)
			otext(tag, { name = "TagText", text = "CLAIM!", x = 0, y = -1, w = CW - 18, h = TGH, size = PHONE and 15 or 19, sw = 6, sh = 2, z = 34 })
			fx:pillPulse(new("UIScale", { Scale = 1 }, tag), nil, nil, c.g)
			e.tag = tag
			e.bob = 0
			local b = hit(c.slot, "Button", 40)
			ctx.wire(c, b, function() claimOne(e) end)
			slots[track][t] = e
		end
	end
end
-- arrows
local function arrow(side)
	local s = PHONE and 42 or 48
	local x = side < 0 and (SX - s / 2 + 4) or (SX + SWID - s / 2 - 4)
	local w = K.shadowedImg(panel, ic(side < 0 and "ui_arrow_l" or "ui_arrow_r"), x, TR[2] + L.premY - s / 2 - 4, s, s, 45, 3, 0.55, side < 0 and "ArrowL" or "ArrowR")
	local b = hit(w, "Arrow", 46)
	b.Activated:Connect(function()
		K.sfx("Click", 0.4)
		local maxX = math.max(0, CANVAS - SWID)
		tween(scroll, 0.25, { CanvasPosition = Vector2.new(math.clamp(scroll.CanvasPosition.X + side * PITCH * 4, 0, maxX), 0) })
	end)
	return w
end
local arrowL, arrowR = arrow(-1), arrow(1)
local function updateArrows()
	local maxX = math.max(0, CANVAS - SWID)
	arrowL.Visible = scroll.CanvasPosition.X > 4
	arrowR.Visible = scroll.CanvasPosition.X < maxX - 4
end
scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function() updateArrows() if hidePreviewRef then hidePreviewRef() end end)
-- mouse wheel + drag scroll sideways (touch scrolls natively)
scroll.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		local maxX = math.max(0, CANVAS - SWID)
		scroll.CanvasPosition = Vector2.new(math.clamp(scroll.CanvasPosition.X - input.Position.Z * PITCH, 0, maxX), 0)
	end
end)
do
local dragging, dragStart, canvasStart = false, 0, 0
scroll.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true dragStart = input.Position.X canvasStart = scroll.CanvasPosition.X end
end)
UIS.InputChanged:Connect(function(input)
	if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
		local maxX = math.max(0, CANVAS - SWID)
		scroll.CanvasPosition = Vector2.new(math.clamp(canvasStart + (dragStart - input.Position.X) / math.max(ctx.fitScale.Scale, 0.3), 0, maxX), 0)
	end
end)
UIS.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end end)
end

-- ===== SERAPH panel (right) =====
local SP = L.seraph
local SPW, SPH = SP[3] - 8, SP[4] - 8
local sera = ctx.card(panel, SP[1], SP[2], SP[3], SP[4], "teal", { name = "SeraphPanel", hero = true, radius = 24, noCascade = false })
local sface = sera.face
-- moving gold edge (inner 3 px stroke whose gradient turns)
local edge = frame(sface, { Name = "GoldEdge", Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = 19 })
corner(edge, 21)
local edgeStroke = stroke(edge, 3, WHITE)
local edgeGrad = new("UIGradient", { Color = K.seq({ hex("FFE23A"), hex("FFFFFF"), hex("FFAE1F"), hex("FFE23A") }, { 0, 0.35, 0.7, 1 }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 0) }) }, edgeStroke)
local VPW, VPH = L.vpW, L.vpH
local VP = VPH
local vpY = L.vpY
local vpCX = SPW / 2
local glowS = img(sface, ART.fx_softglow, { Name = "HeroGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(vpCX, vpY + VP / 2), Size = UDim2.fromOffset(VPW * 1.2, VPW * 1.2),
	ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.05, ZIndex = 2 })
local raysS = img(sface, ART.rays_hero or ART.rays_card, { Name = "HeroRays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(vpCX, vpY + VP / 2),
	Size = UDim2.fromOffset(VPW * 1.7, VPW * 1.7), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.73, ZIndex = 2 })
fx:spin(raysS, sera.g, 4, 0)
do
local seraMotes = frame(sface, { Name = "Motes", Size = UDim2.fromScale(1, 1), ZIndex = 3 })
makeMotes(seraMotes, L.motes * 2, SPW, SPH, hex("D9FFF8"), 3, 1)
end
-- "PREMIUM" micro chip + TIER 25 ribbon
do
local pch = frame(sface, { Name = "PremChip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(SPW / 2, PHONE and 6 or 8), Size = UDim2.fromOffset(PHONE and 96 or 110, 22), BackgroundColor3 = WHITE, ZIndex = 21 })
corner(pch, 11) stroke(pch, 3)
K.grad(pch, { "D98CFF", "A95CF5", "8240E8" })
otext(pch, { name = "PremText", text = "PREMIUM", x = 0, y = -1, w = PHONE and 96 or 110, h = 22, size = PHONE and 13 or 15, sw = 5, sh = 1, z = 22 })
end
local ribW = math.floor(SPW * 0.82)
local ribH = math.floor(ribW * 320 / 1024)
local rib = img(sface, ic("ui_ribbon"), { Name = "Ribbon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(SPW / 2, PHONE and 20 or 24), Size = UDim2.fromOffset(ribW, ribH), ZIndex = 20,
	ScaleType = Enum.ScaleType.Stretch })
otext(rib, { name = "RibbonText", text = "TIER 25", x = 0, y = -ribH * 0.06, w = ribW, h = ribH, size = PHONE and 24 or 30, sw = 8, sh = 3, z = 22 })
-- the 3D Seraph (RS.BPPreview.Seraph), turntable; portrait fallback, never an empty box
local function makeSeraphView(parent, w, h, cx, cy, z)
	local holder = frame(parent, { Name = "SeraphView", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(w, h), ZIndex = z })
	local fallback = img(holder, PORTRAIT.Seraph, { Name = "Portrait", Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
	local view = { holder = holder, active = false, ang = 0 }
	local function build(src)
		if view.vf or not src then return end
		local ok = pcall(function()
			local vf = new("ViewportFrame", { Name = "VF", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(190, 205, 225),
				LightColor = WHITE, LightDirection = Vector3.new(-1, -1.2, -0.6), ZIndex = z + 1 }, holder)
			local wm = new("WorldModel", {}, vf)
			local m = src:Clone()
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BaseScript") or d:IsA("ModuleScript") then d:Destroy()
				elseif d:IsA("BasePart") then d.Anchored = true end
			end
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff end
			m.Parent = wm
			local root = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
			local rot = root and (root.CFrame - root.CFrame.Position) or CFrame.new()
			m:PivotTo(CFrame.new() * rot:Inverse() * (m:GetPivot() - m:GetPivot().Position))
			local bcf, bsize = m:GetBoundingBox()
			local center = bcf.Position
			view.base = m:GetPivot() - center
			view.model = m
			local cam = new("Camera", { FieldOfView = 30 }, vf)
			vf.CurrentCamera = cam
			local hgt = math.max(bsize.Y, bsize.X * 0.9, 4)
			local d = (hgt / 2 * 1.12) / math.tan(math.rad(15))
			cam.CFrame = CFrame.lookAt(Vector3.new(0, hgt * 0.04, -d), Vector3.new(0, 0, 0))
			view.vf = vf
		end)
		if ok and view.vf then fallback.Visible = false end
	end
	local function find()
		local f = RS:FindFirstChild("BPPreview")
		local s = f and f:FindFirstChild("Seraph")
		if s then build(s) end
		return f
	end
	local f = find()
	if not f then
		local con
		con = RS.ChildAdded:Connect(function(c)
			if c.Name == "BPPreview" then
				con:Disconnect()
				task.wait(0.2)
				local s = c:FindFirstChild("Seraph") or c:WaitForChild("Seraph", 10)
				if s then build(s) end
			end
		end)
	elseif not f:FindFirstChild("Seraph") then
		task.spawn(function() local s = f:WaitForChild("Seraph", 10) if s then build(s) end end)
	end
	function view.step(dt, t)
		if not view.model or not view.active then return end
		view.ang = (view.ang + dt * math.rad(18)) % (math.pi * 2)
		local bob = 0.15 * math.sin(t * 6.28 / 2.4)
		view.model:PivotTo(CFrame.new(0, bob, 0) * CFrame.Angles(0, view.ang, 0) * view.base)
	end
	return view
end
local seraView = makeSeraphView(sface, VPW, VPH, vpCX, vpY + VPH / 2, 6)
local eyeS = PHONE and 38 or 44
local eyeWrap = K.shadowedImg(sface, ic("ui_eye"), vpCX + VPW / 2 - eyeS - 2, vpY + 2, eyeS, eyeS, 24, 3, 0.55, "PreviewEye")
local eyeBtn = hit(eyeWrap, "Preview", 40)
local ny = vpY + VP + (PHONE and 0 or 2)
otext(sface, { name = "SeraphName", text = "SERAPH", x = 0, y = ny, w = SPW, h = L.name + 8, size = L.name, sw = 10, sh = 4, z = 20 })
local celY = ny + L.name + (PHONE and 6 or 12)
local celW = PHONE and 150 or 190
local cel = frame(sface, { Name = "CelestialChip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(SPW / 2, celY), Size = UDim2.fromOffset(celW, PHONE and 26 or 30),
	BackgroundColor3 = WHITE, ZIndex = 20 })
corner(cel, 15) stroke(cel, 3)
local celGrad = new("UIGradient", { Color = K.seq({ hex("2FD4C0"), hex("FFFFFF"), hex("FFD43B"), hex("2FD4C0") }, { 0, 0.4, 0.75, 1 }) }, cel)
otext(cel, { name = "CelText", text = "C E L E S T I A L", x = 0, y = -1, w = celW, h = PHONE and 26 or 30, size = PHONE and 15 or 18, sw = 6, sh = 2, z = 21 })
local tagY = celY + (PHONE and 30 or 40)
if not PHONE then
	otext(sface, { name = "Tagline", text = "The best blessing in the game.", x = 8, y = tagY, w = SPW - 16, h = 26, size = 19, sw = 6, sh = 2, z = 20 })
	tagY += 32
end
do
	local row = frame(sface, { Name = "AbilityRow", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(SPW / 2, tagY), Size = UDim2.fromOffset(SPW - 24, 30), ZIndex = 20 })
	local txt = "GLIDE  \u{B7}  slow your fall"
	local ts = PHONE and 14 or 17
	local tw = K.textW(txt, ts)
	local x0 = (SPW - 24 - (tw + 32)) / 2
	img(row, ic("act_blessing"), { Position = UDim2.fromOffset(x0, 1), Size = UDim2.fromOffset(28, 28), ZIndex = 21 })
	otext(row, { name = "AbilityText", text = txt, x = x0 + 32, y = 0, w = tw + 6, h = 30, size = ts, sw = 5, sh = 2, z = 21, alignX = Enum.TextXAlignment.Left })
end
-- bottom button
local btnH = L.btnH
local sbtn = ctx.pill(sface, 12, SPH - btnH - 12, SPW - 24, btnH, "UNLOCK PREMIUM", { pal = "lime", size = PHONE and 19 or 23, name = "SeraphBtn", noCascade = true })
local sbtnPulse = new("UIScale", { Scale = 1 }, sbtn.pop)
local priceChip = frame(sbtn.slot, { Name = "PriceChip", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(110, 28), BackgroundColor3 = WHITE, ZIndex = 45, Visible = false })
corner(priceChip, 14) stroke(priceChip, 3)
img(priceChip, ART.robux_dark or "", { Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(22, 22), ZIndex = 46 })
local priceText = ptext(priceChip, { text = "", x = 30, y = 0, w = 74, h = 28, size = 17, color = INK, z = 46 })
local miniBar = ctx.bar(sface, 18, SPH - btnH - 12, SPW - 36, btnH - 22, { z = 30, size = PHONE and 16 or 19, pal = "teal", name = "SeraphProgress" })
miniBar.track.Visible = false
local GPID = tonumber(BP.PremiumGamePassId) or 0
if GPID > 0 then
	task.spawn(function()
		local ok, info = pcall(function() return MPS:GetProductInfo(GPID, Enum.InfoType.GamePass) end)
		if ok and info and info.PriceInRobux then priceText.Text = fmt(info.PriceInRobux) end
	end)
end

-- ===== state =====
local function applyState(e)
	local s = claimState(e.track, e.t)
	e.state = s
	e.dim.BackgroundTransparency = (s == "locked") and 0.55 or ((s == "premium") and 1 or 1)
	e.whiten.BackgroundTransparency = (s == "claimed") and 0.45 or 1
	if s == "premium" then e.dim.BackgroundColor3 = hex("4B2A8A") e.dim.BackgroundTransparency = 0.5 else e.dim.BackgroundColor3 = INK end
	e.lock.Visible = (s == "locked")
	e.plock.Visible = (s == "premium")
	e.check.Visible = (s == "claimed")
	e.tag.Visible = (s == "claimable")
	e.small.Visible = (s ~= "claimable")
	if e.smallD then e.smallD.Visible = (s ~= "claimable") end
	e.c.ring.Thickness = (s == "claimable") and 4 or 0
	e.c.ring.Transparency = (s == "claimable") and 0 or 1
end
local lastTier = nil
local function refresh()
	local xp = xpNow()
	local tier, into, need = BP:progress(xp)
	setTierNum(tostring(tier))
	if need <= 0 then xpBar.set(1, "MAX TIER!") else xpBar.set(into / need, fmt(into) .. " / " .. fmt(need) .. " XP") end
	local frac = need > 0 and math.min(into / need, 0.999) or 0
	railFill.Size = UDim2.fromScale(math.clamp((tier - 1 + frac) / (TIERS - 1), 0, 1), 1)
	for t, b in ipairs(badges) do
		local reached = tier >= t
		if not b.milestone and t ~= TIERS then
			b.img.ImageColor3 = reached and WHITE or Color3.fromRGB(196, 196, 212)
		else
			b.img.ImageColor3 = reached and WHITE or Color3.fromRGB(222, 222, 232)
		end
		b.ring.Visible = (t == tier)
	end
	local ready = 0
	for _, track in ipairs({ "Free", "Premium" }) do
		for t = 1, TIERS do
			local e = slots[track][t]
			if e then applyState(e) if e.state == "claimable" then ready += 1 end end
		end
	end
	setPip(tostring(ready))
	caPip.Visible = ready > 0
	if ready > 0 then
		ctx.setPal(caCard, "gold") caIcon.Image = ic("bp_claim_all") setCaText("CLAIM ALL!")
	else
		ctx.setPal(caCard, "grey") caIcon.Image = ic("ui_check") setCaText("ALL CLAIMED")
	end
	caText.TextSize = fitSize(caText.Text, 26, caW - 84)
	if caDrop then caDrop.TextSize = caText.TextSize end
	-- season timer
	local ends = tonumber(BP.SeasonEndsUtc)
	if ends then
		local left = math.max(0, ends - os.time())
		local d, h = math.floor(left / 86400), math.floor(left % 86400 / 3600)
		setTimer(d > 0 and (d .. "d " .. h .. "h left") or (h .. "h left"))
		timerChip.Visible = true
	else timerChip.Visible = false end
	-- seraph button
	local sState = claimState("Premium", TIERS)
	miniBar.track.Visible = false
	sbtn.slot.Visible = true
	priceChip.Visible = false
	sbtn.btn.Visible = true
	if not premium() then
		if GPID > 0 then sbtn.set("UNLOCK PREMIUM") ctx.setPal(sbtn, "lime") priceChip.Visible = priceText.Text ~= ""
		else sbtn.set("COMING SOON") ctx.setPal(sbtn, "grey") end
	elseif sState == "locked" then
		sbtn.slot.Visible = false
		miniBar.track.Visible = true
		miniBar.set(math.clamp((tier - 1 + frac) / (TIERS - 1), 0, 1), "TIER " .. tier .. " / " .. TIERS)
	elseif sState == "claimable" then
		sbtn.set("CLAIM SERAPH!") ctx.setPal(sbtn, "gold")
	else
		local eq = pl:GetAttribute("CurrentKit") == "Seraph"
		sbtn.set(eq and "EQUIPPED" or "EQUIP SERAPH") ctx.setPal(sbtn, eq and "grey" or "lime")
	end
	lastTier = tier
end

-- ===== FX helpers =====
local function centerOf(e) local ap, as = e.c.slot.AbsolutePosition, e.c.slot.AbsoluteSize return ap + as / 2 end
local function celebrate(e, big)
	if K.reduced() then return end
	local p = centerOf(e)
	fx:burst(ctx.overlay, ART.fx_sparkle, p, ctx.fitScale.Scale, big and 22 or 14)
	fx:ripple(ctx.overlay, ART.fx_ripple, p, ctx.fitScale.Scale)
end
local function flip(e)
	if K.reduced() then applyState(e) return end
	local s = e.c.inScale
	tween(s, 0.08, { Scale = 0.94 })
	task.delay(0.08, function() applyState(e) tween(s, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end)
end
local function shake(e)
	local p = e.c.pop
	for i = 1, 4 do task.delay((i - 1) * 0.04, function() p.Position = UDim2.new(0.5, (i % 2 == 0) and 5 or -5, 0.5, 0) end) end
	task.delay(0.17, function() p.Position = UDim2.fromScale(0.5, 0.5) end)
end

-- ===== reveal overlay (kits: mini reveal; Seraph: full celestial reveal) =====
local revealGui = frame(gui, { Name = "Reveal", Size = UDim2.fromScale(1, 1), ZIndex = 40, Visible = false })
local revealDim = frame(revealGui, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0F1428"), BackgroundTransparency = 0.25, ZIndex = 70 })
revealDim.Active = true
local flash = frame(revealGui, { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 79 })
local rbox = frame(revealGui, { Name = "Box", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 560), ZIndex = 71 })
local rboxScale = new("UIScale", { Scale = 1 }, rbox)
local rRays = img(rbox, ART.rays_hero or ART.rays_card, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(320, 230), Size = UDim2.fromOffset(760, 760),
	ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.45, ZIndex = 71 })
local rGlow = img(rbox, ART.fx_softglow, { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(320, 230), Size = UDim2.fromOffset(460, 460),
	ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.1, ZIndex = 72 })
local rArtHolder = frame(rbox, { Name = "ArtHolder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(320, 230), Size = UDim2.fromOffset(340, 340), ZIndex = 73 })
local rArtScale = new("UIScale", { Scale = 1 }, rArtHolder)
local rPortrait = img(rArtHolder, "", { Name = "Portrait", Size = UDim2.fromScale(1, 1), ZIndex = 74 })
local rSera = makeSeraphView(rArtHolder, 340, 340, 170, 170, 74)
local rTitle, setRTitle = otext(rbox, { name = "RevealTitle", text = "", x = 0, y = 404, w = 640, h = 64, size = 50, sw = 12, sh = 5, z = 76 })
do
local revealMotes = frame(rbox, { Name = "Motes", Size = UDim2.fromScale(1, 1), ZIndex = 72 })
makeMotes(revealMotes, 26, 640, 560, hex("FFF3B0"), 72, 1)
end
local rEquip = ctx.pill(rbox, 120, 474, 220, 70, "EQUIP NOW", { pal = "lime", size = 26, name = "RevealEquip", noCascade = true })
local rLater = ctx.pill(rbox, 352, 474, 168, 70, "LATER", { pal = "grey", size = 26, name = "RevealLater", noCascade = true })
local revealKit = nil
local revealToken = 0
local function closeReveal()
	revealToken += 1
	revealGui.Visible = false
	rSera.active = false
end
local function reveal(kit, rarity, featured, previewOnly)
	revealToken += 1
	local my = revealToken
	revealKit = kit
	rboxScale.Scale = math.clamp(ctx.fitScale.Scale * 1.05, 0.45, 1.2)
	revealGui.Visible = true
	local pal = K.cols3(featured and "teal" or (K.RARITY[rarity or "EPIC"] or "purple"))
	rRays.ImageColor3 = featured and hex("FFE7A0") or pal[1]
	local isSera = kit == "Seraph" and rSera.vf ~= nil
	rSera.holder.Visible = isSera
	rSera.active = isSera
	rPortrait.Visible = not isSera
	rPortrait.Image = PORTRAIT[kit] or ic("act_blessing")
	local full = string.upper(kit) .. " UNLOCKED!"
	setRTitle("")
	rEquip.slot.Visible = true
	if previewOnly then
		setRTitle(string.upper(kit) .. "  \u{B7}  TIER 25")
		rArtScale.Scale = 1
		rEquip.slot.Visible = claimed("Premium", TIERS)
		return
	end
	if K.reduced() then
		setRTitle(full) rArtScale.Scale = 1
	else
		if featured then
			flash.BackgroundTransparency = 0
			tween(flash, 0.35, { BackgroundTransparency = 1 })
			K.sfx("Claim", 0.9)
		end
		rArtScale.Scale = 0.3
		tween(rArtScale, 0.35, { Scale = 1.1 }, Enum.EasingStyle.Back)
		task.delay(0.36, function() if my == revealToken then tween(rArtScale, 0.18, { Scale = 1 }) end end)
		for i = 1, #full do
			task.delay(0.25 + i * (featured and 0.06 or 0.035), function() if my == revealToken then setRTitle(string.sub(full, 1, i)) end end)
		end
		task.delay(0.3, function()
			if my ~= revealToken then return end
			local p = rArtHolder.AbsolutePosition + rArtHolder.AbsoluteSize / 2
			fx:burst(ctx.overlay, ART.fx_sparkle, p, rboxScale.Scale, featured and 30 or 18)
		end)
	end
	rEquip.set("EQUIP NOW") ctx.setPal(rEquip, "lime")
end
rEquip.btn.Activated:Connect(function()
	local ev = RS:FindFirstChild("SelectKit")
	if ev and revealKit then
		if pl:GetAttribute("InRound") == true then
			ctx.toast("Equip " .. tostring(revealKit) .. " in the lobby!", hex("E8A317")) -- v236: refused mid-round by the server
		else
			ev:FireServer(revealKit) K.sfx("Equip", 0.6)
		end
	end
	closeReveal()
end)
rLater.btn.Activated:Connect(closeReveal)

-- ===== preview popover (tap a card that can't be claimed right now) =====
local pop = frame(panel, { Name = "Preview", Size = UDim2.fromOffset(PHONE and 300 or 330, PHONE and 196 or 214), BackgroundColor3 = WHITE, ZIndex = 85, Visible = false })
corner(pop, 22) stroke(pop, 4)
do local d = frame(pop, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.7, ZIndex = 84 }) corner(d, 22) end
local popW = PHONE and 300 or 330
local popIcon = img(pop, "", { Name = "Icon", Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(84, 84), ZIndex = 86 })
local popName, setPopName, popNameDrop = otext(pop, { name = "PName", text = "", x = 104, y = 10, w = popW - 114, h = 40, size = 24, sw = 7, sh = 3, z = 86, alignX = Enum.TextXAlignment.Left })
local popSub = ptext(pop, { text = "", x = 104, y = 50, w = popW - 114, h = 22, size = 16, color = hex("8240E8"), alignX = Enum.TextXAlignment.Left, z = 86 })
local popDesc = ptext(pop, { text = "", x = 14, y = 98, w = popW - 28, h = 50, size = 16, wrap = true, alignX = Enum.TextXAlignment.Left, alignY = Enum.TextYAlignment.Top, z = 86 })
local popBtn = ctx.pill(pop, 14, (PHONE and 196 or 214) - 58, popW - 28, 50, "", { pal = "grey", size = 20, name = "PopBtn", noCascade = true, z = 88 })
local popEntry = nil
local function hidePreview() pop.Visible = false popEntry = nil end
hidePreviewRef = hidePreview
preview = function(e)
	if popEntry == e and pop.Visible then hidePreview() return end
	popEntry = e
	local asset, _, big, small = rewardLook(e.r)
	popIcon.Image = asset
	setPopName(e.r.type == "kit" and string.upper(e.r.kit) or (big .. " " .. small))
	popName.TextSize = fitSize(popName.Text, 24, popW - 120)
	if popNameDrop then popNameDrop.TextSize = popName.TextSize end
	popSub.Text = "Tier " .. e.t .. "  \u{B7}  " .. (e.track == "Premium" and "Premium" or "Free")
	popDesc.Text = rewardDesc(e.r)
	local s = claimState(e.track, e.t)
	if s == "premium" then popBtn.set(GPID > 0 and "UNLOCK PREMIUM" or "PREMIUM SOON") ctx.setPal(popBtn, GPID > 0 and "lime" or "grey")
	elseif s == "locked" then popBtn.set("REACH TIER " .. e.t) ctx.setPal(popBtn, "grey")
	elseif s == "claimed" then popBtn.set("CLAIMED") ctx.setPal(popBtn, "grey")
	else popBtn.set("CLAIM!") ctx.setPal(popBtn, "lime") end
	-- above the card, inside the panel
	local pAbs = panel.AbsolutePosition
	local sc = math.max(ctx.fitScale.Scale, 0.01)
	local cAbs = e.c.slot.AbsolutePosition
	local cx = (cAbs.X - pAbs.X) / sc + CW / 2
	local cy = (cAbs.Y - pAbs.Y) / sc
	local px = math.clamp(cx - popW / 2, 10, L.W - 20 - popW)
	local ph = PHONE and 196 or 214
	local py = cy - ph - 8
	if py < 10 then py = cy + CH + 8 end
	if py + ph > L.H - 20 then py = math.max(10, L.H - 20 - ph) end
	pop.Position = UDim2.fromOffset(px, py)
	pop.Visible = true
end
local buyEv = RS:FindFirstChild("BattlePassPurchase")
local function tryBuy()
	if premium() then ctx.toast("Your Premium pass is active!", hex("1FAA50")) return end
	if GPID <= 0 then ctx.toast("Premium unlocks soon!", NAVY) return end
	buyEv = buyEv or RS:FindFirstChild("BattlePassPurchase")
	if buyEv then buyEv:FireServer() end
end
popBtn.btn.Activated:Connect(function()
	local e = popEntry
	if not e then return end
	local s = claimState(e.track, e.t)
	hidePreview()
	if s == "claimable" then claimOne(e) elseif s == "premium" then tryBuy() end
end)

-- ===== claiming =====
local claimEv = RS:FindFirstChild("BattlePassClaim")
local claimAllEv = RS:FindFirstChild("BattlePassClaimAll")
local claimedEv = RS:FindFirstChild("BattlePassClaimed")
local pending = {}
claimOne = function(e)
	local s = claimState(e.track, e.t)
	if s ~= "claimable" then preview(e) return end
	hidePreview()
	claimEv = claimEv or RS:FindFirstChild("BattlePassClaim")
	if not claimEv then ctx.toast("Try again in a moment!", hex("FF3B5C")) shake(e) return end
	claimEv:FireServer(e.track, e.t)
	K.sfx("Claim", 0.5)
	tween(e.c.inScale, 0.08, { Scale = 0.94 })
	task.delay(0.1, function() tween(e.c.inScale, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end)
	local key = e.track .. e.t
	pending[key] = os.clock()
	task.delay(2, function()
		if pending[key] and not claimed(e.track, e.t) then pending[key] = nil shake(e) ctx.toast("Try again!", hex("FF3B5C")) end
	end)
	if not (claimedEv or RS:FindFirstChild("BattlePassClaimed")) then
		-- older server without the "what you got" event: celebrate right away
		celebrate(e) local _, _, big, small = rewardLook(e.r) ctx.toast("+" .. big .. " " .. small, hex("1FAA50"))
	end
end
local function summaryText(list)
	local cash, rolls, items = 0, 0, {}
	for _, it in ipairs(list) do
		local r = it.reward or reward(it.track, it.tier) or {}
		if it.dupe and it.dupe.cash then cash += it.dupe.cash
		elseif r.type == "cash" then cash += r.amt or 0
		elseif r.type == "rolls" then rolls += r.amt or 0
		elseif r.type == "potion" or r.type == "kit" then local _, _, _, small = rewardLook(r) table.insert(items, r.type == "kit" and string.upper(r.kit) or small) end
	end
	local parts = {}
	if cash > 0 then table.insert(parts, "+" .. fmt(cash) .. " Cash") end
	if rolls > 0 then table.insert(parts, "+" .. rolls .. (rolls == 1 and " Roll" or " Rolls")) end
	for _, s in ipairs(items) do table.insert(parts, s) end
	return table.concat(parts, "  \u{B7}  ")
end
local function onClaimed(list)
	if type(list) ~= "table" or #list == 0 then return end
	table.sort(list, function(a, b) if a.tier ~= b.tier then return (a.tier or 0) < (b.tier or 0) end return a.track == "Free" end)
	local kitReveal
	for i, it in ipairs(list) do
		pending[(it.track or "") .. tostring(it.tier)] = nil
		local e = slots[it.track] and slots[it.track][it.tier]
		if e then task.delay((i - 1) * 0.04, function() if gui.Enabled then celebrate(e, it.featured) flip(e) end end) end
		local r = it.reward or (e and e.r)
		if r and r.type == "kit" and not it.dupe then
			if not kitReveal or it.featured then kitReveal = { kit = r.kit, rarity = r.rarity, featured = it.featured or r.kit == "Seraph" } end
		end
	end
	local msg = (#list > 1 and ("Claimed " .. #list .. " rewards  \u{B7}  ") or "") .. summaryText(list)
	for _, it in ipairs(list) do if it.dupe and it.dupe.kit then msg ..= "  (you own " .. it.dupe.kit .. ")" break end end
	ctx.toast(msg, hex("1FAA50"))
	K.sfx("Claim", 0.6)
	if kitReveal and gui.Enabled then task.delay(0.25 + #list * 0.04, function() reveal(kitReveal.kit, kitReveal.rarity, kitReveal.featured) end) end
	task.defer(refresh)
end
local function bindClaimed(ev)
	if ev and ev:IsA("RemoteEvent") then claimedEv = ev ev.OnClientEvent:Connect(onClaimed) end
end
if claimedEv then bindClaimed(claimedEv) else
	task.spawn(function() bindClaimed(RS:WaitForChild("BattlePassClaimed", 30)) end)
end
local caBusy = 0
caBtn.Activated:Connect(function()
	if os.clock() < caBusy then return end
	local ready = BP:claimable(function(n) return pl:GetAttribute(n) end)
	if #ready == 0 then ctx.toast("Nothing to claim yet. Play rounds to earn XP!", NAVY) K.sfx("Click", 0.4) return end
	caBusy = os.clock() + 2.1
	tween(caCard.inScale, 0.08, { Scale = 0.94 })
	task.delay(0.1, function() tween(caCard.inScale, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end)
	claimAllEv = claimAllEv or RS:FindFirstChild("BattlePassClaimAll")
	if claimAllEv then
		claimAllEv:FireServer()
	else
		-- older server: one claim at a time, paced
		claimEv = claimEv or RS:FindFirstChild("BattlePassClaim")
		for i, it in ipairs(ready) do task.delay(0.3 * (i - 1), function() if claimEv then claimEv:FireServer(it.track, it.tier) end end) end
		caBusy = os.clock() + 0.3 * #ready + 0.2
	end
end)
sbtn.btn.Activated:Connect(function()
	local s = claimState("Premium", TIERS)
	if not premium() then tryBuy() return end
	if s == "claimable" then claimOne(slots.Premium[TIERS]) return end
	if s == "claimed" then
		if pl:GetAttribute("CurrentKit") == "Seraph" then ctx.toast("Seraph is equipped!", hex("1FAA50")) return end
		local ev = RS:FindFirstChild("SelectKit")
		-- v236 (reviewer fix): the server refuses kit changes mid-round (KitHandler), so say so instead of a false "equipped!"
		if pl:GetAttribute("InRound") == true then ctx.toast("Equip Seraph in the lobby!", hex("E8A317")) return end
		if ev then ev:FireServer("Seraph") K.sfx("Equip", 0.6) ctx.toast("Seraph equipped!", hex("1FAA50")) end
	end
end)
-- big preview of Seraph (eye): the full celestial view, no claim
eyeBtn.Activated:Connect(function()
	K.sfx("Click", 0.4)
	reveal("Seraph", "CELESTIAL", true, true)
end)

-- premium bought while open: the purple locks shatter left -> right
pl:GetAttributeChangedSignal("BattlePassPremium"):Connect(function()
	if premium() and gui.Enabled and not K.reduced() then
		local n = 0
		for t = 1, TIERS do
			local e = slots.Premium[t]
			if e and e.plock.Visible then
				n += 1
				task.delay(n * 0.03, function()
					tween(e.plockScale, 0.18, { Scale = 1.2 })
					task.delay(0.18, function() tween(e.plockScale, 0.16, { Scale = 0 }) end)
					task.delay(0.36, function() e.plockScale.Scale = 1 applyState(e) end)
				end)
			end
		end
		task.delay(n * 0.03 + 0.4, refresh)
		ctx.toast("Premium unlocked!", hex("1FAA50"))
	else refresh() end
end)

-- ===== per-frame: motes, seraph turntable, gold edge, celestial chip, current-tier ring, claimable bob =====
local hb
local t0 = os.clock()
local function step(dt)
	local t = os.clock() - t0
	local red = K.reduced()
	if not red then stepMotes(dt, t) end
	seraView.step(red and 0 or dt, red and 0 or t)
	rSera.step(dt, t)
	edgeGrad.Rotation = (t * 30) % 360
	celGrad.Offset = Vector2.new(math.sin(t * 1.2) * 0.4, 0)
	if not red then
		rRays.Rotation = (t * 8) % 360
		local tier = lastTier or 1
		local b = badges[math.clamp(tier, 1, TIERS)]
		if b then
			local ph = (t % 1.4) / 1.4
			b.ringScale.Scale = 1 + 0.35 * ph
			b.ringStroke.Transparency = ph
		end
		local readyN = tonumber(caPip.Visible and 1 or 0)
		caPulse.Scale = readyN > 0 and (1 + 0.02 + 0.02 * math.sin(t * 6.28 / 1.2)) or 1
		if claimState("Premium", TIERS) == "claimable" then sbtnPulse.Scale = 1 + 0.03 + 0.03 * math.sin(t * 6.28 / 1.0) else sbtnPulse.Scale = 1 end
	end
end
local function startLoop() if not hb then t0 = os.clock() hb = RunService.RenderStepped:Connect(step) end seraView.active = true end
local function stopLoop() if hb then hb:Disconnect() hb = nil end seraView.active = false closeReveal() hidePreview() sheet.Visible = false end

-- ===== open: sweep to the current tier (1/3 from the left) =====
local swept = false
local function scrollTarget()
	local tier = tierNow()
	local maxX = math.max(0, CANVAS - SWID)
	return math.clamp(colX(tier) - SWID / 3, 0, maxX)
end
ctx.opts.onOpen = function()
	refresh()
	local target = scrollTarget()
	if not swept and not K.reduced() then
		swept = true
		scroll.CanvasPosition = Vector2.zero
		task.delay(0.2, function() tween(scroll, 0.45, { CanvasPosition = Vector2.new(target, 0) }, Enum.EasingStyle.Quad) end)
	else
		scroll.CanvasPosition = Vector2.new(target, 0)
	end
	updateArrows()
	startLoop()
end
ctx.opts.onClose = function() stopLoop() end
pl:GetAttributeChangedSignal("BattlePassXP"):Connect(function()
	local before = lastTier
	refresh()
	if gui.Enabled and before and lastTier and lastTier > before then ctx.toast("TIER " .. lastTier .. " reached!", hex("8240E8")) K.sfx("Claim", 0.5) end
end)
pl:GetAttributeChangedSignal("CurrentKit"):Connect(function() if gui.Enabled then refresh() end end)
pl.AttributeChanged:Connect(function(name)
	if type(name) == "string" and string.sub(name, 1, 3) == "BP_" and gui.Enabled then refresh() end
end)
refresh()
updateArrows()
ctx.ready()
if gui.Enabled then startLoop() end
