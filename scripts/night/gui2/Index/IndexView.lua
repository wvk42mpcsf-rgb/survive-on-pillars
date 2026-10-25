-- IndexView v2 (Tab, gui2 lane, Oct 14 2026): FULL redesign of the Index (profile + blessing collection + rewards).
-- Look: an open BOOK on the white Shop panel. A purple cover peeks around two cream pages; the spine down the middle has
-- 5 binding rings. Left page = you: avatar headshot (tap it -> your holo trading card, v235 hook kept), name, equipped
-- blessing chip, 8 stat tiles with custom icons. Right page = the collection by rarity: one row per rarity with a chip
-- ("EPIC 2/3", a check when the row is complete) and that rarity's blessing cards; locked ones are dark silhouettes with a
-- slow diagonal shine. Two bookmark ribbons (BLESSINGS / REWARDS) hang off the top of the right page.
-- Signature: the bottom-right PAGE CORNER CURLS and lifts every 6 s; tapping it (or a bookmark) flips the right page with
-- a 0.18 s squash to the REWARDS page (collector milestones with progress bars and CLAIM pills).
-- Same data as v23/v235: InventoryUpdate FullKitList / KitAdded, RequestInventory:FireServer(), the stat attributes and
-- leaderstats, KitUseCount_<name>, CurrentKit, BattlePassData level curve, ClaimIndexMilestone:FireServer(i) and its
-- "Milestones" / "Granted" answers, PlayerCard.OpenPlayerCard, DP_Close (console B). No DataStore code.
-- Custom icons only. ROLLBACK: put the previous IndexView back (ServerStorage.SOPvNNN_Removed.IndexView_vNNN).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local Catalog = require(RS:WaitForChild("BlessingCatalog"))
local okBP, BPData = pcall(function() return require(RS:WaitForChild("BattlePassData", 5)) end)
local XPL = (okBP and BPData and BPData.XP_PER_LEVEL) or 3000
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
local PAPER, PAPER2 = hex("FFFDF6"), hex("F3EAD2")
local otext, frame, corner, stroke, img, hit, new, ptext, tween = K.otext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new, K.ptext, K.tween
local ICON = {
	ui_eye = "rbxassetid://123421863676139",
	cur_xp = "rbxassetid://89540706322663",
	hud_timer = "rbxassetid://80031726661097",
	hud_trophy = "rbxassetid://125136464314563",
	cur_cash = "rbxassetid://86574253232412",
	hud_ko = "rbxassetid://111506393557292",
	hud_skull = "rbxassetid://84972506199296",
	hud_streak = "rbxassetid://72559710570962",
	hud_alive = "rbxassetid://112165457602369",
	ui_check = "rbxassetid://130526356070677",
	ui_lock = "rbxassetid://73745952581785",
	ui_book = "rbxassetid://105367631010240",
	cur_roll = "rbxassetid://132034209438504",
	ui_arrow_r = "rbxassetid://88441634407329",
	ui_arrow_l = "rbxassetid://109230774621742",
}

local BL_ART = {
	["Default"] = "rbxassetid://97008888044516",
	["Kangaroo"] = "rbxassetid://73990236728009",
	["Flash"] = "rbxassetid://108111471479047",
	["Tank"] = "rbxassetid://77696773306977",
	["Swimmer"] = "rbxassetid://103102187349169",
	["Hot Potato"] = "rbxassetid://75586836165427",
	["Sloth"] = "rbxassetid://91648709855906",
	["Phantom"] = "rbxassetid://102891831496924",
	["Web Shooter"] = "rbxassetid://78860406099451",
	["Keyboard Warrior"] = "rbxassetid://108163722850253",
	["Phoenix"] = "rbxassetid://81883157035746",
	["Judas"] = "rbxassetid://101033657750349",
	["Berserker"] = "rbxassetid://121230811761338",
	["Infinity"] = "rbxassetid://124327545099983",
	["Necromancer"] = "rbxassetid://103610917447037",
	["Seraph"] = "rbxassetid://102557917513927",
	["Chronos"] = "rbxassetid://104361814825420",
	["Builderman"] = "rbxassetid://74179753088028",
}

