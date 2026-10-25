-- CenterPopupV2 (Tab, gui2 lane round 2, Oct 14 2026): FULL redesign of the round's centre popups.
-- Look: 3 / 2 / 1 / GO! are a chunky white badge with a gold (lime for GO!) gradient disc, a huge number and spinning rays.
-- FIGHT!, SUDDEN DEATH!, WATER IS RISING!, ELIMINATED! (and any other word) are a folded ribbon: a gradient card with ink
-- outline and hard drop, darker folded tails at both ends, our icon at each end (burst / skull / water / splash) and the
-- word in big Fredoka. FIGHT! has a red comic burst spinning behind it. Your placing ("#4 OF 12") sits in a white chip under it.
-- Signature: STAMP SLAM - every popup slams in (0.2 -> 1.15 -> 1 with a -6 deg tilt settling), a coloured ring blasts
-- out and the popup does a short 3-hit shake; it leaves by puffing up and vanishing.
-- How it hooks in (look-only): RoundUILocalScript is NOT edited. It still decides WHEN and WHAT (its CenterPopup frame
-- keeps its timing); this script keeps that frame's children invisible and mirrors its word / placing / visibility into
-- its own PlayerGui.CenterPopupGUI (ResetOnSpawn false). A popup carried over RoundUI's respawn rebuild is not re-slammed.
-- No remotes, no DataStore code. Custom icons only (night/ICON-IDS.json + SopUI art), FredokaOne only.
-- ROLLBACK: disable/delete StarterPlayer.StarterPlayerScripts.CenterPopupV2 (RoundUI's own popup shows again on the next build).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local otext, frame, corner, stroke, img, new, ptext = K.otext, K.frame, K.corner, K.stroke, K.img, K.new, K.ptext
local ICON = {
	hud_skull = "rbxassetid://84972506199296",
	hud_water = "rbxassetid://129695365434330",
	hud_splash = "rbxassetid://112071342623441",
	fx_burst = "rbxassetid://122297289894991",
	fx_ring = "rbxassetid://96543115647296",
	fx_star4 = "rbxassetid://99065666106233",
	hud_timer = "rbxassetid://80031726661097",
}
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local old = pg:FindFirstChild("CenterPopupGUI")
if old then old:Destroy() end
local gui = new("ScreenGui", { Name = "CenterPopupGUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 51,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
gui.Parent = pg

local BW, BH = 600, 200
local root = frame(gui, { Name = "Popup", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.38), Size = UDim2.fromOffset(BW, BH),
	ZIndex = 40, Visible = false })
local hudScale = new("UIScale", { Name = "HudScale", Scale = 1 }, root)
local inner = frame(root, { Name = "Inner", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 40 })
local popScale = new("UIScale", { Name = "PopScale", Scale = 1 }, inner)
local function fitHud()
	local s = DP.HudScale or 1
	local cam = workspace.CurrentCamera
	if cam then
		local vp = cam.ViewportSize
		if vp.X > 0 then s = math.min(s, (vp.X - 24) / (BW + 40)) end
	end
	hudScale.Scale = s
end
fitHud()
pcall(function() workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitHud) end)

-- blast ring (signature)
local ring = img(inner, ICON.fx_ring, { Name = "SlamRing", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60),
	ImageTransparency = 1, ZIndex = 40 })
local rays = img(inner, ART.rays_card, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 400),
	ImageTransparency = 0.35, ScaleType = Enum.ScaleType.Stretch, ZIndex = 41, Visible = false })
local burst = img(inner, ICON.fx_burst, { Name = "Burst", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 300),
	ImageColor3 = hex("F2423C"), ZIndex = 41, Visible = false })

