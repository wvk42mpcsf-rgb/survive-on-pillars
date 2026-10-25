-- RollView v37 (Tab, Oct 10 2026, SOP Test): the FULL-SCREEN roll machine (Nguyen 8:02 AM: "cover the whole screen for
-- everybody no matter the device ... addicting ... remove the free roll thing ... fast roll is something you turn on, red = off,
-- green = on").
-- v39 (Tab, Oct 10 2026): 3 pity bars (Epic 50 / Legendary 100 / Mythic 250), the gold highlight only on the landed card,
-- Buy Rolls opens the shop on the Cash & Rolls section.
-- Same wiring as v26/v36: PerformRoll:InvokeServer() -> {name, rarity}; attributes Rolls / EpicPityCounter / MythicPityCounter /
-- RollLuck / Pass_FastRoll / Pass_FastRollPass / Pass_AutoRoll; pass prompts ShopProducts.GamePasses.FastRollPass / AutoRoll
-- (prompt only, never buys); reel 3.0 s normal, 2.0 s fast/auto (v38); auto stops on EPIC or better; Buy Rolls -> shop; PanelHud hides
-- every other GUI. No odds / price / gameplay change.
-- v37: full screen on every device (stage edge to edge; controls inside the safe area below Roblox's top bar, laid out once on
-- open + on a viewport change), a night "pillars over water" backdrop with a slow sunburst, drifting sparkles, marquee bulbs on a
-- gold slot bezel, tick sounds (the game's own Click sfx), a landing pop, rarity reveals (Epic+ tint pulse, Legendary+ banner +
-- flash + bursts, Celestial rainbow), a tap-to-queue re-roll, Fast Roll + Auto Roll as ON/OFF switches (red = off, green = on,
-- locked + red without the pass -> tap opens the pass prompt). The Free Roll / Claimed button is gone from this UI (the
-- ClaimDailyRoll server code is untouched).
-- ROLLBACK: RollUI.RollView.Disabled = true and RollUI.RollViewV36.Disabled = false.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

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
local BG_ART = "rbxassetid://75585243275686" -- files/game/roll/v37/roll_bg_night.png (gpt-image-2.5, Approved)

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
local DH = PHONE0 and 420 or 720 -- design height of the safe canvas; the width follows the screen
local ctx = K.panel(gui, { W = 1000, H = DH, phoneH = DH, title = "", displayOrder = 194, OV = { L = 0, R = 0, T = 0, B = 0 } })
local panel, pop, main = ctx.panel, ctx.pop, ctx.main
local LITE = ctx.LITE
local PHONE = ctx.DP.IsPhone == true
local DP = ctx.DP
local PAD = PHONE and 14 or 28

-- the centred-panel look goes: the canvas is transparent, the stage behind it is the screen
panel.BackgroundTransparency = 1
panel.ClipsDescendants = false
panel.Position = UDim2.fromOffset(0, 0)
panel.Size = UDim2.fromScale(1, 1)
for _, c in ipairs(panel:GetChildren()) do
	if c:IsA("UIStroke") then c.Enabled = false elseif c.Name == "Pattern" then c.Visible = false end
end
for _, n in ipairs({ "PanelDrop", "Title", "TitleDrop" }) do local o = pop:FindFirstChild(n) if o then o.Visible = false end end
ctx.backdrop.Visible = false -- no tap-outside-to-close on a full screen (spam-tapping must never close it)

-- ===== STAGE: the whole screen, edge to edge, behind everything =====
local stage = frame(gui, { Name = "Stage", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("120C3A"), ZIndex = 1, ClipsDescendants = true })
stage.Active = true -- swallow taps so nothing in the world behind is clicked
new("UIGradient", { Rotation = 90, Color = K.seq({ hex("2A1C7A"), hex("3B1F8F"), hex("0E1440") }, { 0, 0.5, 1 }) }, stage)
local bgArt = img(stage, BG_ART, { Name = "BgArt", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ZIndex = 1 })
-- a violet wash: keeps the painting but makes white text + the reel pop
local wash = frame(stage, { Name = "Wash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("1B0F52"), ZIndex = 2 })
new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.45, 0.62),
	NumberSequenceKeypoint.new(1, 0.3) }) }, wash)
-- slow colour drift (magenta <-> cyan), very faint
local shift = frame(stage, { Name = "Shift", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 3 })
local shiftG = new("UIGradient", { Rotation = 30, Color = K.seq({ hex("FF4FD8"), hex("7A5CFF"), hex("2FE0FF") }, { 0, 0.5, 1 }),
	Transparency = NumberSequence.new(0.86) }, shift)
-- sunburst behind the reel (two layers, counter-rotating; one on phones)
local rays1 = img(stage, ART.rays_hero, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1800, 1800), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.8, ZIndex = 4 })
local rays2 = img(stage, ART.rays_hero, { Name = "Rays2", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1300, 1300), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.88, Rotation = 9, ZIndex = 4, Visible = not LITE })
local glow = img(stage, ART.fx_softglow, { Name = "ReelGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1400, 700), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.55, ZIndex = 5 })
local patt = img(stage, ART.pattern, { Name = "Drift", Size = UDim2.new(1, 160, 1, 160), ScaleType = Enum.ScaleType.Tile,
	TileSize = UDim2.fromOffset(160, 160), ImageTransparency = 0.95, ZIndex = 6 })
-- vignette (top + bottom)
for side = 0, 1 do
	local v = frame(stage, { Name = side == 0 and "VignetteTop" or "VignetteBottom", AnchorPoint = Vector2.new(0, side), Position = UDim2.fromScale(0, side),
		Size = UDim2.fromScale(1, 0.3), BackgroundColor3 = hex("07051C"), ZIndex = 7 })
	new("UIGradient", { Rotation = side == 0 and 90 or 270, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }) }, v)
end
-- floating sparkles (own loop: cheap, runs on phones too)
local SPARK_N = LITE and 10 or 22
local sparks = {}
for i = 1, SPARK_N do
	local s = img(stage, (i % 3 == 0) and ART.star_gold or ART.fx_sparkle, { Name = "Floater", AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(18, 18), ScaleType = Enum.ScaleType.Fit, ImageTransparency = 1, ZIndex = 8 })
	sparks[i] = { o = s, x = ((i * 0.618) % 1), y = ((i * 0.377) % 1), v = 0.025 + ((i * 0.53) % 1) * 0.04, sz = 12 + ((i * 7) % 5) * 5,
		ph = i * 1.7, rot = (i * 37) % 360 }
end
-- rarity tint (pulses on Epic+)
local tint = frame(stage, { Name = "RarityTint", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 9 })

