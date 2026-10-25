local TweenService = game:GetService("TweenService")

local Theme = {}

-- ===== BOLD MODERN BRAINROT PALETTE =====
Theme.DarkOutline = Color3.fromRGB(20, 20, 20) -- Modern Black
Theme.Navy = Color3.fromRGB(25, 25, 25)        -- A Bit Lighter Dark
Theme.DarkCard = Color3.fromRGB(30, 30, 30)    -- Modern Dark Card
Theme.White = Color3.fromRGB(255, 255, 255)    -- Very Basic Modern White
Theme.DarkishWhite = Color3.fromRGB(75, 75, 75)
Theme.TextLight = Color3.fromRGB(255, 255, 255)
Theme.TextDark = Color3.fromRGB(20, 20, 20)
Theme.TextSub = Color3.fromRGB(140, 145, 160)

Theme.Gradients = {
	Sunset = {
		{0, Color3.fromRGB(255, 120, 0)},
		{0.5, Color3.fromRGB(255, 40, 90)},
		{1, Color3.fromRGB(160, 30, 240)},
	},
	CandyBlue = {
		{0, Color3.fromRGB(0, 210, 255)},
		{0.5, Color3.fromRGB(0, 140, 255)},
		{1, Color3.fromRGB(100, 40, 255)},
	},
	Gold = {
		{0, Color3.fromRGB(255, 220, 0)},
		{0.5, Color3.fromRGB(255, 170, 0)},
		{1, Color3.fromRGB(255, 120, 0)},
	},
	Green = {
		{0, Color3.fromRGB(50, 220, 90)},
		{1, Color3.fromRGB(15, 170, 60)},
	},
	Red = {
		{0, Color3.fromRGB(255, 60, 70)},
		{1, Color3.fromRGB(210, 20, 40)},
	},
	Purple = {
		{0, Color3.fromRGB(180, 50, 255)},
		{1, Color3.fromRGB(110, 20, 210)},
	},
}

Theme.RarityColors = {
	COMMON = Color3.fromRGB(170, 185, 200),
	RARE = Color3.fromRGB(0, 170, 255),
	EPIC = Color3.fromRGB(170, 40, 255),
	LEGENDARY = Color3.fromRGB(255, 190, 0),
	MYTHICAL = Color3.fromRGB(255, 30, 80),
	CELESTIAL = Color3.fromRGB(255, 230, 0),
}

-- ===== SHARED HELPERS =====
function Theme.new(className, props)
	local obj = Instance.new(className)
	for k, v in pairs(props or {}) do
		obj[k] = v
	end
	return obj
end

function Theme.corner(parent, radius)
	return Theme.new("UICorner", { CornerRadius = UDim.new(0, radius), Parent = parent })
end

function Theme.stroke(parent, thickness, color, mode)
	return Theme.new("UIStroke", {
		Thickness = thickness,
		Color = color or Theme.DarkOutline,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
end

function Theme.textStroke(parent, thickness, color)
	return Theme.stroke(parent, thickness, color or Theme.DarkOutline, Enum.ApplyStrokeMode.Contextual)
end

function Theme.gradient(parent, colors, rotation)
	local pts = {}
	for i, e in ipairs(colors) do
		pts[i] = ColorSequenceKeypoint.new(e[1], e[2])
	end
	return Theme.new("UIGradient", {
		Color = ColorSequence.new(pts),
		Rotation = rotation or 90,
		Parent = parent,
	})
end

function Theme.gloss(parent, trans)
	local g = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.new(1, -4, 0.45, 0),
		BackgroundColor3 = Theme.White,
		BackgroundTransparency = trans or 0.8,
		BorderSizePixel = 0,
		ZIndex = 10,
		Parent = parent,
	})
	Theme.corner(g, 10)
	return g
end