-- ===== count badge (3 / 2 / 1 / GO!) =====
local CB = 186
local count = frame(inner, { Name = "CountBadge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CB, CB), ZIndex = 42, Visible = false })
local cDrop = frame(count, { Name = "Drop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.5, ZIndex = 42 })
corner(cDrop, CB / 2)
local cOuter = frame(count, { Name = "Outer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 43 })
corner(cOuter, CB / 2) stroke(cOuter, 5)
local cDisc = frame(cOuter, { Name = "Disc", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(CB - 22, CB - 22), BackgroundColor3 = WHITE, ZIndex = 44 })
corner(cDisc, (CB - 22) / 2) stroke(cDisc, 4)
local cGrad = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("gold"), { 0, 0.55, 1 }) }, cDisc)
K.gloss(cDisc, CB - 22, (CB - 22) / 2, 45)
local _, setCount, cDropT = otext(cDisc, { name = "CountText", text = "3", x = 0, y = -4, w = CB - 22, h = CB - 22, size = 110, sw = 12, sh = 5, z = 47 })
local countL = cDisc:FindFirstChild("CountText")

-- ===== folded ribbon =====
local RW, RH = 520, 96
local ribbon = frame(inner, { Name = "Ribbon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -14), Size = UDim2.fromOffset(RW, RH), ZIndex = 42, Visible = false })
local tails = {}
for _, side in ipairs({ -1, 1 }) do
	local tail = frame(ribbon, { Name = side < 0 and "TailL" or "TailR", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * (RW / 2 + 6), 0.5, 16),
		Size = UDim2.fromOffset(90, RH - 18), Rotation = side * -8, BackgroundColor3 = WHITE, ZIndex = 42 })
	corner(tail, 14) stroke(tail, 4)
	local tg = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("red"), { 0, 0.55, 1 }) }, tail)
	local shadeF = frame(tail, { Name = "FoldShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("000000"), BackgroundTransparency = 0.72, ZIndex = 43 })
	corner(shadeF, 14)
	table.insert(tails, tg)
end
local rDrop = frame(ribbon, { Name = "Drop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.5, ZIndex = 44 })
corner(rDrop, 22)
local rFace = frame(ribbon, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 45, ClipsDescendants = true })
corner(rFace, 22) stroke(rFace, 5)
local rGrad = new("UIGradient", { Rotation = 90, Color = K.seq(K.cols3("red"), { 0, 0.55, 1 }) }, rFace)
K.gloss(rFace, RH, 22, 46)
K.shade(rFace, RH, 22, 46, 6, 0.14)
local shineF = frame(rFace, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 47 })
local shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.40, 0.9), NumberSequenceKeypoint.new(0.50, 0.4),
	NumberSequenceKeypoint.new(0.60, 0.9), NumberSequenceKeypoint.new(1, 1) }) }, shineF)
local icons = {}
for _, side in ipairs({ -1, 1 }) do
	local w = K.shadowedImg(ribbon, ICON.hud_skull, (side < 0) and -38 or (RW - 62), math.floor((RH - 100) / 2), 100, 100, 50, 4, 0.55, side < 0 and "IconL" or "IconR")
	w.Rotation = side * 10
	table.insert(icons, w)
end
local _, setWord = otext(rFace, { name = "WordText", text = "", x = 60, y = -2, w = RW - 120, h = RH, size = 58, sw = 12, sh = 5, z = 50 })
local wordL = rFace:FindFirstChild("WordText")
local wordDrop = rFace:FindFirstChild("WordTextDrop")
-- placing chip
local chip = frame(inner, { Name = "SubChip", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, RH / 2 + 2), Size = UDim2.fromOffset(240, 46),
	BackgroundColor3 = WHITE, ZIndex = 52, Visible = false })
corner(chip, 14) stroke(chip, 4)
local chipDrop = frame(inner, { Name = "SubChipDrop", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, RH / 2 + 5), Size = UDim2.fromOffset(240, 46),
	BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.6, ZIndex = 51, Visible = false })
corner(chipDrop, 14)
chip:GetPropertyChangedSignal("Visible"):Connect(function() chipDrop.Visible = chip.Visible end)
chip:GetPropertyChangedSignal("Size"):Connect(function() chipDrop.Size = chip.Size end)
local chipT = ptext(chip, { name = "SubText", text = "", x = 0, y = 0, w = 240, h = 46, size = 28, color = NAVY, z = 53 })

