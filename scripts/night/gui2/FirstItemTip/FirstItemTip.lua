-- FirstItemTip v2 (Tab, gui2 lane round 2, Oct 14 2026): FULL redesign of the first-item "how to use it" tip.
-- Look (GUI-SYSTEM 6.25, sticky note with a pin): a pale-yellow note (#FFF6C8) with an ink outline and hard drop, tilted -2 deg,
-- a red push-pin at the top right, a lime TIP chip, a "NEW ITEM!" heading, the how-to line in Fredoka with our act_use glyph, and
-- an ink arrow (ui_arrow_r) that points at the item button on touch screens (SOPActionHUD's ItemButton; the old
-- TouchItemButton as a fallback). Text no longer says "USE ITEM" (that button is gone).
-- Signature: the note swings gently from its pin like paper in a breeze; the arrow nudges toward the button.
-- Same behaviour as v224: only while RoundsPlayed <= 2, once per session, on RoundUIEvent "ItemReceived" while InRound,
-- shown 0.6 s later for 5 s, hidden when the round ends or the character goes. LOOK-ONLY: no remotes, nothing saved.
-- Custom icons only (night/ICON-IDS.json), FredokaOne only.
-- ROLLBACK: put the previous FirstItemTip back (ServerStorage.SOPvNNN_Removed.FirstItemTip_vNNN) or disable this one.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
if not okDP then DP = nil end
local MAX_ROUNDS = 2
local SHOW_SECONDS = 5
local INK = Color3.fromRGB(21, 19, 31)
local NAVY = Color3.fromRGB(27, 31, 59)
local WHITE = Color3.fromRGB(255, 255, 255)
local FONT = Enum.Font.FredokaOne
local ICON = {
	ui_pin = "rbxassetid://109642256848720",
	ui_arrow_r = "rbxassetid://88441634407329",
	act_use = "rbxassetid://90257004801211",
}
local function hex(h) return Color3.fromHex(h) end
local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function seq(a, b, c) return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.55, b), ColorSequenceKeypoint.new(1, c) }) end
local function inkText(o, t) return new("UIStroke", { Thickness = t, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, o) end
local function reduced() return player:GetAttribute("ReducedMotion") == true end

local old = pg:FindFirstChild("FirstItemTip")
if old and old:IsA("ScreenGui") then old:Destroy() end
local gui = new("ScreenGui", { Name = "FirstItemTip", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = true }, pg)
local W, H = 340, 132
-- holder = the note's bounding box (pin overhang 22 px on top); "Swing" rotates around the pin
local holder = new("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -230),
	Size = UDim2.fromOffset(W, H + 22), BackgroundTransparency = 1, Visible = false }, gui)
local scale = new("UIScale", { Scale = 1 }, holder)
local swing = new("Frame", { Name = "Swing", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(W / 2, 22), Size = UDim2.fromOffset(W, H),
	BackgroundTransparency = 1, Rotation = -2 }, holder)
local drop = new("Frame", { Name = "NoteDrop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"),
	BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 1 }, swing)
new("UICorner", { CornerRadius = UDim.new(0, 14) }, drop)
local note = new("Frame", { Name = "Note", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("FFF6C8"), BorderSizePixel = 0, ZIndex = 2 }, swing)
new("UICorner", { CornerRadius = UDim.new(0, 14) }, note)
new("UIStroke", { Thickness = 3, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, note)
new("UIGradient", { Rotation = 90, Color = seq(hex("FFF9D8"), hex("FFF6C8"), hex("F7E9A6")) }, note)
-- a folded corner (bottom-right)
local fold = new("Frame", { Name = "Fold", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -2, 1, -2), Size = UDim2.fromOffset(26, 26),
	BackgroundColor3 = hex("EBD98A"), BorderSizePixel = 0, ZIndex = 3 }, note)
new("UICorner", { CornerRadius = UDim.new(0, 5) }, fold)
new("UIStroke", { Thickness = 2.5, Color = INK }, fold)
-- ruled lines
for i = 1, 2 do
	new("Frame", { Name = "Rule", Position = UDim2.fromOffset(18, 62 + i * 26), Size = UDim2.new(1, -60, 0, 2), BackgroundColor3 = hex("E2CF7A"),
		BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 3 }, note)
end
-- push-pin (top centre)
local pin = new("ImageLabel", { Name = "Pin", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(W - 58, 2), Size = UDim2.fromOffset(46, 46),
	BackgroundTransparency = 1, Image = ICON.ui_pin, ZIndex = 9 }, swing)
-- TIP chip
local tag = new("Frame", { Name = "Tag", Position = UDim2.fromOffset(14, 12), Size = UDim2.fromOffset(62, 28), Rotation = -6, BackgroundColor3 = WHITE,
	BorderSizePixel = 0, ZIndex = 7 }, note)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, tag)