function Theme.sunburst(parent, sizeScale, transparency, zIndex)
	local rays = Theme.new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(sizeScale or 2, sizeScale or 2),
		BackgroundTransparency = 1,
		Image = "rbxassetid://135083906498742",
		ImageColor3 = Theme.White,
		ImageTransparency = transparency or 0.85,
		ZIndex = zIndex or 4,
		Parent = parent,
	})
	TweenService:Create(rays, TweenInfo.new(40, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	return rays
end

function Theme.bob(obj, amount, speed)
	task.spawn(function()
		local base = obj.Position
		local dir = 1
		while obj and obj.Parent do
			local target = base + UDim2.fromOffset(0, dir * (amount or 6))
			local tw = TweenService:Create(obj, TweenInfo.new(speed or 1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Position = target })
			tw:Play()
			tw.Completed:Wait()
			dir = dir * -1
		end
	end)
end

function Theme.shine(button)
	local shine = Theme.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(-0.2, 0, 0.5, 0),
		Size = UDim2.new(0.4, 0, 2, 0),
		BackgroundColor3 = Theme.White,
		BackgroundTransparency = 0.75,
		BorderSizePixel = 0,
		Rotation = 18,
		ZIndex = 20,
		Parent = button,
	})
	Theme.corner(shine, 6)
	task.spawn(function()
		while button and button.Parent do
			task.wait(2.5)
			if not (button and button.Parent) then break end
			shine.Position = UDim2.new(-0.2, 0, 0.5, 0)
			TweenService:Create(shine, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(1.2, 0, 0.5, 0),
			}):Play()
		end
	end)
end

function Theme.popIn(gui, mainScale)
	mainScale.Scale = 0.7
	local tw = TweenService:Create(mainScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	tw:Play()
	tw.Completed:Wait()
end

function Theme.animateButton(button)
	local scale = button:FindFirstChildOfClass("UIScale") or Theme.new("UIScale", { Scale = 1, Parent = button })
	button.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.06 }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	button.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.05, Enum.EasingStyle.Quad), { Scale = 0.96 }):Play()
	end)
	button.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.06 }):Play()
	end)
end

function Theme.makeWindow(parent, name, size)
	local holder = Theme.new("Frame", {
		Name = name or "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size or UDim2.new(0.7, 0, 0.7, 0),
		BackgroundColor3 = Theme.White,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = parent,
	})
	Theme.corner(holder, 20)
	Theme.stroke(holder, 4, Theme.DarkOutline)
	return holder
end

function Theme.makeHeader(parent, title, subtitle, iconAsset, gradientName)
	local header = Theme.new("Frame", {
		Name = "Header",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 0, 80),
		BackgroundColor3 = Theme.White,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 4,
		Parent = parent,
	})
	Theme.corner(header, 16)
	Theme.stroke(header, 3, Theme.White)
	Theme.gradient(header, Theme.Gradients[gradientName or "Sunset"], 30)
	Theme.sunburst(header, 2.2, 0.8, 5)

	if iconAsset then
		local icon = Theme.new("ImageLabel", {
			Position = UDim2.fromOffset(14, -10),
			Size = UDim2.fromOffset(88, 88),
			BackgroundTransparency = 1,
			Image = iconAsset,
			ZIndex = 9,
			Parent = header,
		})
		Theme.bob(icon, 5, 1.2)
	end

	local titleLbl = Theme.new("TextLabel", {
		Position = UDim2.fromOffset(110, 8),
		Size = UDim2.new(1, -180, 0, 36),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = title or "",
		TextColor3 = Theme.TextLight,
		TextSize = 30,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 9,
		Parent = header,
	})
	Theme.textStroke(titleLbl, 4, Theme.DarkOutline)

	local subLbl = Theme.new("TextLabel", {
		Position = UDim2.fromOffset(112, 46),
		Size = UDim2.new(1, -190, 0, 22),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = subtitle or "",
		TextColor3 = Color3.fromRGB(255, 235, 150),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 9,
		Parent = header,
	})
	Theme.textStroke(subLbl, 2, Theme.DarkOutline)

	return header
end

function Theme.makeCloseButton(parent, onClose)
	local close = Theme.new("TextButton", {
		Name = "Close",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -10, 0, 12),
		Size = UDim2.fromOffset(48, 48),
		BackgroundColor3 = Color3.fromRGB(255, 50, 70),
		BorderSizePixel = 0,
		Font = Enum.Font.FredokaOne,
		Text = "X",
		TextColor3 = Theme.TextLight,
		TextSize = 26,
		AutoButtonColor = false,
		ZIndex = 15,
		Parent = parent,
	})
	Theme.corner(close, 14)
	Theme.stroke(close, 4, Theme.DarkOutline)
	Theme.textStroke(close, 3, Theme.DarkOutline)
	Theme.gradient(close, Theme.Gradients.Red, 90)
	Theme.animateButton(close)
	Theme.shine(close)
	if onClose then
		close.MouseButton1Click:Connect(onClose)
	end
	return close
end

return Theme
