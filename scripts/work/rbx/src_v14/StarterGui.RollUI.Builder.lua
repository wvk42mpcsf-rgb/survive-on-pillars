-- RollUI Builder v14 — Full-screen casino style, Vide polish, no CandyTheme
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TS = game:GetService("TweenService")
local Vide = require(RS:WaitForChild("Vide"))
local SoundManager = require(RS:WaitForChild("SoundManager", 8))
local function sfx(name, vol)
	pcall(function() SoundManager:playSFX(name, vol or 0.5) end)
end

local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 194

for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script")) then c:Destroy() end
end

local C = {
	Deep = Color3.fromRGB(16, 10, 34),
	Deep2 = Color3.fromRGB(34, 18, 66),
	Deep3 = Color3.fromRGB(8, 5, 20),
	White = Color3.fromRGB(255,255,255),
	Cream = Color3.fromRGB(255, 240, 200),
	Navy = Color3.fromRGB(25,50,90),
	Gold = Color3.fromRGB(245,185,45),
	GoldHi = Color3.fromRGB(255,215,80),
	Purple = Color3.fromRGB(150,80,245),
	PurpleHi = Color3.fromRGB(195,140,255),
	Sky = Color3.fromRGB(70,150,255),
	SkyHi = Color3.fromRGB(130,215,255),
	Green = Color3.fromRGB(46,200,110),
	GreenHi = Color3.fromRGB(80,230,140),
	Red = Color3.fromRGB(255,80,90),
	RedHi = Color3.fromRGB(255,120,130),
	Gray = Color3.fromRGB(130,140,170),
}

local RARITY_C = {
	COMMON = Color3.fromRGB(120, 230, 95),
	RARE = Color3.fromRGB(70,160,255),
	EPIC = Color3.fromRGB(170,85,255),
	LEGENDARY = Color3.fromRGB(255,200,50),
	MYTHICAL = Color3.fromRGB(235,45,45),
	CELESTIAL = Color3.fromRGB(255,230,140),
}

local function mk(className, props)
	local o = Instance.new(className)
	for k,v in pairs(props or {}) do o[k] = v end
	return o
end
local function corner(p, r) return mk("UICorner", {CornerRadius = UDim.new(0, r or 12), Parent = p}) end
local function stroke(p, t, col)
	return mk("UIStroke", {Thickness = t or 2, Color = col or C.Navy, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round, Parent = p})
end
local function grad(p, colors, rot)
	local seq
	if type(colors) == "table" then
		local pts = {}
		for i, c in ipairs(colors) do
			pts[i] = ColorSequenceKeypoint.new((i - 1) / math.max(#colors - 1, 1), c)
		end
		seq = ColorSequence.new(pts)
	else
		seq = ColorSequence.new(colors)
	end
	return mk("UIGradient", {Color = seq, Rotation = rot or 90, Parent = p})
end
local function label(parent, props)
	local l = mk("TextLabel", {
		BackgroundTransparency = 1,
		Font = props.Font or Enum.Font.FredokaOne,
		Text = props.Text or "",
		TextColor3 = props.Color or C.White,
		TextSize = props.Size or 14,
		Size = props.Dim or UDim2.fromScale(1,1),
		Position = props.Pos or UDim2.new(),
		AnchorPoint = props.Anchor or Vector2.zero,
		TextXAlignment = props.X or Enum.TextXAlignment.Center,
		TextYAlignment = props.Y or Enum.TextYAlignment.Center,
		TextWrapped = props.Wrap or false,
		TextScaled = props.Scaled or false,
		ZIndex = props.Z or 10,
		Parent = parent,
	})
	if props.Max then
		mk("UITextSizeConstraint", {MaxTextSize = props.Max, MinTextSize = props.Min or 8, Parent = l})
	end
	if props.Stroke then
		mk("UIStroke", {Thickness = props.Stroke, Color = props.StrokeColor or C.Deep3, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = l})
	end
	l:SetAttribute("FW_TextOwn", true)
	return l
end
local function makeButton(parent, text, color, colorHi, size, pos, textSize)
	local b = mk("TextButton", {
		BackgroundColor3 = color, BorderSizePixel = 0, Text = text,
		Font = Enum.Font.FredokaOne, TextColor3 = C.White, TextSize = textSize or 16,
		TextStrokeColor3 = Color3.fromRGB(0,0,0), TextStrokeTransparency = 0,
		AutoButtonColor = false, Size = size, Position = pos, ZIndex = 10, Parent = parent,
	})
	corner(b, 12)
	stroke(b, 2.5, C.Deep3)
	mk("UIStroke", {Thickness = 2, Color = Color3.fromRGB(0,0,0), ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = b})
	grad(b, {colorHi, color}, 90)
	return b
end

local function animateHover(obj, baseScale, hoverScale)
	local us = obj:FindFirstChildOfClass("UIScale") or mk("UIScale", {Scale = baseScale, Parent = obj})
	local target = Vide.source(baseScale)
	local sp
	Vide.root(function()
		sp = Vide.spring(function() return target() end, 0.32, 0.7)
		target(baseScale)
	end)
	RunService.Heartbeat:Connect(function()
		if us and us.Parent then us.Scale = sp() end
	end)
	obj.MouseEnter:Connect(function() target(hoverScale) end)
	obj.MouseLeave:Connect(function() target(baseScale) end)
	obj.MouseButton1Down:Connect(function() target(baseScale - 0.06) end)
	obj.MouseButton1Up:Connect(function() target(hoverScale) end)
end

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
local totalWeight = 0
for _, k in ipairs(kits) do totalWeight = totalWeight + k.weight end

-- Full-screen dark casino backdrop
local backdrop = mk("Frame", {
	Name = "Backdrop", Size = UDim2.fromScale(1,1), BackgroundColor3 = C.Deep3,
	BorderSizePixel = 0, ZIndex = 1, Parent = gui,
})
grad(backdrop, {Color3.fromRGB(96,56,180), Color3.fromRGB(42,23,88), Color3.fromRGB(16,9,36)}, 90)
-- device fit (Tab, Oct 9 2026): everything except the backdrop and sparkles sits on a virtual canvas.
-- On screens shorter than 720pt (phones) the canvas is laid out at 720pt tall and scaled down, so the
-- roll screen keeps its PC proportions instead of the buttons piling on top of each other.
local DP = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile"))
local canvas = mk("Frame", {Name = "DeviceCanvas", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1,1), ZIndex = 2, Parent = gui})
local canvasScale = Instance.new("UIScale")
canvasScale.Name = "DeviceScale"
canvasScale.Parent = canvas
local function fitCanvas()
	local vp = DP.Viewport
	local sc = math.min(1, vp.Y / 720, vp.X / 1100)
	if DP.IsConsole then sc = 1.1 end
	sc = math.max(0.4, sc)
	canvasScale.Scale = sc
	canvas.Size = UDim2.fromScale(1 / sc, 1 / sc)
end
fitCanvas()
DP.Changed:Connect(fitCanvas)

local rays = mk("ImageLabel", {
	Name = "Sunburst", AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.5),
	Size = UDim2.fromScale(2.4,2.4), BackgroundTransparency = 1, Image = "rbxassetid://135083906498742",
	ImageColor3 = C.White, ImageTransparency = 0.93, ZIndex = 2, Parent = backdrop,
})
local raysA = mk("ImageLabel", {
	Name = "SunburstGold", AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.42),
	Size = UDim2.fromScale(3,3), BackgroundTransparency = 1, Image = "rbxassetid://135083906498742",
	ImageColor3 = Color3.fromRGB(255,215,130), ImageTransparency = 0.8, ZIndex = 3, Parent = backdrop,
})
local raysB = mk("ImageLabel", {
	Name = "SunburstPurple", AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.42),
	Size = UDim2.fromScale(2.1,2.1), BackgroundTransparency = 1, Image = "rbxassetid://135083906498742",
	ImageColor3 = Color3.fromRGB(180,130,255), ImageTransparency = 0.84, ZIndex = 3, Parent = backdrop,
})

