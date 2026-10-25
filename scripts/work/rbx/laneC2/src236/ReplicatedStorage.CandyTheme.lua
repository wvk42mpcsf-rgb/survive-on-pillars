-- CandyTheme: single source of truth for the game's UI design system.
-- Built on TweenService for motion (Vide was too crash-prone).
local TweenService = game:GetService("TweenService")

local Theme = {}

-- ===== PALETTE =====
Theme.Ink        = Color3.fromRGB(18, 22, 36)     -- universal outline
Theme.Paper      = Color3.fromRGB(248, 250, 255)  -- window base
Theme.PaperDim   = Color3.fromRGB(232, 238, 250)  -- inset panels
Theme.TextDark   = Color3.fromRGB(30, 42, 68)
Theme.TextLight  = Color3.fromRGB(255, 255, 255)
Theme.TextCream  = Color3.fromRGB(255, 240, 200)

Theme.Red        = Color3.fromRGB(255, 59, 92)
Theme.RedHi      = Color3.fromRGB(255, 105, 130)
Theme.Green      = Color3.fromRGB(28, 200, 92)
Theme.GreenHi    = Color3.fromRGB(72, 235, 130)
Theme.Orange     = Color3.fromRGB(255, 150, 40)
Theme.OrangeHi   = Color3.fromRGB(255, 195, 80)
Theme.Gold       = Color3.fromRGB(255, 210, 60)
Theme.GoldHi     = Color3.fromRGB(255, 235, 130)
Theme.Sky        = Color3.fromRGB(55, 170, 255)
Theme.SkyHi      = Color3.fromRGB(130, 215, 255)
Theme.Purple     = Color3.fromRGB(150, 80, 245)
Theme.PurpleHi   = Color3.fromRGB(195, 140, 255)
Theme.PurpleDeep = Color3.fromRGB(38, 26, 74)
Theme.Grape      = Color3.fromRGB(36, 26, 72)
Theme.Gray       = Color3.fromRGB(150, 160, 185)
Theme.GrayHi     = Color3.fromRGB(205, 215, 235)

Theme.Rarity = {
	COMMON    = { c = Color3.fromRGB(180, 185, 195), g = {Color3.fromRGB(225,230,238), Color3.fromRGB(160,168,182)} },
	RARE      = { c = Color3.fromRGB(70, 160, 255),  g = {Color3.fromRGB(130,205,255), Color3.fromRGB(50,130,225)} },
	EPIC      = { c = Color3.fromRGB(160, 80, 255),  g = {Color3.fromRGB(205,150,255), Color3.fromRGB(135,60,230)} },
	LEGENDARY = { c = Color3.fromRGB(255, 200, 50),  g = {Color3.fromRGB(255,230,120), Color3.fromRGB(240,175,30)} },
	MYTHICAL  = { c = Color3.fromRGB(255, 60, 90),   g = {Color3.fromRGB(255,130,150), Color3.fromRGB(230,35,70)} },
	CELESTIAL = { c = Color3.fromRGB(255, 255, 255), g = {Color3.fromRGB(255,255,255), Color3.fromRGB(190,205,255)} },
}

Theme.Gradients = {
	Sunset  = {Color3.fromRGB(255,115,80), Color3.fromRGB(255,75,120), Color3.fromRGB(170,45,220)},
	Ocean   = {Color3.fromRGB(80,190,255), Color3.fromRGB(60,120,255)},
	Grape   = {Color3.fromRGB(120,70,220), Color3.fromRGB(70,40,150)},
	Gold    = {Color3.fromRGB(255,235,130), Color3.fromRGB(250,180,40)},
	Mint    = {Color3.fromRGB(90,235,150), Color3.fromRGB(30,180,90)},
	Berry   = {Color3.fromRGB(255,120,160), Color3.fromRGB(200,50,120)},
}

Theme.FontTitle  = Enum.Font.FredokaOne
Theme.FontBody   = Enum.Font.FredokaOne

Theme.Icons = {
	Coin  = "rbxassetid://106254793390209",
	Rays  = "rbxassetid://135083906498742",
	Basket = "rbxassetid://114395480108146",
	Crown = "rbxassetid://86840153744187",
	Luck  = "rbxassetid://113950422557662",
	Gear  = "rbxassetid://95803734857819",
	Gift  = "rbxassetid://107473719264296",
	Gear  = "rbxassetid://95803734857819",
	Gift  = "rbxassetid://107473719264296",	Gear  = "rbxassetid://95803734857819",
	Gift  = "rbxassetid://107473719264296",
}

-- ===== PRIMITIVES =====
function Theme.new(className, props)
	local obj = Instance.new(className)
	for k, v in pairs(props or {}) do obj[k] = v end
	return obj
end

