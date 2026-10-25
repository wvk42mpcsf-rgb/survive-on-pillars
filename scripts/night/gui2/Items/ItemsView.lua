-- ItemsView v2 (Tab, gui2 lane, Oct 14 2026): FULL redesign of the Items / Potions panel (InventoryGUI.ItemsView).
-- Look: "Potions!" on the white Shop panel; the six potions stand on two ink-outlined shelves (3 + 3). Each potion is a gradient
-- card: our flat potion glyph in a glass porthole on spinning rays, a liquid band that shimmers, a gold "x3" chip, the effect,
-- where to get more (BATTLE PASS / DAILY DAY 3...), and a lime USE! pill (grey GET MORE at x0; WAITING while a luck potion is
-- already on your next roll). A status strip on top: a pink "NEXT ROLL: MYTHICAL OR BETTER!" banner while a luck potion waits
-- (grey "NO LUCK POTION WAITING" otherwise) and a white balance box with the total.
-- Signature: rising bubbles (fx_bubble) drift up between the shelves and pop; little bubbles rise inside each porthole.
-- Using a potion: the bottle tilts -30, glugs 3 times, a coloured splash ring + sparkles burst, then "<name> used!".
-- Same behaviour as v35: same potions/order, same data (PotionUpdate {id,count} list + Potion_<id> attributes), same remote
-- (UsePotion:FireServer(id)), same one-luck-potion rule (RollLuck attribute), same open hook (HUD InventoryIcon toggles
-- InventoryGUI.Enabled), DP_Close via SopUI. No DataStore code. Custom icons only (night/ICON-IDS.json), FredokaOne only.
-- ROLLBACK: put the previous ItemsView back (ServerStorage.SOPvNNN_Removed.ItemsView_vNNN) or disable this one.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end
local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local INK = hex("15131F")
local otext, frame, corner, stroke, img, hit, new, ptext = K.otext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new, K.ptext
local ICON = {
	pot_cash = "rbxassetid://102893455034960",
	pot_xp = "rbxassetid://96652883009546",
	pot_luck = "rbxassetid://124320132590486",
	pot_legendary = "rbxassetid://130084341271003",
	pot_mythic = "rbxassetid://80367979447570",
	pot_celestial = "rbxassetid://72363061850345",
	fx_bubble = "rbxassetid://81434648127336",
	fx_ring = "rbxassetid://96543115647296",
	fx_star4 = "rbxassetid://99065666106233",
	bp_free = "rbxassetid://118498297083427",
	ui_calendar = "rbxassetid://102489646177023",
	ui_lock = "rbxassetid://73745952581785",
	ui_info = "rbxassetid://90412071797549",
}
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- PotionManager's six potions, same order as v21+
local ORDER = { "CashPotion", "XPPotion", "LuckPotion", "LegendaryLuckPotion", "MythicLuckPotion", "CelestialPotion" }
-- where = where to get more as of v239 (BattlePassData free/premium tracks + DailyRewardManager day 3 / day 7)
local DEFS = {
	CashPotion = { name = "Cash Potion", short = "Cash", desc = "+500 Cash, right away!", art = ICON.pot_cash, pal = "green", liquid = "5FD23A", where = "BATTLE PASS", whereIcon = ICON.bp_free,
		hint = "Earn Cash Potions in the Battle Pass!" },
	XPPotion = { name = "XP Potion", short = "XP", desc = "+300 Battle Pass XP!", art = ICON.pot_xp, pal = "blue", liquid = "4FAAF8", where = "BATTLE PASS", whereIcon = ICON.bp_free,
		hint = "Earn XP Potions in the Battle Pass!" },
	LuckPotion = { name = "Luck Potion", short = "Luck", desc = "Next roll: EPIC+", art = ICON.pot_luck, pal = "lime", liquid = "8EE83A", where = "BATTLE PASS", whereIcon = ICON.bp_free,
		hint = "Earn Luck Potions in the Battle Pass!", rarity = "EPIC" },
	LegendaryLuckPotion = { name = "Legendary Potion", short = "Legendary", desc = "Next roll: LEGENDARY+", art = ICON.pot_legendary, pal = "orange", liquid = "FF9A2E",
		where = "DAILY DAY 3", whereIcon = ICON.ui_calendar, hint = "Legendary Potions: Daily Rewards day 3 + the Battle Pass!", rarity = "LEGENDARY" },
	MythicLuckPotion = { name = "Mythic Potion", short = "Mythic", desc = "Next roll: MYTHICAL+", art = ICON.pot_mythic, pal = "pink", liquid = "FF6FB5",
		where = "DAILY DAY 7", whereIcon = ICON.ui_calendar, hint = "Mythic Potions: Daily Rewards day 7 + the Battle Pass!", rarity = "MYTHICAL" },
	CelestialPotion = { name = "Celestial Potion", short = "Celestial", desc = "Next roll: CELESTIAL!", art = ICON.pot_celestial, pal = "teal", liquid = "2FD4C0",
		where = "SUPER RARE", whereIcon = ICON.ui_info, hint = "Celestial Potions are super rare. Not in Season 1 yet!", rarity = "CELESTIAL" },
}
local LUCK_BY_RARITY = { EPIC = "LuckPotion", LEGENDARY = "LegendaryLuckPotion", MYTHICAL = "MythicLuckPotion", CELESTIAL = "CelestialPotion" }
local counts = {}
local lastUsed = nil

