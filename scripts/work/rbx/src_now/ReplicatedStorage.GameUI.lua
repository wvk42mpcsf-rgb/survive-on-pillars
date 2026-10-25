--[[
	GameUI — shared premium UI design system.
	Bold saturated colors, soft depth (drop shadows), subtle gloss, smooth motion.
	Usage: local UI = require(game.ReplicatedStorage.GameUI)
	       local card = UI.card(parent, {color = UI.C.Gold, size = UDim2.fromOffset(200,240)})
--]]
local TweenService = game:GetService("TweenService")

local GameUI = {}

-- ===== PALETTE (bold, high-saturation) =====
GameUI.C = {
	Ink       = Color3.fromRGB(26, 18, 46),   -- deep purple-black outline
	White     = Color3.fromRGB(255, 255, 255),
	WinTop    = Color3.fromRGB(88, 178, 255), -- window gradient
	WinBot    = Color3.fromRGB(178, 140, 255),
	Surface   = Color3.fromRGB(255, 255, 255),
	Surface2  = Color3.fromRGB(236, 243, 255),
	Gold      = Color3.fromRGB(255, 188, 36),
	GoldHi    = Color3.fromRGB(255, 222, 112),
	Green     = Color3.fromRGB(28, 200, 92),
	GreenHi   = Color3.fromRGB(92, 236, 142),
	Red       = Color3.fromRGB(240, 58, 78),
	RedHi     = Color3.fromRGB(255, 110, 128),
	Blue      = Color3.fromRGB(46, 138, 255),
	BlueHi    = Color3.fromRGB(112, 180, 255),
	Purple    = Color3.fromRGB(150, 78, 240),
	PurpleHi  = Color3.fromRGB(186, 140, 255),
	Orange    = Color3.fromRGB(255, 138, 36),
	OrangeHi  = Color3.fromRGB(255, 182, 92),
	Pink      = Color3.fromRGB(255, 88, 150),
	PinkHi    = Color3.fromRGB(255, 140, 190),
}

function GameUI.lighten(c, amt) return c:Lerp(GameUI.C.White, amt or 0.1) end
function GameUI.darken(c, amt) return c:Lerp(GameUI.C.Ink, amt or 0.2) end

function GameUI.new(cls, props)
	local o = Instance.new(cls)
	for k, v in pairs(props or {}) do o[k] = v end
	return o
end

function GameUI.corner(p, r)
	return GameUI.new("UICorner", {CornerRadius = UDim.new(0, r or 12), Parent = p})
end

function GameUI.stroke(p, t, col)
	return GameUI.new("UIStroke", {
		Thickness = t or 3, Color = col or GameUI.C.Ink,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round, Parent = p,
	})
end

function GameUI.textStroke(p, t, col)
	return GameUI.new("UIStroke", {
		Thickness = t or 3, Color = col or GameUI.C.Ink,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		LineJoinMode = Enum.LineJoinMode.Round, Parent = p,
	})
end

function GameUI.grad(p, a, b, rot)
	return GameUI.new("UIGradient", {
		Color = ColorSequence.new(a, b or a), Rotation = rot or 90, Parent = p,
	})
end

-- soft drop shadow that follows the frame
function GameUI.shadow(frame, offset, transparency)
	offset = offset or 5
	local sh = GameUI.new("Frame", {
		Name = "Shadow",
		AnchorPoint = frame.AnchorPoint,
		Position = frame.Position + UDim2.fromOffset(offset, offset + 1),
		Size = frame.Size,
		BackgroundColor3 = GameUI.C.Ink,
		BackgroundTransparency = transparency or 0.74,
		BorderSizePixel = 0,
		ZIndex = math.max((frame.ZIndex or 1) - 1, 0),
		Parent = frame.Parent,
	})
	GameUI.corner(sh, 18)
	local fr = frame:FindFirstChildOfClass("UICorner")
	if fr then sh:FindFirstChildOfClass("UICorner").CornerRadius = fr.CornerRadius end
	frame:GetPropertyChangedSignal("Size"):Connect(function() sh.Size = frame.Size end)
	frame:GetPropertyChangedSignal("Position"):Connect(function()
		sh.Position = frame.Position + UDim2.fromOffset(offset, offset + 1)
	end)
	frame:GetPropertyChangedSignal("Visible"):Connect(function() sh.Visible = frame.Visible end)
	return sh