-- ── Middle blessing display: clean dark panel (rarity shown via aura + stroke) ──
-- Per-rarity art from the ANIMATED GUI pack (used for the TOP-RIGHT rarity blocks).
local RARITY_ART = {
	COMMON    = { main = "rbxassetid://130347668052971", glow = "rbxassetid://70584490336904" },
	RARE      = { main = "rbxassetid://126337263247652", glow = "rbxassetid://74923560545219" },
	EPIC      = { main = "rbxassetid://117690063368162", glow = "rbxassetid://109159305690905" },
	LEGENDARY = { main = "rbxassetid://80175273517313",  glow = "rbxassetid://81313405723548" },
	MYTHICAL  = { main = "rbxassetid://87552905575591",  glow = "rbxassetid://70652964763580" },
	CELESTIAL = { main = "rbxassetid://80175273517313",  glow = "rbxassetid://70652964763580", rainbow = true },
}

-- Seamless rainbow: TWO full cycles, starting AND ending on the same colour.
-- Scrolling Offset by exactly 0.5 loops invisibly, and every visible slice still
-- shows the full spectrum (never settles on one colour).
-- Animated rainbow: rebuild the ColorSequence each frame with a rotating hue so it
-- ALWAYS shows a full spectrum and never floods an edge (Offset scrolling did that).
local function rainbowSeq(phase)
	local kp = {}
	local N = 8
	for i = 0, N do
		local t = i / N
		local hue = (t + phase) % 1
		kp[#kp+1] = ColorSequenceKeypoint.new(t, Color3.fromHSV(hue, 0.8, 1))
	end
	return ColorSequence.new(kp)
end
local RAINBOW_SEQ = rainbowSeq(0)
-- ── Vide spring helper (shared by the reel AND the rarity sidebar) ──
local springBank = {}
local function springValue(initial, period, damping, apply)
	local src = Vide.source(initial)
	local ref = { apply = apply }
	Vide.root(function()
		ref.sp = Vide.spring(function() return src() end, period, damping)
	end)
	table.insert(springBank, ref)
	return src
end
RunService.Heartbeat:Connect(function()
	for _, s in ipairs(springBank) do
		if s.sp then s.apply(s.sp()) end
	end
end)

-- ── CS:GO style rolling reel ──
local REEL_W, REEL_H = 700, 150
local ITEM_W, ITEM_H, ITEM_GAP = 140, 118, 10
local REEL_ITEMS = 46
local REEL_WIN_INDEX = 39
local rainbowGrads = {}

local reelFrame = mk("Frame", {
	Name = "RollReel", AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0.5,0,0.5,0),
	Size = UDim2.new(1, 0, 0, REEL_H), BackgroundColor3 = C.Deep3,
	BackgroundTransparency = 0.12, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 6, Parent = canvas,
})
corner(reelFrame, 14)
grad(reelFrame, {Color3.fromRGB(58,38,110), C.Deep3}, 90)
local reelStroke = stroke(reelFrame, 3, Color3.fromRGB(70, 62, 100))

