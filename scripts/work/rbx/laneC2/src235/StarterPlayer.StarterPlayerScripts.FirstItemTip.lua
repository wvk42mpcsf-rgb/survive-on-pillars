-- FirstItemTip (Tab, Oct 13 2026, SOP Test v224): a one-time "how to use it" tip the FIRST time a new player gets an item in a round.
-- The HOW TO PLAY card (FirstTimeHint) only shows in the lobby; this one shows inside the round, right when the first item lands
-- (the server's RoundUIEvent "ItemReceived"). Shop GUI look: FredokaOne, gold card, thick ink outline, white ink-stroked text.
-- Once per player: only while the saved RoundsPlayed attribute is 2 or less (a brand-new player's first rounds) AND once per
-- session, so nothing new is saved (no DataStore / DataSaveCore change). LOOK-ONLY: no remotes, nothing on the server.
-- ROLLBACK: StarterPlayerScripts.FirstItemTip.Enabled = false (or delete it).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
if not okDP then DP = nil end
local MAX_ROUNDS = 2
local SHOW_SECONDS = 5

local INK = Color3.fromRGB(21, 19, 31)
local WHITE = Color3.fromRGB(255, 255, 255)
local FONT = Enum.Font.FredokaOne
local function hex(h) return Color3.fromHex(h) end

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function seq(a, b, c) return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.55, b), ColorSequenceKeypoint.new(1, c) }) end
local function inkText(o, t) new("UIStroke", { Thickness = t, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, o) end

local gui = new("ScreenGui", { Name = "FirstItemTip", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = true }, pg)

-- holder (scaled), shadow, gold card, lime "TIP" tag, the line, and a small pointer
local W, H = 330, 64
local holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -230),
	Size = UDim2.fromOffset(W, H + 18), BackgroundTransparency = 1, Visible = false }, gui)
local scale = new("UIScale", { Scale = 1 }, holder)
local shadow = new("Frame", { Name = "Shadow", Position = UDim2.fromOffset(0, 18 + 6), Size = UDim2.fromOffset(W, H),
	BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 1 }, holder)
new("UICorner", { CornerRadius = UDim.new(0, 18) }, shadow)
local card = new("Frame", { Name = "Card", Position = UDim2.fromOffset(0, 18), Size = UDim2.fromOffset(W, H),
	BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, holder)
new("UICorner", { CornerRadius = UDim.new(0, 18) }, card)
new("UIStroke", { Thickness = 4, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, card)
new("UIGradient", { Rotation = 90, Color = seq(hex("FFD43B"), hex("FFAE1F"), hex("FF8A0A")) }, card)
local gloss = new("Frame", { Name = "Gloss", Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 0, 14), BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 3 }, card)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, gloss)
local line = new("TextLabel", { Name = "Line", Position = UDim2.new(0, 14, 0, 6), Size = UDim2.new(1, -28, 1, -12), BackgroundTransparency = 1,
	Font = FONT, Text = "", TextColor3 = WHITE, TextScaled = true, ZIndex = 5 }, card)
new("UITextSizeConstraint", { MaxTextSize = 28 }, line)
inkText(line, 3)

local tag = new("Frame", { Name = "Tag", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(12, 18), Size = UDim2.fromOffset(70, 30),
	Rotation = -6, BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 7 }, holder)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, tag)