end

-- top gloss highlight strip
function GameUI.gloss(frame, transparency, radius)
	local g = GameUI.new("Frame", {
		Name = "Gloss",
		Size = UDim2.new(1, 0, 0.5, 0),
		Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = GameUI.C.White,
		BackgroundTransparency = transparency or 0.86,
		BorderSizePixel = 0,
		ZIndex = (frame.ZIndex or 1) + 1,
		Parent = frame,
	})
	GameUI.corner(g, radius or 12)
	GameUI.new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, transparency or 0.86),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = g,
	})
	return g
end

-- periodic shine sweep across a button
function GameUI.shine(button)
	local sh = GameUI.new("Frame", {
		Name = "Shine",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(-0.3, 0, 0.5, 0),
		Size = UDim2.new(0.35, 0, 2, 0),
		BackgroundColor3 = GameUI.C.White,
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
		Rotation = 18,
		ZIndex = (button.ZIndex or 1) + 5,
		Parent = button,
	})
	GameUI.corner(sh, 6)
	task.spawn(function()
		while button and button.Parent do
			task.wait(math.random(28, 50) / 10)
			if not (button and button.Parent) then break end
			sh.Position = UDim2.new(-0.3, 0, 0.5, 0)
			TweenService:Create(sh, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(1.3, 0, 0.5, 0),
			}):Play()
		end
	end)
	return sh
end

-- interactive hover/press scaling
function GameUI.hover(obj, base, up)
	if obj:IsA("TextButton") or obj:IsA("ImageButton") then obj.AutoButtonColor = false end
	local us = obj:FindFirstChildOfClass("UIScale") or GameUI.new("UIScale", {Scale = base or 1, Parent = obj})
	obj.MouseEnter:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = up or 1.05}):Play()
	end)
	obj.MouseLeave:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.14, Enum.EasingStyle.Quad), {Scale = base or 1}):Play()
	end)
	obj.MouseButton1Down:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.06, Enum.EasingStyle.Quad), {Scale = (base or 1) * 0.94}):Play()
	end)
	obj.MouseButton1Up:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = up or 1.05}):Play()
	end)
	return us
end

-- entrance pop
function GameUI.popIn(scaleObj, target)
	scaleObj.Scale = (target or 1) * 0.7
	local tw = TweenService:Create(scaleObj, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = target or 1})
	tw:Play()
	return tw
end

-- bold colored card with outline + gloss
function GameUI.card(parent, opts)
	opts = opts or {}
	local cls = opts.class or "Frame"
	local card = GameUI.new(cls, {
		Name = opts.name or "Card",
		Text = (cls == "TextButton") and "" or nil,
		Size = opts.size or UDim2.fromOffset(200, 200),
		Position = opts.position,
		AnchorPoint = opts.anchor,
		BackgroundColor3 = opts.color or GameUI.C.White,
		BorderSizePixel = 0,
		ZIndex = opts.z or 8,
		Parent = parent,
	})
	GameUI.corner(card, opts.radius or 16)
	GameUI.stroke(card, opts.strokeWidth or 4, opts.strokeColor or GameUI.C.Ink)
	if opts.color then
		GameUI.grad(card, GameUI.lighten(opts.color, 0.08), GameUI.darken(opts.color, 0.24), 90)
	end
	if opts.gloss ~= false then GameUI.gloss(card, opts.glossTrans or 0.88, opts.radius or 16) end
	return card
end

-- bold colored button with outline + gloss + shine + hover
function GameUI.button(parent, opts)
	opts = opts or {}
	local col = opts.color or GameUI.C.Green
	local b = GameUI.new("TextButton", {
		Name = opts.name or "Button",
		Size = opts.size or UDim2.fromOffset(180, 48),
		Position = opts.position,
		AnchorPoint = opts.anchor,
		BackgroundColor3 = col,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = opts.z or 12,
		Parent = parent,
	})
	GameUI.corner(b, opts.radius or 12)
	GameUI.stroke(b, opts.strokeWidth or 4, GameUI.C.Ink)
	GameUI.grad(b, GameUI.lighten(col, 0.16), GameUI.darken(col, 0.2), 90)
	GameUI.gloss(b, 0.82, opts.radius or 12)
	if opts.shine ~= false then GameUI.shine(b) end
	GameUI.hover(b, 1, opts.hoverScale or 1.06)
	return b
end

return GameUI