local strip = mk("Frame", {
	Name = "Strip", AnchorPoint = Vector2.new(0,0.5), Position = UDim2.new(0,0,0.5,0),
	Size = UDim2.fromOffset(10, ITEM_H), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 7, Parent = reelFrame,
})

local marker = mk("Frame", {
	Name = "Marker", AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.new(0.5,0,0.5,0),
	Size = UDim2.fromOffset(5, ITEM_H + 12), BackgroundColor3 = Color3.fromRGB(255,255,255),
	BorderSizePixel = 0, ZIndex = 14, Parent = reelFrame,
})
corner(marker, 2)
mk("UIStroke", {Thickness = 2, Color = C.Deep3, Parent = marker})

-- reel juice: a spring-pulsing gold marker (no bob)
local markerPulse = springValue(0, 0.42, 0.62, function(v)
	marker.Size = UDim2.new(0, 5, 0, ITEM_H + 12 + v)
end)

local REEL_TILE = Color3.fromRGB(28, 28, 33)
local BAND_H = 24
local function makeReelItem(kit, order)
	local rc = RARITY_C[kit.rarity] or RARITY_C.COMMON
	local art = RARITY_ART[kit.rarity]
	local item = mk("Frame", {
		Name = "Item", Size = UDim2.fromOffset(ITEM_W, ITEM_H),
		Position = UDim2.fromOffset(order * (ITEM_W + ITEM_GAP), 0),
		BackgroundColor3 = REEL_TILE, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 8, Parent = strip,
	})
	corner(item, 10)
	mk("ImageLabel", {Name = "Studs", Size = UDim2.fromScale(1,1), BackgroundTransparency = 1,
		Image = "rbxasset://textures/studs.dds", ImageColor3 = Color3.fromRGB(255,255,255),
		ImageTransparency = 0.9, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(18,18), ZIndex = 9, Parent = item})
	-- definite rarity band at the BOTTOM (same pack art as the sidebar).
	-- Full-height rounded frame so the band's bottom corners round with the tile;
	-- a rounded dark cover hides the band's top (only a band shows at the bottom).
	local band
	if art and art.rainbow then
		band = mk("Frame", {Name = "RarityBand", Size = UDim2.new(1,0,0,BAND_H), Position = UDim2.new(0,0,1,-BAND_H), BackgroundColor3 = Color3.new(1,1,1), BorderSizePixel = 0, ZIndex = 10, Parent = item})
		local rg = mk("UIGradient", {Color = RAINBOW_SEQ, Rotation = 0, Parent = band})
		table.insert(rainbowGrads, rg)
	elseif art then
		band = mk("ImageLabel", {Name = "RarityBand", Size = UDim2.new(1,0,0,BAND_H), Position = UDim2.new(0,0,1,-BAND_H), BackgroundTransparency = 1, Image = art.main, ScaleType = Enum.ScaleType.Stretch, ZIndex = 10, Parent = item})
	else
		band = mk("Frame", {Name = "RarityBand", Size = UDim2.new(1,0,0,BAND_H), Position = UDim2.new(0,0,1,-BAND_H), BackgroundColor3 = rc, BorderSizePixel = 0, ZIndex = 10, Parent = item})
	end
	-- No UICorner on the band. The tile's own UICorner + ClipsDescendants rounds the
	-- band's bottom corners to match the tile exactly. Giving the band its own corner
	-- rounds all four corners and leaves gaps - that is what kept breaking.
	-- kit name centered in the upper (dark) area
	label(item, {Text = string.upper(kit.name), Size = 15, Scaled = true, Max = 17, Min = 10,
		Dim = UDim2.new(1,-10,0,ITEM_H), Pos = UDim2.new(0.5,0,0.5,0), Anchor = Vector2.new(0.5,0.5),
		Z = 12, Color = C.White, Stroke = 3, StrokeColor = Color3.fromRGB(0,0,0)})
	stroke(item, 2.5, C.Deep3)
	do
		-- round the band bottom corners, then a dark strip hides the rounded TOP corners
		local R = 10
		band.Size = UDim2.new(1, 0, 0, BAND_H + R)
		band.Position = UDim2.new(0, 0, 1, -(BAND_H + R))
		corner(band, R)
		mk("Frame", {Name = "BandTopCover", Size = UDim2.new(1, 0, 0, R), Position = UDim2.new(0, 0, 1, -(BAND_H + R)), BackgroundColor3 = REEL_TILE, BorderSizePixel = 0, ZIndex = 11, Parent = item})
	end
end