-- ===== layout =====
local PHONE = DP.IsPhone
local W = PHONE and 960 or 1004
local H = PHONE and 396 or 580
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "Potions!", icon = ART.ic_items, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 82, displayOrder = math.max(gui.DisplayOrder, 190) })
local panel = ctx.panel
local IW, IH = W - 10, H - 10
local L = PHONE and { top = 48, stripH = 46, cardY = 104, cw = 296, gap = 14, shelfH = 16, rowGap = 10, bottom = 12,
		cx = 54, ray = 120, glow = 96, ic = 72, txtX = 108, nameS = 20, descS = 15, pillH = 42, chipH = 0, badgeW = 50, badgeH = 26, badgeS = 16 }
	or { top = 58, stripH = 64, cardY = 136, cw = 300, gap = 20, shelfH = 20, rowGap = 14, bottom = 24,
		cx = 76, ray = 186, glow = 146, ic = 108, txtX = 146, nameS = 28, descS = 17, pillH = 46, chipH = 26, badgeW = 64, badgeH = 32, badgeS = 21 }
local CH = math.floor((IH - L.cardY - L.bottom - 2 * L.shelfH - L.rowGap) / 2)
local X0 = math.floor((IW - (3 * L.cw + 2 * L.gap)) / 2)

-- looping motion while open (tweens) + one RenderStepped for bubbles / liquid
local loops = {}
local function loop(obj, prop, from, to, t, style, rev, delay)
	table.insert(loops, { obj = obj, prop = prop, from = from, to = to, t = t, style = style or Enum.EasingStyle.Linear, rev = rev or false, delay = delay or 0 })
end
local loopToken, stepConn = 0, nil
local bubbles, liquids = {}, {}

-- ===== signature layer: bubbles rising behind the cards =====
local bubbleLayer = frame(panel, { Name = "Bubbles", Size = UDim2.fromScale(1, 1), ZIndex = 4 })
local NB = PHONE and 6 or 12
for k = 1, NB do
	local b = img(bubbleLayer, ICON.fx_bubble, { Name = "Bubble", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14),
		ImageTransparency = 1, ZIndex = 4, Visible = false })
	local seed = (k * 0.6180339) % 1
	table.insert(bubbles, { o = b, x = 20 + seed * (IW - 40), size = 8 + ((k * 7) % 13), speed = 46 + ((k * 13) % 30), ph = (k * 0.37) % 1,
		popAt = 0.45 + ((k * 0.29) % 0.5), wob = 6 + (k % 4) * 2, y0 = IH - 8, area = IH - 20 })
end

-- ===== status strip =====
local SW = PHONE and 600 or 620
local luck = ctx.card(panel, 22, L.top, SW, L.stripH, "grey", { name = "LuckBanner", radius = 14, noCascade = false })
local lfw, lfh = SW - 8, L.stripH - 8
local luckIconWrap, luckIcon = K.shadowedImg(luck.face, ICON.ui_info, 8, math.floor((lfh - (lfh - 6)) / 2), lfh - 6, lfh - 6, 10, 3, 0.6, "LuckIcon")
local _, setLuck = otext(luck.face, { name = "LuckText", text = "NO LUCK POTION WAITING", x = lfh + 10, y = 0, w = lfw - lfh - 20, h = lfh,
	size = PHONE and 19 or 24, sw = 7, sh = 3, z = 12, alignX = Enum.TextXAlignment.Left })
local luckScale = new("UIScale", { Scale = 1 }, luck.pop)