function Theme.corner(parent, r)
	return Theme.new("UICorner", { CornerRadius = UDim.new(0, r or 16), Parent = parent })
end

function Theme.stroke(parent, t, color)
	return Theme.new("UIStroke", {
		Thickness = t or 3,
		Color = color or Theme.Ink,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
end

function Theme.tstroke(parent, t, color)
	return Theme.new("UIStroke", {
		Thickness = t or 3,
		Color = color or Theme.Ink,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
end

function Theme.gradient(parent, colors, rotation)
	local pts = {}
	if typeof(colors) == "table" and colors[1] and typeof(colors[1]) ~= "table" then
		pts = {
			ColorSequenceKeypoint.new(0, colors[1]),
			ColorSequenceKeypoint.new(1, colors[2] or colors[1]),
		}
	else
		for i, c in ipairs(colors) do pts[i] = ColorSequenceKeypoint.new((i - 1) / math.max(#colors - 1, 1), c) end
	end
	return Theme.new("UIGradient", { Color = ColorSequence.new(pts), Rotation = rotation or 90, Parent = parent })
end

function Theme.sunburst(parent, transparency)
	local rays = Theme.new("ImageLabel", {
		Name = "Sunburst",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2.4, 2.4),
		BackgroundTransparency = 1,
		Image = Theme.Icons.Rays,
		ImageColor3 = Theme.TextLight,
		ImageTransparency = transparency or 0.75,
		ZIndex = parent.ZIndex + 1,
		Parent = parent,
	})
	TweenService:Create(rays, TweenInfo.new(34, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, true), {Rotation = 360}):Play()
	return rays
end

-- ===== MOTION (Vide springs) =====
-- Bouncy hover for any GuiButton.
function Theme.animateButton(button, hoverScale)
	local us = button:FindFirstChildOfClass("UIScale") or Theme.new("UIScale", { Parent = button })
	local targetScale = hoverScale or 1.06
	button.MouseEnter:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = targetScale}):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	end)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 0.96}):Play()
	end)
	button.MouseButton1Up:Connect(function()
		TweenService:Create(us, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = targetScale}):Play()
	end)
end

-- Spring-driven window pop in/out. Returns hide().
function Theme.popWindow(main)
	local us = main:FindFirstChildOfClass("UIScale") or Theme.new("UIScale", { Parent = main })
	us.Scale = 0.7
	TweenService:Create(us, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	return function(hideForever)
		TweenService:Create(us, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.7}):Play()
		if hideForever then
			task.delay(0.22, function() main.Parent.Enabled = false end)
		end
	end
end

-- ===== COMPONENTS =====
-- Standard window: white rounded card, dark outline, shadow. Returns main frame.
function Theme.makeWindow(parent, name, size)
	local shadow = Theme.new("Frame", {
		Name = "Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 10),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		ZIndex = 1,
		Parent = parent,
	})
	Theme.corner(shadow, 24)
	local holder = Theme.new("Frame", {
		Name = name or "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size or UDim2.new(0.7, 0, 0.7, 0),
		BackgroundColor3 = Theme.Paper,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = parent,
	})
	Theme.new("UISizeConstraint", { MinSize = Vector2.new(760, 500), MaxSize = Vector2.new(1280, 800), Parent = holder })
	Theme.corner(holder, 24)
	Theme.stroke(holder, 5, Theme.Ink)
	return holder
end

-- Standard header banner with gradient + sunburst.
function Theme.makeHeader(parent, title, subtitle, iconAsset, gradientName)
	local header = Theme.new("Frame", {
		Name = "Header",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 0, 84),
		BackgroundColor3 = Theme.TextLight,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 4,
		Parent = parent,
	})
	Theme.corner(header, 18)
	Theme.stroke(header, 3, Theme.TextLight)
	Theme.gradient(header, Theme.Gradients[gradientName or "Sunset"], 30)
	Theme.sunburst(header, 0.8)

	if iconAsset then
		local icon = Theme.new("ImageLabel", {
			Name = "HeaderIcon",
			Position = UDim2.fromOffset(12, -8),
			Size = UDim2.fromOffset(88, 88),
			BackgroundTransparency = 1,
			Image = iconAsset,
			ZIndex = 9,
			Parent = header,
		})
		task.spawn(function()
			while icon and icon.Parent do
				TweenService:Create(icon, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Position = UDim2.fromOffset(12, -8 - 6)}):Play()
				task.wait(1.6)
				TweenService:Create(icon, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Position = UDim2.fromOffset(12, -8)}):Play()
				task.wait(1.6)
			end
		end)
	end

	local titleL = Theme.new("TextLabel", {
		Name = "Title",
		Position = UDim2.fromOffset(iconAsset and 112 or 18, 10),
		Size = UDim2.new(1, iconAsset and -400 or -300, 0, 38),
		BackgroundTransparency = 1,
		Font = Theme.FontTitle,
		Text = title,
		TextColor3 = Theme.TextLight,
		TextSize = 34,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = true,
		ZIndex = 9,
		Parent = header,
	})
	Theme.new("UITextSizeConstraint", { MaxTextSize = 34, MinTextSize = 18, Parent = titleL })
	Theme.tstroke(titleL, 4.5, Color3.fromRGB(25, 10, 45))

	if subtitle then
		local sub = Theme.new("TextLabel", {
			Name = "Subtitle",
			Position = UDim2.fromOffset(iconAsset and 114 or 20, 50),
			Size = UDim2.new(1, iconAsset and -420 or -320, 0, 22),
			BackgroundTransparency = 1,
			Font = Theme.FontBody,
			Text = subtitle,
			TextColor3 = Theme.TextCream,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 9,
			Parent = header,
		})
		Theme.tstroke(sub, 2.5, Color3.fromRGB(20, 10, 30))
	end
	return header