local stripTween
local stripReady = false
local function fillStrip(winningKit, winIndex)
	for _, c in ipairs(strip:GetChildren()) do c:Destroy() end
	-- build a sequence where NO two adjacent blessings are the same (winner included)
	local seq = {}
	local last = nil
	for i = 1, REEL_ITEMS do
		local kit
		if i == winIndex and winningKit then
			kit = winningKit
		else
			local avoid = last
			if i == winIndex - 1 and winningKit then avoid = winningKit.name end
			local tries = 0
			repeat
				kit = kits[math.random(1, #kits)]
				tries = tries + 1
			until kit.name ~= avoid or tries > 60
		end
		seq[i] = kit
		last = kit.name
	end
	for i = 1, REEL_ITEMS do
		makeReelItem(seq[i], i - 1)
	end
	strip.Size = UDim2.fromOffset(REEL_ITEMS * (ITEM_W + ITEM_GAP), ITEM_H)
	stripReady = true
end
local function reelCenterX()
	local w = reelFrame.AbsoluteSize.X / math.max(0.01, canvasScale.Scale) -- canvas units
	if w < 2 then w = 1280 end
	return w / 2
end
local function centerIdle()
	if stripTween then pcall(function() stripTween:Cancel() end) stripTween = nil end
	strip.Position = UDim2.new(0, reelCenterX() - ITEM_W/2 - (REEL_WIN_INDEX - 1) * (ITEM_W + ITEM_GAP), 0.5, 0)
end
fillStrip(nil, 0)
centerIdle()
reelFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if not stripTween then centerIdle() end
end)

local function spinReel(winningKit, mode)
	if stripTween then pcall(function() stripTween:Cancel() end) end
	fillStrip(winningKit, REEL_WIN_INDEX)
	local startX = reelCenterX() * 0.6
	local targetX = reelCenterX() - ITEM_W/2 - (REEL_WIN_INDEX - 1) * (ITEM_W + ITEM_GAP)
	strip.Position = UDim2.new(0, startX, 0.5, 0)
	local dur = (mode == "normal") and 3.5 or 1.5
	local tn = TS:Create(strip, TweenInfo.new(dur, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = UDim2.new(0, targetX, 0.5, 0)})
	stripTween = tn
	tn:Play()
	tn.Completed:Wait()
	stripTween = nil
	-- landing juice: kick the gold marker, then let it settle
	markerPulse(18)
	task.delay(0.22, function() markerPulse(0) end)
end

local function blessSkin(rarity)
	-- keep the reel border neutral (do NOT tint it to the rarity - it looked like an
	-- ugly green underglow)
end
local rarityFlash = mk("Frame", { Name = "RarityFlash", Size = UDim2.fromScale(1,1), BackgroundColor3 = Color3.new(1,1,1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 60, Parent = canvas })
blessSkin("COMMON")

-- living background: rotating god-rays
task.spawn(function()
	while backdrop.Parent do
		raysA.Rotation = raysA.Rotation + 0.22
		raysB.Rotation = raysB.Rotation - 0.16
		task.wait(0.03)
	end
end)

-- floating sparkles drifting up the screen
for _ = 1, 16 do
	local s = mk("Frame", {Name = "Sparkle", Size = UDim2.fromOffset(5,5), BackgroundColor3 = Color3.fromRGB(255,240,190), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5,0.5), ZIndex = 4, Parent = gui})
	corner(s, 3)
	task.spawn(function()
		while s.Parent do
			if not gui.Enabled then
				s.BackgroundTransparency = 1
				task.wait(0.4)
			else
				local sx = math.random(4, 96)
				s.Position = UDim2.fromScale(sx/100, 1.08)
				s.BackgroundColor3 = (math.random() < 0.5) and Color3.fromRGB(255,240,190) or Color3.fromRGB(205,185,255)
				s.BackgroundTransparency = 0.15
				local dur = math.random(45, 95) / 10
				local t1 = TS:Create(s, TweenInfo.new(dur, Enum.EasingStyle.Linear), {Position = UDim2.fromScale((sx + math.random(-10,10))/100, -0.08)})
				local t2 = TS:Create(s, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {BackgroundTransparency = 1})
				t1:Play(); t2:Play()
				t1.Completed:Wait()
				task.wait(math.random(0, 25)/10)
			end
		end
	end)
end
-- Hand this button to the pack's Framewisp engine: at runtime the pack lives in
-- PlayerGui, so point its FW_ExtraRoot ObjectValue at THIS live RollUI.
local pg = player:FindFirstChild("PlayerGui")
local packGui = pg and pg:FindFirstChild("ANIMATED GUI BY TERRAINXD")
if packGui then
	local ev = packGui:FindFirstChild("FW_ExtraRoot")
	if not ev then
		ev = Instance.new("ObjectValue")
		ev.Name = "FW_ExtraRoot"
		ev.Parent = packGui
	end
	ev.Value = gui
end

local titleBig = label(canvas, {Text = "READY", Size = 46, Pos = UDim2.new(0.5,0,0.635,0), Anchor = Vector2.new(0.5,0.5), Dim = UDim2.new(0.55,0,0,60), Z = 8, Stroke = 4, StrokeColor = C.Deep3})
titleBig.Visible = false
local rarityLabel = label(canvas, {Text = "COMMON", Size = 22, Color = RARITY_C.COMMON, Pos = UDim2.new(0.5,0,0.675,0), Anchor = Vector2.new(0.5,0), Dim = UDim2.fromOffset(300,30), Z = 8, Stroke = 3, StrokeColor = C.Deep3})
rarityLabel.Visible = false
local descLabel = label(canvas, {Text = kits[1].desc, Size = 15, Color = Color3.fromRGB(228,224,242), Font = Enum.Font.FredokaOne, Pos = UDim2.new(0.5,0,0.705,0), Anchor = Vector2.new(0.5,0), Dim = UDim2.fromOffset(520,40), Wrap = true, Y = Enum.TextYAlignment.Top, Z = 8, Stroke = 2.5, StrokeColor = C.Deep3})
descLabel.Visible = false
local rollsLeft = label(canvas, {Text = "Rolls Left: 10", Size = 19, Color = C.Cream, Pos = UDim2.new(0.5,0,0.695,0), Anchor = Vector2.new(0.5,0), Dim = UDim2.fromOffset(300,26), Z = 6, Stroke = 2.5, StrokeColor = Color3.fromRGB(0,0,0)})
local pityLabel = label(canvas, {Text = "Pity  ·  Epic 0/15  ·  Mythic 0/80", Size = 14, Color = Color3.fromRGB(214,206,238), Pos = UDim2.new(0.5,0,0.727,0), Anchor = Vector2.new(0.5,0), Dim = UDim2.fromOffset(460,20), Z = 6, Stroke = 2, StrokeColor = Color3.fromRGB(0,0,0)})

local ROLL_BUTTON_IMAGE = "rbxassetid://122712440547990"
local function makeTabRoll(parent)
	local b = mk("ImageButton", {
		Name = "RollButton", BackgroundTransparency = 1, AutoButtonColor = false,
		Image = ROLL_BUTTON_IMAGE, ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromOffset(280, 96), Position = UDim2.new(0.5,0,0.775,0),
		ZIndex = 10, Parent = parent,
	})

	return b
end

local spin = makeTabRoll(canvas)
spin.AnchorPoint = Vector2.new(0.5,0)
local fastRoll = makeButton(canvas, "FAST ROLL", C.Purple, C.PurpleHi, UDim2.fromOffset(134,34), UDim2.new(0.5,-4,0.875,4), 15)
fastRoll.AnchorPoint = Vector2.new(1,0)
local autoRoll = makeButton(canvas, "AUTO ROLL", C.Purple, C.PurpleHi, UDim2.fromOffset(134,34), UDim2.new(0.5,4,0.875,4), 15)
local freeRoll = makeButton(canvas, "FREE ROLL", C.Sky, C.SkyHi, UDim2.fromOffset(280,38), UDim2.new(0.5,0,0.925,0), 17)
freeRoll.AnchorPoint = Vector2.new(0.5,0)
animateHover(spin, 1, 1.04)
animateHover(fastRoll, 1, 1.06)
animateHover(autoRoll, 1, 1.06)
animateHover(freeRoll, 1, 1.04)

-- Lock badge on the gated buttons: shows 🔒 + "PASS" until the player owns FastRoll.
local function addLock(btn)
	local lock = mk("TextLabel", {
		Name = "LockIcon", AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.85,0.5),
		Size = UDim2.fromOffset(22,22), BackgroundTransparency = 1, Text = "🔒", TextSize = 14,
		Font = Enum.Font.FredokaOne, TextColor3 = Color3.new(1,1,1), ZIndex = 12, Visible = false, Parent = btn,
	})
	return lock