local BX = 22 + SW + (PHONE and 34 or 40)
local BW = IW - BX - 22
local box = frame(panel, { Name = "TotalBox", Position = UDim2.fromOffset(BX, L.top + 4), Size = UDim2.fromOffset(BW, L.stripH - 8), BackgroundColor3 = WHITE, ZIndex = 6 })
corner(box, 14) stroke(box, 4)
new("UIGradient", { Rotation = 90, Color = K.seq({ WHITE, hex("F3F5FA") }, { 0, 1 }) }, box)
local boxDrop = frame(panel, { Name = "TotalBoxDrop", Position = UDim2.fromOffset(BX, L.top + 4 + 3), Size = UDim2.fromOffset(BW, L.stripH - 8), BackgroundColor3 = hex("0A0A19"),
	BackgroundTransparency = 0.6, ZIndex = 5 })
corner(boxDrop, 14)
local bis = math.floor((L.stripH - 8) * 1.35)
local boxIcon = K.shadowedImg(panel, ICON.pot_luck, BX - math.floor(bis * 0.45), L.top + 4 + math.floor((L.stripH - 8 - bis) / 2), bis, bis, 8, 3, 0.6, "TotalIcon")
boxIcon.Rotation = -12
local totalL = ptext(box, { name = "TotalText", text = "0 POTIONS", x = math.floor(bis * 0.5), y = 0, w = BW - math.floor(bis * 0.5) - 8, h = L.stripH - 8,
	size = PHONE and 20 or 26, color = NAVY, z = 7 })

-- ===== shelves =====
local function shelf(y, n)
	local sx, sw = X0 - 14, 3 * L.cw + 2 * L.gap + 28
	local d = frame(panel, { Name = "ShelfDrop" .. n, Position = UDim2.fromOffset(sx, y + 4), Size = UDim2.fromOffset(sw, L.shelfH), BackgroundColor3 = hex("0A0A19"),
		BackgroundTransparency = 0.6, ZIndex = 4 })
	corner(d, 10)
	local s = frame(panel, { Name = "Shelf" .. n, Position = UDim2.fromOffset(sx, y), Size = UDim2.fromOffset(sw, L.shelfH), BackgroundColor3 = WHITE, ZIndex = 5 })
	corner(s, 10) stroke(s, 4)
	K.grad(s, "dark")
	K.gloss(s, L.shelfH, 10, 6, 2)
	-- two brackets under the plank
	for _, bx in ipairs({ 40, sw - 40 - 22 }) do
		local br = frame(panel, { Name = "Bracket", Position = UDim2.fromOffset(sx + bx, y + L.shelfH - 4), Size = UDim2.fromOffset(22, PHONE and 10 or 14),
			BackgroundColor3 = WHITE, ZIndex = 4 })
		corner(br, 10) stroke(br, 3) K.grad(br, "dark")
	end
end