-- ===== kinds =====
local KINDS = {
	["FIGHT!"] = { pal = "red", icon = ICON.fx_burst, burst = true, ring = "F2423C" },
	["SUDDEN DEATH!"] = { pal = "red", icon = ICON.hud_skull, ring = "C8172E" },
	["WATER IS RISING!"] = { pal = "blue", icon = ICON.hud_water, ring = "4FAAF8" },
	["ELIMINATED!"] = { pal = "red", icon = ICON.hud_splash, ring = "F2423C" },
}
local function kindOf(word)
	if word == "3" or word == "2" or word == "1" then return "count", { pal = "gold", ring = "FFD43B" } end
	if word == "GO!" then return "count", { pal = "lime", ring = "8EE83A" } end
	return "ribbon", KINDS[word] or { pal = "gold", icon = ICON.hud_timer, ring = "FFAE1F" }
end

-- ===== show / hide =====
local seq, shownWord, loopConn = 0, nil, nil
local function stopLoop() if loopConn then loopConn:Disconnect() loopConn = nil end end
local function startLoop(withShake)
	stopLoop()
	if K.reduced() then return end
	local t0 = os.clock()
	loopConn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if rays.Visible then rays.Rotation = (t * 40) % 360 end
		if burst.Visible then burst.Rotation = (t * 25) % 360 end
		shineG.Offset = Vector2.new(-1.4 + ((t * 1.6) % 3.2), 0)
		if withShake and t < 0.3 then
			local a = (1 - t / 0.3) * 7
			inner.Position = UDim2.new(0.5, math.sin(t * 70) * a, 0.5, math.cos(t * 55) * a * 0.4)
		else
			inner.Position = UDim2.fromScale(0.5, 0.5)
		end
		for i, w in ipairs(icons) do w.Rotation = (i == 1 and -10 or 10) + math.sin(t * 4 + i) * 6 end
	end)
end