end
local fastLock = addLock(fastRoll)
local autoLock = addLock(autoRoll)
-- Tab, Oct 2026: FAST and AUTO are separate passes now (FastRollPass / AutoRoll); the legacy FastRoll pass unlocks both.
local function ownsFast() return player:GetAttribute("Pass_FastRoll") == true or player:GetAttribute("Pass_FastRollPass") == true end
local function ownsAuto() return player:GetAttribute("Pass_FastRoll") == true or player:GetAttribute("Pass_AutoRoll") == true end
local function refreshRollLocks()
	fastLock.Visible = not ownsFast()
	autoLock.Visible = not ownsAuto()
end
refreshRollLocks()
for _, a in ipairs({"Pass_FastRoll", "Pass_FastRollPass", "Pass_AutoRoll"}) do
	player:GetAttributeChangedSignal(a):Connect(refreshRollLocks)
end

local buyFrame = mk("Frame", {
	Name = "BuyRolls", AnchorPoint = Vector2.new(1,1), Position = UDim2.new(1,-20,1,-20),
	Size = UDim2.fromOffset(220,90), BackgroundColor3 = C.Deep2, BorderSizePixel = 0, ZIndex = 6, Parent = canvas,
})
corner(buyFrame, 14)
stroke(buyFrame, 3, C.Navy)
grad(buyFrame, {Color3.fromRGB(56,38,108), C.Deep2}, 90)
label(buyFrame, {Text = "1,000", Size = 22, Pos = UDim2.fromOffset(44,22), Anchor = Vector2.new(0,0.5), Dim = UDim2.new(1,-54,0,28), X = Enum.TextXAlignment.Left, Z = 7, Color = C.White, Stroke = 2.5})
local cashIcon = mk("ImageLabel", {Name = "CashIcon", AnchorPoint = Vector2.new(0,0.5), Position = UDim2.new(0,10,0,22), Size = UDim2.fromOffset(28,28), BackgroundTransparency = 1, Image = "rbxassetid://106254793390209", ZIndex = 7, Parent = buyFrame})
local buyBtn = makeButton(buyFrame, "BUY ROLLS", C.Green, C.GreenHi, UDim2.new(0.9,0,0,34), UDim2.new(0.5,0,1,-44), 16)
buyBtn.AnchorPoint = Vector2.new(0.5,0)