-- ===== CELEBRATION layer (above the canvas, below the tap FX) =====
local cele = frame(gui, { Name = "Celebrate", Size = UDim2.fromScale(1, 1), ZIndex = 45 })
local flashF = frame(cele, { Name = "ScreenFlash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 45 })
local bannerWrap = frame(cele, { Name = "Banner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(900, 140),
	ZIndex = 46, Visible = false })
local bannerScale = new("UIScale", { Scale = 1 }, bannerWrap)
local bannerRays = img(bannerWrap, ART.rays_hero, { Name = "BannerRays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(440, 440), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.45, ZIndex = 46 })
local bannerL, setBanner, bannerDrop = otext(bannerWrap, { name = "BannerText", text = "", x = 0, y = 10, w = 900, h = 120, size = 96, sw = 16, sh = 7, z = 48 })
local bannerGrad = new("UIGradient", { Rotation = 90, Color = K.seq({ WHITE, WHITE }, { 0, 1 }) }, bannerL)

-- ===== header (wide screens): dice + "Roll!" title, session stats; Buy Rolls + X on the right =====
local closeWrap = pop:FindFirstChild("CloseX")
local buyP = ctx.pill(panel, 0, 0, PHONE and 150 or 210, PHONE and 62 or 72, "Buy Rolls", { pal = "gold", size = PHONE and 24 or 30, name = "BuyPill", sw = 7 })
local titleWrap, sessionL, setSession
if not PHONE then
	titleWrap = K.shadowedImg(panel, ART.roll3 or K.Icon.roll, PAD - 8, -14, 104, 104, 20, 4, 0.5, "TitleIcon")
	titleWrap.Rotation = -10
	otext(panel, { name = "RollTitle", text = "Roll!", x = PAD + 104, y = -4, w = 300, h = 90, size = 78, sw = 14, sh = 6, z = 21, alignX = Enum.TextXAlignment.Left })
	sessionL, setSession = otext(panel, { name = "SessionStats", text = "", x = 0, y = 22, w = 300, h = 40, size = 24, sw = 7, sh = 3, z = 21,
		color = hex("FFE9A8") })
end

-- ===== info row: rolls left | pity | odds =====
local Y = PHONE and { info = 0, infoH = 62, bez = 74, bezH = 182, res = 262, resH = 40, ctl = 312, ctlH = 104 }
	or { info = 96, infoH = 108, bez = 220, bezH = 236, res = 468, resH = 92, ctl = 576, ctlH = 132 }
local boxW = PHONE and 186 or 280
local leftDrop = frame(panel, { Name = "LeftBoxDrop", Position = UDim2.fromOffset(PAD, Y.info + 8), Size = UDim2.fromOffset(boxW, Y.infoH - 4),
	BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.55, ZIndex = 5 })
corner(leftDrop, 20)
local bal = frame(panel, { Name = "LeftBox", Position = UDim2.fromOffset(PAD, Y.info + 2), Size = UDim2.fromOffset(boxW, Y.infoH - 4), BackgroundColor3 = WHITE, ZIndex = 6 })
corner(bal, PHONE and 18 or 22) stroke(bal, 4)
local setLeftNum
if PHONE then
	K.shadowedImg(bal, ART.roll1 or K.Icon.roll, 6, 5, 48, 48, 8, 3, 0.7, "LeftIcon")
	local _, s1 = otext(bal, { name = "LeftNum", text = "0", x = 58, y = 0, w = boxW - 64, h = Y.infoH - 6, size = 30, sw = 0, sh = 0, z = 8, color = NAVY,
		alignX = Enum.TextXAlignment.Left })
	setLeftNum = function(t) s1(t .. " Rolls") end
else
	K.shadowedImg(bal, ART.roll1 or K.Icon.roll, 10, 10, 80, 80, 8, 4, 0.7, "LeftIcon")
	local _, s1 = otext(bal, { name = "LeftNum", text = "0", x = 96, y = 4, w = 176, h = 58, size = 50, sw = 0, sh = 0, z = 8, color = NAVY,
		alignX = Enum.TextXAlignment.Left })
	setLeftNum = s1
	K.ptext(bal, { name = "LeftCaption", text = "Rolls Left", x = 98, y = 58, w = 176, h = 30, size = 24, color = hex("5A6488"), alignX = Enum.TextXAlignment.Left, z = 8 })
end

local pityTitle
if not PHONE then
	pityTitle = otext(panel, { name = "PityTitle", text = "Pity!", x = 0, y = Y.info - 6, w = 300, h = 34, size = 28, sw = 7, sh = 3, z = 8, alignX = Enum.TextXAlignment.Left })
end
-- v39: THREE pity bars (Epic 50 / Legendary 100 / Mythic 250, server-side in KitHandler) in the same block height as v38's two.
-- Wide screens: 3 slim bars stacked under "Pity!". Phone: 3 even columns side by side (rarity name above, x/N inside the bar).
local PITY = {
	{ attr = "EpicPityCounter", max = 50, rar = "EPIC", label = "Epic", name = "EpicPity" },
	{ attr = "LegendaryPityCounter", max = 100, rar = "LEGENDARY", label = "Legendary", name = "LegendaryPity" },
	{ attr = "MythicPityCounter", max = 250, rar = "MYTHICAL", label = "Mythic", name = "MythicPity" },
}
local BAR_H = PHONE and 30 or 24
local pityBars = {}
for _, p in ipairs(PITY) do
	p.bar = ctx.bar(panel, 0, 0, 300, BAR_H, { name = p.name, pal = palOf(p.rar), size = PHONE and 18 or 18 })
	if PHONE then
		p.cap = otext(panel, { name = p.name .. "Label", text = p.label, x = 0, y = 0, w = 150, h = 22, size = 16, sw = 5, sh = 2, z = 8,
			color = colOf(p.rar):Lerp(WHITE, 0.45) })
	end
	table.insert(pityBars, p.bar)
end
local epicBar, legBar, mythBar = pityBars[1], pityBars[2], pityBars[3]

local oddsLines, oddsCards = {}, {}
local oddsInfo = {}
local toggleOdds -- v38: Odds! opens/closes a popup (tap again, tap anywhere, or start a roll to close)
local CHW, CHH, CG = 106, 52, 6
for i, rar in ipairs(rarityOrder) do
	local pct, names = 0, {}
	for _, k in ipairs(kits) do if k.rarity == rar then pct += k.weight / totalWeight * 100 table.insert(names, k.name) end end
	table.insert(oddsLines, nice(rar) .. " " .. string.format("%.1f%%", pct))
	oddsInfo[i] = { rar = rar, pct = pct, names = table.concat(names, ", ") }
	if not PHONE then
		local c = ctx.card(panel, 0, 0, CHW, CHH, palOf(rar), { name = "Odds_" .. rar, radius = 14, noShine = LITE })
		local fw = CHW - 8
		otext(c.face, { name = "OddsName", text = nice(rar), x = 0, y = 1, w = fw, h = 22, size = (#rar > 7) and 16 or 19, sw = 5, sh = 2, z = 24 })
		otext(c.face, { name = "OddsPct", text = string.format("%.1f%%", pct), x = 0, y = 22, w = fw, h = 20, size = 18, sw = 5, sh = 2, z = 24 })
		local b = K.hit(c.slot, "OddsButton", 40)
		ctx.wire(c, b, function() toggleOdds() end)
		oddsCards[i] = c
	end
end
local oddsP
if PHONE then
	oddsP = ctx.pill(panel, 0, Y.info, 120, Y.infoH, "Odds!", { pal = "sky", size = 26, name = "OddsPill", sw = 7,
		onClick = function() toggleOdds() end })
end
-- the popup: a full-canvas catcher (any tap closes it) + the odds card on top
local OPW = PHONE and 600 or 680
local ORH = PHONE and 42 or 54
local OHH = PHONE and 46 or 62
local OPH = OHH + 6 * ORH + (PHONE and 10 or 16)
local oddsCatch = new("TextButton", { Name = "OddsCatch", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0, 6000, 0, 6000), BackgroundColor3 = hex("07051C"), BackgroundTransparency = 0.45, BorderSizePixel = 0, Text = "",
	AutoButtonColor = false, Selectable = false, Visible = false, ZIndex = 60 }, panel)
local oddsPop = frame(panel, { Name = "OddsPop", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, Y.info + Y.infoH + 6), Size = UDim2.fromOffset(OPW, OPH),
	BackgroundColor3 = hex("1A1446"), Visible = false, ZIndex = 61 })
oddsPop.Active = false
corner(oddsPop, PHONE and 22 or 28) stroke(oddsPop, 5)
new("UIGradient", { Rotation = 90, Color = K.seq({ hex("3A2A9A"), hex("1A1446") }, { 0, 1 }) }, oddsPop)
local oddsPopScale = new("UIScale", { Scale = 1 }, oddsPop)
otext(oddsPop, { name = "OddsTitle", text = "Odds", x = 0, y = PHONE and 4 or 6, w = OPW, h = PHONE and 36 or 48, size = PHONE and 32 or 42, sw = 8, sh = 3, z = 63 })
K.ptext(oddsPop, { name = "OddsHint", text = "tap anywhere to close", x = OPW - (PHONE and 200 or 236), y = PHONE and 12 or 18, w = PHONE and 186 or 220,
	h = 24, size = PHONE and 17 or 19, color = hex("C9C2FF"), alignX = Enum.TextXAlignment.Right, z = 63 })
for i, o in ipairs(oddsInfo) do
	local ry = OHH + (i - 1) * ORH
	local row = frame(oddsPop, { Name = "OddsRow_" .. o.rar, Position = UDim2.fromOffset(10, ry), Size = UDim2.fromOffset(OPW - 20, ORH - 6),
		BackgroundColor3 = hex("0B0826"), BackgroundTransparency = 0.35, ZIndex = 62 })
	row.Active = false
	corner(row, 12)
	local chipW = PHONE and 132 or 160
	local chip = frame(row, { Name = "Chip", Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(chipW, ORH - 12), BackgroundColor3 = WHITE, ZIndex = 63 })
	chip.Active = false
	corner(chip, 10) stroke(chip, 3)
	K.grad(chip, palOf(o.rar), 90)
	otext(chip, { name = "OddsRowName", text = nice(o.rar), x = 0, y = 0, w = chipW, h = ORH - 12, size = PHONE and 20 or 25, sw = 5, sh = 2, z = 64 })
	local pctW = PHONE and 84 or 100
	otext(row, { name = "OddsRowPct", text = string.format("%.1f%%", o.pct), x = chipW + 10, y = 0, w = pctW, h = ORH - 6, size = PHONE and 22 or 27, sw = 6, sh = 2, z = 64,
		color = colOf(o.rar):Lerp(WHITE, 0.25) })
	local nx = chipW + 14 + pctW
	local nw = OPW - 20 - nx - 8
	local ns = math.clamp(math.floor((PHONE and 18 or 21) * nw / math.max(1, K.textW(o.names, PHONE and 18 or 21))), PHONE and 17 or 17, PHONE and 18 or 21)
	K.ptext(row, { name = "OddsRowKits", text = o.names, x = nx, y = 0, w = nw, h = ORH - 6, size = ns, color = WHITE, alignX = Enum.TextXAlignment.Left, z = 64 })
end
local function setOdds(on)
	if on == oddsPop.Visible then return end
	oddsPop.Visible = on
	oddsCatch.Visible = on
	if on then
		if not K.reduced() then oddsPopScale.Scale = 0.8 K.tween(oddsPopScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back) end
		K.sfx("Click", 0.4)
	end
end
toggleOdds = function() setOdds(not oddsPop.Visible) end
oddsCatch.Activated:Connect(function() setOdds(false) end)

-- ===== the slot machine: gold bezel + marquee bulbs + dark reel window =====
local BZ = PHONE and 14 or 18 -- bezel thickness
local bezDrop = frame(panel, { Name = "BezelDrop", Position = UDim2.fromOffset(PAD, Y.bez + 8), Size = UDim2.fromOffset(600, Y.bezH),
	BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.45, ZIndex = 5 })
corner(bezDrop, 32)
local bezel = frame(panel, { Name = "ReelBezel", Position = UDim2.fromOffset(PAD, Y.bez), Size = UDim2.fromOffset(600, Y.bezH), BackgroundColor3 = WHITE, ZIndex = 6 })
corner(bezel, 32) stroke(bezel, 5)
K.grad(bezel, "gold", 90)
K.gloss(bezel, Y.bezH, 32, 6, 4)
local RH = Y.bezH - 2 * BZ
local reel = frame(bezel, { Name = "Reel", Position = UDim2.fromOffset(BZ, BZ), Size = UDim2.new(1, -2 * BZ, 0, RH), BackgroundColor3 = WHITE,
	ClipsDescendants = true, ZIndex = 7 })
corner(reel, 22) stroke(reel, 4)
new("UIGradient", { Rotation = 90, Color = K.seq({ hex("3B3570"), hex("2A2552"), hex("1C1838") }, { 0, 0.55, 1 }) }, reel)
img(reel, ART.pattern, { Name = "ReelPattern", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(150, 150),
	ImageTransparency = 0.9, ZIndex = 7 })
local BULB = PHONE and 9 or 11
local BULB_MAX = 30
local bulbs = {}
for row = 0, 1 do
	for i = 1, BULB_MAX do
		local b = frame(bezel, { Name = "Bulb", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(BULB, BULB), BackgroundColor3 = hex("FFF6C8"), ZIndex = 9 })
		corner(b, BULB) stroke(b, 2)
		table.insert(bulbs, { o = b, row = row, i = i })
	end
end

local ITEM_W = PHONE and 132 or 160
local ITEM_H = RH - (PHONE and 16 or 22)
local ITEM_GAP = 12
local ICON = PHONE and 76 or 104
local REEL_ITEMS, REEL_WIN_INDEX = 52, 45
local REEL_W = 600 - 2 * BZ
local strip = frame(reel, { Name = "Strip", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(REEL_ITEMS * (ITEM_W + ITEM_GAP), ITEM_H), ZIndex = 8 })
local fades = {}
for side = 0, 1 do
	local f = frame(reel, { Name = side == 0 and "FadeL" or "FadeR", AnchorPoint = Vector2.new(side, 0), Position = UDim2.fromScale(side, 0), Size = UDim2.new(0, PHONE and 90 or 140, 1, 0),
		BackgroundColor3 = hex("1E1A3C"), BackgroundTransparency = 0, ZIndex = 14 })
	new("UIGradient", { Rotation = side == 0 and 0 or 180, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) }) }, f)
	fades[side] = f
end
local marker = frame(reel, { Name = "Marker", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, RH - 10), ZIndex = 16 })
local selector = frame(reel, { Name = "Selector", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(ITEM_W + 12, ITEM_H + 12), ZIndex = 13 })
corner(selector, 22)
local selStroke = stroke(selector, 4, K.GOLD)
selStroke.Transparency = 0.25
-- v39: the gold highlight is HIDDEN while the reel spins and only pops onto the card you landed on (it rides the card's
-- settle onto the pointer, glows, pulses twice, then stays on that card until the next roll starts).
selector.Visible = false
local selScale = new("UIScale", { Scale = 1 }, selector)
local selGlow = img(reel, ART.fx_softglow, { Name = "SelectorGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(ITEM_W * 2.1, ITEM_H * 1.7), ImageColor3 = K.GOLD, ImageTransparency = 1, ScaleType = Enum.ScaleType.Stretch, ZIndex = 7 })
selGlow.Visible = false
local selToken = 0
local function hideSelector()
	selToken += 1
	selector.Visible = false
	selGlow.Visible = false
end
local function showSelector(fromX, settle)
	selToken += 1
	local my = selToken
	selector.Position = UDim2.new(0.5, fromX or 0, 0.5, 0)
	selGlow.Position = selector.Position
	selector.Visible = true
	selGlow.Visible = true
	if K.reduced() then
		selector.Position = UDim2.fromScale(0.5, 0.5) selGlow.Position = selector.Position
		selScale.Scale = 1 selStroke.Transparency = 0 selStroke.Thickness = 5 selGlow.ImageTransparency = 0.55
		return
	end
	-- pop: scale in from 0.55 with a Back overshoot, thick bright stroke easing to 5, a glow flare that settles to a soft halo
	selScale.Scale = 0.55
	selStroke.Transparency = 0
	selStroke.Thickness = 10
	selGlow.ImageTransparency = 0.05
	K.tween(selector, settle or 0.22, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
	K.tween(selGlow, settle or 0.22, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
	K.tween(selScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
	K.tween(selStroke, 0.45, { Thickness = 5 }, Enum.EasingStyle.Quad)
	K.tween(selGlow, 0.7, { ImageTransparency = 0.55 }, Enum.EasingStyle.Quad)
	task.delay(0.36, function()
		-- quick double pulse
		for _ = 1, 2 do
			if my ~= selToken then return end
			K.tween(selScale, 0.13, { Scale = 1.07 }, Enum.EasingStyle.Quad)
			task.wait(0.14)
			if my ~= selToken then return end
			K.tween(selScale, 0.16, { Scale = 1 }, Enum.EasingStyle.Quad)
			task.wait(0.17)
		end
	end)
end
local pointers = {}
for side = 0, 1 do
	local p = frame(bezel, { Name = side == 0 and "PointerTop" or "PointerBottom", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, side, side == 0 and BZ - 2 or -BZ + 2), Size = UDim2.fromOffset(PHONE and 24 or 30, PHONE and 24 or 30), Rotation = 45,
		BackgroundColor3 = WHITE, ZIndex = 17 })
	corner(p, 6) stroke(p, 4)
	K.grad(p, "red", 90)
	pointers[side] = new("UIScale", { Scale = 1 }, p)
end
local flash = frame(reel, { Name = "RarityFlash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 15 })

-- reel tiles are built ONCE and re-skinned per spin
local tiles = {}
local TR = 18
for i = 1, REEL_ITEMS do
	local t = frame(strip, { Name = "Tile", Position = UDim2.fromOffset((i - 1) * (ITEM_W + ITEM_GAP), 0), Size = UDim2.fromOffset(ITEM_W, ITEM_H),
		BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 8 })
	corner(t, TR)
	local sc = new("UIScale", { Scale = 1 }, t)
	local st = stroke(t, 4)
	local g = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("grey"), { 0, 0.55, 1 }) }, t)
	if not LITE then K.gloss(t, ITEM_H, TR, 9) end
	K.shade(t, ITEM_H, TR, 9, 6, 0.14)
	img(t, ART.rays_card, { Name = "TileRays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ITEM_W / 2, 8 + ICON / 2), Size = UDim2.fromOffset(ITEM_W + 30, ITEM_W + 30),
		ImageTransparency = 0.6, ScaleType = Enum.ScaleType.Stretch, ZIndex = 9 })
	local _, art = K.shadowedImg(t, "", ITEM_W / 2 - ICON / 2, 8, ICON, ICON, 10, 4, 0.7, "TileArt")
	local _, setName = otext(t, { name = "TileName", text = "", x = 4, y = 6 + ICON, w = ITEM_W - 8, h = ITEM_H - ICON - 12, size = PHONE and 18 or 22, sw = 6, sh = 2, z = 12,
		wrap = true, lineH = 0.9 })
	tiles[i] = { f = t, g = g, art = art, setName = setName, nameL = t:FindFirstChild("TileName"), st = st, sc = sc }
end
local function skinTile(i, kit)
	local e = tiles[i]
	e.st.Color = INK
	e.st.Thickness = 4
	e.sc.Scale = 1
	e.g.Color = K.seq(K.cols3(palOf(kit.rarity)), { 0, 0.55, 1 })
	e.art.Image = BL_ART[kit.name] or ART.ic_blessings
	local wrap = e.art.Parent
	local dropImg = wrap and wrap:FindFirstChild("Drop")
	if dropImg then dropImg.Image = e.art.Image end
	local s = (#kit.name > 10) and (PHONE and 16 or 19) or (PHONE and 18 or 22)
	e.nameL.TextSize = s
	local d = e.f:FindFirstChild("TileNameDrop")
	if d then d.TextSize = s end
	e.setName(kit.name)
end
-- v38: the reel FILLER is look-only and weighted like the real odds (mostly Common/Rare), with deliberate teases:
-- an early Legendary+ flash, and a high-rarity "near miss" right next to the pointer on many spins. The RESULT is
-- still the server's (PerformRoll); none of this changes odds.
local byRar = {}
for _, k in ipairs(kits) do byRar[k.rarity] = byRar[k.rarity] or {} table.insert(byRar[k.rarity], k) end
local FILL_W = { COMMON = 56, RARE = 28, EPIC = 11, LEGENDARY = 2.5, MYTHICAL = 0.7, CELESTIAL = 0.3 } -- anywhere
local CALM_W = { COMMON = 62, RARE = 30, EPIC = 8 } -- the slow cards you actually read near the pointer
local TEASE_W = { LEGENDARY = 45, MYTHICAL = 33, CELESTIAL = 22 } -- glimpses + near misses
local function pickRar(w)
	local tot = 0
	for _, r in ipairs(rarityOrder) do tot += (w[r] or 0) end
	local x = math.random() * tot
	for _, r in ipairs(rarityOrder) do
		x -= (w[r] or 0)
		if x <= 0 and w[r] then return r end
	end
	return "COMMON"
end
local function pickKit(w, avoid)
	local list = byRar[pickRar(w)] or kits
	local k
	for _ = 1, 8 do
		k = list[math.random(1, #list)]
		if not avoid or (k.name ~= avoid[1] and k.name ~= avoid[2]) then break end
	end
	return k
end
local lastTease = {}
local function buildReel(winningKit, winIndex)
	local out = {}
	local teaseAt = {}
	if winningKit then
		local wr = RANK[winningKit.rarity] or 1
		-- near miss: a big one parks right beside the pointer (after = "it almost rolled onto it", before = "it just slipped past")
		if wr <= 3 and math.random() < 0.62 then
			local side = (math.random() < 0.6) and 1 or -1
			teaseAt[winIndex + side] = TEASE_W
			if math.random() < 0.12 then teaseAt[winIndex - side] = TEASE_W end
		elseif wr >= 4 and math.random() < 0.25 then
			teaseAt[winIndex + 1] = { LEGENDARY = 70, MYTHICAL = 30 }
		end
		-- an early flash while it is still blurring past (55%), sometimes a second one (15%)
		if math.random() < 0.55 then teaseAt[math.random(6, winIndex - 14)] = TEASE_W end
		if math.random() < 0.15 then teaseAt[math.random(winIndex - 13, winIndex - 7)] = TEASE_W end
	end
	lastTease = teaseAt
	for i = 1, REEL_ITEMS do
		local kit
		local avoid = { out[i - 1] and out[i - 1].name, (winningKit and i == winIndex - 1) and winningKit.name or nil }
		if winningKit and i == winIndex then
			kit = winningKit
		elseif teaseAt[i] then
			kit = pickKit(teaseAt[i], avoid)
		elseif winningKit and i >= winIndex - 6 and i <= winIndex + 4 then
			kit = pickKit(CALM_W, avoid)
		else
			kit = pickKit(FILL_W, avoid)
		end
		out[i] = kit
	end
	return out
end
local function fillStrip(winningKit, winIndex)
	local list = buildReel(winningKit, winIndex)
	for i = 1, REEL_ITEMS do skinTile(i, list[i]) end
	return list
end
local STEP = ITEM_W + ITEM_GAP
local function centerX() return REEL_W / 2 end
local function targetX() return centerX() - ITEM_W / 2 - (REEL_WIN_INDEX - 1) * STEP end
fillStrip(nil, 0)
strip.Position = UDim2.new(0, targetX(), 0.5, 0)

-- ===== result line (on a dark plate so it reads over the art) =====
local resPlate = frame(panel, { Name = "ResultPlate", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, Y.res), Size = UDim2.fromOffset(800, Y.resH),
	BackgroundColor3 = hex("0B0826"), BackgroundTransparency = 0.45, ZIndex = 7 })
corner(resPlate, 20)
local resName, setResName = otext(panel, { name = "ResultName", text = "Tap Roll! to get a blessing", x = 0, y = Y.res + (PHONE and 0 or 4), w = 800,
	h = PHONE and 40 or 50, size = PHONE and 30 or 42, sw = 10, sh = 4, z = 9 })
local resNameDrop = panel:FindFirstChild("ResultNameDrop")
local resScale = new("UIScale", { Scale = 1 }, resName)
local resDesc
if not PHONE then
	resDesc = K.ptext(panel, { name = "ResultDesc", text = "Rare blessings are 1 in 100+. Pity: Epic in 50, Legendary in 100, Mythic in 250.", x = 0, y = Y.res + 54, w = 800, h = 30,
		size = 22, color = hex("E4DEFF"), z = 9 })
end

-- ===== controls: Fast toggle | Roll! | Auto toggle =====
local SPW, SPH = PHONE and 290 or 380, PHONE and 100 or 124
local spinP = ctx.pill(panel, 0, Y.ctl + (Y.ctlH - SPH) / 2, SPW, SPH, "Roll!", { pal = "lime", size = PHONE and 46 or 60, name = "SpinPill", pulse = true, sw = 11 })

local TGW, TGH = PHONE and 214 or 262, PHONE and 100 or 112
local function makeToggle(name, label)
	local c = ctx.card(panel, 0, Y.ctl + (Y.ctlH - TGH) / 2, TGW, TGH, "purple", { name = name, radius = 24, z = 8 })
	local fw = TGW - 8
	otext(c.face, { name = "ToggleLabel", text = label, x = 0, y = PHONE and 3 or 6, w = fw, h = 36, size = PHONE and 25 or 30, sw = 7, sh = 3, z = 24 })
	local trW, trH = PHONE and 112 or 132, PHONE and 46 or 52
	local track = frame(c.face, { Name = "Track", Position = UDim2.fromOffset((fw - trW) / 2, TGH - 8 - trH - (PHONE and 8 or 12)), Size = UDim2.fromOffset(trW, trH),
		BackgroundColor3 = WHITE, ZIndex = 24 })
	corner(track, trH / 2) stroke(track, 4)
	local tg = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("red"), { 0, 0.55, 1 }) }, track)
	K.gloss(track, trH, trH / 2, 25, 3)
	local stL, setSt, stD = otext(track, { name = "State", text = "OFF", x = trH - 6, y = -1, w = trW - trH, h = trH, size = PHONE and 20 or 23, sw = 6, sh = 2, z = 27 })
	local kd = trH - 10
	local knob = frame(track, { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, trH / 2, 0.5, 0), Size = UDim2.fromOffset(kd, kd),
		BackgroundColor3 = WHITE, ZIndex = 28 })
	corner(knob, kd) stroke(knob, 3)
	new("UIGradient", { Rotation = 90, Color = K.seq({ WHITE, hex("D9DEEA") }, { 0, 1 }) }, knob)
	local lock = img(knob, ART.ic_lock, { Name = "KnobLock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), ZIndex = 29 })
	local badge = K.shadowedImg(c.slot, ART.ic_lock, TGW - 34, -16, 42, 42, 44, 3, 0.6, "LockBadge")
	local btn = K.hit(c.slot, "Button", 40)
	local T = { c = c, btn = btn, on = false }
	function T.set(on, locked, instant)
		T.on = on
		tg.Color = K.seq(K.cols3(on and "green" or "red"), { 0, 0.55, 1 })
		setSt(on and "ON" or "OFF")
		local lx = on and 4 or (trH - 6)
		stL.Position = UDim2.fromOffset(lx, -1)
		if stD then stD.Position = UDim2.fromOffset(lx, 1) end
		lock.Visible = locked == true
		badge.Visible = locked == true
		local kp = on and UDim2.new(1, -trH / 2, 0.5, 0) or UDim2.new(0, trH / 2, 0.5, 0)
		if instant or K.reduced() then knob.Position = kp else K.tween(knob, 0.22, { Position = kp }, Enum.EasingStyle.Back) end
	end
	return T
end
local fastT = makeToggle("FastToggle", "Fast Roll")
local autoT = makeToggle("AutoToggle", "Auto Roll")

-- ===== layout: ONCE on open + on a viewport change; the canvas = the safe area below Roblox's top bar =====
local function topbarBottom()
	local yb = DP.TopInset or 0
	pcall(function() local tl = GuiService:GetGuiInset() if tl then yb = math.max(yb, tl.Y) end end)
	pcall(function() local r = GuiService.TopbarInset if r and r.Height > 0 then yb = math.max(yb, r.Max.Y) end end)
	return yb
end
local function place(o, x, y) o.Position = UDim2.fromOffset(x, y) end
local W = 1000
local reelCenterY = 0.5
local stripTweenActive = false
local function layout(w)
	W = w
	local right = W - PAD
	-- header / info row
	if closeWrap then
		if PHONE then closeWrap.Size = UDim2.fromOffset(62, 62) end
		closeWrap.Position = UDim2.fromOffset(right - (PHONE and 31 or 43), PHONE and (Y.info + Y.infoH / 2) or 40)
	end
	if PHONE then
		local buyW = 150
		local xBuy = right - 62 - 10 - buyW
		place(buyP.slot, xBuy, Y.info)
		local xOdds = xBuy - 10 - 120
		place(oddsP.slot, xOdds, Y.info)
		local bx = PAD + boxW + 12
		local bw = math.max(120, xOdds - 12 - bx)
		-- v39: 3 even columns: name (22) + 4 + bar (30) = 56 inside the 62 row
		local CG2 = 10
		local cw = math.floor((bw - 2 * CG2) / 3)
		for k, p in ipairs(PITY) do
			local cx = bx + (k - 1) * (cw + CG2)
			p.bar.track.Position = UDim2.fromOffset(cx, Y.info + 2 + 26)
			p.bar.track.Size = UDim2.fromOffset(cw, BAR_H)
			if p.cap then
				p.cap.Position = UDim2.fromOffset(cx, Y.info + 2)
				p.cap.Size = UDim2.fromOffset(cw, 22)
				local d = panel:FindFirstChild(p.name .. "LabelDrop")
				if d then d.Position = UDim2.fromOffset(cx, Y.info + 4) d.Size = UDim2.fromOffset(cw, 22) end
			end
		end
	else
		place(buyP.slot, right - 86 - 14 - 210, 4)
		if sessionL then
			-- between the title and Buy Rolls
			local x0, x1 = PAD + 104 + 236, right - 86 - 14 - 210 - 16
			sessionL.Position = UDim2.fromOffset(x0, 22)
			sessionL.Size = UDim2.fromOffset(math.max(120, x1 - x0), 40)
			local d = panel:FindFirstChild("SessionStatsDrop") if d then d.Position = UDim2.fromOffset(x0, 25) d.Size = sessionL.Size end
		end
		-- odds: one row of 6 on wide screens, else 3 x 2
		local oneRow = (W - 2 * PAD - boxW - 24 - 260 - 24) >= (6 * CHW + 5 * CG)
		local cols = oneRow and 6 or 3
		local ow = cols * CHW + (cols - 1) * CG
		local ox = right - ow
		for i, c in ipairs(oddsCards) do
			local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
			local oy = oneRow and (Y.info + (Y.infoH - CHH) / 2 + 6) or (Y.info + 2 + row * (CHH + 4))
			place(c.slot, ox + col * (CHW + CG), oy)
		end
		local px = PAD + boxW + 24
		local pw = math.max(220, ox - 24 - px)
		if pityTitle then
			pityTitle.Position = UDim2.fromOffset(px, Y.info - 6)
			local d = panel:FindFirstChild("PityTitleDrop") if d then d.Position = UDim2.fromOffset(px, Y.info - 3) end
		end
		-- v39: 3 slim bars, 24 tall, 5 apart: Y.info+26 .. Y.info+108 (the same block height as v38's 2 bars)
		for k, b in ipairs(pityBars) do
			b.track.Position = UDim2.fromOffset(px, Y.info + 26 + (k - 1) * (BAR_H + 5))
			b.track.Size = UDim2.fromOffset(pw, BAR_H)
		end
	end
	for _, b in ipairs(pityBars) do
		local w2 = b.track.Size.X.Offset
		for _, n in ipairs({ "BarText", "BarTextDrop" }) do
			local l = b.track:FindFirstChild(n)
			if l then l.Size = UDim2.fromOffset(w2, BAR_H) end
		end
	end
	-- the machine
	local bw = W - 2 * PAD
	bezel.Size = UDim2.fromOffset(bw, Y.bezH)
	bezDrop.Size = UDim2.fromOffset(bw, Y.bezH)
	REEL_W = bw - 2 * BZ
	local n = math.clamp(math.floor(bw / (PHONE and 44 or 52)), 6, BULB_MAX)
	for _, b in ipairs(bulbs) do
		b.o.Visible = b.i <= n
		if b.i <= n then
			local x = 30 + (b.i - 0.5) * (bw - 60) / n
			b.o.Position = UDim2.fromOffset(x, b.row == 0 and BZ / 2 or Y.bezH - BZ / 2)
		end
	end
	-- result + controls
	local rw = math.min(W - 2 * PAD, PHONE and 760 or 900)
	resPlate.Size = UDim2.fromOffset(rw, Y.resH)
	resName.Size = UDim2.fromOffset(rw, resName.Size.Y.Offset)
	resName.Position = UDim2.fromOffset((W - rw) / 2, resName.Position.Y.Offset)
	if resNameDrop then resNameDrop.Size = resName.Size resNameDrop.Position = resName.Position + UDim2.fromOffset(0, 4) end
	if resDesc then resDesc.Size = UDim2.fromOffset(rw - 40, 30) resDesc.Position = UDim2.fromOffset((W - rw) / 2 + 20, Y.res + 54) end
	local cy = Y.ctl + (Y.ctlH - SPH) / 2
	place(spinP.slot, (W - SPW) / 2, cy)
	local gap = PHONE and 18 or 26
	local ty = Y.ctl + (Y.ctlH - TGH) / 2
	place(fastT.c.slot, (W - SPW) / 2 - gap - TGW, ty)
	place(autoT.c.slot, (W + SPW) / 2 + gap, ty)
	-- toast sits on the result line (never over the Roll! button)
	local toast = pop:FindFirstChild("Toast")
	if toast then toast.AnchorPoint = Vector2.new(0.5, 0.5) toast.Position = UDim2.new(0.5, 0, 0, Y.res + Y.resH / 2) end
end

function ctx.fit()
	-- v38: centre on the TRUE screen centre. The screen size comes from this ScreenGui itself (full screen: IgnoreGuiInset +
	-- ScreenInsets.None); the side insets are SYMMETRIC (the bigger of left/right, capped at 8% of the width, so a bad or
	-- one-sided safe-area read can never push the block off-centre) and the X position is scale 0.5.
	local vp = DP.Viewport
	local gs = gui.AbsoluteSize
	local sw = (gs and gs.X > 2) and gs.X or vp.X
	local sh = (gs and gs.Y > 2) and gs.Y or vp.Y
	local s = DP.Safe
	local m = PHONE and math.max(6, DP.Margin or 6) or (DP.IsConsole and (DP.Margin or 54) or 16)
	local top = math.max(s.Top, topbarBottom()) + (PHONE and 4 or 8)
	local bottom = sh - math.min(s.Bottom, sh * 0.08) - m
	local side = math.min(math.max(s.Left, s.Right), sw * 0.08) + m
	local left = side
	local right = sw - side
	local MINW = PHONE and 900 or 1000
	local f = math.max(0.3, (bottom - top) / DH)
	local w = (right - left) / f
	if w < MINW then f = math.max(0.3, (right - left) / MINW) w = MINW end
	if math.abs(ctx.fitScale.Scale - f) > 1e-4 then ctx.fitScale.Scale = f end
	local sz = UDim2.fromOffset(w, DH)
	if main.Size ~= sz then main.Size = sz end
	local p = UDim2.new(0.5, 0, 0, (top + bottom) / 2)
	if main.Position ~= p then main.Position = p end
	ctx.area = { top = top, bottom = bottom, left = left, right = right }
	if math.abs(W - w) > 0.5 or not ctx._laid then layout(w) ctx._laid = true end
	vp = Vector2.new(sw, sh)
	local ry = (main.Position.Y.Offset - DH * f / 2) + (Y.bez + Y.bezH / 2) * f
	reelCenterY = ry
	local big = math.max(vp.X, vp.Y)
	rays1.Position = UDim2.fromOffset(vp.X / 2, ry)
	rays1.Size = UDim2.fromOffset(big * 1.7, big * 1.7)
	rays2.Position = UDim2.fromOffset(vp.X / 2, ry)
	rays2.Size = UDim2.fromOffset(big * 1.15, big * 1.15)
	glow.Position = UDim2.fromOffset(vp.X / 2, ry)
	glow.Size = UDim2.fromOffset(vp.X * 1.1, Y.bezH * f * 2.6)
	-- the banner slams in over the reel's top edge so the winning card stays visible
	bannerWrap.Position = UDim2.fromOffset(vp.X / 2, (main.Position.Y.Offset - DH * f / 2) + (Y.bez + (PHONE and 6 or 0)) * f)
	bannerScale.Scale = math.min(f, vp.X / 960)
	if not stripTweenActive then strip.Position = UDim2.new(0, targetX(), 0.5, 0) end
end

-- ===== sounds: the game's own Click sfx as the reel tick (no new audio) =====
local TICK_ID
pcall(function() local SM = require(RS:WaitForChild("SoundManager", 2)) TICK_ID = SM and SM.SFX and SM.SFX.Click end)
local tickPool, tickIdx, lastTick = {}, 0, -1
if TICK_ID then
	for i = 1, 4 do tickPool[i] = new("Sound", { Name = "ReelTick", SoundId = TICK_ID, Volume = 0.22 }, gui) end
end
local clock = 0
local function tick(speedFrac)
	if #tickPool == 0 or clock - lastTick < 0.05 then return end
	lastTick = clock
	tickIdx = tickIdx % #tickPool + 1
	local s = tickPool[tickIdx]
	s.Volume = 0.22 * (player:GetAttribute("GameVolume") or 1)
	s.PlaybackSpeed = 0.9 + 0.35 * (speedFrac or 0) + math.random() * 0.05
	pcall(function() s:Play() end)
end

-- ===== state =====
local function ownsFast() return player:GetAttribute("Pass_FastRoll") == true or player:GetAttribute("Pass_FastRollPass") == true end
local function ownsAuto() return player:GetAttribute("Pass_FastRoll") == true or player:GetAttribute("Pass_AutoRoll") == true end
local busy, autoRolling, queued = false, false, false
local function fastOn() return ownsFast() and player:GetAttribute("RollFastOn") == true end
local function refreshToggles(instant)
	fastT.set(fastOn(), not ownsFast(), instant)
	if not ownsAuto() then autoRolling = false end
	autoT.set(autoRolling, not ownsAuto(), instant)
end
local function updateLeft() setLeftNum(K.format(player:GetAttribute("Rolls") or 0)) end
local function updatePity()
	for _, p in ipairs(PITY) do
		local n = math.max(0, math.floor(player:GetAttribute(p.attr) or 0))
		local shown = math.min(n, p.max) -- an old counter above the new threshold reads full (the next roll pays it out)
		p.bar.set(shown / p.max, PHONE and string.format("%d/%d", shown, p.max) or string.format("%s  %d/%d", p.label, shown, p.max))
	end
end
local session = { n = 0, best = nil }
local function updateSession()
	if not setSession then return end
	if session.n == 0 then setSession("") return end
	local t = session.n .. (session.n == 1 and " roll" or " rolls")
	if session.best then t = t .. "  ·  best: " .. session.best.name end
	-- shrink to fit the gap (never below 16 design px = 16 pt on an iPad)
	local avail = sessionL.Size.X.Offset
	local sz = math.clamp(math.floor(24 * avail / math.max(1, K.textW(t, 24))), 16, 24)
	sessionL.TextSize = sz
	local sd = panel:FindFirstChild("SessionStatsDrop") if sd then sd.TextSize = sz end
	setSession(t, session.best and (RANK[session.best.rarity] or 1) >= 3 and colOf(session.best.rarity):Lerp(WHITE, 0.35) or hex("FFE9A8"))
end
refreshToggles(true) updateLeft() updatePity()
for _, a in ipairs({ "Pass_FastRoll", "Pass_FastRollPass", "Pass_AutoRoll", "RollFastOn" }) do
	player:GetAttributeChangedSignal(a):Connect(function() refreshToggles(false) end)
end
player:GetAttributeChangedSignal("Rolls"):Connect(updateLeft)
for _, p in ipairs(PITY) do player:GetAttributeChangedSignal(p.attr):Connect(updatePity) end

-- ===== the ambience loop: only while the screen is open; nothing moves with Reduced Motion =====
local spin = { on = false, x0 = 0, last = 0, speed = 0 }
local boost = 0 -- extra sunburst speed after a big pull (decays)
local bulbCol = nil -- rarity colour the bulbs flash after a reveal
local bulbColT = 0
local BULB_ON, BULB_OFF = hex("FFF6C8"), hex("B9772A")
local lastPhase = -1
local function step(dt)
	clock += dt
	boost = math.max(0, boost - dt * 1.2)
	local rs = (1 + boost * 8)
	rays1.Rotation = (rays1.Rotation + dt * 5 * rs) % 360
	if not LITE then rays2.Rotation = (rays2.Rotation - dt * 3.5 * rs) % 360 end
	glow.ImageTransparency = 0.5 + 0.12 * math.sin(clock * 1.6)
	shiftG.Rotation = (30 + clock * 6) % 360
	local o = (clock * 12) % 160
	patt.Position = UDim2.fromOffset(-o, -o)
	-- sparkles drift up and twinkle
	local vp = DP.Viewport
	for _, s in ipairs(sparks) do
		s.y -= s.v * dt
		if s.y < -0.05 then s.y = 1.05 s.x = math.random() end
		local tw = 0.5 + 0.5 * math.sin(clock * 2.2 + s.ph)
		s.o.Position = UDim2.fromOffset(s.x * vp.X + math.sin(clock * 0.7 + s.ph) * 14, s.y * vp.Y)
		s.o.Size = UDim2.fromOffset(s.sz * (0.7 + 0.3 * tw), s.sz * (0.7 + 0.3 * tw))
		s.o.ImageTransparency = 0.25 + 0.6 * (1 - tw)
		s.o.Rotation = (s.rot + clock * 40) % 360
	end
	-- marquee bulbs: a slow chase idle, fast while spinning, rarity colour after a reveal
	bulbColT = math.max(0, bulbColT - dt)
	local rate = spin.on and 16 or 4
	local phase = math.floor(clock * rate) % 3
	if phase ~= lastPhase or bulbColT > 0 then
		lastPhase = phase
		local blink = bulbColT > 0 and (math.floor(clock * 10) % 2 == 0)
		for _, b in ipairs(bulbs) do
			if b.o.Visible then
				local lit = ((b.i + b.row) % 3) == phase
				if bulbColT > 0 and bulbCol then
					b.o.BackgroundColor3 = blink and bulbCol or WHITE
				else
					b.o.BackgroundColor3 = lit and BULB_ON or BULB_OFF
				end
			end
		end
	end
	-- reel ticks: one per tile that passes the pointer
	if spin.on then
		local x = strip.Position.X.Offset
		local idx = math.floor((spin.x0 - x) / STEP)
		if idx ~= spin.last then
			local v = math.abs(x - (spin.prevX or x)) / math.max(dt, 1e-3)
			spin.last = idx
			tick(math.clamp(v / 4000, 0, 1))
			for side = 0, 1 do
				pointers[side].Scale = 1.25
				K.tween(pointers[side], 0.12, { Scale = 1 })
			end
		end
		spin.prevX = x
	end
end
local loopConn
local function startLoop()
	if loopConn or K.reduced() then return end
	loopConn = RunService.RenderStepped:Connect(step)
end
local function stopLoop()
	if loopConn then loopConn:Disconnect() loopConn = nil end
end
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled then startLoop() else stopLoop() end
end)

-- v38 reel timing: NORMAL 3.0 s, FAST (and auto) 2.0 s. Blazing start, a long dramatic slowdown, then a crawl into place.
local DUR = { normal = 3.0, fast = 2.0, auto = 2.0 }
local function reelCurve(u)
	u = math.clamp(u, 0, 1)
	local r = 1 - u
	return 0.7 * (1 - r ^ 6) + 0.3 * (1 - r ^ 2.2)
end
local spinConn
local function spinReel(winningKit, mode)
	hideSelector() -- v39: no highlight while the reel spins
	fillStrip(winningKit, REEL_WIN_INDEX)
	-- start with the window already full of cards, then run ~40 cards past the pointer
	local s0 = math.ceil(REEL_W / 2 / STEP) + 1
	local x0 = centerX() - ITEM_W / 2 - (s0 - 1) * STEP
	-- land a little off-centre inside the winning card (toward a near-miss if there is one); it settles to centre on the pop
	local lean = (math.random() * 0.5 + 0.12) * ITEM_W * 0.5
	if lastTease[REEL_WIN_INDEX + 1] then lean = -lean elseif not lastTease[REEL_WIN_INDEX - 1] and math.random() < 0.5 then lean = -lean end
	local x1 = targetX() + lean
	strip.Position = UDim2.new(0, x0, 0.5, 0)
	spin.on, spin.x0, spin.last, spin.prevX = true, x0, 0, x0
	stripTweenActive = true
	local dur = DUR[mode] or DUR.normal
	local el = 0
	if spinConn then spinConn:Disconnect() end
	spinConn = RunService.RenderStepped:Connect(function(dt)
		el += dt
		strip.Position = UDim2.new(0, x0 + (x1 - x0) * reelCurve(el / dur), 0.5, 0)
	end)
	task.wait(dur)
	if spinConn then spinConn:Disconnect() spinConn = nil end
	spin.on = false
	strip.Position = UDim2.new(0, x1, 0.5, 0)
	-- landing pop: the winning card jumps, the gold highlight pops onto it and rides it as the strip settles onto the pointer
	local w = tiles[REEL_WIN_INDEX]
	w.st.Thickness = 7
	K.tween(w.st, 0.4, { Thickness = 4 }, Enum.EasingStyle.Back)
	showSelector(lean, 0.22)
	K.tween(strip, 0.22, { Position = UDim2.new(0, targetX(), 0.5, 0) }, Enum.EasingStyle.Back)
	task.delay(0.24, function() stripTweenActive = false end)
	if not K.reduced() then
		w.sc.Scale = 1.16
		K.tween(w.sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) -- v38: back to 1 so it rests exactly centred under the pointer
	end
end

-- ===== result + reveal =====
local function applyKit(kit)
	setResName(kit.name .. "!  ·  " .. nice(kit.rarity), colOf(kit.rarity))
	if resDesc then resDesc.Text = kit.desc ~= "" and kit.desc or " " end
	resScale.Scale = 0.6
	K.tween(resScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
end
local RAINBOW = { hex("FF5A5A"), hex("FFB13B"), hex("FFE23A"), hex("6BE36B"), hex("3BC8FF"), hex("8F6BFF"), hex("FF6FD8") }
local revealToken = 0
local function reveal(kit)
	revealToken += 1
	local my = revealToken
	local rk = RANK[kit.rarity] or 1
	local col = colOf(kit.rarity)
	if rk >= 3 then
		flash.BackgroundColor3 = col
		flash.BackgroundTransparency = 0.5
		K.tween(flash, 0.55, { BackgroundTransparency = 1 })
		tint.BackgroundColor3 = col
		tint.BackgroundTransparency = rk >= 4 and 0.45 or 0.6
		K.tween(tint, rk >= 4 and 1.4 or 0.9, { BackgroundTransparency = 1 })
		rays1.ImageColor3 = col:Lerp(WHITE, 0.25)
		rays1.ImageTransparency = rk >= 4 and 0.6 or 0.7
		K.tween(rays1, 1.6, { ImageTransparency = 0.8, ImageColor3 = WHITE })
		bulbCol, bulbColT = col, rk >= 4 and 2.2 or 1.2
		boost = rk >= 4 and 1.5 or 0.6
		if not K.reduced() then
			local ap, as = reel.AbsolutePosition, reel.AbsoluteSize
			pcall(function() ctx.fx:burst(ctx.overlay, ART.fx_sparkle, ap + as / 2, ctx.fitScale.Scale) end)
		end
	end
	if rk >= 4 then
		-- the big moment: screen flash, banner slam, bursts around the machine
		flashF.BackgroundColor3 = rk >= 6 and WHITE or col:Lerp(WHITE, 0.5)
		flashF.BackgroundTransparency = 0.35
		K.tween(flashF, 0.45, { BackgroundTransparency = 1 })
		local word = ({ [4] = "LEGENDARY!", [5] = "MYTHICAL!!", [6] = "CELESTIAL!!!" })[rk] or "WOW!"
		setBanner(word, WHITE)
		bannerGrad.Color = rk >= 6 and K.seq(RAINBOW, { 0, 0.17, 0.33, 0.5, 0.67, 0.83, 1 })
			or K.seq({ col:Lerp(WHITE, 0.55), col }, { 0, 1 })
		bannerRays.ImageColor3 = col:Lerp(WHITE, 0.3)
		bannerWrap.Visible = true
		bannerL.TextTransparency = 0
		if bannerDrop then bannerDrop.TextTransparency = 0 end
		bannerRays.ImageTransparency = 0.45
		local inner = bannerWrap
		local s0 = bannerScale.Scale
		if not K.reduced() then
			local base = s0
			bannerScale.Scale = base * 2.2
			K.tween(bannerScale, 0.4, { Scale = base }, Enum.EasingStyle.Back)
			K.tween(bannerRays, 2.2, { Rotation = bannerRays.Rotation + 160 }, Enum.EasingStyle.Linear)
			local ap, as = reel.AbsolutePosition, reel.AbsoluteSize
			local n = rk >= 6 and 6 or (rk >= 5 and 4 or 2)
			for k = 1, n do
				task.delay(0.12 * k, function()
					if my ~= revealToken then return end
					local p = ap + Vector2.new(as.X * (k % 2 == 0 and 0.2 or 0.8), as.Y * 0.5) + Vector2.new(math.random(-60, 60), math.random(-40, 40))
					pcall(function() ctx.fx:burst(ctx.overlay, k % 2 == 0 and ART.fx_sparkle or (ART.star_gold or ART.fx_sparkle), p, ctx.fitScale.Scale * 1.4) end)
				end)
			end
			if rk >= 6 then
				-- celestial: the whole screen cycles the rainbow once
				task.spawn(function()
					for i, c in ipairs(RAINBOW) do
						if my ~= revealToken then return end
						tint.BackgroundColor3 = c
						tint.BackgroundTransparency = 0.55
						K.tween(tint, 0.25, { BackgroundTransparency = 0.8 })
						task.wait(0.22)
					end
					if my == revealToken then K.tween(tint, 0.6, { BackgroundTransparency = 1 }) end
				end)
			end
		end
		task.delay(rk >= 5 and 1.9 or 1.4, function()
			if my ~= revealToken then return end
			K.tween(bannerL, 0.3, { TextTransparency = 1 })
			if bannerDrop then K.tween(bannerDrop, 0.3, { TextTransparency = 1 }) end
			K.tween(bannerRays, 0.3, { ImageTransparency = 1 })
			task.delay(0.32, function() if my == revealToken then bannerWrap.Visible = false end end)
		end)
	end
	if rk >= 4 then K.sfx("Rare", 0.7) elseif rk >= 2 then K.sfx("Success", 0.5) else K.sfx("Claim", 0.4) end
end
local function hideBanner()
	revealToken += 1
	bannerWrap.Visible = false
end

-- v36: a waiting luck potion shows on the result line
local function showLuck()
	if busy then return end
	local l = player:GetAttribute("RollLuck")
	if type(l) == "string" and RANK[l] then
		setResName("Luck: " .. nice(l) .. (l == "CELESTIAL" and "" or "+") .. " next roll!", colOf(l))
		if resDesc then resDesc.Text = "Your luck potion is ready. Roll to use it!" end
	end
end
player:GetAttributeChangedSignal("RollLuck"):Connect(showLuck)

local performRoll
local function stopAuto(msg)
	if autoRolling then
		autoRolling = false
		autoT.set(false, not ownsAuto())
		if msg then ctx.toast(msg, NAVY) end
	end
end
performRoll = function(mode)
	if busy then return end
	busy = true
	queued = false
	setOdds(false)
	spinP.set("Rolling...")
	local remote = RS:FindFirstChild("PerformRoll")
	if not remote then busy = false spinP.set("Roll!") return end
	if bannerWrap.Visible then hideBanner() end
	K.sfx("Roll", 0.5)
	local result = nil
	local ok = pcall(function() result = remote:InvokeServer() end)
	if not ok or not result then
		busy = false
		queued = false
		spinP.set("Roll!")
		updateLeft()
		if (player:GetAttribute("Rolls") or 0) <= 0 then ctx.toast("Out of rolls! Tap Buy Rolls to get more!", NAVY) end
		stopAuto()
		return
	end
	local picked
	for _, k in ipairs(kits) do
		if k.name == result.name then picked = { name = k.name, rarity = result.rarity or k.rarity, desc = k.desc, weight = k.weight } break end
	end
	if not picked then picked = { name = tostring(result.name), rarity = result.rarity or "COMMON", desc = "", weight = 1 } end
	updateLeft()
	spinReel(picked, mode)
	applyKit(picked)
	reveal(picked)
	local rk = RANK[picked.rarity] or 1
	session.n += 1
	if not session.best or rk > (RANK[session.best.rarity] or 0) then session.best = picked end
	updateSession()
	if mode == "auto" and rk >= 3 then stopAuto("Auto Roll stopped: " .. nice(picked.rarity) .. "!") end
	task.wait(rk >= 3 and 0.45 or 0.25)
	spinP.set("Roll!")
	busy = false
	if mode == "auto" and autoRolling then
		task.wait(0.3)
		if autoRolling and gui.Enabled then performRoll("auto") end
	elseif queued and gui.Enabled then
		queued = false
		performRoll(fastOn() and "fast" or "normal")
	end
end

local function promptPass(key)
	local ok, products = pcall(function() return require(RS:WaitForChild("ShopProducts")) end)
	local gid = 0
	if ok and products and products.GamePasses and products.GamePasses[key] then gid = products.GamePasses[key].gamepassId or 0 end
	if gid > 0 then MarketplaceService:PromptGamePassPurchase(player, gid) end
end

-- Roll!: tap = roll; a tap while the reel spins queues ONE more roll (same server timing, no skipping)
spinP.btn.Activated:Connect(function()
	if autoRolling then return end
	if busy then
		if not queued then
			queued = true
			spinP.set("Next!")
		end
		return
	end
	performRoll(fastOn() and "fast" or "normal")
end)
-- the toggle wiring: the whole card is the switch
ctx.wire(fastT.c, fastT.btn, function()
	if not ownsFast() then promptPass("FastRollPass") return end
	player:SetAttribute("RollFastOn", not (player:GetAttribute("RollFastOn") == true))
	fastT.set(fastOn(), false)
	K.sfx("Click", 0.4)
end)
ctx.wire(autoT.c, autoT.btn, function()
	if not ownsAuto() then promptPass("AutoRoll") return end
	if autoRolling then
		stopAuto()
	else
		autoRolling = true
		autoT.set(true, false)
		if not busy then performRoll("auto") end
	end
end)
-- BUY ROLLS: opens the shop (Rolls are sold there). Nothing is bought here.
buyP.btn.Activated:Connect(function()
	stopAuto()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local shop = pg and pg:FindFirstChild("ShopGui")
	ctx.close()
	task.delay(0.3, function()
		-- v39: open the shop straight on the Cash & Rolls section (ShopView reads OpenSection once on open)
		if shop and shop:IsA("ScreenGui") and not shop.Enabled then shop:SetAttribute("OpenSection", "rolls") shop.Enabled = true end
	end)
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled then stopAuto() queued = false setOdds(false) end
end)

ctx.opts.onOpen = function()
	refreshToggles(true) updateLeft() updatePity() updateSession() showLuck() startLoop()
	-- v38: re-fit right after opening (safe-area / top-bar reads can settle a moment late on phones)
	for _, d in ipairs({ 0, 0.25, 1 }) do task.delay(d, function() if gui.Enabled then ctx.fit() end end) end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if gui.Enabled then task.defer(ctx.fit) end end)
ctx.ready()
if gui.Enabled then startLoop() end