local function rarityWord(r) return string.upper(string.sub(r, 1, 1)) .. string.lower(string.sub(r, 2)) end
local function fitSize(s, size, maxW) local w = K.textW(s, size) return w > maxW and math.floor(size * maxW / w) or size end

local PHONE = DP.IsPhone
local W = PHONE and 980 or 1080
local H = PHONE and 392 or 660
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "Index!", icon = ART.ic_index, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 82, displayOrder = 193 })
local panel = ctx.panel
local IW, IH = W - 10, H - 10

-- looping motion while open
local loops = {}
local function loop(obj, prop, from, to, t, style, rev, delay)
	table.insert(loops, { obj = obj, prop = prop, from = from, to = to, t = t, style = style or Enum.EasingStyle.Linear, rev = rev or false, delay = delay or 0 })
end
local function stopLoops() for _, l in ipairs(loops) do if l.tw then l.tw:Cancel() l.tw = nil end l.obj[l.prop] = l.from end end
local function startLoops()
	stopLoops()
	if K.reduced() then return end
	for _, l in ipairs(loops) do
		l.obj[l.prop] = l.from
		l.tw = TweenService:Create(l.obj, TweenInfo.new(l.t, l.style, Enum.EasingDirection.InOut, -1, l.rev, l.delay), { [l.prop] = l.to })
		l.tw:Play()
	end
end

-- ===== the book: cover, two pages, spine + rings =====
local CY = PHONE and 46 or 58
local CX = PHONE and 14 or 20
local cover = frame(panel, { Name = "Cover", Position = UDim2.fromOffset(CX, CY), Size = UDim2.fromOffset(IW - 2 * CX, IH - CY - (PHONE and 10 or 16)), BackgroundColor3 = WHITE, ZIndex = 4 })
corner(cover, 26) stroke(cover, 5)
K.grad(cover, "purple")
K.gloss(cover, IH - CY, 26, 4)
local coverDrop = frame(panel, { Name = "CoverDrop", Position = UDim2.fromOffset(CX, CY + 6), Size = cover.Size, BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.6, ZIndex = 3 })
corner(coverDrop, 26)
local CW_, CH_ = IW - 2 * CX, IH - CY - (PHONE and 10 or 16)
local PM = PHONE and 8 or 12 -- cover margin around the pages
local SPX = math.floor(CW_ * (PHONE and 0.45 or 0.47)) -- the spine
local LPW = SPX - PM - 4
local RPX = SPX + 4
local RPW = CW_ - RPX - PM
local PH = CH_ - 2 * PM
local function page(name, x, w, gradRot)
	local p = frame(cover, { Name = name, Position = UDim2.fromOffset(x, PM), Size = UDim2.fromOffset(w, PH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 5 })
	corner(p, 18) stroke(p, 4)
	new("UIGradient", { Rotation = gradRot, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, PAPER), ColorSequenceKeypoint.new(0.86, PAPER), ColorSequenceKeypoint.new(1, PAPER2) }) }, p)
	return p
end
local left = page("LeftPage", PM, LPW, 0)
local right = page("RightPage", RPX, RPW, 180)
-- spine + rings
frame(cover, { Name = "Spine", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(SPX, PM - 2), Size = UDim2.fromOffset(6, PH + 4), BackgroundColor3 = INK, ZIndex = 7 })
for i = 1, 5 do
	local ry = PM + math.floor(PH * (i - 0.5) / 5)
	local r = frame(cover, { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(SPX, ry), Size = UDim2.fromOffset(PHONE and 30 or 40, PHONE and 14 or 18), BackgroundColor3 = WHITE, ZIndex = 8 })
	corner(r, 9) stroke(r, 3.5)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("C9CCD6")) }, r)
end

-- ===== LEFT PAGE: profile =====
local AV = PHONE and 84 or 124
local avWrap = frame(left, { Name = "AvatarWrap", Position = UDim2.fromOffset(PHONE and 14 or 22, PHONE and 12 or 20), Size = UDim2.fromOffset(AV, AV), BackgroundColor3 = WHITE, ZIndex = 8 })
corner(avWrap, AV / 2) stroke(avWrap, 5)
K.grad(avWrap, "blue")
local av = img(avWrap, "", { Name = "Avatar", Size = UDim2.fromScale(1, 1), ZIndex = 9 })
corner(av, AV / 2)
task.spawn(function()
	local ok, content = pcall(function() return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150) end)
	if ok and type(content) == "string" then av.Image = content end