local back = makeButton(canvas, "BACK", C.Red, C.RedHi, UDim2.fromOffset(100,36), UDim2.new(0,20,1,-56), 16)
back.MouseButton1Click:Connect(function() gui.Enabled = false end)
animateHover(back, 1, 1.08)

-- BACK + BUY ROLLS: white text with a black outline
for _, b in ipairs({ buyBtn, back }) do
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	b.TextStrokeTransparency = 0
	local st = b:FindFirstChildOfClass("UIStroke")
	if st then st.Color = Color3.fromRGB(0, 0, 0) end
end

local sidebar = mk("ScrollingFrame", {
	Name = "RaritySidebar", AnchorPoint = Vector2.new(1,0), Position = UDim2.new(1,-14,0,18),
	Size = UDim2.new(0,470,0,207), BackgroundColor3 = Color3.fromRGB(24,15,46), BackgroundTransparency = 0, BorderSizePixel = 0,
	ScrollBarThickness = 5, ScrollBarImageColor3 = C.Gray, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 20, Parent = canvas,
})
corner(sidebar, 16)
stroke(sidebar, 3, C.Deep3)
mk("UIPadding", {PaddingTop = UDim.new(0,6), PaddingBottom = UDim.new(0,6), PaddingLeft = UDim.new(0,8), PaddingRight = UDim.new(0,16), Parent = sidebar})
mk("UIListLayout", {Padding = UDim.new(0,3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sidebar})

local openDropdown = nil

-- one shared spring drives the sidebar's own height
local sideH = springValue(207, 0.42, 0.74, function(v)
	sidebar.Size = UDim2.new(0, 470, 0, v)
end)

local dropSprings = {}
for i, rar in ipairs(rarityOrder) do
	local pct = 0
	local kitsInRarity = {}
	for _, k in ipairs(kits) do
		if k.rarity == rar then
			pct = pct + (k.weight / totalWeight) * 100
			table.insert(kitsInRarity, k)
		end
	end
	local dropContainer = mk("Frame", {Name = "Drop_" .. rar, Size = UDim2.new(1,0,0,30), BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = i, ZIndex = 6, ClipsDescendants = true, Parent = sidebar})
	local header = mk("TextButton", {Name = "Header", Size = UDim2.new(1,0,0,30), Position = UDim2.new(0,0,0,0), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "", ClipsDescendants = true, ZIndex = 7, Parent = dropContainer})
	corner(header, 10)
	local hArt = RARITY_ART[rar] or RARITY_ART.COMMON
	local fill
	if hArt.rainbow then
		fill = mk("Frame", {Name = "Fill", Size = UDim2.fromScale(1,1), BackgroundColor3 = Color3.new(1,1,1), BorderSizePixel = 0, ZIndex = 7, Parent = header})
		-- seamless full-rainbow (starts AND ends red so the scroll loops invisibly)
		local g = mk("UIGradient", {Color = RAINBOW_SEQ, Rotation = 0, Parent = fill})
		table.insert(rainbowGrads, g)
	else
		fill = mk("ImageLabel", {Name = "Fill", Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Image = hArt.main, ScaleType = Enum.ScaleType.Stretch, ZIndex = 7, Parent = header})
	end
	corner(fill, 10)
	local studs = mk("ImageLabel", {Name = "Studs", Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Image = "rbxasset://textures/studs.dds", ImageColor3 = Color3.fromRGB(255,255,255), ImageTransparency = 0.82, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(20,20), ZIndex = 8, Parent = header})
	corner(studs, 10)
	label(header, {Text = rar .. "  " .. string.format("%.1f", pct) .. "%", Size = 14, Pos = UDim2.fromOffset(14,0), Dim = UDim2.new(1,-42,1,0), X = Enum.TextXAlignment.Left, Z = 9, Color = C.White, Stroke = 2.5, StrokeColor = C.Deep3})
	local arrow = label(header, {Text = "▼", Size = 13, Pos = UDim2.new(1,-40,0.5,0), Anchor = Vector2.new(0.5,0.5), Dim = UDim2.fromOffset(22,22), Z = 9, Color = C.White, Stroke = 2, StrokeColor = C.Deep3})
	arrow.Name = "Arrow"
	arrow.TextYAlignment = Enum.TextYAlignment.Center
	local hScale = mk("UIScale", {Name = "FW_HoverScale", Scale = 1, Parent = header})
	header.MouseEnter:Connect(function() TS:Create(hScale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1.08}):Play() end)
	header.MouseLeave:Connect(function() TS:Create(hScale, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {Scale = 1}):Play() end)

	for j, kit in ipairs(kitsInRarity) do
		local rc = RARITY_C[rar] or RARITY_C.COMMON
		local rowColor = hArt.rainbow and Color3.new(1,1,1) or rc:Lerp(C.Deep3, 0.5)
		local row = mk("Frame", {Name = "Kit_" .. kit.name, Size = UDim2.new(1,-10,0,24), Position = UDim2.new(0,10,0,32 + (j-1)*26), BackgroundColor3 = rowColor, BorderSizePixel = 0, ZIndex = 7, Parent = dropContainer})
		corner(row, 8)
		if hArt.rainbow then
			local rg = mk("UIGradient", {Color = RAINBOW_SEQ, Rotation = 0, Parent = row})
			table.insert(rainbowGrads, rg)
		end
		local accentColor = hArt.rainbow and Color3.fromRGB(255,255,255) or rc
		local accent = mk("Frame", {Name = "Accent", AnchorPoint = Vector2.new(0,0.5), Position = UDim2.new(0,6,0.5,0), Size = UDim2.fromOffset(6,20), BackgroundColor3 = accentColor, BorderSizePixel = 0, ZIndex = 8, Parent = row})
		corner(accent, 3)
		label(row, {Text = kit.name, Size = 13, Font = Enum.Font.FredokaOne, Pos = UDim2.fromOffset(18,0), Dim = UDim2.new(1,-24,1,0), X = Enum.TextXAlignment.Left, Z = 8, Color = C.White, Stroke = 2, StrokeColor = C.Deep3})
	end

	local baseH = 30
	local expandedH = 32 + #kitsInRarity * 26 + 2
	local dropH = springValue(baseH, 0.36, 0.68, function(v)
		dropContainer.Size = UDim2.new(1, 0, 0, v)
	end)
	local arrowRot = springValue(0, 0.34, 0.6, function(v)
		arrow.Rotation = v
	end)
	dropSprings[dropContainer] = { h = dropH, rot = arrowRot, base = baseH, exp = expandedH }

	local function setExpanded(state)
		-- spring this dropdown open/closed and spin its chevron
		dropH(state and expandedH or baseH)
		arrowRot(state and 180 or 0)
		if state then
			-- close whichever dropdown was previously open
			if openDropdown and openDropdown ~= dropContainer then
				local prev = dropSprings[openDropdown]
				if prev then
					prev.h(prev.base)
					prev.rot(0)
				end
			end
			openDropdown = dropContainer
		elseif openDropdown == dropContainer then
			openDropdown = nil
		end
		-- spring the sidebar to fit exactly ONE open dropdown (or none)
		local extra = 0
		if openDropdown then
			local cnt = 0
			for _, ch in ipairs(openDropdown:GetChildren()) do
				if ch.Name:sub(1,4) == "Kit_" then cnt = cnt + 1 end
			end
			extra = cnt * 26 + 4
		end
		sideH(207 + extra)
	end
	-- open/close state is derived from the SHARED openDropdown, so it never desyncs
	header.MouseButton1Click:Connect(function()
		setExpanded(openDropdown ~= dropContainer)
	end)
