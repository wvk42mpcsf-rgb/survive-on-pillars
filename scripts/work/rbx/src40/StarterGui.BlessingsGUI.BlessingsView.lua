-- BlessingsView (Tab, Oct 10 2026, SOP Test v18; v24: "Found" counter uses BlessingCatalog like the Index): the Blessings (classes / kits) panel in the shop's look, on ReplicatedStorage.SopUI.
-- LOOK-ONLY restyle of BlessingsGUI.Builder (kept beside it as BuilderLegacy, disabled): same kit list and descriptions, same
-- data (InventoryUpdate FullKitList / KitAdded, RequestInventory:FireServer(), the CurrentKit attribute), same equip remote
-- (SelectKit:FireServer(name)), same DP_Close (console B). New: a custom glossy icon per blessing, rarity-coloured cards,
-- locked blessings shown as dark silhouettes, the panel follows the v15 rule (centred once below the top bar, all other GUI off).
-- ROLLBACK: BlessingsGUI.BlessingsView.Disabled = true and BlessingsGUI.BuilderLegacy.Disabled = false.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local K = require(RS:WaitForChild("SopUI"))
local okCat, Catalog = pcall(function() return require(RS:WaitForChild("BlessingCatalog", 5)) end)
if not okCat then Catalog = nil end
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

-- custom blessing icons (uploaded Oct 10 2026 by Tab, files/game/blessings/asset_ids.json, all Approved)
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
-- the legacy builder's list, same order, same words (its emoji icons are replaced by BL_ART)
local kits = {
	{name="Default", rarity="COMMON", desc="Balanced baseline. No special traits, but no weaknesses either."},
	{name="Kangaroo", rarity="COMMON", desc="Massive jump power. Bounces around the battlefield like crazy."},
	{name="Flash", rarity="COMMON", desc="Blazing footspeed and lightweight body. Fragile but very hard to catch."},
	{name="Tank", rarity="COMMON", desc="Heavy and slow, but nearly impossible to knock off a pillar."},
	{name="Swimmer", rarity="RARE", desc="Born in the deep. Survives in water on a meter, swims fast."},
	{name="Hot Potato", rarity="RARE", desc="Tick tock... pass the heat or get burned. Explosive chaos."},
	{name="Sloth", rarity="RARE", desc="Lie down and become untouchable — but frozen in place for 10s."},
	{name="Phantom", rarity="EPIC", desc="Phase through danger. An otherworldly presence on the battlefield."},
	{name="Web Shooter", rarity="EPIC", desc="Swings into battle with sticky web shots."},
	{name="Builderman", rarity="EPIC", desc="The original legend. Builds his way to victory."},
	{name="Keyboard Warrior", rarity="LEGENDARY", desc="Types fury into existence. Walks on keys across thin air."},
	{name="Phoenix", rarity="LEGENDARY", desc="Rises from the ashes — cheat death once each round."},
	{name="Judas", rarity="LEGENDARY", desc="Betrayal. Blink straight behind the enemy you're aiming at."},
	{name="Berserker", rarity="MYTHICAL", desc="Raging power that grows stronger the closer to defeat."},
	{name="Infinity", rarity="MYTHICAL", desc="Boundless energy. Power that never runs out."},
	{name="Necromancer", rarity="MYTHICAL", desc="Raise the dead. Summon skeletons that fight beside you."},
	{name="Seraph", rarity="CELESTIAL", desc="Angelic radiance. The rarest blessing — blessed with divine power."},
	{name="Chronos", rarity="CELESTIAL", desc="Master of time itself. Bends moments to his will."},
	{name="Tab Test", rarity="COMMON", desc="Test blessing added by Tab. Does nothing yet."},
}
local function artFor(k) return BL_ART[k.name] or ART.ic_blessings end
local function palFor(k) return K.RARITY[k.rarity] or "blue" end
local function rarityWord(r) return string.upper(string.sub(r, 1, 1)) .. string.lower(string.sub(r, 2)) end

local ownedKits = { Default = true }
local equipped = player:GetAttribute("CurrentKit") or "Default"
local selected = nil

local ctx = K.panel(gui, { W = 1004, H = 650, phoneH = 370, title = "Blessings!", icon = ART.ic_blessings, iconSize = 150, iconRot = -10,
	titleX = 146, titleSize = 82, displayOrder = 193 })
local panel = ctx.panel
local PHONE = ctx.DP.IsPhone
local DH = (PHONE and 370 or 650) - 10 -- inner design height of the white panel
local TOPY = 22