new("UIStroke", { Thickness = 3, Color = INK, LineJoinMode = Enum.LineJoinMode.Round }, tag)
new("UIGradient", { Rotation = 90, Color = seq(hex("D8FF6A"), hex("8EE83A"), hex("4DC22B")) }, tag)
local tagText = new("TextLabel", { Name = "TagText", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, Text = "TIP", TextColor3 = WHITE, TextSize = 19, ZIndex = 8 }, tag)
inkText(tagText, 2.5)
local head = new("TextLabel", { Name = "Heading", Position = UDim2.fromOffset(84, 10), Size = UDim2.new(1, -100, 0, 34), BackgroundTransparency = 1, Font = FONT,
	Text = "NEW ITEM!", TextColor3 = hex("FF8A0A"), TextSize = 28, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 }, note)
inkText(head, 3)
local useIcon = new("ImageLabel", { Name = "UseIcon", Position = UDim2.fromOffset(16, 54), Size = UDim2.fromOffset(52, 52), BackgroundTransparency = 1,
	Image = ICON.act_use, ZIndex = 6 }, note)
local line = new("TextLabel", { Name = "Line", Position = UDim2.fromOffset(78, 50), Size = UDim2.new(1, -110, 0, 64), BackgroundTransparency = 1, Font = FONT,
	Text = "", TextColor3 = NAVY, TextSize = 22, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6, LineHeight = 1.0 }, note)
-- arrow (touch: points at the button)
local arrow = new("ImageLabel", { Name = "Arrow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -30, 1, 26), Size = UDim2.fromOffset(54, 54),
	BackgroundTransparency = 1, Image = ICON.ui_arrow_r, Rotation = 70, ZIndex = 9, Visible = false }, holder)

local function tipText()
	if UIS.TouchEnabled then return "Tap this button to use it!"
	elseif UIS.GamepadEnabled and not UIS.KeyboardEnabled then return "Press X to use it!"
	else return "Click or press X to use it!" end
end
local function findItemButton()
	if not UIS.TouchEnabled then return nil end
	local hud = pg:FindFirstChild("SOPActionHUD")
	local b = hud and hud:FindFirstChild("ItemButton", true)
	if not (b and b:IsA("GuiObject") and b.Visible and b.AbsoluteSize.X > 0) then b = pg:FindFirstChild("TouchItemButton", true) end
	if b and b:IsA("GuiObject") and b.Visible and b.AbsoluteSize.X > 0 then return b end
	return nil
end
local arrowBase = nil
local function place()
	local hs = (DP and DP.HudScale) or 1
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	hs = math.min(hs, (vp.X - 24) / W)
	scale.Scale = hs
	local btn = findItemButton()
	if btn then
		local sg = btn:FindFirstAncestorOfClass("ScreenGui")
		gui.IgnoreGuiInset = sg and sg.IgnoreGuiInset or false
		local p, s = btn.AbsolutePosition, btn.AbsoluteSize
		-- note sits above-left of the button, the arrow points down-right at its centre
		local right = math.min(vp.X - 8, p.X + s.X * 0.5 + 10 * hs)
		holder.AnchorPoint = Vector2.new(1, 1)
		holder.Position = UDim2.fromOffset(math.floor(right), math.floor(p.Y - 40 * hs))
		arrowBase = UDim2.new(1, -16, 1, 24)
		arrow.Position = arrowBase
		arrow.Rotation = 70
		arrow.Visible = true
	else
		gui.IgnoreGuiInset = true
		holder.AnchorPoint = Vector2.new(0.5, 1)
		holder.Position = UDim2.new(0.5, 0, 1, -(math.clamp(math.floor(vp.Y * 0.23), 124, 168) + 70))
		arrow.Visible = false
		arrowBase = nil
	end
end

local shown, live, seqN, loopConn = false, false, 0, nil
local function stopLoop() if loopConn then loopConn:Disconnect() loopConn = nil end swing.Rotation = -2 end
local function startLoop()
	stopLoop()
	if reduced() then return end
	local t0 = os.clock()
	loopConn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		swing.Rotation = -2 + math.sin(t * 2.2) * 2.2
		tag.Rotation = -6 + math.sin(t * 3.1) * 3
		if arrowBase then
			local k = math.max(0, math.sin(t * 6)) * 6
			arrow.Position = arrowBase + UDim2.fromOffset(k * 0.34, k * 0.94)
		end
	end)
end
local function hide()
	if not live then return end
	live = false
	seqN += 1
	local my = seqN
	TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = scale.Scale * 0.6 }):Play()
	task.delay(0.13, function()
		if my ~= seqN then return end
		holder.Visible = false
		stopLoop()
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
	if not reduced() then
		-- slapped onto the screen: pops in and the pin presses down
		scale.Scale = base * 0.6
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = base }):Play()
		pin.Size = UDim2.fromOffset(64, 64)
		TweenService:Create(pin, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.12), { Size = UDim2.fromOffset(46, 46) }):Play()
	end
	startLoop()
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
	task.delay(0.6, function() -- let the item button appear first (it shows once the player holds an item)
		if player:GetAttribute("InRound") == true then pcall(show) end
	end)
end)
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") ~= true then pcall(hide) end
end)
player.CharacterRemoving:Connect(function() pcall(hide) end)
