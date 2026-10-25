-- IndexView (Tab, Oct 10 2026, SOP Test v23): the Index (profile + blessing collection + milestones) in the shop's look, on SopUI.
-- LOOK-ONLY restyle of IndexGUI.IndexBuilder (kept beside it as IndexBuilderLegacy, disabled): same data (InventoryUpdate
-- FullKitList / KitAdded, RequestInventory:FireServer(), the stat attributes and leaderstats, KitUseCount_<name>), same milestone
-- remote (ClaimIndexMilestone:FireServer(i); its "Milestones" / "Granted" answers), same DP_Close (console B).
-- One display fix: LEVEL now uses BattlePassData.XP_PER_LEVEL (3000), the same level the Battle Pass shows (the old card divided by 1000).
-- ROLLBACK: IndexGUI.IndexView.Disabled = true and IndexGUI.IndexBuilderLegacy.Disabled = false.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local K = require(RS:WaitForChild("SopUI"))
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
local hex, WHITE, INK, NAVY = K.hex, K.WHITE, K.INK, K.NAVY
local otext, frame, corner, stroke, img, hit, new = K.otext, K.frame, K.corner, K.stroke, K.img, K.hit, K.new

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

local ctx = K.panel(gui, { W = 1004, H = 640, phoneH = 370, title = "Index!", icon = ART.ic_index, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 82, displayOrder = 193 })
local panel = ctx.panel
local list = new("ScrollingFrame", { Name = "List", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 9, ScrollBarImageColor3 = hex("C9CCD6"), CanvasSize = UDim2.fromOffset(0, 0), ScrollingDirection = Enum.ScrollingDirection.Y,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 4, Selectable = false }, panel)
ctx.fx.clip = list

-- ===== left column: profile card + stats =====
local LX, LW = 18, 352
local TOPY = 58
local prof = ctx.card(list, LX, TOPY, LW, 196, "purple", { name = "ProfileCard", hero = true })
local avWrap = frame(prof.face, { Name = "AvatarWrap", Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(108, 108), BackgroundColor3 = WHITE, ZIndex = 8 })
corner(avWrap, 54) stroke(avWrap, 5)
local av = img(avWrap, "", { Name = "Avatar", Size = UDim2.fromScale(1, 1), ZIndex = 9 })
corner(av, 54)
task.spawn(function()
	local ok, content = pcall(function() return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150) end)
	if ok and type(content) == "string" then av.Image = content end
end)
-- v235 (Tab, lane A): tap your avatar to open your holo trading card (PlayerCard)
do
	local okIc, Ic = pcall(function() return require(RS:WaitForChild("SOPIcons", 5)) end)
	local tag = frame(avWrap, { Name = "CardTag", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 8, 1, 6), Size = UDim2.fromOffset(42, 42), BackgroundColor3 = WHITE, ZIndex = 11 })
	corner(tag, 21) stroke(tag, 3)
	img(tag, (okIc and Ic) and Ic.get("ui_eye") or "", { Name = "CardIcon", Position = UDim2.fromScale(0.12, 0.12), Size = UDim2.fromScale(0.76, 0.76), ZIndex = 12 })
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
local dn = player.DisplayName or player.Name
otext(prof.face, { name = "DisplayName", text = dn, x = 134, y = 18, w = LW - 8 - 146, h = 40, size = fitSize(dn, 32, LW - 8 - 150), sw = 9, sh = 3, z = 10, alignX = Enum.TextXAlignment.Left })
local un = "@" .. player.Name
otext(prof.face, { name = "UserName", text = un, x = 134, y = 58, w = LW - 8 - 146, h = 26, size = fitSize(un, 20, LW - 8 - 150), sw = 5, sh = 2, z = 10, alignX = Enum.TextXAlignment.Left })
-- equipped blessing chip
local eqChip = frame(prof.face, { Name = "Equipped", Position = UDim2.fromOffset(14, 132), Size = UDim2.fromOffset(LW - 8 - 28, 46), BackgroundColor3 = WHITE, ZIndex = 9 })
corner(eqChip, 23) stroke(eqChip, 4)
K.grad(eqChip, "gold")
K.gloss(eqChip, 46, 23, 9)
local eqIcon = img(eqChip, ART.ic_blessings, { Name = "EqIcon", Position = UDim2.fromOffset(4, -8), Size = UDim2.fromOffset(56, 56), ZIndex = 11 })
local _, setEq = otext(eqChip, { name = "EqText", text = "", x = 62, y = -1, w = LW - 8 - 28 - 72, h = 46, size = 22, sw = 7, sh = 2, z = 11, alignX = Enum.TextXAlignment.Left })

local STATS = {
	{ k = "level", t = "Level", pal = "purple" }, { k = "play", t = "Playtime", pal = "sky" },
	{ k = "wins", t = "Wins", pal = "gold" }, { k = "coins", t = "Cash", pal = "mint" },
	{ k = "elim", t = "Elims", pal = "red" }, { k = "losses", t = "Losses", pal = "dark" },
	{ k = "kd", t = "K/D", pal = "pink" }, { k = "rounds", t = "Rounds", pal = "blue" },
}
local statSet = {}
local SW, SH = math.floor((LW - 10) / 2), 80
for i, s in ipairs(STATS) do
	local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
	local c = ctx.card(list, LX + col * (SW + 10), TOPY + 196 + 12 + row * (SH + 10), SW, SH, s.pal, { name = "Stat_" .. s.k, noShine = true })
	otext(c.face, { name = "StatTitle", text = s.t, x = 0, y = 4, w = SW - 8, h = 22, size = 18, sw = 5, sh = 2, z = 10 })
	local _, set = otext(c.face, { name = "StatValue", text = "0", x = 0, y = 26, w = SW - 8, h = 40, size = 32, sw = 9, sh = 3, z = 10 })
	statSet[s.k] = set