-- ===== potion cards =====
local cards = {}
local function useId(id) end -- forward
for i, id in ipairs(ORDER) do
	local d = DEFS[id]
	local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
	local x = X0 + col * (L.cw + L.gap)
	local y = L.cardY + row * (CH + L.shelfH + L.rowGap)
	local c = ctx.card(panel, x, y, L.cw, CH, d.pal, { name = "Potion_" .. id })
	local fw, fh = L.cw - 8, CH - 8
	-- liquid band (bottom 40 %), shimmering
	local liq = frame(c.face, { Name = "Liquid", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0.40, 0),
		BackgroundColor3 = hex(d.liquid), BackgroundTransparency = 0.45, ZIndex = 1 })
	local liqG = new("UIGradient", { Rotation = 0, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.42, 0.5), NumberSequenceKeypoint.new(0.5, 0.05),
		NumberSequenceKeypoint.new(0.58, 0.5), NumberSequenceKeypoint.new(1, 0.5) }) }, liq)
	local surf = frame(c.face, { Name = "LiquidTop", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 0.60, 0), Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, ZIndex = 1 })
	table.insert(liquids, { g = liqG, ph = i * 0.23, surf = surf })
	-- porthole: white glass disc on rays
	local cy = math.floor(fh * 0.46)
	local disc = frame(c.face, { Name = "Porthole", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cx, cy), Size = UDim2.fromOffset(L.ic + 18, L.ic + 18),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, ZIndex = 3 })
	corner(disc, (L.ic + 18) / 2) stroke(disc, 3).Transparency = 0.2
	local wrap, art = ctx.art(c, L.cx, cy, L.ray, 0.42, L.glow, { L.cx - L.ic / 2, cy - L.ic / 2, L.ic, L.ic }, d.art)
	local gl = new("UIScale", { Scale = 1 }, wrap)
	-- tiny bubbles rising inside the porthole
	local mini = {}
	for k = 1, 2 do
		local mb = img(c.face, ICON.fx_bubble, { Name = "MiniBubble", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(9, 9), ImageTransparency = 1, ZIndex = 9, Visible = false })
		table.insert(mini, mb)
		table.insert(bubbles, { o = mb, x = L.cx - 14 + k * 12, size = 6 + k * 3, speed = 22 + k * 7, ph = (i * 0.31 + k * 0.5) % 1, popAt = 0.85,
			wob = 3, y0 = cy + L.ic * 0.25, area = L.ic * 0.75, mini = true })
	end
	-- count chip (gold) under the porthole
	local badge = frame(c.face, { Name = "CountBadge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cx, cy + L.ic / 2 + (PHONE and 4 or 8)),
		Size = UDim2.fromOffset(L.badgeW, L.badgeH), BackgroundColor3 = WHITE, ZIndex = 12 })
	corner(badge, 10) stroke(badge, 3)
	local badgeG = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("gold"), { 0, 0.55, 1 }) }, badge)
	local _, setBadge = otext(badge, { name = "CountText", text = "x0", x = 0, y = -1, w = L.badgeW, h = L.badgeH, size = L.badgeS, sw = 5, sh = 2, z = 13 })
	local badgeScale = new("UIScale", { Scale = 1 }, badge)
	-- text column
	local tx = L.txtX
	local tw = fw - tx - 8
	local function fitSize(s, size, maxW) local w = K.textW(s, size) return w > maxW and math.floor(size * maxW / w) or size end
	otext(c.face, { name = "PotionName", text = string.upper(d.short), x = tx, y = PHONE and 4 or 10, w = tw, h = L.nameS + 8, size = fitSize(string.upper(d.short), L.nameS, tw - 18), sw = 7, sh = 3, z = 12,
		alignX = Enum.TextXAlignment.Left })
	otext(c.face, { name = "Desc", text = d.desc, x = tx, y = PHONE and 30 or 40, w = tw, h = PHONE and 34 or 40, size = L.descS, sw = 5, sh = 2, z = 12, wrap = true, lineH = 1.0,
		alignX = Enum.TextXAlignment.Left, alignY = Enum.TextYAlignment.Top })
	local chip
	if L.chipH > 0 then
		chip = frame(c.face, { Name = "WhereChip", Position = UDim2.fromOffset(tx, 82), Size = UDim2.fromOffset(math.min(tw, K.textW(d.where, 14) + 44), L.chipH),
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.05, ZIndex = 12 })
		corner(chip, 10) stroke(chip, 2.5)
		img(chip, d.whereIcon, { Name = "WhereIcon", Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(L.chipH - 4, L.chipH - 4), ZIndex = 13 })
		ptext(chip, { name = "WhereText", text = d.where, x = L.chipH + 2, y = 0, w = 200, h = L.chipH, size = 14, color = NAVY, z = 13, alignX = Enum.TextXAlignment.Left })
	end
	-- ACTIVE tag (this luck potion is on your next roll)
	local active = frame(c.slot, { Name = "ActiveTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(L.cw - 34, 6), Size = UDim2.fromOffset(PHONE and 84 or 100, PHONE and 28 or 32),
		Rotation = 8, BackgroundColor3 = WHITE, ZIndex = 45, Visible = false })
	corner(active, 10) stroke(active, 3) K.grad(active, "pink")
	otext(active, { name = "ActiveText", text = "ACTIVE!", x = 0, y = -1, w = PHONE and 84 or 100, h = PHONE and 28 or 32, size = PHONE and 16 or 19, sw = 5, sh = 2, z = 46 })
	loop(active, "Rotation", 4, 12, 0.7, Enum.EasingStyle.Sine, true)
	-- USE pill
	local pw = tw
	local pill = ctx.pill(c.face, tx - 4, fh - L.pillH - (PHONE and 6 or 8), pw, L.pillH, "USE!", { pal = "lime", size = PHONE and 20 or 25, name = "Use", noCascade = true, z = 14 })
	-- whole card is a button too (hover gold ring + press squish)
	local cardBtn = hit(c.slot, "CardButton", 30)
	cards[id] = { c = c, setBadge = setBadge, badge = badge, badgeG = badgeG, badgeScale = badgeScale, pill = pill, art = art, wrap = wrap, gl = gl, active = active, chip = chip }
	ctx.wire(c, cardBtn, function() useId(id) end)
	pill.btn.Activated:Connect(function() useId(id) end)
	if col == 0 then shelf(y + CH - 6, row + 1) end
