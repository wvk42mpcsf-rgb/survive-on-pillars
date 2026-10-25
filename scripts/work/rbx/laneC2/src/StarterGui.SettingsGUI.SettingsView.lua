-- SettingsView (Tab, Oct 10 2026, SOP Test v20): the Settings panel in the shop's look, on ReplicatedStorage.SopUI.
-- LOOK-ONLY: SettingsGUI.SettingsController still applies every setting (it reacts to the same player attributes); this view
-- only reads and sets those attributes: LowDetailMode, DisableVisualEffects, CameraShake, ReducedMotion, DisableGlobalMessages,
-- AFKMode (toggles), TradeRequest (All / Friends / None), GameVolume and MusicVolume (0..1, mute keeps __preMute_<attr>).
-- The legacy Holder stays in the gui (the controller binds to it) but is hidden while this view runs.
-- ROLLBACK: SettingsGUI.SettingsView.Disabled = true (the Holder then shows as before).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")

local K = require(RS:WaitForChild("SopUI"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local holder = gui:FindFirstChild("Holder")
if holder then holder.Visible = false end
local ART = K.Art
local hex, WHITE, INK, NAVY = K.hex, K.WHITE, K.INK, K.NAVY
local otext, frame, corner, stroke, hit, new, tween = K.otext, K.frame, K.corner, K.stroke, K.hit, K.new, K.tween

-- K.panel destroys nothing here: it only adds Backdrop / Main / TapFX next to the Holder
local ctx = K.panel(gui, { W = 920, H = 640, phoneH = 370, title = "Settings!", icon = ART.ic_settings, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 82, displayOrder = math.max(gui.DisplayOrder, 192) })
local panel = ctx.panel
local PHONE = ctx.DP.IsPhone
local DH = (PHONE and 370 or 640) - 10
local list = new("ScrollingFrame", { Name = "List", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 9, ScrollBarImageColor3 = hex("C9CCD6"), CanvasSize = UDim2.fromOffset(0, 0), ScrollingDirection = Enum.ScrollingDirection.Y,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, ZIndex = 4, Selectable = false }, panel)
ctx.fx.clip = list

local IW = 910
local CW, CH, GAP = 418, 88, 14
local X1, X2 = math.floor((IW - 2 * CW - GAP) / 2), math.floor((IW - 2 * CW - GAP) / 2) + CW + GAP
local y = 96

-- ===== a toggle switch (lime on / dark off), knob slides =====
local function toggleCard(x, name, attr, pal, default)
	local c = ctx.card(list, x, y, CW, CH, pal, { name = attr })
	otext(c.face, { name = "SettingName", text = name, x = 18, y = 0, w = CW - 150, h = CH - 8, size = 26, sw = 8, sh = 3, z = 10,
		alignX = Enum.TextXAlignment.Left })
	local tr = frame(c.face, { Name = "Switch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, -1), Size = UDim2.fromOffset(104, 48),
		BackgroundColor3 = WHITE, ZIndex = 10 })
	corner(tr, 24) stroke(tr, 4)
	local g = K.grad(tr, "grey")
	K.gloss(tr, 48, 24, 10)
	local _, setOnOff = otext(tr, { name = "OnOff", text = "", x = 0, y = -1, w = 104, h = 48, size = 20, sw = 6, sh = 2, z = 11 })
	local knob = frame(tr, { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.25, 0.5), Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = WHITE, ZIndex = 13 })
	corner(knob, 19) stroke(knob, 4)
	local b = hit(c.slot, "Button", 40)
	local function value()
		local v = player:GetAttribute(attr)
		if v == nil then v = default end
		return v == true
	end
	local function paint(anim)
		local on = value()
		g.Color = K.seq(K.cols3(on and "lime" or "dark"), { 0, 0.55, 1 })
		setOnOff(on and "On" or "Off")
		local lbl = tr:FindFirstChild("OnOff") local drop = tr:FindFirstChild("OnOffDrop")
		local lx = on and UDim2.fromOffset(-16, -1) or UDim2.fromOffset(16, -1)
		if lbl then lbl.Position = lx end
		if drop then drop.Position = lx + UDim2.fromOffset(0, 2) end
		local p = UDim2.fromScale(on and 0.75 or 0.25, 0.5)
		if anim and not K.reduced() then tween(knob, 0.18, { Position = p }, Enum.EasingStyle.Back) else knob.Position = p end
	end
	ctx.wire(c, b, function() player:SetAttribute(attr, not value()) end)
	player:GetAttributeChangedSignal(attr):Connect(function() paint(true) end)
	paint(false)
	return c
end

-- ===== the cycle pill (Trade Requests: All -> Friends -> None) =====
local function cycleCard(x, name, attr, options)
	local c = ctx.card(list, x, y, CW, CH, "mint", { name = attr })
	otext(c.face, { name = "SettingName", text = name, x = 18, y = 0, w = CW - 170, h = CH - 8, size = 26, sw = 8, sh = 3, z = 10,
		alignX = Enum.TextXAlignment.Left })
	local pill = ctx.pill(c.face, CW - 8 - 16 - 138, 13, 138, 58, "All", { pal = "sky", size = 24, name = "Value", noCascade = true, z = 12 })
	local function cur() return player:GetAttribute(attr) or options[1] end
	local function paint() pill.set(tostring(cur())) end
	pill.btn.Activated:Connect(function()
		local i = 1
		for k, o in ipairs(options) do if o == cur() then i = k end end
		player:SetAttribute(attr, options[(i % #options) + 1])
	end)
	player:GetAttributeChangedSignal(attr):Connect(paint)
	paint()
	return c
end

-- ===== a volume slider (bar + knob + % + mute pill) =====
local sliders = {}
local function volumeCard(x, name, attr)
	local VH = 118
	local c = ctx.card(list, x, y, CW, VH, "sky", { name = attr })
	otext(c.face, { name = "SettingName", text = name, x = 18, y = 6, w = 220, h = 38, size = 26, sw = 8, sh = 3, z = 10, alignX = Enum.TextXAlignment.Left })
	local _, setPct = otext(c.face, { name = "Percent", text = "100%", x = CW - 8 - 18 - 120, y = 6, w = 120, h = 38, size = 26, sw = 8, sh = 3, z = 10,
		alignX = Enum.TextXAlignment.Right })
	local bar = ctx.bar(c.face, 22, 56, CW - 8 - 36 - 124, 34, { z = 10, name = "VolumeBar" })
	bar.label.Visible = false
	local knob = frame(bar.track, { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = WHITE, ZIndex = 14 })
	corner(knob, 22) stroke(knob, 4)
	local drag = new("TextButton", { Name = "Drag", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Size = UDim2.new(1, 24, 1, 28),
		Position = UDim2.fromOffset(-12, -14), ZIndex = 16 }, bar.track)
	local mute = ctx.pill(c.face, CW - 8 - 18 - 84, 50, 84, 48, "Mute", { pal = "red", size = 19, name = "Mute", noCascade = true, z = 12 })
	local function v()
		local a = player:GetAttribute(attr)
		if a == nil then a = 1 end
		return math.clamp(a, 0, 1)
	end
	local function paint()
		local a = v()
		bar.set(a)
		knob.Position = UDim2.fromScale(a, 0.5)
		setPct(math.floor(a * 100 + 0.5) .. "%")
		mute.set(a <= 0.001 and "Unmute" or "Mute")
		ctx.setPal(mute, a <= 0.001 and "lime" or "red")
	end
	local function setFromX(mx)
		local p, s = bar.track.AbsolutePosition.X, bar.track.AbsoluteSize.X
		if s <= 0 then return end
		player:SetAttribute(attr, math.clamp((mx - p) / s, 0, 1))
	end
	local st = { dragging = false, setFromX = setFromX }
	drag.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			st.dragging = true
			setFromX(input.Position.X)
		end
	end)
	drag.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then st.dragging = false end
	end)
	mute.btn.Activated:Connect(function()
		local cur = player:GetAttribute(attr) or 1
		if cur > 0.001 then
			player:SetAttribute("__preMute_" .. attr, cur)
			player:SetAttribute(attr, 0)
		else
			player:SetAttribute(attr, player:GetAttribute("__preMute_" .. attr) or 1)
		end
	end)
	player:GetAttributeChangedSignal(attr):Connect(paint)
	paint()
	table.insert(sliders, st)
	return c, VH
end
UIS.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		for _, s in ipairs(sliders) do if s.dragging then s.setFromX(input.Position.X) end end
	end
end)
UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		for _, s in ipairs(sliders) do s.dragging = false end
	end
end)