end
local leftBottom = TOPY + 196 + 12 + 4 * (SH + 10)

-- ===== right column: progress, milestones, collection =====
local RX = LX + LW + 18
local RW = 994 - RX - 18
local y = TOPY
local prog = ctx.bar(list, RX, y + 4, RW, 42, { z = 8, size = 24, name = "Progress" })
y += 58
local miles = {}
local MW = math.floor((RW - 10) / 2)
local claimMile -- forward
for i, m in ipairs(Catalog.Milestones) do
	local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
	local p = ctx.pill(list, RX + col * (MW + 10), y + row * 64, MW, 58, "", { pal = "grey", size = 20, name = "Mile" .. i, noCascade = false, z = 8 })
	miles[i] = { p = p, def = m }
	p.btn.Activated:Connect(function() claimMile(i) end)
end
y += 2 * 64 + 10
local COLS = 4
local GW = math.floor((RW - (COLS - 1) * 10) / COLS)
local GH = 150
local cards = {}
for i, b in ipairs(Catalog.List) do
	local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
	local pal = K.RARITY[b.rarity] or "blue"
	local c = ctx.card(list, RX + col * (GW + 10), y + row * (GH + 10), GW, GH, pal, { name = "B_" .. b.name })
	local fw = GW - 8
	local _, artImg = ctx.art(c, fw / 2, 54, 150, 0.35, 110, { fw / 2 - 38, 16, 76, 76 }, BL_ART[b.name] or ART.ic_blessings)
	local nl, setName, nd = otext(c.face, { name = "BName", text = b.name, x = 0, y = 92, w = fw, h = 28, size = fitSize(b.name, 21, fw - 12), sw = 7, sh = 3, z = 10 })
	local _, setSub = otext(c.face, { name = "Sub", text = "", x = 0, y = 118, w = fw, h = 20, size = 15, sw = 5, sh = 2, z = 10 })
	local dim = frame(c.face, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("15131F"), BackgroundTransparency = 1, ZIndex = 24 })
	corner(dim, 18)
	local lock = img(c.face, ART.ic_lock or "", { Name = "Lock", Position = UDim2.fromOffset(fw - 34, 4), Size = UDim2.fromOffset(30, 30), ZIndex = 26, Visible = false })
	cards[i] = { b = b, art = artImg, setName = setName, nl = nl, setSub = setSub, dim = dim, lock = lock }
end
local rows = math.ceil(#Catalog.List / COLS)
local rightBottom = y + rows * (GH + 10)
list.CanvasSize = UDim2.fromOffset(0, math.max(leftBottom, rightBottom) + 16)

local ownedKits = { Default = true }
local claimed = {}
local function ownedCount()
	local n = 0
	for _, b in ipairs(Catalog.List) do if ownedKits[b.name] then n += 1 end end
	return n
end
local function refreshMiles()
	local n = ownedCount()
	for i, e in ipairs(miles) do
		local m = e.def
		if claimed[tostring(i)] == true then
			ctx.setPal(e.p, "dark") e.p.set("Claimed " .. m.label .. "!") e.state = "claimed"
		elseif n >= m.count then
			ctx.setPal(e.p, "lime") e.p.set("Claim " .. m.label .. "!") e.state = "ready"
		else
			ctx.setPal(e.p, "grey") e.p.set(m.count .. " Blessings: " .. m.label) e.state = "locked"
		end
		local l = e.p.label
		if l then
			local fs = fitSize(l.Text, 20, MW - 30)
			l.TextSize = fs
			local d = l.Parent:FindFirstChild(l.Name .. "Drop") if d then d.TextSize = fs end
		end
	end
end
local function refreshGrid()
	local owned, total = Catalog.percentOwned(ownedKits)
	prog.set(owned / math.max(total, 1), owned .. "/" .. total .. " Found!") -- v24: same text + rule as Blessings
	for _, e in ipairs(cards) do
		local o = ownedKits[e.b.name] == true
		e.art.ImageColor3 = o and WHITE or hex("1B1830")
		e.setName(o and e.b.name or "???")
		e.setSub(o and ("Used " .. tostring(player:GetAttribute("KitUseCount_" .. e.b.name) or 0) .. "x") or (rarityWord(e.b.rarity) .. "!"))
		e.dim.BackgroundTransparency = o and 1 or 0.45
		e.lock.Visible = not o
	end
end
local function refreshProfile()
	local bpxp = player:GetAttribute("BattlePassXP") or 0
	-- [lane C] curve: same level as the battle pass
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
	list.CanvasPosition = Vector2.zero
	refreshProfile()
	refresh()
end
refreshProfile()
refresh()
ctx.ready()