end

local function luckWaiting() return player:GetAttribute("RollLuck") end

local function refresh()
	local total = 0
	local waiting = luckWaiting()
	local activeId = waiting and LUCK_BY_RARITY[tostring(waiting)] or nil
	for _, id in ipairs(ORDER) do
		local n = counts[id] or 0
		total += n
		local e, d = cards[id], DEFS[id]
		e.setBadge("x" .. n)
		e.badgeG.Color = K.seq(K.cols3(n > 0 and "gold" or "grey"), { 0, 0.55, 1 })
		e.art.ImageTransparency = n > 0 and 0 or 0.5
		e.active.Visible = activeId == id
		local blocked = d.rarity ~= nil and waiting ~= nil
		if n <= 0 then
			e.pill.set("GET MORE") ctx.setPal(e.pill, "grey")
		elseif blocked then
			e.pill.set("WAITING") ctx.setPal(e.pill, "grey")
		else
			e.pill.set("USE!") ctx.setPal(e.pill, "lime")
		end
	end
	totalL.Text = total == 1 and "1 POTION" or (total .. " POTIONS")
	if activeId then
		ctx.setPal(luck, DEFS[activeId].pal == "pink" and "pink" or DEFS[activeId].pal)
		luckIcon.Image = DEFS[activeId].art
		for _, ch in ipairs(luckIconWrap:GetChildren()) do if ch:IsA("ImageLabel") then ch.Image = DEFS[activeId].art end end
		setLuck("NEXT ROLL: " .. DEFS[activeId].rarity .. " OR BETTER!")
	else
		ctx.setPal(luck, "grey")
		for _, ch in ipairs(luckIconWrap:GetChildren()) do if ch:IsA("ImageLabel") then ch.Image = ICON.ui_info end end
		setLuck(total > 0 and "NO LUCK POTION WAITING" or "GET POTIONS: BATTLE PASS + DAILY!")
	end
end

-- the "use" motion: tilt -30, three glugs, splash ring + sparkles
local function pourFx(id)
	local e = cards[id]
	if not e or K.reduced() then return end
	for _, ch in ipairs(e.wrap:GetChildren()) do
		if ch:IsA("ImageLabel") then
			ch.Rotation = 0
			tween(ch, 0.12, { Rotation = -30 }, Enum.EasingStyle.Back)
			task.delay(0.62, function() tween(ch, 0.14, { Rotation = 0 }, Enum.EasingStyle.Back) end)
		end
	end
	for k = 0, 2 do
		task.delay(0.14 + k * 0.15, function()
			e.gl.Scale = 1
			tween(e.gl, 0.07, { Scale = 1.12 }).Completed:Connect(function() tween(e.gl, 0.07, { Scale = 1 }) end)
		end)
	end
	task.delay(0.6, function()
		local ring = img(e.c.face, ICON.fx_ring, { Name = "Splash", AnchorPoint = Vector2.new(0.5, 0.5), Position = e.wrap.Position, Size = UDim2.fromOffset(30, 30),
			ImageColor3 = hex(DEFS[id].liquid), ImageTransparency = 0.05, ZIndex = 11 })
		tween(ring, 0.35, { Size = UDim2.fromOffset(L.ic * 2, L.ic * 2), ImageTransparency = 1 }).Completed:Connect(function() ring:Destroy() end)
		local ap, as = e.wrap.AbsolutePosition, e.wrap.AbsoluteSize
		pcall(function() ctx.fx:burst(ctx.overlay, ICON.fx_star4, ap + as / 2, ctx.fitScale.Scale, PHONE and 6 or 9) end)
	end)
end

function useId(id)
	local d = DEFS[id]
	if (counts[id] or 0) <= 0 then
		ctx.toast(d.hint, NAVY)
		return
	end
	if d.rarity and luckWaiting() ~= nil then
		ctx.toast("Your next roll already has a luck potion!", NAVY)
		return
	end
	local ev = RS:FindFirstChild("UsePotion")
	if ev then
		ev:FireServer(id)
		lastUsed = { id = id, n = counts[id], t = os.clock() }
		pourFx(id)
	end