end

-- animate the rainbow hue every frame (full spectrum, no edge flood)
local rainbowPhase = 0
task.spawn(function()
	while gui.Parent do
		rainbowPhase = (rainbowPhase + 0.006) % 1
		local seq = rainbowSeq(rainbowPhase)
		for _, g in ipairs(rainbowGrads) do
			if g.Parent then g.Color = seq end
		end
		task.wait(0.04)
	end
end)

local function rollOnce()
	local r = math.random() * totalWeight
	local acc = 0
	for _, k in ipairs(kits) do
		acc = acc + k.weight
		if r <= acc then return k end
	end
	return kits[1]
end
local function applyKit(kit)
	local rc = RARITY_C[kit.rarity] or RARITY_C.COMMON
	titleBig.Text = string.upper(kit.name)
	titleBig.TextColor3 = rc
	rarityLabel.Text = kit.rarity
	rarityLabel.TextColor3 = rc
	descLabel.Text = kit.desc
	blessSkin(kit.rarity)
end
local function updateRollsDisplay()
	rollsLeft.Text = "Rolls Left: " .. (player:GetAttribute("Rolls") or 0)
end
local function updatePityDisplay()
	local epic = player:GetAttribute("EpicPityCounter") or 0
	local myth = player:GetAttribute("MythicPityCounter") or 0
	pityLabel.Text = string.format("Pity  ·  Epic %d/15  ·  Mythic %d/80", epic, myth)
end
local function updateFreeRollLabel()
	freeRoll.Text = (player:GetAttribute("DailyRollClaimedDate") == os.date("%Y-%m-%d")) and "FREE ROLL CLAIMED" or "FREE ROLL"
end

