-- v225 (Tab, Oct 13 2026): REMOVED from StarterPlayerScripts at Nguyen's request ("just fully remove it it's unnecessary").
-- Kept here inert for rollback: move back to StarterPlayer.StarterPlayerScripts and set Disabled=false.
-- FirstTimeHint (Tab, day shift Oct 11 2026, SOP Test v83): a "HOW TO PLAY" card for brand-new players.
-- Shows in the lobby while the next round is getting ready (Intermission / "Starting in ..."), only for players with fewer
-- than 3 rounds played (the saved RoundsPlayed attribute), and goes away the moment the round starts. LOOK-ONLY: no remotes,
-- no data, nothing on the server. Hidden with everything else while a panel is open (PanelHud).
-- ROLLBACK: StarterPlayerScripts.FirstTimeHint.Disabled = true (or delete it).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
if not okDP then DP = nil end
local MAX_ROUNDS = 3

local INK = Color3.fromRGB(17, 17, 21)
local WHITE = Color3.fromRGB(255, 255, 255)
local FONT = Enum.Font.FredokaOne

local gui = Instance.new("ScreenGui")
gui.Name = "FirstTimeHint"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = pg

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function textStroke(o, t)
	new("UIStroke", { Thickness = t, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, o)
end

-- the card: white, thick ink outline, round corners, a blue header pill (the intermission banner's colours)
local holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22),
	Size = UDim2.fromOffset(430, 150), BackgroundTransparency = 1, Visible = false }, gui)
local scale = new("UIScale", { Scale = 1 }, holder)
local shadow = new("Frame", { Name = "Shadow", Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 1, -16), AnchorPoint = Vector2.new(0, 0),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 1 }, holder)
new("UICorner", { CornerRadius = UDim.new(0, 22) }, shadow)
shadow.Position = UDim2.fromOffset(0, 22)
local card = new("Frame", { Name = "Card", Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 1, -16),
	BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, holder)
new("UICorner", { CornerRadius = UDim.new(0, 22) }, card)
new("UIStroke", { Thickness = 5, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, card)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(226, 240, 255)) }, card)

local pill = new("Frame", { Name = "Header", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 16),
	Size = UDim2.fromOffset(210, 38), BackgroundColor3 = Color3.fromRGB(40, 180, 255), BorderSizePixel = 0, ZIndex = 4 }, holder)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
new("UIStroke", { Thickness = 4.5, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, pill)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(110, 215, 255), Color3.fromRGB(30, 145, 245)) }, pill)
local gloss = new("Frame", { Name = "Gloss", Position = UDim2.new(0.08, 0, 0.12, 0), Size = UDim2.new(0.84, 0, 0.32, 0), BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 5 }, pill)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, gloss)
local title = new("TextLabel", { Name = "Title", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, Text = "HOW TO PLAY",
	TextColor3 = WHITE, TextSize = 24, ZIndex = 6 }, pill)
textStroke(title, 3)

local line1 = new("TextLabel", { Name = "Line1", Position = UDim2.new(0, 16, 0, 44), Size = UDim2.new(1, -32, 0, 36), BackgroundTransparency = 1,
	Font = FONT, Text = "Knock everyone off their pillars!", TextColor3 = Color3.fromRGB(25, 30, 45), TextScaled = true, ZIndex = 4 }, holder)
new("UITextSizeConstraint", { MaxTextSize = 30 }, line1)
local line2 = new("TextLabel", { Name = "Line2", Position = UDim2.new(0, 16, 0, 80), Size = UDim2.new(1, -32, 0, 30), BackgroundTransparency = 1,
	Font = FONT, RichText = true, Text = "", TextColor3 = Color3.fromRGB(255, 160, 20), TextScaled = true, ZIndex = 4 }, holder)
new("UITextSizeConstraint", { MaxTextSize = 26 }, line2)
textStroke(line2, 2.5)
local line3 = new("TextLabel", { Name = "Line3", Position = UDim2.new(0, 16, 0, 112), Size = UDim2.new(1, -32, 0, 24), BackgroundTransparency = 1,
	Font = FONT, Text = "", TextColor3 = Color3.fromRGB(90, 100, 125), TextScaled = true, ZIndex = 4 }, holder)
new("UITextSizeConstraint", { MaxTextSize = 20 }, line3)

local function controlsLine()
	if UIS.TouchEnabled then return "Tap the orange ITEM button to use an item"
	elseif UIS.GamepadEnabled and not UIS.KeyboardEnabled then return "Press X to use an item"
	else return "Click (or press X) to use an item" end
end

local function place()
	local hs = DP and DP.HudScale or 1
	scale.Scale = hs * ((DP and DP.IsPhone) and 0.95 or 1)
	local bottom = (DP and DP.Safe and DP.Safe.Bottom) or 0
	holder.Position = UDim2.new(0.5, 0, 1, -(bottom + ((DP and DP.IsPhone) and 10 or 22)))
end
place()
if DP and DP.onChange then pcall(function() DP.onChange(place) end) end

local shown = false
local seq = 0
local bob
local function show()
	if shown then return end
	shown = true
	seq += 1
	place()
	line2.Text = "Last one standing wins! 👑"
	line3.Text = controlsLine()
	holder.Visible = true
	local base = scale.Scale
	scale.Scale = base * 0.6
	TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
	if bob then bob:Cancel() end
	pill.Rotation = -2
	bob = TweenService:Create(pill, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 2 })
	bob:Play()
end
local function hide()
	if not shown then return end
	shown = false
	seq += 1
	local my = seq
	local tw = TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = scale.Scale * 0.6 })
	tw:Play()
	task.delay(0.19, function()
		if my ~= seq then return end
		holder.Visible = false
		if bob then bob:Cancel() bob = nil end
	end)
end

local function eligible()
	local n = player:GetAttribute("RoundsPlayed")
	if type(n) ~= "number" or n >= MAX_ROUNDS then return false end
	if player:GetAttribute("InRound") == true or player:GetAttribute("AFKMode") then return false end
	return true
end

local ev = RS:WaitForChild("RoundUIEvent", 30)
if not ev then return end
local lobbyPhase = false
ev.OnClientEvent:Connect(function(action, text)
	if action == "Intermission" then
		lobbyPhase = true
		if eligible() then show() end
	elseif action == "Countdown" then
		if text == "3" or text == "2" or text == "1" or text == "GO!" or text == "" then lobbyPhase = false hide()
		else lobbyPhase = true if eligible() then show() end end
	elseif action == "RoundBanner" or action == "RoundStart" or action == "Winner" then
		lobbyPhase = false
		hide()
	end
end)
player:GetAttributeChangedSignal("InRound"):Connect(function() if not eligible() then hide() end end)
player:GetAttributeChangedSignal("AFKMode"):Connect(function() if not eligible() then hide() end end)
player:GetAttributeChangedSignal("RoundsPlayed"):Connect(function()
	if not eligible() then hide() elseif lobbyPhase then show() end
end)