end

-- Standard red X close button.
function Theme.makeCloseButton(parent, onClose)
	local close = Theme.new("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -10, 0, 12),
		Size = UDim2.fromOffset(50, 50),
		BackgroundColor3 = Theme.Red,
		BorderSizePixel = 0,
		Font = Theme.FontTitle,
		Text = "X",
		TextColor3 = Theme.TextLight,
		TextSize = 26,
		AutoButtonColor = false,
		ZIndex = 15,
		Parent = parent,
	})
	Theme.corner(close, 16)
	Theme.stroke(close, 4, Theme.Ink)
	Theme.gradient(close, {Theme.RedHi, Color3.fromRGB(220, 30, 70)}, 90)
	Theme.animateButton(close)
	if onClose then close.MouseButton1Click:Connect(onClose) end
	return close
end

-- Currency pill (coin/roll counters). Returns {frame, label}.
function Theme.makePill(parent, colorHi, colorBase, iconAsset, order)
	local pill = Theme.new("Frame", {
		Name = "Pill",
		Size = UDim2.fromOffset(128, 42),
		BackgroundColor3 = colorBase,
		BorderSizePixel = 0,
		LayoutOrder = order or 1,
		ZIndex = 10,
		Parent = parent,
	})
	Theme.corner(pill, 14)
	Theme.stroke(pill, 3, Theme.Ink)
	Theme.gradient(pill, {colorHi, colorBase}, 90)
	if iconAsset then
		Theme.new("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 7, 0.5, 0),
			Size = UDim2.fromOffset(28, 28),
			BackgroundTransparency = 1,
			Image = iconAsset,
			ZIndex = 11,
			Parent = pill,
		})
	end
	local label = Theme.new("TextLabel", {
		Position = UDim2.fromOffset(38, 0),
		Size = UDim2.new(1, -44, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.FontTitle,
		Text = "0",
		TextColor3 = Theme.TextLight,
		TextSize = 20,
		ZIndex = 11,
		Parent = pill,
	})
	Theme.tstroke(label, 2.5, Theme.Ink)
	return pill, label
end

-- Standard candy button. Returns the button.
function Theme.makeButton(parent, text, colorHi, colorBase, size, pos, textSize)
	local btn = Theme.new("TextButton", {
		Name = "Btn_" .. text:gsub("%W", ""),
		Size = size or UDim2.fromOffset(140, 46),
		Position = pos,
		BackgroundColor3 = colorBase,
		BorderSizePixel = 0,
		Font = Theme.FontTitle,
		Text = text,
		TextColor3 = Theme.TextLight,
		TextSize = textSize or 20,
		AutoButtonColor = false,
		ZIndex = (parent.ZIndex or 1) + 2,
		Parent = parent,
	})
	Theme.corner(btn, 14)
	Theme.stroke(btn, 3.5, Theme.Ink)
	Theme.gradient(btn, {colorHi, colorBase}, 90)
	Theme.animateButton(btn)
	return btn
end

-- Section header strip inside windows.
function Theme.makeSection(parent, title, order)
	local sec = Theme.new("Frame", {
		Name = "Section",
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = Theme.PaperDim,
		BorderSizePixel = 0,
		LayoutOrder = order or 0,
		ZIndex = 6,
		Parent = parent,
	})
	Theme.corner(sec, 12)
	Theme.stroke(sec, 2.5, Color3.fromRGB(190, 205, 230))
	local lbl = Theme.new("TextLabel", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -28, 1, 0),
		BackgroundTransparency = 1,
		Font = Theme.FontTitle,
		Text = title,
		TextColor3 = Theme.TextDark,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 7,
		Parent = sec,
	})
	Theme.tstroke(lbl, 1.5, Theme.TextLight)
	return sec
end

return Theme