local busy = false
local autoRolling = false
local function performRoll(mode)
	if busy then return end
	busy = true
	fastRoll.Text = "ROLLING..."
	local remote = RS:FindFirstChild("PerformRoll")
	if not remote then
		busy = false
		fastRoll.Text = "FAST ROLL"
		return
	end
	sfx("Roll", 0.5)
	local result = nil
	local ok = pcall(function() result = remote:InvokeServer() end)
	if not ok or not result then
		busy = false
		fastRoll.Text = "FAST ROLL"
		updateRollsDisplay()
		return
	end
	local picked
	for _, k in ipairs(kits) do
		if k.name == result.name then
			picked = {name = k.name, rarity = result.rarity or k.rarity, desc = k.desc, weight = k.weight}
			break
		end
	end
	if not picked then picked = {name = result.name, rarity = result.rarity or "COMMON", desc = "", weight = 1} end
	updateRollsDisplay()
	spinReel(picked, mode)
	task.wait(0.35)
	applyKit(picked)
	do
		local rankOf = {COMMON=1, RARE=2, EPIC=3, LEGENDARY=4, MYTHICAL=5, CELESTIAL=6}
		local rk = rankOf[picked.rarity] or 1
		if rk >= 3 then
			rarityFlash.BackgroundColor3 = RARITY_C[picked.rarity] or RARITY_C.COMMON
			rarityFlash.BackgroundTransparency = 0.6
			TS:Create(rarityFlash, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1}):Play()
		end
		-- reveal sound scales with rarity: RARE+ gets the bright chime, otherwise a soft ding
		if rk >= 4 then sfx("Rare", 0.6) elseif rk >= 2 then sfx("Success", 0.5) else sfx("Claim", 0.4) end
	end
	titleBig.TextTransparency = 0
	local orig = titleBig.TextSize
	TS:Create(titleBig, TweenInfo.new(0.16), {TextSize = orig + 10}):Play()
	task.wait(0.16)
	TS:Create(titleBig, TweenInfo.new(0.2), {TextSize = orig}):Play()
	task.wait(0.2)
	local rank = {COMMON=1, RARE=2, EPIC=3, LEGENDARY=4, MYTHICAL=5, CELESTIAL=6}
	if mode == "auto" and (rank[picked.rarity] or 0) >= 3 then
		autoRolling = false
		autoRoll.Text = "AUTO ROLL"
	end
	fastRoll.Text = "FAST ROLL"
	busy = false
	if mode == "auto" and autoRolling then
		task.wait(0.3)
		performRoll("auto")
	end
end

-- Fast Roll + Auto Roll are unlocked by the FastRoll game pass.
local MarketplaceService = game:GetService("MarketplaceService")
local function hasFastRoll() return ownsFast() end
local function hasAutoRoll() return ownsAuto() end
local function promptPass(key)
	local ok, products = pcall(function() return require(RS:WaitForChild("ShopProducts")) end)
	local gid = 0
	if ok and products and products.GamePasses and products.GamePasses[key] then
		gid = products.GamePasses[key].gamepassId or 0
	end
	if gid > 0 then
		MarketplaceService:PromptGamePassPurchase(player, gid)
	end
end
local function promptFastRoll() promptPass("FastRollPass") end
local function promptAutoRoll() promptPass("AutoRoll") end

spin.MouseButton1Click:Connect(function() performRoll("normal") end)
fastRoll.MouseButton1Click:Connect(function()
	if not hasFastRoll() then promptFastRoll() return end
	performRoll("fast")
end)
autoRoll.MouseButton1Click:Connect(function()
	if not hasAutoRoll() then promptAutoRoll() return end
	if autoRolling then
		autoRolling = false
		autoRoll.Text = "AUTO ROLL"
	else
		autoRolling = true
		autoRoll.Text = "STOP AUTO"
		performRoll("auto")
	end
end)
freeRoll.MouseButton1Click:Connect(function()
	local ev = RS:FindFirstChild("ClaimDailyRoll")
	if ev then ev:FireServer() end
	task.wait(0.2)
	updateRollsDisplay()
	updateFreeRollLabel()
end)

updateRollsDisplay()
updateFreeRollLabel()
updatePityDisplay()
player:GetAttributeChangedSignal("Rolls"):Connect(updateRollsDisplay)
player:GetAttributeChangedSignal("DailyRollClaimedDate"):Connect(updateFreeRollLabel)
player:GetAttributeChangedSignal("EpicPityCounter"):Connect(updatePityDisplay)
player:GetAttributeChangedSignal("MythicPityCounter"):Connect(updatePityDisplay)

local fadeTarget = Vide.source(1)
local fadeSp
Vide.root(function()
	fadeSp = Vide.spring(function() return fadeTarget() end, 0.4, 0.8)
	fadeTarget(1)
end)
RunService.Heartbeat:Connect(function()
	backdrop.BackgroundTransparency = fadeSp()
	rays.ImageTransparency = 0.93 + (1 - fadeSp()) * 0.07
end)

local function findHelpButton()
	if not pg then return nil end
	for _, c in ipairs(pg:GetChildren()) do
		if c.Name == "ControlSystem" and c:IsA("ScreenGui") then
			return c:FindFirstChild("HelpButton")
		end
	end
	return nil
end
local function setHelpVisible(v)
	local hb = findHelpButton()
	if hb then hb.Visible = v end
end
-- Robustly keep the ControlSystem help "?" hidden while the Roll screen is open.
-- The ControlSystem ScreenGui can be (re)created at any time, so poll while open.
task.spawn(function()
	while gui.Parent do
		if gui.Enabled then
			local hb = findHelpButton()
			if hb and hb.Visible then hb.Visible = false end
		end
		task.wait(0.25)
	end
end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled then
		updateRollsDisplay()
		updateFreeRollLabel()
		updatePityDisplay()
		fadeTarget(0)
		setHelpVisible(false)
	else
		fadeTarget(1)
		setHelpVisible(true)
	end
end)
