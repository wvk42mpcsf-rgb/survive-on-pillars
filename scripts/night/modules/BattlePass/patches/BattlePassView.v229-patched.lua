-- BattlePassView (Tab, Oct 10 2026, SOP Test v17): the Battle Pass in the shop's look, built on ReplicatedStorage.SopUI.
-- LOOK-ONLY restyle of BattlePassUI.BuilderV5 (kept beside it as BuilderV5Legacy, disabled): same data
-- (ReplicatedStorage.BattlePassData), same player attributes (BattlePassXP, BattlePassPremium, BP_<Free|Premium>Claimed_<tier>),
-- same remotes (BattlePassClaim:FireServer(track, tier), BattlePassPurchase:FireServer()), same DP_Close (console B).
-- What changed for the player: tap a reward to claim it (no separate preview + CLAIM step), a "Claim All!" button, the track
-- opens scrolled to your level, and the panel follows the v15 rule (centred once below the top bar, all other GUI off).
-- ROLLBACK: BattlePassUI.BattlePassView.Enabled = false and BattlePassUI.BuilderV5Legacy.Enabled = true.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local K = require(RS:WaitForChild("SopUI"))
local BPData = require(RS:WaitForChild("BattlePassData", 10))
local pl = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end
local ART = K.Art
local hex, WHITE, INK, NAVY = K.hex, K.WHITE, K.INK, K.NAVY
local otext, ptext, frame, corner, stroke, img, hit, new = K.otext, K.ptext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new
local XPL, TIERS = BPData.XP_PER_LEVEL, BPData.TIERS

local ctx = K.panel(gui, { W = 1004, H = 660, phoneH = 370, title = "Battle Pass!", icon = ART.ic_pass, iconSize = 150, iconRot = -12, titleX = 146, titleSize = 82,
	displayOrder = 193, cascadeLimitY = function(c) return c.main.AbsolutePosition.Y + c.main.AbsoluteSize.Y + 40 end })
local panel = ctx.panel
local fx = ctx.fx

-- everything scrolls vertically on phones (the 650 px design is taller than a phone panel); on iPad / PC it simply fits
local list = new("ScrollingFrame", { Name = "List", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 9, ScrollBarImageColor3 = hex("C9CCD6"), CanvasSize = UDim2.fromOffset(0, 640), ScrollingDirection = Enum.ScrollingDirection.Y,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 4, Selectable = false }, panel)
fx.clip = list

-- [lane C] curve: the level math lives in BattlePassData (1,100 -> 3,170 XP per tier)
local function playerLevel() local xp = pl:GetAttribute("BattlePassXP") or 0 return BPData:levelFromXP(xp), xp end
local function premium() return pl:GetAttribute("BattlePassPremium") == true end
local function reward(track, lv) return track == "Premium" and BPData.Premium[lv] or BPData.Free[lv] end
local function claimState(track, lv)
	local r = reward(track, lv)
	if not r then return "empty" end
	if pl:GetAttribute("BP_" .. track .. "Claimed_" .. lv) then return "claimed" end
	if playerLevel() >= lv and (track == "Free" or premium()) then return "claimable" end
	return "locked"
end

-- ===== top row =====
local Y0 = 22
-- level card (purple): star + "Level 7!" + XP bar + season line
local lvCard = ctx.card(list, 22, Y0, 470, 128, "purple", { name = "LevelCard" })
ctx.art(lvCard, 66, 60, 190, 0.5, 150, { 10, 6, 112, 112 }, ART.ic_star or ART.star_gold)
local lvText, setLv = otext(lvCard.face, { name = "LevelText", text = "Level 1!", x = 128, y = 8, w = 330, h = 52, size = 44, sw = 10, sh = 4, z = 10,
	alignX = Enum.TextXAlignment.Left })
local xpBar = ctx.bar(lvCard.face, 130, 64, 318, 34, { z = 10, size = 20 })
local seasonL = otext(lvCard.face, { name = "Season", text = "Season 9  ·  6 weeks 2 days left", x = 130, y = 98, w = 330, h = 22, size = 17, sw = 5, sh = 2, z = 10,
	alignX = Enum.TextXAlignment.Left })