-- "7/19 Found!" in the header band, right of the title
local countL, setCount = otext(ctx.pop, { name = "FoundText", text = "", x = 560, y = -36, w = 340, h = 50, size = 34, sw = 10, sh = 4, z = 21,
	alignX = Enum.TextXAlignment.Right })

-- ===== the grid (left) =====
local COLS, CW, CH, GX, GY = 4, 140, 170, 148, 178
local GW = COLS * GX + 6
local gridH = DH - TOPY - 18
local grid = new("ScrollingFrame", { Name = "Grid", Position = UDim2.fromOffset(16, TOPY - 6), Size = UDim2.fromOffset(GW + 14, gridH + 12),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 9, ScrollBarImageColor3 = hex("C9CCD6"),
	CanvasSize = UDim2.fromOffset(0, math.ceil(#kits / COLS) * GY + 16), ScrollingDirection = Enum.ScrollingDirection.Y,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 4, Selectable = false, ClipsDescendants = true }, panel)
ctx.fx.clip = grid

local cards = {}
local updateDetail -- forward
for i, k in ipairs(kits) do
	local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
	local c = ctx.card(grid, 6 + col * GX, 6 + row * GY, CW, CH, palFor(k), { name = "Card_" .. k.name })
	local wrap, artImg = select(1, ctx.art(c, (CW - 8) / 2, 62, 190, 0.4, 140, { 22, 10, 88, 88 }, artFor(k)))
	local function fitSize(s, size, maxW) local w = K.textW(s, size) return w > maxW and math.floor(size * maxW / w) or size end
	otext(c.face, { name = "KitName", text = k.name, x = 0, y = 104, w = CW - 8, h = 34, size = fitSize(k.name, 26, CW - 20), sw = 8, sh = 3, z = 10 })
	local rl, _, rd = otext(c.face, { name = "Rarity", text = rarityWord(k.rarity) .. "!", x = 0, y = 134, w = CW - 8, h = 22, size = 17, sw = 5, sh = 2, z = 10 })
	local dim = frame(c.face, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("15131F"), BackgroundTransparency = 1, ZIndex = 24 })
	corner(dim, 18)
	local lock = img(c.face, ART.ic_lock or "", { Name = "Lock", Position = UDim2.fromOffset(CW - 8 - 42, 4), Size = UDim2.fromOffset(38, 38), ZIndex = 26, Visible = false })
	local tag = frame(c.slot, { Name = "EquippedTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(116, 30),
		BackgroundColor3 = WHITE, ZIndex = 30, Visible = false })
	corner(tag, 15) stroke(tag, 4)
	K.grad(tag, "lime")
	K.gloss(tag, 30, 15, 30)
	otext(tag, { name = "TagText", text = "Equipped!", x = 0, y = -1, w = 116, h = 30, size = 18, sw = 6, sh = 2, z = 31 })
	-- selection ring (separate from the hover ring, which the hover tween owns)
	local sel = frame(c.pop, { Name = "Selected", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8), ZIndex = 4, Visible = false })
	corner(sel, 24)
	local selS = stroke(sel, 5, K.GOLD)
	local b = hit(c.slot, "Button", 40)
	local e = { c = c, k = k, art = artImg, artDrop = wrap:FindFirstChild("Drop"), dim = dim, lock = lock, tag = tag, sel = sel, rl = rl, rd = rd, btn = b }
	ctx.wire(c, b, function() selected = k updateDetail() end)
	cards[i] = e
end

-- ===== the detail card (right) =====
local DX, DW = GW + 40, 994 - (GW + 40) - 18
local DHt = DH - TOPY - 18
local det = ctx.card(panel, DX, TOPY, DW, DHt, "blue", { name = "Detail", hero = true })
local A = PHONE and { cy = 70, ray = 210, glow = 150, ic = 100, nameY = 120, nameS = 30, rarY = 156, descY = 184, descH = 44, descS = 15, pillH = 54 }
	or { cy = 140, ray = 340, glow = 260, ic = 196, nameY = 252, nameS = 44, rarY = 306, descY = 348, descH = 112, descS = 21, pillH = 78 }
local dWrap, dArt = ctx.art(det, (DW - 8) / 2, A.cy, A.ray, 0.5, A.glow, { (DW - 8) / 2 - A.ic / 2, A.cy - A.ic / 2, A.ic, A.ic }, ART.ic_blessings, { raySpeed = 7 })
local dName, setDName = otext(det.face, { name = "DetailName", text = "", x = 6, y = A.nameY, w = DW - 20, h = A.nameS + 8, size = A.nameS, sw = 12, sh = 4, z = 10 })
local rarF = frame(det.face, { Name = "RarityPill", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset((DW - 8) / 2, A.rarY), Size = UDim2.fromOffset(150, PHONE and 26 or 34),
	BackgroundColor3 = WHITE, ZIndex = 10 })
corner(rarF, 17) stroke(rarF, 4)
local rarG = K.grad(rarF, "grey")
local _, setRar = otext(rarF, { name = "RarityText", text = "", x = 0, y = -1, w = 150, h = PHONE and 26 or 34, size = PHONE and 16 or 21, sw = 6, sh = 2, z = 11 })
local _, setDesc = otext(det.face, { name = "Desc", text = "", x = 16, y = A.descY, w = DW - 40, h = A.descH, size = A.descS, sw = 5, sh = 2, z = 10,
	wrap = true, lineH = 1.05 })
local equip = ctx.pill(det.face, 18, DHt - 8 - A.pillH - (PHONE and 10 or 16), DW - 8 - 36, A.pillH, "Equip!", { pal = "lime", size = PHONE and 26 or 34, name = "Equip", noCascade = true, z = 12 })

local function owned(k) return ownedKits[k.name] == true end
function updateDetail()
	local k = selected or kits[1]
	ctx.setPal(det, palFor(k))
	dArt.Image = artFor(k)
	local drop = dWrap:FindFirstChild("Drop") if drop then drop.Image = artFor(k) end
	setDName(k.name .. "!", k.name == "Chronos" and K.GOLD or WHITE)
	setRar(rarityWord(k.rarity))
	rarG.Color = K.seq(K.cols3(palFor(k)), { 0, 0.55, 1 })
	setDesc(k.desc)
	if not owned(k) then
		ctx.setPal(equip, "grey")
		equip.set(k.name == "Chronos" and "Battle Pass!" or "Locked!")
	elseif equipped == k.name then
		ctx.setPal(equip, "sky")
		equip.set("Equipped!")
	else
		ctx.setPal(equip, "lime")
		equip.set("Equip!")
	end
	for _, e in ipairs(cards) do e.sel.Visible = (e.k == k) end
end
local function refresh()
	local n = 0
	for _, e in ipairs(cards) do
		local o = owned(e.k)
		if o and e.k.name ~= "Tab Test" then n += 1 end
		e.dim.BackgroundTransparency = o and 1 or 0.55
		e.lock.Visible = not o
		local isEq = o and equipped == e.k.name
		e.tag.Visible = isEq
		e.rl.Visible = not isEq
		if e.rd then e.rd.Visible = not isEq end
	end
	-- v24: the same source and rule as the Index: BlessingCatalog.List (the 17 rollable blessings; Default and Tab Test are not
	-- collectibles), counted with BlessingCatalog.percentOwned, so both panels always agree
	local found, total = n, 0
	if Catalog and Catalog.percentOwned then found, total = Catalog.percentOwned(ownedKits) end
	setCount(found .. "/" .. total .. " Found!")
	updateDetail()
end

equip.btn.Activated:Connect(function()
	local k = selected or kits[1]
	if not owned(k) then
		ctx.toast(k.name == "Chronos" and "Unlock Chronos in the Battle Pass!" or ("Roll to unlock " .. k.name .. "!"), NAVY)
		return
	end
	if equipped == k.name then return end
	local ev = RS:FindFirstChild("SelectKit")
	if ev then ev:FireServer(k.name) K.sfx("Equip", 0.6) end
	equipped = k.name
	refresh()
	ctx.toast(k.name .. " equipped!", hex("1FAA50"))
end)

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
local requestEv = RS:FindFirstChild("RequestInventory")
if requestEv then requestEv:FireServer() end
player:GetAttributeChangedSignal("CurrentKit"):Connect(function()
	equipped = player:GetAttribute("CurrentKit") or "Default"
	refresh()
end)
ctx.opts.onOpen = function()
	-- open on the equipped blessing, scrolled to it
	for i, k in ipairs(kits) do
		if k.name == equipped then
			selected = k
			grid.CanvasPosition = Vector2.new(0, math.max(0, math.floor((i - 1) / COLS) * GY - (PHONE and 0 or GY)))
		end
	end
	refresh()
end
selected = nil
refresh()
ctx.ready()