-- ===== layout (the legacy sections, same order and names) =====
ctx.header(list, 0, y - 62, IW, "Graphics!", ART.ic_settings)
y += 8
toggleCard(X1, "Low Detail Mode", "LowDetailMode", "purple", false)
toggleCard(X2, "Disable Visual Effects", "DisableVisualEffects", "purple", false)
y += CH + 12
toggleCard(X1, "Camera Shake", "CameraShake", "purple", true)
toggleCard(X2, "Reduced Motion", "ReducedMotion", "purple", false)
y += CH + 18
ctx.header(list, 0, y, IW, "Audio!", ART.ic_star)
y += 66
local _, VH = volumeCard(X1, "Game Volume", "GameVolume")
volumeCard(X2, "Music Volume", "MusicVolume")
y += VH + 18
ctx.header(list, 0, y, IW, "Misc!", ART.ic_quests)
y += 66
toggleCard(X1, "Disable Global Messages", "DisableGlobalMessages", "mint", false)
cycleCard(X2, "Trade Requests", "TradeRequest", { "All", "Friends", "None" })
y += CH + 12
toggleCard(X1, "AFK Mode", "AFKMode", "mint", false)
y += CH + 22
list.CanvasSize = UDim2.fromOffset(0, y)
-- long names fit their card (Disable Global Messages)
for _, d in ipairs(list:GetDescendants()) do
	if d:IsA("TextLabel") and (d.Name == "SettingName" or d.Name == "SettingNameDrop") then
		local w = K.textW(d.Text, d.TextSize)
		if w > d.Size.X.Offset then d.TextSize = math.floor(d.TextSize * d.Size.X.Offset / w) end
		if #d.Text > 18 then d.TextSize = math.min(d.TextSize, 21) end
	end
end
ctx.opts.onOpen = function()
	if holder then holder.Visible = false end
	list.CanvasPosition = Vector2.zero
end
ctx.ready()