new("UIStroke", { Thickness = 3.5, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, tag)
new("UIGradient", { Rotation = 90, Color = seq(hex("D8FF6A"), hex("8EE83A"), hex("4DC22B")) }, tag)
local tagText = new("TextLabel", { Name = "TagText", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, Text = "TIP",
	TextColor3 = WHITE, TextSize = 20, ZIndex = 8 }, tag)
inkText(tagText, 2.5)

-- pointer: a small gold diamond tucked under the card's bottom edge (a speech-bubble tail), only shown when the card sits right
-- above the touch ITEM button. No glyphs: FredokaOne has no arrow characters.
local pointer = new("Frame", { Name = "Pointer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -36, 0, 18 + H),
	Size = UDim2.fromOffset(22, 22), Rotation = 45, BackgroundColor3 = hex("FF8A0A"), BorderSizePixel = 0, ZIndex = 2, Visible = false }, holder)
new("UIStroke", { Thickness = 4, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, pointer)
-- the card is drawn over the diamond's top half (same ZIndex, created earlier = below): move the diamond under the card
pointer.ZIndex = 1

local function tipText()
	if UIS.TouchEnabled then return "Tap USE ITEM to use it!"
	elseif UIS.GamepadEnabled and not UIS.KeyboardEnabled then return "Press X to use it!"
	else return "Click (or press X) to use it!" end
end

local function findItemButton()
	if not UIS.TouchEnabled then return nil end
	local b = pg:FindFirstChild("TouchItemButton", true)
	if b and b:IsA("GuiObject") and b.Visible and b.AbsoluteSize.X > 0 then return b end
	return nil
end

local function place()
	local hs = (DP and DP.HudScale) or 1
	scale.Scale = hs
	local btn = findItemButton()
	if btn then
		-- right edge lined up with the ITEM button, sitting just above its "USE ITEM" label, pointer aimed down at it
		local sg = btn:FindFirstAncestorOfClass("ScreenGui")
		gui.IgnoreGuiInset = sg and sg.IgnoreGuiInset or false
		local p, s = btn.AbsolutePosition, btn.AbsoluteSize
		holder.AnchorPoint = Vector2.new(1, 1)
		holder.Position = UDim2.fromOffset(math.floor(p.X + s.X + 4), math.floor(p.Y - 22 - 30 * hs))
		pointer.Position = UDim2.new(1, -math.floor((s.X / 2 + 4) / hs), 0, 18 + H)
		pointer.Visible = true
	else
		gui.IgnoreGuiInset = true
		local vh = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y or 720
		holder.AnchorPoint = Vector2.new(0.5, 1)
		-- above the item-name card ItemClient shows over the hotbar (it sits up to 168 px from the bottom)
		holder.Position = UDim2.new(0.5, 0, 1, -(math.clamp(math.floor(vh * 0.23), 124, 168) + 70))
		pointer.Visible = false
	end
end

local shown, live, seqN, bob = false, false, 0, nil
local function hide()
	if not live then return end
	live = false
	seqN += 1
	local my = seqN
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = scale.Scale * 0.6 }):Play()
	task.delay(0.19, function()
		if my ~= seqN then return end
		holder.Visible = false
		if bob then bob:Cancel() bob = nil end
	end)
end
local function show()
	if live then return end
	live = true
	seqN += 1
	local my = seqN
	line.Text = tipText()
	place()
	holder.Visible = true
	local base = scale.Scale
	scale.Scale = base * 0.6
	TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
	if bob then bob:Cancel() end
	tag.Rotation = -8
	bob = TweenService:Create(tag, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = -2 })
	bob:Play()
	task.delay(SHOW_SECONDS, function() if my == seqN then hide() end end)
end

local function eligible()
	if shown then return false end
	if player:GetAttribute("InRound") ~= true then return false end
	local n = player:GetAttribute("RoundsPlayed")
	return type(n) == "number" and n <= MAX_ROUNDS
end

local ev = RS:WaitForChild("RoundUIEvent", 30)
if not ev then return end
ev.OnClientEvent:Connect(function(action)
	if action ~= "ItemReceived" or not eligible() then return end
	shown = true -- once per session, whatever happens next
	task.delay(0.6, function() -- let the ITEM button appear first (it shows once the player holds a tool)
		if player:GetAttribute("InRound") == true then pcall(show) end
	end)
end)
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") ~= true then pcall(hide) end
end)
player.CharacterRemoving:Connect(function() pcall(hide) end)