end

-- PotionManager keeps each count in the Potion_<id> player attribute too: read them, so the panel is right even if the
-- first PotionUpdate fired before this script connected
for _, id in ipairs(ORDER) do
	local v = player:GetAttribute("Potion_" .. id)
	if type(v) == "number" then counts[id] = v end
end
local function usedCheck()
	if lastUsed and os.clock() - lastUsed.t < 5 and (counts[lastUsed.id] or 0) < lastUsed.n then
		K.sfx("Claim", 0.5)
		ctx.toast(DEFS[lastUsed.id].name .. " used!", hex("1FAA50"))
		local e = cards[lastUsed.id]
		if e and not K.reduced() then
			e.badgeScale.Scale = 1
			tween(e.badgeScale, 0.09, { Scale = 1.2 }).Completed:Connect(function() tween(e.badgeScale, 0.09, { Scale = 1 }) end)
		end
		lastUsed = nil
	end
end
player.AttributeChanged:Connect(function(name)
	if name == "RollLuck" then refresh() return end
	if type(name) ~= "string" or string.sub(name, 1, 7) ~= "Potion_" then return end
	local id = string.sub(name, 8)
	if not DEFS[id] then return end
	local v = player:GetAttribute(name)
	counts[id] = type(v) == "number" and v or 0
	usedCheck()
	refresh()
end)
local potionUpdateEvent = RS:WaitForChild("PotionUpdate", 5)
if potionUpdateEvent then
	potionUpdateEvent.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then return end
		for _, potion in ipairs(data) do if type(potion) == "table" and potion.id then counts[potion.id] = potion.count end end
		usedCheck()
		refresh()
	end)
end

-- ===== loops =====
local function stopLoops()
	loopToken += 1
	if stepConn then stepConn:Disconnect() stepConn = nil end
	for _, l in ipairs(loops) do if l.tw then l.tw:Cancel() l.tw = nil end l.obj[l.prop] = l.from end
	for _, b in ipairs(bubbles) do b.o.Visible = false end
	for _, q in ipairs(liquids) do q.g.Offset = Vector2.new(-1, 0) end
	luckScale.Scale = 1
end
local function startLoops()
	stopLoops()
	if K.reduced() then return end
	local my = loopToken
	for _, l in ipairs(loops) do
		l.obj[l.prop] = l.from
		l.tw = TweenService:Create(l.obj, TweenInfo.new(l.t, l.style, Enum.EasingDirection.Out, -1, l.rev, l.delay), { [l.prop] = l.to })
		l.tw:Play()
	end
	local t0 = os.clock()
	local half = PHONE or K.lowGfx()
	local acc = 0
	stepConn = RunService.RenderStepped:Connect(function(dt)
		if my ~= loopToken then return end
		acc += dt
		if half and acc < 1 / 30 then return end
		acc = 0
		local t = os.clock() - t0
		for _, b in ipairs(bubbles) do
			local life = b.area / b.speed
			local f = ((t / life) + b.ph) % 1
			local o = b.o
			if f > b.popAt + 0.06 then
				o.Visible = false
			else
				o.Visible = true
				local y = b.y0 - f * b.area
				o.Position = UDim2.fromOffset(b.x + math.sin((t + b.ph * 6) * 2.2) * b.wob, y)
				if f > b.popAt then
					local p = (f - b.popAt) / 0.06
					o.Size = UDim2.fromOffset(b.size * (1 + 0.3 * p), b.size * (1 + 0.3 * p))
					o.ImageTransparency = 0.55 + 0.45 * p
				else
					o.Size = UDim2.fromOffset(b.size, b.size)
					local fadeIn = math.min(1, f / 0.08)
					o.ImageTransparency = 1 - fadeIn * (b.mini and 0.6 or 0.5)
				end
			end
		end
		for _, q in ipairs(liquids) do
			q.g.Offset = Vector2.new(((t * 0.6 + q.ph) % 1) * 2.4 - 1.2, 0)
			q.surf.Position = UDim2.new(0, 0, 0.60, math.sin(t * 2 + q.ph * 9) * 1.5)
		end
		if luckWaiting() ~= nil then luckScale.Scale = 1 + 0.02 * math.sin(t * 5) else luckScale.Scale = 1 end
	end)
end

ctx.opts.onOpen = function() refresh() startLoops() end
ctx.opts.onClose = function() stopLoops() end
refresh()
ctx.ready()