end)
-- v235 hook kept: tap your avatar to open your holo trading card (PlayerCard)
do
	local ts = PHONE and 34 or 44
	local tag = frame(avWrap, { Name = "CardTag", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 8, 1, 6), Size = UDim2.fromOffset(ts, ts), BackgroundColor3 = WHITE, ZIndex = 11 })
	corner(tag, ts / 2) stroke(tag, 3)
	K.grad(tag, "gold")
	img(tag, ICON.ui_eye, { Name = "CardIcon", Position = UDim2.fromScale(0.12, 0.12), Size = UDim2.fromScale(0.76, 0.76), ZIndex = 12 })
	local b = hit(avWrap, "OpenCard", 40)
	b.Activated:Connect(function()
		local pcg = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild("PlayerCard")
		local ev = pcg and pcg:FindFirstChild("OpenPlayerCard")
		if ev then
			K.sfx("Click", 0.5)
			ctx.close()
			task.delay(0.16, function() ev:Fire() end)
		end
	end)
end
local NX = (PHONE and 14 or 22) + AV + (PHONE and 14 or 20)
local NW = LPW - NX - 14
local dn = player.DisplayName or player.Name
otext(left, { name = "DisplayName", text = dn, x = NX, y = PHONE and 10 or 22, w = NW, h = PHONE and 30 or 40, size = fitSize(dn, PHONE and 26 or 34, NW), sw = 0, sh = 0, z = 9, alignX = Enum.TextXAlignment.Left, color = NAVY })
local un = "@" .. player.Name
ptext(left, { name = "UserName", text = un, x = NX, y = PHONE and 38 or 62, w = NW, h = 22, size = fitSize(un, PHONE and 16 or 19, NW), z = 9, alignX = Enum.TextXAlignment.Left, color = hex("6E6A8F") })
local EH = PHONE and 36 or 46
local eqChip = frame(left, { Name = "Equipped", Position = UDim2.fromOffset(NX + 18, PHONE and 62 or 92), Size = UDim2.fromOffset(NW - 18, EH), BackgroundColor3 = WHITE, ZIndex = 9 })
corner(eqChip, EH / 2) stroke(eqChip, 4)
K.grad(eqChip, "gold")
K.gloss(eqChip, EH, EH / 2, 9)
local eqIcon = img(eqChip, ART.ic_blessings, { Name = "EqIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(EH + 14, EH + 14), ZIndex = 11 })
local _, setEq = otext(eqChip, { name = "EqText", text = "", x = EH / 2 + 10, y = -1, w = NW - 18 - EH / 2 - 18, h = EH, size = PHONE and 18 or 22, sw = 6, sh = 2, z = 11, alignX = Enum.TextXAlignment.Left })
-- stat tiles
local STATS = {
	{ k = "level", t = "Level", pal = "purple", icon = ICON.cur_xp }, { k = "play", t = "Playtime", pal = "blue", icon = ICON.hud_timer },
	{ k = "wins", t = "Wins", pal = "gold", icon = ICON.hud_trophy }, { k = "coins", t = "Cash", pal = "green", icon = ICON.cur_cash },
	{ k = "elim", t = "Knocks", pal = "red", icon = ICON.hud_ko }, { k = "losses", t = "Losses", pal = "dark", icon = ICON.hud_skull },
	{ k = "kd", t = "K/D", pal = "pink", icon = ICON.hud_streak }, { k = "rounds", t = "Rounds", pal = "teal", icon = ICON.hud_alive },
}
local statSet = {}
local COLS_S = PHONE and 4 or 2
local SG = PHONE and 8 or 12
local SY0 = PHONE and 112 or 192
local STW = math.floor((LPW - 2 * (PHONE and 12 or 18) - (COLS_S - 1) * SG) / COLS_S)
local STH = PHONE and math.floor((PH - SY0 - 12 - SG) / 2) or math.floor((PH - SY0 - 18 - 3 * SG) / 4)
if not PHONE then
	ptext(left, { name = "StatsHead", text = "MY STATS", x = 22, y = SY0 - 36, w = 200, h = 30, size = 22, z = 9, alignX = Enum.TextXAlignment.Left, color = hex("6E6A8F") })
end
for i, s in ipairs(STATS) do
	local col, row = (i - 1) % COLS_S, math.floor((i - 1) / COLS_S)
	local x = (PHONE and 12 or 18) + col * (STW + SG)
	local y = SY0 + row * (STH + SG)
	local c = ctx.card(left, x, y, STW, STH, s.pal, { name = "Stat_" .. s.k, radius = 14, z = 9 })
	local fw, fh = STW - 8, STH - 8
	if PHONE then
		local is = math.min(30, fh - 34)
		img(c.face, s.icon, { Name = "StatIcon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(is, is), ZIndex = 14 })
		local _, set = otext(c.face, { name = "StatValue", text = "0", x = 0, y = is + 1, w = fw, h = 22, size = 20, sw = 6, sh = 2, z = 14 })
		otext(c.face, { name = "StatTitle", text = s.t, x = 0, y = is + 20, w = fw, h = 17, size = math.max(14, fitSize(s.t, 15, fw - 6)), sw = 3, sh = 1, z = 14 })
		statSet[s.k] = set
	else
		local is = fh - 16
		local chip = frame(c.face, { Name = "IconChip", Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(is, is), BackgroundColor3 = WHITE, ZIndex = 14 })
		corner(chip, is / 2) stroke(chip, 3)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("E9ECF5")) }, chip)
		img(chip, s.icon, { Name = "StatIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 15 })
		otext(c.face, { name = "StatTitle", text = s.t, x = is + 16, y = 6, w = fw - is - 22, h = 22, size = fitSize(s.t, 17, fw - is - 24), sw = 5, sh = 2, z = 14, alignX = Enum.TextXAlignment.Left })
		local _, set = otext(c.face, { name = "StatValue", text = "0", x = is + 16, y = 28, w = fw - is - 22, h = fh - 34, size = 28, sw = 8, sh = 3, z = 14, alignX = Enum.TextXAlignment.Left })
		statSet[s.k] = set
	end
end

-- ===== RIGHT PAGE: a leaf that flips between BLESSINGS and REWARDS =====
local leaf = frame(right, { Name = "Leaf", AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(0, 0), Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 6 })
local pageB = frame(leaf, { Name = "PageBlessings", Size = UDim2.fromOffset(RPW, PH), ZIndex = 6 })
local pageR = frame(leaf, { Name = "PageRewards", Size = UDim2.fromOffset(RPW, PH), ZIndex = 6, Visible = false })
local HDY = PHONE and 8 or 14
local HDH = PHONE and 30 or 40
-- BLESSINGS header: title + progress bar
otext(pageB, { name = "PageTitle", text = "BLESSINGS", x = PHONE and 14 or 22, y = HDY, w = 200, h = HDH, size = PHONE and 22 or 28, sw = 0, sh = 0, z = 9, alignX = Enum.TextXAlignment.Left, color = NAVY })
local PBW = PHONE and 180 or 230
local prog = ctx.bar(pageB, RPW - PBW - (PHONE and 70 or 110), HDY + (PHONE and 2 or 4), PBW, PHONE and 26 or 32, { z = 9, size = PHONE and 16 or 19, name = "Progress", pal = "purple" })
local rowsF = new("ScrollingFrame", { Name = "Rows", Position = UDim2.fromOffset(0, HDY + HDH + (PHONE and 4 or 8)), Size = UDim2.new(1, 0, 1, -(HDY + HDH + (PHONE and 4 or 8))), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = hex("C9B27A"), CanvasSize = UDim2.new(), ZIndex = 7, Selectable = false }, pageB)
ctx.fx.clip = nil
local RAR = { "COMMON", "RARE", "EPIC", "LEGENDARY", "MYTHICAL", "CELESTIAL", "SECRET" }
local byR = {}
for _, b in ipairs(Catalog.List) do byR[b.rarity] = byR[b.rarity] or {} table.insert(byR[b.rarity], b) end
local RH = PHONE and 58 or 74
local RG = PHONE and 6 or 6
local CHW = PHONE and 112 or 132
local cards, rchips = {}, {}
local ry = 2
for _, r in ipairs(RAR) do
	local list = byR[r]
	if list then
		local pal = K.RARITY[r] or "blue"
		local chip = frame(rowsF, { Name = "Row_" .. r, Position = UDim2.fromOffset(PHONE and 10 or 16, ry + math.floor((RH - 44) / 2)), Size = UDim2.fromOffset(CHW, PHONE and 40 or 44), BackgroundColor3 = WHITE, ZIndex = 8 })
		corner(chip, 14) stroke(chip, 3)
		K.grad(chip, pal)
		K.gloss(chip, 44, 14, 8)
		otext(chip, { name = "RarityName", text = r, x = 8, y = 2, w = CHW - 16, h = 20, size = math.max(PHONE and 15 or 14, fitSize(r, PHONE and 15 or 16, CHW - 16)), sw = 4, sh = 1, z = 10, alignX = Enum.TextXAlignment.Left })
		local _, setCount = otext(chip, { name = "RarityCount", text = "0/" .. #list, x = 8, y = PHONE and 19 or 21, w = CHW - 40, h = 18, size = PHONE and 15 or 16, sw = 4, sh = 1, z = 10, alignX = Enum.TextXAlignment.Left })
		local check = img(chip, ICON.ui_check, { Name = "RowCheck", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(PHONE and 26 or 30, PHONE and 26 or 30), ZIndex = 11, Visible = false })
		table.insert(rchips, { r = r, list = list, setCount = setCount, check = check })
		local cx0 = (PHONE and 10 or 16) + CHW + (PHONE and 8 or 12)
		local cw = math.floor((RPW - cx0 - (PHONE and 14 or 18) - 2 * (PHONE and 6 or 8)) / 3)
		for j, b in ipairs(list) do
			local x = cx0 + (j - 1) * (cw + (PHONE and 6 or 8))
			local c = ctx.card(rowsF, x, ry, cw, RH, pal, { name = "B_" .. b.name, radius = 14, z = 8, noShine = true })
			local fw, fh = cw - 8, RH - 8
			local nh = PHONE and 16 or 18
			local as = fh - nh - 4
			local wrap, artImg = K.shadowedImg(c.face, BL_ART[b.name] or ART.ic_blessings, (fw - as) / 2, 2, as, as, 12, 3, 0.6, "Art")
			local ns = math.max(PHONE and 15 or 13, fitSize(b.name, PHONE and 15 or 16, fw - 6))
			local nl, setName = otext(c.face, { name = "BName", text = b.name, x = 2, y = fh - nh - 1, w = fw - 4, h = nh, size = ns, sw = 4, sh = 1, z = 14 })
			nl.TextTruncate = Enum.TextTruncate.AtEnd
			-- use count: a small white pill in the top-right corner ("x12")
			local uc = frame(c.face, { Name = "UseChip", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3), Size = UDim2.fromOffset(PHONE and 34 or 40, PHONE and 18 or 20), BackgroundColor3 = WHITE, ZIndex = 16, Visible = false })
			corner(uc, 8) stroke(uc, 2)
			local ucT = ptext(uc, { name = "Sub", text = "", x = 0, y = 0, w = PHONE and 34 or 40, h = PHONE and 18 or 20, size = PHONE and 15 or 13, color = NAVY, z = 17 })
			local function setSub(t) ucT.Text = t uc.Visible = t ~= "" end
			local dim = frame(c.face, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BackgroundTransparency = 1, ZIndex = 20 })
			corner(dim, 14)
			-- locked shine: a diagonal band sweeping slowly across the silhouette
			local sh = frame(c.face, { Name = "LockShine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 21, Visible = false })
			corner(sh, 14)
			local sg = new("UIGradient", { Rotation = 30, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 0.95), NumberSequenceKeypoint.new(0.5, 0.65),
				NumberSequenceKeypoint.new(0.58, 0.95), NumberSequenceKeypoint.new(1, 1) }) }, sh)
			loop(sg, "Offset", Vector2.new(-1.4, 0), Vector2.new(1.4, 0), 1.6, Enum.EasingStyle.Sine, false, 2.2 + (#cards % 5) * 0.35)
			local lock = img(c.face, ICON.ui_lock, { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(fw / 2, 2 + as / 2), Size = UDim2.fromOffset(as * 0.55, as * 0.55), ZIndex = 22, Visible = false })
			table.insert(cards, { b = b, art = artImg, setName = setName, setSub = setSub, dim = dim, lock = lock, shine = sh, card = c })
		end
		ry += RH + RG
	end
end
rowsF.CanvasSize = UDim2.fromOffset(0, ry + 4)

-- REWARDS page: collector milestones
otext(pageR, { name = "PageTitle", text = "COLLECTOR REWARDS", x = PHONE and 14 or 22, y = HDY, w = RPW - 40, h = HDH, size = PHONE and 22 or 28, sw = 0, sh = 0, z = 9, alignX = Enum.TextXAlignment.Left, color = NAVY })
local miles = {}
local claimMile -- forward
local MY0 = HDY + HDH + (PHONE and 6 or 12)
local MG = PHONE and 6 or 12
local MH = math.floor((PH - MY0 - (PHONE and 10 or 18) - 3 * MG) / 4)
for i, m in ipairs(Catalog.Milestones) do
	local y = MY0 + (i - 1) * (MH + MG)
	local mx, mw = PHONE and 12 or 18, RPW - 2 * (PHONE and 12 or 18) - (PHONE and 0 or 40)
	local c = ctx.card(pageR, mx, y, mw, MH, "grey", { name = "Mile" .. i, radius = 16, z = 8 })
	local fw, fh = mw - 8, MH - 8
	local bs = fh - 10
	local badge = frame(c.face, { Name = "CountBadge", Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(bs, bs), BackgroundColor3 = WHITE, ZIndex = 12 })
	corner(badge, bs / 2) stroke(badge, 3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("E9ECF5")) }, badge)
	img(badge, ICON.ui_book, { Name = "BookIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.62, 0.62), ZIndex = 13, ImageTransparency = 0.15 })
	otext(badge, { name = "Need", text = tostring(m.count), x = 0, y = bs * 0.46, w = bs, h = bs * 0.5, size = math.floor(bs * 0.38), sw = 5, sh = 2, z = 14 })
	local rIcon = (m.reward == "rolls") and ICON.cur_roll or ICON.cur_cash
	img(c.face, rIcon, { Name = "RewardIcon", Position = UDim2.fromOffset(bs + 14, 4), Size = UDim2.fromOffset(PHONE and 26 or 34, PHONE and 26 or 34), ZIndex = 12 })
	otext(c.face, { name = "MileLabel", text = m.label, x = bs + 14 + (PHONE and 30 or 40), y = PHONE and 2 or 4, w = fw - bs - 160, h = PHONE and 26 or 34, size = PHONE and 18 or 24, sw = 6, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left })
	local pbw = fw - bs - 20 - (PHONE and 120 or 150)
	local bar = ctx.bar(c.face, bs + 14, fh - (PHONE and 22 or 30), pbw, PHONE and 18 or 22, { z = 12, size = PHONE and 13 or 15, name = "MileBar", pal = "purple" })
	local pw, ph = PHONE and 108 or 136, PHONE and 36 or 46
	local p = ctx.pill(c.face, fw - pw - 8, math.floor((fh - ph) / 2), pw, ph, "CLAIM", { pal = "grey", size = PHONE and 16 or 20, name = "MileBtn", noCascade = true, z = 14 })
	miles[i] = { c = c, p = p, bar = bar, def = m }
	p.btn.Activated:Connect(function() claimMile(i) end)
end

-- bookmarks (tap to flip) + the curled page corner
local bms = {}
local function bookmark(name, text, pal, xFromRight, target)
	local bw, bh = PHONE and 96 or 120, PHONE and 30 or 38
	local slot = frame(cover, { Name = name, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(RPX + RPW - xFromRight, PM + 6), Size = UDim2.fromOffset(bw, bh), BackgroundColor3 = WHITE, ZIndex = 4 })
	corner(slot, 10) stroke(slot, 3)
	K.grad(slot, pal)
	local _, setT = otext(slot, { name = "BookmarkText", text = text, x = 0, y = -3, w = bw, h = bh - 4, size = PHONE and 15 or 17, sw = 4, sh = 1, z = 6 })
	local b = hit(slot, "Button", 9)
	bms[target] = { slot = slot, y0 = PM + 6, set = setT }
	return b
end
local bmB = bookmark("BookmarkBlessings", "BLESSINGS", "purple", (PHONE and 300 or 390), "B")
local bmR = bookmark("BookmarkRewards", "REWARDS", "gold", (PHONE and 196 or 260), "R")
-- the page curl: a folded triangle of page-back on the bottom-right corner, lifting every 6 s
local CS = PHONE and 52 or 78
local curl = frame(right, { Name = "PageCurl", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.fromOffset(CS, CS), ZIndex = 30 })
local curlScale = new("UIScale", { Scale = 1 }, curl)
local function tri(parent, col, z, off)
	local t = frame(parent, { Name = "Tri", Position = UDim2.fromOffset(off or 0, off or 0), Size = UDim2.fromScale(1, 1), BackgroundColor3 = col, ZIndex = z })
	new("UIGradient", { Rotation = 45, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.49, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0) }) }, t)
	return t
end
tri(curl, hex("8F87A8"), 30)
local back = tri(curl, hex("EFE2BC"), 31)
local fold = frame(curl, { Name = "Fold", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 4, 1.414, 0), Rotation = 45, BackgroundColor3 = INK, ZIndex = 32 })
local curlArrow = img(curl, ICON.ui_arrow_r, { Name = "CurlArrow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.72, 0.72), Size = UDim2.fromOffset(CS * 0.36, CS * 0.36), ZIndex = 33 })
loop(curlScale, "Scale", 1, 1.22, 0.35, Enum.EasingStyle.Sine, true, 5.3)
local curlBtn = hit(curl, "Button", 34)

local onR = false
local flipping = false
local function setPageNow(r)
	onR = r
	pageB.Visible = not r
	pageR.Visible = r
	bms.B.slot.Position = UDim2.fromOffset(bms.B.slot.Position.X.Offset, bms.B.y0 + (r and 0 or -6))
	bms.R.slot.Position = UDim2.fromOffset(bms.R.slot.Position.X.Offset, bms.R.y0 + (r and -6 or 0))
	curlArrow.Image = r and ICON.ui_arrow_l or ICON.ui_arrow_r
end
local function flipTo(r)
	if flipping or r == onR then return end
	K.sfx("Click", 0.5)
	if K.reduced() then setPageNow(r) return end
	flipping = true
	-- signature: a 0.18 s squash flip from the spine
	TweenService:Create(leaf, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.fromScale(0, 1) }):Play()
	task.delay(0.09, function()
		setPageNow(r)
		TweenService:Create(leaf, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
		task.delay(0.1, function() flipping = false leaf.Size = UDim2.fromScale(1, 1) end)
	end)
end
curlBtn.Activated:Connect(function() flipTo(not onR) end)
bmB.Activated:Connect(function() flipTo(false) end)
bmR.Activated:Connect(function() flipTo(true) end)
setPageNow(false)

-- ===== data (same as v23/v235) =====
local ownedKits = { Default = true }
local claimed = {}
local function ownedCount()
	local n = 0
	for _, b in ipairs(Catalog.List) do if ownedKits[b.name] then n += 1 end end
	return n
end
local function refreshMiles()
	local n = ownedCount()
	local ready = 0
	for i, e in ipairs(miles) do
		local m = e.def
		e.bar.set(math.min(n, m.count) / m.count, math.min(n, m.count) .. "/" .. m.count)
		if claimed[tostring(i)] == true then
			ctx.setPal(e.c, "dark") ctx.setPal(e.p, "grey") e.p.set("CLAIMED") e.state = "claimed"
		elseif n >= m.count then
			ctx.setPal(e.c, "gold") ctx.setPal(e.p, "lime") e.p.set("CLAIM!") e.state = "ready" ready += 1
		else
			ctx.setPal(e.c, "purple") ctx.setPal(e.p, "grey") e.p.set("LOCKED") e.state = "locked"
		end
	end
	bms.R.set(ready > 0 and ("REWARDS " .. ready) or "REWARDS")
end
local function refreshGrid()
	local owned, total = Catalog.percentOwned(ownedKits)
	prog.set(owned / math.max(total, 1), owned .. "/" .. total .. " FOUND")
	for _, e in ipairs(cards) do
		local o = ownedKits[e.b.name] == true
		e.art.ImageColor3 = o and WHITE or hex("1B1830")
		e.setName(o and e.b.name or "???")
		local uses = tonumber(player:GetAttribute("KitUseCount_" .. e.b.name)) or 0
		e.setSub((o and uses > 0) and ("x" .. tostring(uses)) or "")
		e.dim.BackgroundTransparency = o and 1 or 0.55
		e.lock.Visible = not o
		e.shine.Visible = not o
	end
	for _, rc in ipairs(rchips) do
		local n = 0
		for _, b in ipairs(rc.list) do if ownedKits[b.name] then n += 1 end end
		rc.setCount(n .. "/" .. #rc.list)
		rc.check.Visible = n >= #rc.list
	end
end
local function refreshProfile()
	local bpxp = player:GetAttribute("BattlePassXP") or 0
	statSet.level(tostring((okBP and BPData and BPData.levelFromXP) and BPData:levelFromXP(bpxp) or (math.floor(bpxp / XPL) + 1)))
	local gt = player:GetAttribute("GameTime") or 0
	statSet.play(string.format("%dh %dm", math.floor(gt / 3600), math.floor((gt % 3600) / 60)))
	local ls = player:FindFirstChild("leaderstats")
	local wins = ls and ls:FindFirstChild("Wins")
	statSet.wins(K.format(wins and wins.Value or 0))
	local coins = ls and ls:FindFirstChild("Coins")
	statSet.coins(K.format(coins and coins.Value or 0))
	local e = player:GetAttribute("Eliminations") or 0
	local d = player:GetAttribute("Deaths") or 0
	statSet.elim(K.format(e))
	statSet.losses(K.format(player:GetAttribute("Losses") or 0))
	statSet.kd(string.format("%.2f", (d > 0) and (e / d) or e))
	statSet.rounds(K.format(player:GetAttribute("RoundsPlayed") or 0))
	local kit = tostring(player:GetAttribute("CurrentKit") or "Default")
	setEq(kit)
	eqIcon.Image = BL_ART[kit] or ART.ic_blessings
end
local function refresh() refreshGrid() refreshMiles() end

function claimMile(i)
	local e = miles[i]
	if e.state == "claimed" then return end
	if e.state ~= "ready" then ctx.toast("Find " .. e.def.count .. " blessings to claim this!", NAVY) return end
	local remote = RS:FindFirstChild("ClaimIndexMilestone")
	if remote then remote:FireServer(i) end
end
local invEvent = RS:WaitForChild("InventoryUpdate", 5)
if invEvent then
	invEvent.OnClientEvent:Connect(function(action, data)
		if action == "FullKitList" then
			ownedKits = { Default = true }
			for kitName in pairs(data) do ownedKits[kitName] = true end
			refresh()
		elseif action == "KitAdded" then
			ownedKits[data] = true
			refresh()
		end
	end)
end
local mileEvent = RS:WaitForChild("ClaimIndexMilestone", 5)
if mileEvent then
	mileEvent.OnClientEvent:Connect(function(action, a, b)
		if action == "Milestones" then
			claimed = a or {}
			refreshMiles()
		elseif action == "Granted" then
			claimed[tostring(a)] = true
			K.sfx("Claim", 0.6)
			ctx.toast("Claimed " .. tostring(b) .. "!", hex("1FAA50"))
			refreshMiles()
		end
	end)
end
local requestEv = RS:FindFirstChild("RequestInventory")
if requestEv then requestEv:FireServer() end
for _, b in ipairs(Catalog.List) do
	player:GetAttributeChangedSignal("KitUseCount_" .. b.name):Connect(function() if gui.Enabled then refreshGrid() end end)
end
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled then return end
	task.spawn(function()
		while gui.Enabled do refreshProfile() task.wait(1) end
	end)
end)
ctx.opts.onOpen = function()
	rowsF.CanvasPosition = Vector2.zero
	setPageNow(false)
	refreshProfile()
	refresh()
	startLoops()
end
ctx.opts.onClose = function() stopLoops() end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function() if gui.Enabled then startLoops() end end)
refreshProfile()
refresh()
ctx.ready()
