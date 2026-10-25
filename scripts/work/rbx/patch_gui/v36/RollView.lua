-- RollView (Tab, Oct 10 2026, SOP Test v26): the Roll screen in the shop's look, on ReplicatedStorage.SopUI.
-- LOOK-ONLY restyle of RollUI.Builder v14 (kept beside it as BuilderLegacy, disabled): same kits/odds table, same remotes
-- (PerformRoll:InvokeServer() -> {name, rarity}; ClaimDailyRoll:FireServer()), same attributes (Rolls, EpicPityCounter,
-- MythicPityCounter, DailyRollClaimedDate, Pass_FastRoll / Pass_FastRollPass / Pass_AutoRoll), same pass prompts
-- (ShopProducts.GamePasses.FastRollPass / AutoRoll), same reel timing (3.5 s normal, 1.5 s fast/auto) and auto-roll rule
-- (stops on EPIC or better). OpenRoll still toggles RollUI.Enabled; DeviceLayout still lists RollUI (console B closes it).
-- New: a centred white panel (the v15 rule: laid out once on open, every other GUI off), a reel of rarity cards with the
-- v18 blessing icons, rarity odds chips (tap = which blessings), pity bars, and BUY ROLLS now opens the shop (it had no
-- click handler at all before).
-- ROLLBACK: RollUI.RollView.Disabled = true and RollUI.BuilderLegacy.Disabled = false.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local K = require(RS:WaitForChild("SopUI"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end
local ART = K.Art
local hex, WHITE, NAVY, INK = K.hex, K.WHITE, K.NAVY, K.INK
local otext, frame, corner, stroke, new, img = K.otext, K.frame, K.corner, K.stroke, K.new, K.img

-- the v18 blessing icons (files/game/blessings/asset_ids.json, all Approved)
local BL_ART = {
	["Kangaroo"] = "rbxassetid://73990236728009", ["Flash"] = "rbxassetid://108111471479047", ["Tank"] = "rbxassetid://77696773306977",
	["Swimmer"] = "rbxassetid://103102187349169", ["Hot Potato"] = "rbxassetid://75586836165427", ["Sloth"] = "rbxassetid://91648709855906",
	["Phantom"] = "rbxassetid://102891831496924", ["Web Shooter"] = "rbxassetid://78860406099451", ["Builderman"] = "rbxassetid://74179753088028",
	["Keyboard Warrior"] = "rbxassetid://108163722850253", ["Phoenix"] = "rbxassetid://81883157035746", ["Judas"] = "rbxassetid://101033657750349",
	["Berserker"] = "rbxassetid://121230811761338", ["Infinity"] = "rbxassetid://124327545099983", ["Necromancer"] = "rbxassetid://103610917447037",
	["Seraph"] = "rbxassetid://102557917513927", ["Chronos"] = "rbxassetid://104361814825420",
}
-- same table as the legacy builder (KitHandler is the authority; this is for the reel filler + odds)
local kits = {
	{name = "Kangaroo",          rarity = "COMMON",    weight = 20,    desc = "Massive jump power. Bounces around the battlefield like crazy."},
	{name = "Flash",             rarity = "COMMON",    weight = 20,    desc = "Blazing footspeed. Fragile but very hard to catch."},
	{name = "Tank",              rarity = "COMMON",    weight = 20,    desc = "Heavy and slow, but hard to knock off a pillar."},
	{name = "Swimmer",           rarity = "RARE",      weight = 10,    desc = "Born in the deep. Survives in water on a meter, swims fast."},
	{name = "Hot Potato",        rarity = "RARE",      weight = 10,    desc = "Tick tock... pass the heat or get burned. Explosive chaos."},
	{name = "Sloth",             rarity = "RARE",      weight = 10,    desc = "Lie down and become untouchable — but you can't move for 10s."},
	{name = "Phantom",           rarity = "EPIC",      weight = 5,     desc = "Phase through danger. An otherworldly presence on the battlefield."},
	{name = "Web Shooter",       rarity = "EPIC",      weight = 5,     desc = "Swings into battle with sticky web shots."},
	{name = "Builderman",        rarity = "EPIC",      weight = 5,     desc = "The original legend. Builds his way to victory."},
	{name = "Keyboard Warrior",  rarity = "LEGENDARY", weight = 2,     desc = "Types fury into existence. Walks on keys across thin air."},
	{name = "Phoenix",           rarity = "LEGENDARY", weight = 2,     desc = "Rises from the ashes — cheat death once each round."},
	{name = "Judas",             rarity = "LEGENDARY", weight = 2,     desc = "Betrayal. Blink straight behind the enemy you're aiming at."},
	{name = "Berserker",         rarity = "MYTHICAL",  weight = 0.5,   desc = "Raging power that grows stronger the closer to defeat."},
	{name = "Infinity",          rarity = "MYTHICAL",  weight = 0.5,   desc = "Boundless energy. Power that never runs out."},
	{name = "Necromancer",       rarity = "MYTHICAL",  weight = 0.5,   desc = "Raise the dead. Summon skeletons that fight beside you."},
	{name = "Seraph",            rarity = "CELESTIAL", weight = 0.3,   desc = "Angelic radiance. The rarest blessing — blessed with divine power."},
	{name = "Chronos",           rarity = "CELESTIAL", weight = 0.3,   desc = "Master of time itself. Bends moments to his will."},
}
local rarityOrder = {"COMMON", "RARE", "EPIC", "LEGENDARY", "MYTHICAL", "CELESTIAL"}
local RANK = {COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6}
local totalWeight = 0
for _, k in ipairs(kits) do totalWeight += k.weight end
local function palOf(r) return K.RARITY[r] or "grey" end
local function colOf(r) local p = K.PAL[palOf(r)] return hex(p and p[2] or "DCE1EC") end
local function nice(r) return string.upper(string.sub(r, 1, 1)) .. string.lower(string.sub(r, 2)) end

local DPm = require(RS:WaitForChild("DeviceProfile"))
local PHONE0 = DPm.IsPhone == true
local ctx = K.panel(gui, { W = 1004, H = PHONE0 and 400 or 620, phoneH = 400, title = "Roll!", icon = ART.roll3 or K.Icon.roll, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 82, displayOrder = 194, OV = { L = 36, R = 24, T = 76, B = 10 } })
local panel = ctx.panel
local LITE = ctx.LITE
local PHONE = ctx.DP.IsPhone == true
local IW = 994
-- v26b (root steer): phones get a compact layout (panel 400 tall -> ~0.66 scale, every text >= ~11 pt):
-- one top row (Rolls Left, both pity bars, an Odds! pill), a shorter reel, no description line.
local Y = PHONE and { top = 54, boxW = 236, boxH = 58, reelY = 122, reelH = 128, itemH = 114, resY = 258, btnY = 308, spinH = 76, sideH = 62, sideY = 314 }
	or { top = 60, boxW = 280, boxH = 104, reelY = 198, reelH = 160, itemH = 134, resY = 376, btnY = 490, spinH = 100, sideH = 76, sideY = 498 }

-- ===== top row: rolls left | pity bars | odds =====
local TOP = Y.top
corner(frame(panel, { Name = "LeftBoxDrop", Position = UDim2.fromOffset(24, TOP + 10), Size = UDim2.fromOffset(Y.boxW, Y.boxH), BackgroundColor3 = hex("0A0A19"),
	BackgroundTransparency = 0.7, ZIndex = 5 }), 22)
local bal = frame(panel, { Name = "LeftBox", Position = UDim2.fromOffset(24, TOP + 4), Size = UDim2.fromOffset(Y.boxW, Y.boxH), BackgroundColor3 = WHITE, ZIndex = 6 })
corner(bal, PHONE and 18 or 22) stroke(bal, 4)
local setLeftNum
if PHONE then
	K.shadowedImg(bal, ART.roll1 or K.Icon.roll, 8, 5, 48, 48, 8, 3, 0.7, "LeftIcon")
	local _, s1 = otext(bal, { name = "LeftNum", text = "0", x = 62, y = 2, w = Y.boxW - 70, h = 54, size = 34, sw = 0, sh = 0, z = 8, color = NAVY,
		alignX = Enum.TextXAlignment.Left })
	setLeftNum = function(t) s1(t .. " Rolls") end
else
	K.shadowedImg(bal, ART.roll1 or K.Icon.roll, 10, 12, 80, 80, 8, 4, 0.7, "LeftIcon")
	local _, s1 = otext(bal, { name = "LeftNum", text = "0", x = 96, y = 6, w = 176, h = 58, size = 50, sw = 0, sh = 0, z = 8, color = NAVY,
		alignX = Enum.TextXAlignment.Left })
	setLeftNum = s1
	K.ptext(bal, { name = "LeftCaption", text = "Rolls Left", x = 98, y = 60, w = 176, h = 30, size = 24, color = hex("5A6488"), alignX = Enum.TextXAlignment.Left, z = 8 })
end

local epicBar, mythBar
if PHONE then
	epicBar = ctx.bar(panel, 276, TOP + 12, 236, 44, { name = "EpicPity", pal = "purple", size = 24 })
	mythBar = ctx.bar(panel, 524, TOP + 12, 236, 44, { name = "MythicPity", pal = "pink", size = 24 })
else
	local PX = 322
	otext(panel, { name = "PityTitle", text = "Pity!", x = PX, y = TOP - 2, w = 300, h = 34, size = 28, sw = 7, sh = 3, z = 8, alignX = Enum.TextXAlignment.Left })
	epicBar = ctx.bar(panel, PX, TOP + 34, 300, 36, { name = "EpicPity", pal = "purple", size = 21 })
	mythBar = ctx.bar(panel, PX, TOP + 76, 300, 36, { name = "MythicPity", pal = "pink", size = 21 })
end

local oddsLines = {}
local OX, CHW, CHH, CG = 640, 106, 56, 6
for i, rar in ipairs(rarityOrder) do
	local pct, names = 0, {}
	for _, k in ipairs(kits) do if k.rarity == rar then pct += k.weight / totalWeight * 100 table.insert(names, k.name) end end
	table.insert(oddsLines, nice(rar) .. " " .. string.format("%.1f%%", pct))
	if not PHONE then
		local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
		local c = ctx.card(panel, OX + col * (CHW + CG), TOP + 4 + row * (CHH + 4), CHW, CHH, palOf(rar), { name = "Odds_" .. rar, radius = 14, noShine = LITE })
		local fw = CHW - 8
		otext(c.face, { name = "OddsName", text = nice(rar), x = 0, y = 2, w = fw, h = 24, size = (#rar > 7) and 16 or 20, sw = 5, sh = 2, z = 24 })
		otext(c.face, { name = "OddsPct", text = string.format("%.1f%%", pct), x = 0, y = 24, w = fw, h = 22, size = 18, sw = 5, sh = 2, z = 24 })
		local b = K.hit(c.slot, "OddsButton", 40)
		ctx.wire(c, b, function() ctx.toast(nice(rar) .. ": " .. table.concat(names, ", "), colOf(rar):Lerp(INK, 0.35)) end)
	end
end
if PHONE then
	ctx.pill(panel, 772, TOP + 4, 198, 60, "Odds!", { pal = "sky", size = 28, name = "OddsPill", sw = 7,
		onClick = function() ctx.toast(table.concat(oddsLines, " · "), NAVY) end })
end

-- ===== the reel =====
local RY, RH = Y.reelY, Y.reelH
local ITEM_W, ITEM_H, ITEM_GAP = 146, Y.itemH, 12
local REEL_ITEMS, REEL_WIN_INDEX = 46, 39
local REEL_X, REEL_W = 24, IW - 48
local reelDrop = frame(panel, { Name = "ReelDrop", Position = UDim2.fromOffset(REEL_X, RY + 6), Size = UDim2.fromOffset(REEL_W, RH), BackgroundColor3 = hex("0A0A19"),
	BackgroundTransparency = 0.6, ZIndex = 5 })
corner(reelDrop, 26)
local reel = frame(panel, { Name = "Reel", Position = UDim2.fromOffset(REEL_X, RY), Size = UDim2.fromOffset(REEL_W, RH), BackgroundColor3 = WHITE,
	ClipsDescendants = true, ZIndex = 6 })
corner(reel, 26) stroke(reel, 5)
new("UIGradient", { Rotation = 90, Color = K.seq({ hex("3B3570"), hex("2A2552"), hex("1C1838") }, { 0, 0.55, 1 }) }, reel)
img(reel, ART.pattern, { Name = "ReelPattern", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(150, 150),
	ImageTransparency = 0.9, ZIndex = 6 })
local strip = frame(reel, { Name = "Strip", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(REEL_ITEMS * (ITEM_W + ITEM_GAP), ITEM_H), ZIndex = 7 })
for side = 0, 1 do
	local f = frame(reel, { Name = side == 0 and "FadeL" or "FadeR", AnchorPoint = Vector2.new(side, 0), Position = UDim2.fromScale(side, 0), Size = UDim2.new(0, 120, 1, 0),
		BackgroundColor3 = hex("1E1A3C"), BackgroundTransparency = 0, ZIndex = 14 })
	new("UIGradient", { Rotation = side == 0 and 0 or 180, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) }) }, f)
end
-- (the pointers mark the centre; no bar through the tile so the name stays readable)
local marker = frame(reel, { Name = "Marker", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, RH - 10), ZIndex = 16 })
for side = 0, 1 do
	local p = frame(panel, { Name = side == 0 and "PointerTop" or "PointerBottom", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(REEL_X + REEL_W / 2, side == 0 and RY + 1 or RY + RH - 1), Size = UDim2.fromOffset(PHONE and 20 or 26, PHONE and 20 or 26), Rotation = 45, BackgroundColor3 = WHITE, ZIndex = 17 })
	corner(p, 6) stroke(p, 4)
	K.grad(p, "gold", 90)
end
local flash = frame(reel, { Name = "RarityFlash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 15 })

-- reel tiles are built ONCE and re-skinned per spin (no per-spin instance churn)
local tiles = {}
local TR = 18
local ICON = PHONE and 66 or 84
for i = 1, REEL_ITEMS do
	local t = frame(strip, { Name = "Tile", Position = UDim2.fromOffset((i - 1) * (ITEM_W + ITEM_GAP), 0), Size = UDim2.fromOffset(ITEM_W, ITEM_H),
		BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 8 })
	corner(t, TR)
	local st = stroke(t, 4)
	local g = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("grey"), { 0, 0.55, 1 }) }, t)
	if not LITE then K.gloss(t, ITEM_H, TR, 9) end
	K.shade(t, ITEM_H, TR, 9, 6, 0.14)
	img(t, ART.rays_card, { Name = "TileRays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ITEM_W / 2, 8 + ICON / 2), Size = UDim2.fromOffset(170, 170),
		ImageTransparency = 0.6, ScaleType = Enum.ScaleType.Stretch, ZIndex = 9 })
	local _, art = K.shadowedImg(t, "", ITEM_W / 2 - ICON / 2, 8, ICON, ICON, 10, 4, 0.7, "TileArt")
	local _, setName = otext(t, { name = "TileName", text = "", x = 4, y = 8 + ICON, w = ITEM_W - 8, h = ITEM_H - ICON - 14, size = 20, sw = 6, sh = 2, z = 12,
		wrap = true, lineH = 0.9 })
	local nl = t:FindFirstChild("TileName")
	tiles[i] = { f = t, g = g, art = art, setName = setName, nameL = nl, st = st }