local function show(word, sub, subCol, carried)
	word = tostring(word or "")
	if word == "" then return end
	if carried and root.Visible and shownWord == word then return end -- a carry-over of what is already up: no re-slam
	seq += 1
	shownWord = word
	local kind, st = kindOf(word)
	count.Visible = kind == "count"
	ribbon.Visible = kind == "ribbon"
	rays.Visible = kind == "count"
	burst.Visible = st.burst == true
	if kind == "count" then
		cGrad.Color = K.seq(K.cols3(st.pal), { 0, 0.55, 1 })
		setCount(word)
		local sz = (#word > 1) and 66 or 110
		countL.TextSize = sz
		if cDropT then cDropT.TextSize = sz end
		chip.Visible = false
	else
		rGrad.Color = K.seq(K.cols3(st.pal), { 0, 0.55, 1 })
		for _, tg in ipairs(tails) do tg.Color = K.seq(K.cols3(st.pal), { 0, 0.55, 1 }) end
		for _, w in ipairs(icons) do for _, ch in ipairs(w:GetChildren()) do if ch:IsA("ImageLabel") then ch.Image = st.icon end end end
		local sz = 58
		local tw = K.textW(word, sz)
		local maxW = RW - 130
		if tw > maxW then sz = math.max(26, math.floor(sz * maxW / tw)) end
		wordL.TextSize = sz
		if wordDrop then wordDrop.TextSize = sz end
		setWord(word)
		local hasSub = type(sub) == "string" and sub ~= ""
		chip.Visible = hasSub
		if hasSub then
			chipT.Text = sub
			local w = math.max(160, K.textW(sub, 28) + 44)
			chip.Size = UDim2.fromOffset(w, 46)
			chipT.Size = UDim2.fromOffset(w, 46)
			local c = subCol
			local bright = typeof(c) == "Color3" and (c.R + c.G + c.B) > 2.6
			chipT.TextColor3 = (typeof(c) == "Color3" and not bright) and c or NAVY
		end
	end
	root.Visible = true
	fitHud()
	if carried or K.reduced() then
		popScale.Scale = 1
		inner.Rotation = 0
		ring.ImageTransparency = 1
		startLoop(false)
		return
	end
	-- STAMP SLAM
	popScale.Scale = 0.2
	inner.Rotation = -6
	tween(popScale, 0.13, { Scale = 1.15 }, Enum.EasingStyle.Back).Completed:Connect(function() tween(popScale, 0.09, { Scale = 1 }) end)
	tween(inner, 0.22, { Rotation = 0 }, Enum.EasingStyle.Back)
	ring.ImageColor3 = hex(st.ring)
	ring.Size = UDim2.fromOffset(60, 60)
	ring.ImageTransparency = 0.05
	task.delay(0.1, function() tween(ring, 0.35, { Size = UDim2.fromOffset(kind == "count" and 360 or 640, kind == "count" and 360 or 640), ImageTransparency = 1 }) end)
	startLoop(true)
end

local function hide()
	local my = seq
	if not root.Visible then return end
	if K.reduced() then root.Visible = false shownWord = nil stopLoop() return end
	tween(popScale, 0.12, { Scale = 1.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.12, function()
		if my ~= seq then return end
		root.Visible = false
		shownWord = nil
		popScale.Scale = 1
		stopLoop()
	end)
end

-- ===== mirror RoundUI's CenterPopup (RoundUI rebuilds PlayerGui.RoundUI on every respawn) =====
local current = nil
local function hookPopup(cp)
	if not (cp:IsA("GuiObject") and cp.Name == "CenterPopup") then return end
	current = cp
	-- RoundUI parents the frame before it builds the word / placing / rays inside it
	local function keepHidden(ch)
		if not ch:IsA("GuiObject") then return end
		ch.Visible = false
		ch:GetPropertyChangedSignal("Visible"):Connect(function() if ch.Visible then ch.Visible = false end end)
	end
	for _, ch in ipairs(cp:GetChildren()) do keepHidden(ch) end
	cp.ChildAdded:Connect(keepHidden)
	local word = cp:FindFirstChild("PopupText") or cp:WaitForChild("PopupText", 3)
	local sub = cp:FindFirstChild("PopupSubText") or cp:WaitForChild("PopupSubText", 1)
	local bornAt = os.clock()
	local function sync(force)
		if current ~= cp then return end
		if cp.Visible and word then
			local carried = (os.clock() - bornAt) < 1.0 and root.Visible and shownWord == word.Text
			if force or shownWord ~= word.Text or not root.Visible then
				show(word.Text, sub and sub.Text or "", sub and sub.TextColor3, carried)
			end
		elseif not cp.Visible then
			hide()
		end
	end
	cp:GetPropertyChangedSignal("Visible"):Connect(function() sync(false) end)
	if word then word:GetPropertyChangedSignal("Text"):Connect(function() if cp.Visible then sync(true) end end) end
	if sub then sub:GetPropertyChangedSignal("Text"):Connect(function() if cp.Visible and root.Visible and shownWord == (word and word.Text) then
		local s = sub.Text
		chip.Visible = s ~= "" and ribbon.Visible
		if s ~= "" then chipT.Text = s end
	end end) end
	cp.AncestryChanged:Connect(function()
		if cp.Parent == nil and current == cp then
			-- RoundUI is being rebuilt: give its carry-over 1.5 s to pick the popup up, else let it go
			local my = seq
			task.delay(1.5, function() if my == seq and current == cp then hide() end end)
		end
	end)
	if cp.Visible then sync(false) end -- a fresh build that isn't showing anything must not cut a carried popup short
end
local function watchRoundUI(rg)
	if not (rg:IsA("ScreenGui") and rg.Name == "RoundUI") then return end
	for _, c in ipairs(rg:GetChildren()) do task.spawn(hookPopup, c) end
	rg.ChildAdded:Connect(function(c) task.spawn(hookPopup, c) end)
end
for _, c in ipairs(pg:GetChildren()) do watchRoundUI(c) end
pg.ChildAdded:Connect(watchRoundUI)