-- claim all (green)
local caCard = ctx.card(list, 504, Y0, 222, 128, "green", { name = "ClaimAllCard" })
local caCount, setCa = otext(caCard.face, { name = "ReadyText", text = "0 ready!", x = 0, y = 10, w = 214, h = 36, size = 28, sw = 8, sh = 3, z = 10 })
local claimAll = ctx.pill(caCard.face, 18, 52, 178, 62, "Claim All!", { pal = "lime", size = 27, name = "ClaimAll", noCascade = true, pulse = true })
-- the pass (gold): crown + unlock pill
local passCard = ctx.card(list, 738, Y0, 236, 128, "gold", { name = "PassCard", hero = true })
ctx.art(passCard, 52, 62, 170, 0.55, 130, { 4, 14, 96, 96 }, ART.vip)
local passTitle, setPassTitle = otext(passCard.face, { name = "PassTitle", text = "Premium!", x = 92, y = 12, w = 132, h = 32, size = 17, sw = 7, sh = 3, z = 10 })
local unlock = ctx.pill(passCard.face, 98, 50, 126, 62, "Unlock!", { pal = "lime", size = 25, name = "Unlock", noCascade = true })

-- ===== the track =====
local TY = Y0 + 128 + 14
local COLW, CARDW, CARDH = 150, 138, 188
-- row tags on the left
local function rowTag(y, text, pal, icon)
	local c = ctx.card(list, 22, y, 104, CARDH, pal, { name = text .. "Tag", noShine = false })
	if icon then
		img(c.face, icon, { Name = "TagIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(48, 68), Size = UDim2.fromOffset(78, 78), ZIndex = 8 })
	end
	otext(c.face, { name = "TagText", text = text, x = 0, y = 116, w = 96, h = 40, size = 28, sw = 8, sh = 3, z = 10 })
	return c
end
local CHIPS_H = 56
local FREE_Y, PREM_Y = TY + CHIPS_H + 6, TY + CHIPS_H + 6 + CARDH + 12
rowTag(FREE_Y, "Free!", "mint", ART.ic_daily)
rowTag(PREM_Y, "Pass!", "gold", ART.ic_pass)
local track = new("ScrollingFrame", { Name = "TierScroll", Position = UDim2.fromOffset(136, TY), Size = UDim2.fromOffset(846, CHIPS_H + 6 + CARDH * 2 + 12 + 14),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = hex("C9CCD6"),
	ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.fromOffset(TIERS * COLW + 8, 0), ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
	ZIndex = 5, Selectable = false, ClipsDescendants = true }, list)
-- the level line behind the chips
local line = frame(track, { Name = "Line", Position = UDim2.fromOffset(COLW / 2, 20), Size = UDim2.fromOffset((TIERS - 1) * COLW, 16), BackgroundColor3 = hex("2A2747"), ZIndex = 5 })
corner(line, 8) stroke(line, 3)
local lineFill = frame(line, { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, ZIndex = 6 })
corner(lineFill, 8)
K.grad(lineFill, "lime")
local LOOK = { cash = "mint", rolls = "sky", potion = "pink" }
local function rewardArt(r)
	if r.type == "cash" then return ART.cash2 or K.Icon.cash end
	if r.type == "rolls" then return ART.roll2 or K.Icon.roll end
	if r.type == "potion" then return ART.ic_items end
	if r.type == "kit" then return r.kit == "Chronos" and (ART.ic_star or ART.ic_blessings) or ART.ic_blessings end
	return ART.ic_daily
end
local function rewardTexts(r)
	if r.type == "cash" then return K.format(r.amt), "Cash" end
	if r.type == "rolls" then return K.format(r.amt), r.amt == 1 and "Roll" or "Rolls" end
	if r.type == "potion" then return "x" .. tostring(r.amount or 1), r.name or "Potion" end
	if r.type == "kit" then return r.kit or r.name, (r.rarity or "RARE") .. "!" end
	return "", r.name or "Reward"
end
local slots = {}  -- [track][lv] = { c, r, state ui }
local chips = {}
local claim -- forward
for i = 1, TIERS do
	local x = (i - 1) * COLW + (COLW - CARDW) / 2
	-- tier chip
	local chip = frame(track, { Name = "Chip" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((i - 1) * COLW + COLW / 2, 28),
		Size = UDim2.fromOffset(52, 52), BackgroundColor3 = WHITE, ZIndex = 8 })
	corner(chip, 26) stroke(chip, 4)
	local cg = K.grad(chip, "purple")
	K.gloss(chip, 52, 26, 8)
	local _, setChip = otext(chip, { name = "ChipText", text = tostring(i), x = 0, y = -1, w = 52, h = 52, size = 28, sw = 8, sh = 2, z = 10 })
	chips[i] = { f = chip, g = cg, set = setChip }
	for _, tr in ipairs({ "Free", "Premium" }) do
		local r = reward(tr, i)
		local y = tr == "Free" and (CHIPS_H + 6) or (CHIPS_H + 6 + CARDH + 12)
		local pal = r and (r.type == "kit" and (K.RARITY[r.rarity or "RARE"] or "blue") or LOOK[r.type] or "blue") or "grey"
		local c = ctx.card(track, x, y, CARDW, CARDH, pal, { name = tr .. i, noShine = not r })
		local e = { c = c, r = r, track = tr, lv = i }
		if r then
			local big, small = rewardTexts(r)
			ctx.art(c, CARDW / 2 - 4, 66, 200, 0.42, 150, { 21, 14, 88, 88 }, rewardArt(r))
			local function fitSize(s, size, maxW) local w = K.textW(s, size) return w > maxW and math.floor(size * maxW / w) or size end
			otext(c.face, { name = "Big", text = big, x = 0, y = 104, w = CARDW - 8, h = 40, size = fitSize(big, 34, CARDW - 22), sw = 9, sh = 3, z = 10 })
			local sl, _, sd = otext(c.face, { name = "Small", text = small, x = 0, y = 140, w = CARDW - 8, h = 28, size = fitSize(small, 20, CARDW - 20), sw = 6, sh = 2, z = 10 })
			e.small, e.smallDrop = sl, sd
			-- state layers
			e.dim = frame(c.face, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("15131F"), BackgroundTransparency = 1, ZIndex = 24 })
			corner(e.dim, 18)
			e.lock = img(c.face, ART.ic_lock or "", { Name = "Lock", Position = UDim2.fromOffset(CARDW - 8 - 44, 4), Size = UDim2.fromOffset(40, 40), ZIndex = 26, Visible = false })
			e.check = img(c.face, ART.ic_check or "", { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((CARDW - 8) / 2, 66),
				Size = UDim2.fromOffset(78, 78), ZIndex = 26, Visible = false })
			local tagC = frame(c.slot, { Name = "ClaimTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(112, 40),
				BackgroundColor3 = WHITE, ZIndex = 30, Visible = false })
			corner(tagC, 20) stroke(tagC, 4)
			K.grad(tagC, "lime")
			K.gloss(tagC, 40, 20, 30)
			otext(tagC, { name = "ClaimText", text = "Claim!", x = 0, y = -1, w = 112, h = 40, size = 24, sw = 7, sh = 2, z = 31 })
			local ts = new("UIScale", { Scale = 1 }, tagC)
			fx:pillPulse(ts, nil, nil, c.g)
			e.tag = tagC
			local b = hit(c.slot, "Button", 40)
			e.btn = b
			ctx.wire(c, b, function() claim(e) end)
		else
			-- no free reward on this tier: a faint empty socket (no "-" glyph), so the eye goes to the real rewards
			c.face.BackgroundTransparency = 0.6
			img(c.face, ART.ic_star or "", { Name = "Empty", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((CARDW - 8) / 2, 84),
				Size = UDim2.fromOffset(54, 54), ImageTransparency = 0.82, ZIndex = 10 })
		end
		slots[tr] = slots[tr] or {}
		slots[tr][i] = e
	end
end

-- ===== state =====
local function applyState(e)
	if not e.r then return end
	local s = claimState(e.track, e.lv)
	e.state = s
	e.dim.BackgroundTransparency = (s == "claimed") and 0.45 or ((s == "locked") and 0.62 or 1)
	e.lock.Visible = (s == "locked")
	e.check.Visible = (s == "claimed")
	e.tag.Visible = (s == "claimable")
	e.small.Visible = (s ~= "claimable")
	if e.smallDrop then e.smallDrop.Visible = (s ~= "claimable") end
	e.c.ring.Thickness = (s == "claimable") and 4 or 0
	e.c.ring.Transparency = (s == "claimable") and 0 or 1
end
local function refresh()
	local lvl, xp = playerLevel()
	setLv("Level " .. math.min(lvl, TIERS) .. "!")
	local _, into, need = BPData:progress(xp)
	need = math.max(need, 1)
	-- v94: at Level 25 every tier is unlocked; it used to show "x / 3,000 XP" toward a Level 26 that doesn't exist
	if lvl >= TIERS then xpBar.set(1, "MAX!") else xpBar.set(into / need, K.format(into) .. " / " .. K.format(need) .. " XP") end
	lineFill.Size = UDim2.fromScale(math.clamp((math.min(lvl, TIERS) - 1 + math.min(into / need, 0.999)) / (TIERS - 1), 0, 1), 1)
	for i, ch in ipairs(chips) do
		ch.g.Color = K.seq(K.cols3(lvl >= i and "purple" or "grey"), { 0, 0.55, 1 })
	end
	local ready = 0
	for _, tr in ipairs({ "Free", "Premium" }) do
		for i = 1, TIERS do
			local e = slots[tr][i]
			applyState(e)
			if e.state == "claimable" then ready += 1 end
		end
	end
	setCa(ready == 0 and "All caught up!" or (ready .. " ready!"))
	ctx.setPal(claimAll, ready > 0 and "lime" or "grey")
	claimAll.set(ready > 0 and "Claim All!" or "Claim All")
	if premium() then
		setPassTitle("Owned!")
		unlock.set("Active!")
		ctx.setPal(unlock, "sky")
	else
		setPassTitle("Premium!")
		unlock.set((BPData.PremiumGamePassId or 0) > 0 and "Unlock!" or "Soon!")
		ctx.setPal(unlock, "lime")
	end
end

local function celebrate(e)
	if K.reduced() then return end
	local ap, as = e.c.slot.AbsolutePosition, e.c.slot.AbsoluteSize
	local p = ap + as / 2
	fx:burst(ctx.overlay, ART.fx_sparkle, p, ctx.fitScale.Scale, 16)
	fx:ripple(ctx.overlay, ART.fx_ripple, p, ctx.fitScale.Scale)
end
local claimEv = RS:FindFirstChild("BattlePassClaim")
local buyEv = RS:FindFirstChild("BattlePassPurchase")
claim = function(e)
	local s = claimState(e.track, e.lv)
	if s == "claimable" then
		claimEv = claimEv or RS:FindFirstChild("BattlePassClaim")
		if claimEv then claimEv:FireServer(e.track, e.lv) end
		K.sfx("Claim", 0.5)
		celebrate(e)
		local big, small = rewardTexts(e.r)
		ctx.toast("+" .. big .. " " .. small, hex("1FAA50"))
	elseif s == "claimed" then
		ctx.toast("Already claimed!", hex("1FAA50"))
	elseif e.track == "Premium" and not premium() then
		ctx.toast("Unlock the Battle Pass to get this!", hex("FF3B5C"))
	else
		ctx.toast("Reach Level " .. e.lv .. " to claim!", hex("FF3B5C"))
	end
end
local caBusyUntil = 0
claimAll.btn.Activated:Connect(function()
	-- BattlePassClaimServer rate-limits claims to 4 per second, so Claim All paces them 0.3 s apart (and ignores re-taps meanwhile)
	if os.clock() < caBusyUntil then return end
	local n = 0
	for _, tr in ipairs({ "Free", "Premium" }) do
		for i = 1, TIERS do
			local e = slots[tr][i]
			if claimState(tr, i) == "claimable" then
				n += 1
				task.delay(0.3 * (n - 1), function()
					if claimState(tr, i) == "claimable" then
						claimEv = claimEv or RS:FindFirstChild("BattlePassClaim")
						if claimEv then claimEv:FireServer(tr, i) end
						celebrate(e)
					end
				end)
			end
		end
	end
	caBusyUntil = os.clock() + 0.3 * n
	if n > 0 then K.sfx("Claim", 0.5) ctx.toast("Claimed " .. n .. " rewards!", hex("1FAA50")) else ctx.toast("Nothing to claim yet!", NAVY) end
end)
unlock.btn.Activated:Connect(function()
	if premium() then ctx.toast("Your Battle Pass is active!", hex("1FAA50")) return end
	if (BPData.PremiumGamePassId or 0) <= 0 then ctx.toast("The Battle Pass unlocks soon!", NAVY) return end
	buyEv = buyEv or RS:FindFirstChild("BattlePassPurchase")
	if buyEv then buyEv:FireServer() end
end)

-- mouse drag scrolls the track sideways (touch scrolls natively)
local dragging, dragStart, canvasStart = false, 0, 0
track.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true dragStart = input.Position.X canvasStart = track.CanvasPosition.X end
end)
UIS.InputChanged:Connect(function(input)
	if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
		local maxX = math.max(0, TIERS * COLW + 8 - 846)
		track.CanvasPosition = Vector2.new(math.clamp(canvasStart + (dragStart - input.Position.X) / math.max(ctx.fitScale.Scale, 0.3), 0, maxX), 0)
	end
end)
UIS.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end end)

local function scrollToLevel()
	local lvl = playerLevel()
	local maxX = math.max(0, TIERS * COLW + 8 - 846)
	track.CanvasPosition = Vector2.new(math.clamp((math.min(lvl, TIERS) - 2) * COLW, 0, maxX), 0)
end
ctx.opts.onOpen = function()
	refresh()
	list.CanvasPosition = Vector2.zero
	scrollToLevel()
end
pl:GetAttributeChangedSignal("BattlePassXP"):Connect(refresh)
pl:GetAttributeChangedSignal("BattlePassPremium"):Connect(refresh)
pl.AttributeChanged:Connect(function(name)
	if type(name) == "string" and string.sub(name, 1, 3) == "BP_" then refresh() end
end)
refresh()
ctx.ready()