end
local function skinTile(i, kit)
	local e = tiles[i]
	e.st.Color = INK
	e.st.Thickness = 4
	e.g.Color = K.seq(K.cols3(palOf(kit.rarity)), { 0, 0.55, 1 })
	e.art.Image = BL_ART[kit.name] or ART.ic_blessings
	local wrap = e.art.Parent
	local dropImg = wrap and wrap:FindFirstChild("Drop")
	if dropImg then dropImg.Image = e.art.Image end
	-- long names wrap onto two lines (>= 18 design px = ~12 pt on a phone)
	local s = (#kit.name > 10) and 18 or 20
	e.nameL.TextSize = s
	local d = e.f:FindFirstChild("TileNameDrop")
	if d then d.TextSize = s end
	e.setName(kit.name)
end
local function fillStrip(winningKit, winIndex)
	local last
	for i = 1, REEL_ITEMS do
		local kit
		if winningKit and i == winIndex then
			kit = winningKit
		else
			local avoid = last
			if winningKit and i == winIndex - 1 then avoid = winningKit.name end
			local tries = 0
			repeat kit = kits[math.random(1, #kits)] tries += 1 until kit.name ~= avoid or tries > 60
		end
		skinTile(i, kit)
		last = kit.name
	end
end
local function centerX() return REEL_W / 2 end
local stripTween
local function targetX() return centerX() - ITEM_W / 2 - (REEL_WIN_INDEX - 1) * (ITEM_W + ITEM_GAP) end
fillStrip(nil, 0)
strip.Position = UDim2.new(0, targetX(), 0.5, 0)

local function spinReel(winningKit, mode)
	if stripTween then pcall(function() stripTween:Cancel() end) end
	fillStrip(winningKit, REEL_WIN_INDEX)
	strip.Position = UDim2.new(0, centerX() * 0.6, 0.5, 0)
	local dur = (mode == "normal") and 3.5 or 1.5
	stripTween = K.tween(strip, dur, { Position = UDim2.new(0, targetX(), 0.5, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	task.wait(dur)
	stripTween = nil
	-- landing: the winning card gets a gold ring
	local w = tiles[REEL_WIN_INDEX]
	w.st.Color = K.GOLD
	w.st.Thickness = 9
	K.tween(w.st, 0.4, { Thickness = 6 }, Enum.EasingStyle.Back)
end

-- ===== result line =====
local RES_Y = Y.resY
local resName, setResName = otext(panel, { name = "ResultName", text = "Tap Roll! to get a blessing", x = 24, y = RES_Y, w = IW - 48, h = PHONE and 40 or 44, size = PHONE and 30 or 38, sw = 10, sh = 4, z = 9 })
local resScale = new("UIScale", { Scale = 1 }, resName)
local resDesc = K.ptext(panel, { name = "ResultDesc", text = "Rare blessings are 1 in 100+. Pity guarantees an Epic every 15 rolls.", x = 60, y = RES_Y + 48, w = IW - 120, h = 28,
	size = 22, color = hex("4A5378"), z = 9 })
resDesc.Visible = not PHONE

-- ===== buttons row =====
local SW, SH = 300, Y.spinH
local spinP = ctx.pill(panel, (IW - SW) / 2, Y.btnY - 6, SW, SH, "Roll!", { pal = "lime", size = PHONE and 46 or 52, name = "SpinPill", pulse = true, sw = 10 })
local function sidePill(x, text, pal, name)
	return ctx.pill(panel, x, Y.sideY, 150, Y.sideH, text, { pal = pal, size = 25, name = name, sw = 7 })
end
local fastP = sidePill(24, "Fast Roll", "purple", "FastPill")
local autoP = sidePill(184, "Auto Roll", "purple", "AutoPill")
local freeP = sidePill(IW - 24 - 150 - 160, "Free Roll!", "sky", "FreePill")
local buyP = sidePill(IW - 24 - 150, "Buy Rolls", "gold", "BuyPill")
local function addLock(p)
	local w = K.shadowedImg(p.slot, ART.ic_lock, 150 - 30, -20, 40, 40, 44, 3, 0.6, "LockBadge")
	return w
end
local fastLock, autoLock = addLock(fastP), addLock(autoP)

-- ===== state =====
local function ownsFast() return player:GetAttribute("Pass_FastRoll") == true or player:GetAttribute("Pass_FastRollPass") == true end
local function ownsAuto() return player:GetAttribute("Pass_FastRoll") == true or player:GetAttribute("Pass_AutoRoll") == true end
local function refreshLocks()
	fastLock.Visible = not ownsFast()
	autoLock.Visible = not ownsAuto()
end
local function updateLeft() setLeftNum(K.format(player:GetAttribute("Rolls") or 0)) end
local function updatePity()
	local epic = player:GetAttribute("EpicPityCounter") or 0
	local myth = player:GetAttribute("MythicPityCounter") or 0
	epicBar.set(epic / 15, string.format("Epic  %d/15", epic))
	mythBar.set(myth / 80, string.format("Mythic  %d/80", myth))
end
local function claimedToday() return player:GetAttribute("DailyRollClaimedDate") == os.date("%Y-%m-%d") end
local function updateFree()
	local c = claimedToday()
	freeP.set(c and "Claimed!" or "Free Roll!")
	ctx.setPal(freeP, c and "grey" or "sky")
end
refreshLocks() updateLeft() updatePity() updateFree()
for _, a in ipairs({"Pass_FastRoll", "Pass_FastRollPass", "Pass_AutoRoll"}) do player:GetAttributeChangedSignal(a):Connect(refreshLocks) end
player:GetAttributeChangedSignal("Rolls"):Connect(updateLeft)
player:GetAttributeChangedSignal("DailyRollClaimedDate"):Connect(updateFree)
player:GetAttributeChangedSignal("EpicPityCounter"):Connect(updatePity)
player:GetAttributeChangedSignal("MythicPityCounter"):Connect(updatePity)

local function applyKit(kit)
	setResName(kit.name .. "!  ·  " .. nice(kit.rarity), colOf(kit.rarity))
	resDesc.Text = kit.desc ~= "" and kit.desc or " "
	resScale.Scale = 0.6
	K.tween(resScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end

local busy, autoRolling = false, false
-- v36 (Tab): a used luck potion now really applies to the next roll (v33), so show it while it waits.
local function showLuck()
	if busy then return end
	local l = player:GetAttribute("RollLuck")
	if type(l) == "string" and RANK[l] then
		setResName("Luck: " .. nice(l) .. (l == "CELESTIAL" and "" or "+") .. " next roll!", colOf(l))
		resDesc.Text = "Your luck potion is ready. Roll to use it!"
	end
end
player:GetAttributeChangedSignal("RollLuck"):Connect(showLuck)
local function performRoll(mode)
	if busy then return end
	busy = true
	spinP.set("Rolling...")
	local remote = RS:FindFirstChild("PerformRoll")
	if not remote then busy = false spinP.set("Roll!") return end
	K.sfx("Roll", 0.5)
	local result = nil
	local ok = pcall(function() result = remote:InvokeServer() end)
	if not ok or not result then
		busy = false
		spinP.set("Roll!")
		updateLeft()
		if (player:GetAttribute("Rolls") or 0) <= 0 then ctx.toast("Out of rolls! Tap Buy Rolls or claim your Free Roll!", NAVY) end
		if mode == "auto" then autoRolling = false autoP.set("Auto Roll") end
		return
	end
	local picked
	for _, k in ipairs(kits) do
		if k.name == result.name then picked = {name = k.name, rarity = result.rarity or k.rarity, desc = k.desc, weight = k.weight} break end
	end
	if not picked then picked = {name = tostring(result.name), rarity = result.rarity or "COMMON", desc = "", weight = 1} end
	updateLeft()
	spinReel(picked, mode)
	task.wait(0.35)
	applyKit(picked)
	local rk = RANK[picked.rarity] or 1
	if rk >= 3 then
		flash.BackgroundColor3 = colOf(picked.rarity)
		flash.BackgroundTransparency = 0.55
		K.tween(flash, 0.55, { BackgroundTransparency = 1 })
		if not K.reduced() then
			local ap, as = reel.AbsolutePosition, reel.AbsoluteSize
			pcall(function() ctx.fx:burst(ctx.overlay, ART.fx_sparkle, ap + as / 2, ctx.fitScale.Scale) end)
		end
	end
	if rk >= 4 then K.sfx("Rare", 0.6) elseif rk >= 2 then K.sfx("Success", 0.5) else K.sfx("Claim", 0.4) end
	task.wait(0.36)
	if mode == "auto" and rk >= 3 then autoRolling = false autoP.set("Auto Roll") end
	spinP.set("Roll!")
	busy = false
	if mode == "auto" and autoRolling then
		task.wait(0.3)
		performRoll("auto")
	end
end

local function promptPass(key)
	local ok, products = pcall(function() return require(RS:WaitForChild("ShopProducts")) end)
	local gid = 0
	if ok and products and products.GamePasses and products.GamePasses[key] then gid = products.GamePasses[key].gamepassId or 0 end
	if gid > 0 then MarketplaceService:PromptGamePassPurchase(player, gid) end
end

spinP.btn.Activated:Connect(function() performRoll("normal") end)
fastP.btn.Activated:Connect(function()
	if not ownsFast() then promptPass("FastRollPass") return end
	performRoll("fast")
end)
autoP.btn.Activated:Connect(function()
	if not ownsAuto() then promptPass("AutoRoll") return end
	if autoRolling then
		autoRolling = false
		autoP.set("Auto Roll")
	else
		autoRolling = true
		autoP.set("Stop Auto")
		performRoll("auto")
	end
end)
freeP.btn.Activated:Connect(function()
	if claimedToday() then ctx.toast("Free Roll claimed! Come back tomorrow.", NAVY) return end
	local ev = RS:FindFirstChild("ClaimDailyRoll")
	if ev then ev:FireServer() end
	task.wait(0.2)
	updateLeft()
	updateFree()
end)
-- BUY ROLLS: the legacy button had no handler; it now opens the shop (Rolls are sold there). Nothing is bought here.
buyP.btn.Activated:Connect(function()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local shop = pg and pg:FindFirstChild("ShopGui")
	ctx.close()
	task.delay(0.3, function()
		if shop and shop:IsA("ScreenGui") and not shop.Enabled then shop.Enabled = true end
	end)
end)

ctx.opts.onOpen = function() refreshLocks() updateLeft() updatePity() updateFree() showLuck() end
ctx.ready()
