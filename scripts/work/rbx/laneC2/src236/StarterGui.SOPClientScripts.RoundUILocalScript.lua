-- StarterGui.RoundUILocalScript
-- Comprehensive Pet Simulator / Blade Ball styled Round HUD & Match GUI System

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local SoundManager = require(RS:WaitForChild("SoundManager", 8))
local function sfx(name, vol)
	pcall(function() SoundManager:playSFX(name, vol or 0.5) end)
end

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end

-- Clean up any old instances
pcall(function()
	local old = pg:FindFirstChild("RoundUI")
	if old then old:Destroy() end
end)

local screen = Instance.new("ScreenGui")
screen.Name = "RoundUI"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.DisplayOrder = 50
screen.Parent = pg

-- device adaptation (Tab): HUD pop-ins are multiplied by the device HUD scale
local DP = require(RS:WaitForChild("DeviceProfile"))
local function HS() return DP.HudScale end
local function WF() return DP.panelFactor(560, 420) end
-- the intermission banner: a bit smaller on phones, and dropped below the top bar when the screen is too
-- narrow for it to clear the HUD's top-row buttons (daily rewards / index / etc.)
local function HB() return HS() * (DP.IsPhone and 0.85 or 1) end
local function BY()
	local w = 480 * HB()
	local left = DP.Viewport.X / 2 - w / 2
	local y = 0
	if left < 390 + DP.Safe.Left then y = math.max(0, DP.TopInset + 6 - 16) end
	-- measured: keep the banner clear of the lobby HUD's top-row buttons (daily rewards / index /
	-- brainrot) wherever they really are on this screen, with an 8pt gap
	pcall(function()
		local hud = DP.gui(pg, "HUD")
		if not (hud and hud.Enabled) then return end
		local sp, ss = screen.AbsolutePosition, screen.AbsoluteSize
		local l = sp.X + ss.X / 2 - w / 2
		local r = sp.X + ss.X / 2 + w / 2
		for _, c in ipairs(hud:GetChildren()) do
			if c:IsA("GuiButton") and c.Visible and c.AbsoluteSize.Y > 4 and c.AbsoluteSize.Y < 120 then
				local p, sz = c.AbsolutePosition, c.AbsoluteSize
				if p.Y - sp.Y < 150 and p.X < r and p.X + sz.X > l then
					y = math.max(y, p.Y + sz.Y - sp.Y + 8 - 16)
				end
			end
		end
	end)
	return y
end

-- ===== HELPER CONSTRUCTORS =====
-- v235 (Tab, lane A): no Roblox emoji in RoundUI any more. Icons are the game's custom set (ReplicatedStorage.SOPIcons).
local okSOPIcons, SOPIcons = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("SOPIcons", 5)) end)
local function sopIcon(name) if okSOPIcons and SOPIcons then return SOPIcons.get(name) end return "" end
local function new(className, props, children)
	local inst = Instance.new(className)
	for prop, val in pairs(props or {}) do
		inst[prop] = val
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	return inst
end

local function corner(parent, radius)
	return new("UICorner", {
		CornerRadius = UDim.new(0, radius or 16),
		Parent = parent,
	})
end

local function stroke(parent, thickness, color, mode)
	return new("UIStroke", {
		Thickness = thickness or 4,
		Color = color or Color3.fromRGB(17, 17, 21),
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
end

local function textStroke(parent, thickness, color)
	return stroke(parent, thickness or 3.5, color or Color3.fromRGB(0, 0, 0), Enum.ApplyStrokeMode.Contextual)
end

local function gradient(parent, keypoints, rotation)
	local pts = {}
	for idx, entry in ipairs(keypoints) do
		pts[idx] = ColorSequenceKeypoint.new(entry[1], entry[2])
	end
	return new("UIGradient", {
		Color = ColorSequence.new(pts),
		Rotation = rotation or 90,
		Parent = parent,
	})
end

local function animateButton(button, normalScale, hoverScale, clickScale)
	normalScale = normalScale or 1
	hoverScale = hoverScale or 1.05
	clickScale = clickScale or 0.92
	
	local scale = button:FindFirstChildOfClass("UIScale") or new("UIScale", {
		Scale = normalScale,
		Parent = button,
	})
	
	button.MouseEnter:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = hoverScale,
		}):Play()
	end)
	
	button.MouseLeave:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = normalScale,
		}):Play()
	end)
	
	button.MouseButton1Down:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.07, Enum.EasingStyle.Quad), {
			Scale = clickScale,
		}):Play()
	end)
	
	button.MouseButton1Up:Connect(function()
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = hoverScale,
		}):Play()
	end)
	
	return scale
end

local function createRays(parent, color, transparency, rotationSpeed)
	local rays = new("ImageLabel", {
		Name = "Sunburst",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2.5, 2.5),
		BackgroundTransparency = 1,
		Image = "rbxassetid://135083906498742",
		ImageColor3 = color or Color3.fromRGB(255, 255, 255),
		ImageTransparency = transparency or 0.75,
		ZIndex = parent.ZIndex,
		Parent = parent,
	})
	rotationSpeed = rotationSpeed or 24
	TweenService:Create(rays, TweenInfo.new(rotationSpeed, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {
		Rotation = 360,
	}):Play()
	return rays
end

-- =========================================================================
-- 1. TOP INTERMISSION & STARTING BANNER (PET SIM HEADER CARD)
-- =========================================================================
local bannerShadow = new("Frame", {
	Name = "BannerShadow",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 20),
	Size = UDim2.new(0, 360, 0, 84),
	BackgroundColor3 = Color3.fromRGB(0, 0, 0),
	BackgroundTransparency = 0.5,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 10,
	Parent = screen,
})
corner(bannerShadow, 22)

local bannerFrame = new("Frame", {
	Name = "IntermissionBar",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 16),
	Size = UDim2.new(0, 480, 0, 140),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	ClipsDescendants = false,
	Visible = false,
	ZIndex = 11,
	Parent = screen,
})
corner(bannerFrame, 22)
stroke(bannerFrame, 5, Color3.fromRGB(17, 17, 21))

local bannerScale = new("UIScale", {
	Scale = HB(),
	Parent = bannerFrame,
})

local bannerHeader = new("Frame", {
	Name = "Header",
	Position = UDim2.fromOffset(6, 6),
	Size = UDim2.new(1, -12, 0, 36),
	BackgroundColor3 = Color3.fromRGB(40, 180, 255),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 12,
	Parent = bannerFrame,
})
corner(bannerHeader, 16)
stroke(bannerHeader, 3.5, Color3.fromRGB(17, 17, 21))
local headerGrad = gradient(bannerHeader, {
	{0, Color3.fromRGB(110, 215, 255)},
	{1, Color3.fromRGB(30, 145, 245)},
})
createRays(bannerHeader, Color3.fromRGB(255, 255, 255), 0.72, 20)

local barTitle = new("TextLabel", {
	Name = "TitleText",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, -20, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "INTERMISSION",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 13,
	Parent = bannerHeader,
})
textStroke(barTitle, 3.5, Color3.fromRGB(15, 15, 20))

local barMsg = new("TextLabel", {
	Name = "MsgText",
	Position = UDim2.new(0, 14, 0, 46),
	Size = UDim2.new(1, -28, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "Starting in 15...",
	TextColor3 = Color3.fromRGB(35, 40, 50),
	TextSize = 24,
	TextScaled = false,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 12,
	Parent = bannerFrame,
})
new("UITextSizeConstraint", {
	MaxTextSize = 24,
	MinTextSize = 14,
	Parent = barMsg,
})

local skipBtn = new("TextButton", {
	Name = "SkipBtn",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 88),
	Size = UDim2.new(0, 180, 0, 38),
	BackgroundColor3 = Color3.fromRGB(255, 190, 20),
	BorderSizePixel = 0,
	Font = Enum.Font.FredokaOne,
	Text = "SKIP (0/1)",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 18,
	AutoButtonColor = false,
	ZIndex = 15,
	Parent = bannerFrame,
})
corner(skipBtn, 16)
stroke(skipBtn, 4, Color3.fromRGB(17, 17, 21))
textStroke(skipBtn, 3.5, Color3.fromRGB(17, 17, 21))
gradient(skipBtn, {
	{0, Color3.fromRGB(255, 220, 60)},
	{1, Color3.fromRGB(255, 160, 10)},
})
animateButton(skipBtn)

local function showBanner(show)
	if show then
		bannerFrame.Visible = true
		bannerShadow.Visible = true
		bannerScale.Scale = 0.7 * HB()
		bannerFrame.Position = UDim2.new(0.5, 0, 0, -60)
		bannerShadow.Position = UDim2.new(0.5, 0, 0, -56)
		TweenService:Create(bannerScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = HB()}):Play()
		TweenService:Create(bannerFrame, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0, 16 + BY())}):Play()
		TweenService:Create(bannerShadow, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0, 20 + BY())}):Play()
	else
		local tw = TweenService:Create(bannerScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.7 * HB()})
		TweenService:Create(bannerFrame, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(0.5, 0, 0, -70)}):Play()
		TweenService:Create(bannerShadow, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(0.5, 0, 0, -66)}):Play()
		tw:Play()
		tw.Completed:Connect(function()
			if not bannerFrame.Visible then return end
			bannerFrame.Visible = false
			bannerShadow.Visible = false
			bannerScale.Scale = HB()
			bannerFrame.Position = UDim2.new(0.5, 0, 0, 16 + BY())
		end)
	end
end

-- =========================================================================
-- 2. IN-MATCH TOP STATUS HUD (COUNTDOWN TIMER & ALIVE PLAYERS PILL)
-- =========================================================================
local matchStatusContainer = new("Frame", {
	Name = "MatchStatusContainer",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 16),
	Size = UDim2.new(0, 360, 0, 56),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 20,
	Parent = screen,
})

local statusLayout = new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 14),
	Parent = matchStatusContainer,
})

-- Timer Pill
local timerCard = new("Frame", {
	Name = "TimerCard",
	Size = UDim2.new(0, 160, 0, 52),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = matchStatusContainer,
})
corner(timerCard, 18)
stroke(timerCard, 4.5, Color3.fromRGB(17, 17, 21))

local timerGradient = gradient(timerCard, {
	{0, Color3.fromRGB(255, 255, 255)},
	{1, Color3.fromRGB(235, 240, 255)},
})

local timerIconPlate = new("Frame", {
	Position = UDim2.fromOffset(7, 7),
	Size = UDim2.fromOffset(38, 38),
	BackgroundColor3 = Color3.fromRGB(30, 145, 245),
	BorderSizePixel = 0,
	Parent = timerCard,
})
corner(timerIconPlate, 12)
stroke(timerIconPlate, 2.5, Color3.fromRGB(17, 17, 21))
gradient(timerIconPlate, {
	{0, Color3.fromRGB(90, 205, 255)},
	{1, Color3.fromRGB(20, 120, 230)},
})

local timerIcon = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "",
	TextSize = 22,
	Parent = timerIconPlate,
})

local timerLabel = new("TextLabel", {
	Name = "TimerText",
	Position = UDim2.new(0, 50, 0, 0),
	Size = UDim2.new(1, -54, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "60s",
	TextColor3 = Color3.fromRGB(25, 30, 45),
	TextSize = 28,
	TextXAlignment = Enum.TextXAlignment.Center,
	Parent = timerCard,
})
textStroke(timerLabel, 2.5, Color3.fromRGB(255, 255, 255))

-- Alive Players Pill
local aliveCard = new("Frame", {
	Name = "AliveCard",
	Size = UDim2.new(0, 160, 0, 52),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = matchStatusContainer,
})
corner(aliveCard, 18)
stroke(aliveCard, 4.5, Color3.fromRGB(17, 17, 21))
gradient(aliveCard, {
	{0, Color3.fromRGB(255, 255, 255)},
	{1, Color3.fromRGB(235, 255, 240)},
})

local aliveIconPlate = new("Frame", {
	Position = UDim2.fromOffset(7, 7),
	Size = UDim2.fromOffset(38, 38),
	BackgroundColor3 = Color3.fromRGB(50, 205, 50),
	BorderSizePixel = 0,
	Parent = aliveCard,
})
corner(aliveIconPlate, 12)
stroke(aliveIconPlate, 2.5, Color3.fromRGB(17, 17, 21))
gradient(aliveIconPlate, {
	{0, Color3.fromRGB(130, 255, 80)},
	{1, Color3.fromRGB(35, 180, 40)},
})

local aliveIcon = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "",
	TextSize = 22,
	Parent = aliveIconPlate,
})

local aliveLabel = new("TextLabel", {
	Name = "AliveText",
	Position = UDim2.new(0, 50, 0, 0),
	Size = UDim2.new(1, -54, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "12 ALIVE",
	TextColor3 = Color3.fromRGB(25, 30, 45),
	TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Center,
	Parent = aliveCard,
})
textStroke(aliveLabel, 2.5, Color3.fromRGB(255, 255, 255))

local aliveScale = new("UIScale", {
	Scale = 1,
	Parent = aliveCard,
})

local function punchAliveCard()
	TweenService:Create(aliveScale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1.15}):Play()
	task.delay(0.14, function()
		TweenService:Create(aliveScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Scale = 1}):Play()
	end)
end

-- Timer Pulse Logic
local timerPulseTween = nil
local timerCardScale = new("UIScale", {
	Scale = 1,
	Parent = timerCard,
})

local function updateTimerVisual(seconds)
	local count = math.max(0, tonumber(seconds) or 0)
	timerLabel.Text = count .. "s"
	
	if count <= 10 and count > 0 then
		timerLabel.TextColor3 = Color3.fromRGB(255, 45, 65)
		timerIconPlate.BackgroundColor3 = Color3.fromRGB(255, 45, 65)
		if not timerPulseTween then
			timerPulseTween = TweenService:Create(timerCardScale, TweenInfo.new(0.28, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
				Scale = 1.1,
			})
			timerPulseTween:Play()
		end
	elseif count <= 25 then
		timerLabel.TextColor3 = Color3.fromRGB(255, 160, 20)
		timerIconPlate.BackgroundColor3 = Color3.fromRGB(255, 160, 20)
		if timerPulseTween then
			timerPulseTween:Cancel()
			timerPulseTween = nil
			timerCardScale.Scale = 1
		end
	else
		timerLabel.TextColor3 = Color3.fromRGB(25, 30, 45)
		timerIconPlate.BackgroundColor3 = Color3.fromRGB(30, 145, 245)
		if timerPulseTween then
			timerPulseTween:Cancel()
			timerPulseTween = nil
			timerCardScale.Scale = 1
		end
	end
end

-- =========================================================================
-- 3. CENTER DRAMATIC POPUPS (3-2-1-GO, SUDDEN DEATH, WATER RISING)
-- =========================================================================
local centerPopup = new("Frame", {
	Name = "CenterPopup",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.38),
	Size = UDim2.new(0, 520, 0, 120),
	BackgroundTransparency = 1,
	Visible = false,
	ZIndex = 40,
	Parent = screen,
})

local centerScale = new("UIScale", {
	Scale = 0.1,
	Parent = centerPopup,
})

local centerRays = createRays(centerPopup, Color3.fromRGB(255, 220, 60), 0.45, 15)
centerRays.Visible = false

local centerText = new("TextLabel", {
	Name = "PopupText",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 64,
	TextScaled = true,
	ZIndex = 41,
	Parent = centerPopup,
})
textStroke(centerText, 6, Color3.fromRGB(15, 15, 20))

-- v82 (Tab): a second line under the big popup word, used for your placing when you're knocked out ("#4 OF 12")
local centerSub = new("TextLabel", {
	Name = "PopupSubText",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 8),
	Size = UDim2.new(0.78, 0, 0, 44),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextScaled = true,
	Visible = false,
	ZIndex = 41,
	Parent = centerPopup,
})
textStroke(centerSub, 4.5, Color3.fromRGB(15, 15, 20))

-- v55: a sequence token + tween cancel, so a popup's delayed shrink/fade can't hide the next one
-- ("3", "2", "1", "GO!", "FIGHT!" arrive about 1 s apart and each old fade used to cut the next popup short).
local popupSeq = 0
local popupTweens = {}
local function stopPopupTweens()
	for _, t in ipairs(popupTweens) do pcall(function() t:Cancel() end) end
	table.clear(popupTweens)
end
local function playPopup(t) table.insert(popupTweens, t) t:Play() return t end
-- v83 (Tab): the popup word used TextScaled, which is allowed to wrap, so "ELIMINATED!" and "WATER IS RISING!"
-- came out as two lines with the last emoji alone underneath. Size it ourselves on ONE line instead: measure at 100 and
-- scale to fit the 520 x 120 box (3 / 2 / 1 / GO! still come out big), and seat the placing line right under the word.
local TextService = game:GetService("TextService")
local function fitPopupText(text)
	local ok, b = pcall(function() return TextService:GetTextSize(text, 100, Enum.Font.FredokaOne, Vector2.new(100000, 100000)) end)
	if not ok or typeof(b) ~= "Vector2" or b.X <= 0 or b.Y <= 0 then
		centerText.TextScaled = true
		centerText.Size = UDim2.fromScale(1, 1)
		centerSub.Position = UDim2.new(0.5, 0, 1, 8)
		return
	end
	-- the label is a little wider than the popup frame (650 vs 520, still centred) so long lines can stay big
	local s = math.max(14, math.floor(math.min(100 * (650 - 16) / b.X, 100 * 118 / b.Y, 100)))
	centerText.Size = UDim2.new(1.25, 0, 1, 0)
	centerText.TextScaled = false
	centerText.TextWrapped = false
	centerText.TextSize = s
	centerSub.Position = UDim2.new(0.5, 0, 0.5, math.floor(s * b.Y / 200) + 8)
end
local function triggerCenterPopup(text, color, strokeCol, duration, hasRays, noPop, subText, subColor)
	popupSeq += 1
	local my = popupSeq
	stopPopupTweens()
	centerSub.Visible = subText ~= nil and subText ~= ""
	centerSub.Text = subText or ""
	centerSub.TextColor3 = subColor or Color3.fromRGB(255, 255, 255)
	centerSub.TextTransparency = 0
	centerText.Text = text
	pcall(fitPopupText, text)
	centerText.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	centerText.TextTransparency = 0
	if strokeCol then
		local str = centerText:FindFirstChildOfClass("UIStroke")
		if str then str.Color = strokeCol str.Transparency = 0 end
	end

	centerRays.Visible = hasRays or false
	if hasRays and color then
		centerRays.ImageColor3 = color
	end

	centerPopup.Visible = true
	centerPopup.Position = UDim2.fromScale(0.5, 0.38)
	if noPop then
		-- v80: a popup carried over a respawn continues at its settled size instead of popping in a second time
		centerScale.Scale = HS()
	else
		centerScale.Scale = 0.2 * HS()

		playPopup(TweenService:Create(centerScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.15 * HS(),
		}))

		task.delay(0.13, function()
			if my ~= popupSeq then return end
			playPopup(TweenService:Create(centerScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Scale = HS(),
			}))
		end)
	end

	duration = duration or 1.8
	task.delay(duration, function()
		if my ~= popupSeq then return end
		playPopup(TweenService:Create(centerScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Scale = 1.4 * HS(),
		}))
		local fadeTw = playPopup(TweenService:Create(centerText, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {
			TextTransparency = 1,
		}))
		if centerSub.Visible then playPopup(TweenService:Create(centerSub, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { TextTransparency = 1 })) end
		fadeTw.Completed:Connect(function()
			if my ~= popupSeq then return end
			centerPopup.Visible = false
			centerScale.Scale = 0.1
			centerRays.Visible = false
			centerSub.Visible = false
		end)
	end)
end

-- =========================================================================
-- 4. KILL FEED & ELIMINATION TOASTS (TOP RIGHT)
-- =========================================================================
local killFeedContainer = new("Frame", {
	Name = "KillFeedContainer",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -20, 0, 16),
	Size = UDim2.new(0, 320, 0, 300),
	BackgroundTransparency = 1,
	ZIndex = 30,
	Parent = screen,
})

local killFeedLayout = new("UIListLayout", {
	FillDirection = Enum.FillDirection.Vertical,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	VerticalAlignment = Enum.VerticalAlignment.Top,
	Padding = UDim.new(0, 8),
	Parent = killFeedContainer,
})

local function addKillFeedToast(message, isWater, kind)
	local toast = new("Frame", {
		Name = "KillToast",
		Size = UDim2.new(0, 300, 0, 44),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 31,
		Parent = killFeedContainer,
	})
	corner(toast, 14)
	stroke(toast, 3.5, Color3.fromRGB(17, 17, 21))
	
	local toastGrad = gradient(toast, isWater and {
		{0, Color3.fromRGB(255, 255, 255)},
		{1, Color3.fromRGB(210, 240, 255)},
	} or {
		{0, Color3.fromRGB(255, 255, 255)},
		{1, Color3.fromRGB(255, 225, 230)},
	})
	
	local badge = new("Frame", {
		Position = UDim2.fromOffset(5, 5),
		Size = UDim2.fromOffset(34, 34),
		BackgroundColor3 = (kind == "gift" and Color3.fromRGB(255, 196, 40)) or (kind == "bag" and Color3.fromRGB(79, 170, 248)) or (isWater and Color3.fromRGB(30, 160, 250)) or Color3.fromRGB(255, 55, 80),
		BorderSizePixel = 0,
		ZIndex = 32,
		Parent = toast,
	})
	corner(badge, 10)
	stroke(badge, 2, Color3.fromRGB(17, 17, 21))
	
	local badgeIcon = new("ImageLabel", {
		Name = "SopIcon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(28, 28),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = sopIcon((kind == "gift" and "hud_gift") or (kind == "bag" and "ui_info") or (isWater and "hud_splash") or "hud_ko"),
		ZIndex = 33,
		Parent = badge,
	})
	
	local toastLabel = new("TextLabel", {
		Position = UDim2.new(0, 46, 0, 0),
		Size = UDim2.new(1, -52, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = message,
		TextColor3 = Color3.fromRGB(30, 30, 40),
		TextSize = 15,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 32,
		Parent = toast,
	})
	new("UITextSizeConstraint", {
		MaxTextSize = 15,
		MinTextSize = 11,
		Parent = toastLabel,
	})
	textStroke(toastLabel, 2, Color3.fromRGB(255, 255, 255))
	
	-- Animation slide in
	local toastScale = new("UIScale", {
		Scale = 0.5,
		Parent = toast,
	})
	TweenService:Create(toastScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
	
	-- Auto fade out
	task.delay(3.8, function()
		if not toast.Parent then return end
		local tw = TweenService:Create(toastScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Scale = 0.1,
		})
		tw:Play()
		tw.Completed:Connect(function()
			toast:Destroy()
		end)
	end)
end

-- =========================================================================
-- 5. BOTTOM WATER HAZARD BAR
-- =========================================================================
local waterBarBg = new("Frame", {
	Name = "WaterLevelBar",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 24, 0.5, 0),
	Size = UDim2.new(0, 46, 0, 240),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	ClipsDescendants = false,
	Visible = false,
	ZIndex = 25,
	Parent = screen,
})
corner(waterBarBg, 18)
stroke(waterBarBg, 4.5, Color3.fromRGB(17, 17, 21))

local waterTrack = new("Frame", {
	Name = "Track",
	Position = UDim2.fromOffset(5, 5),
	Size = UDim2.new(1, -10, 1, -10),
	BackgroundColor3 = Color3.fromRGB(225, 240, 255),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 26,
	Parent = waterBarBg,
})
corner(waterTrack, 14)

local waterFill = new("Frame", {
	Name = "Fill",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 0),
	BackgroundColor3 = Color3.fromRGB(40, 190, 255),
	BorderSizePixel = 0,
	ZIndex = 27,
	Parent = waterTrack,
})
corner(waterFill, 14)
gradient(waterFill, {
	{0, Color3.fromRGB(110, 225, 255)},
	{0.6, Color3.fromRGB(30, 160, 255)},
	{1, Color3.fromRGB(10, 100, 220)},
}, 90)

local waterText = new("TextLabel", {
	Name = "WaterText",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 8),
	Size = UDim2.new(1, 70, 0, 22),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "WATER 0%",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 16,
	TextScaled = true,
	ZIndex = 28,
	Parent = waterBarBg,
})
textStroke(waterText, 3.5, Color3.fromRGB(15, 15, 20))

-- =========================================================================
-- 6. GRAND VICTORY / WINNER SHOWCASE MODAL
-- =========================================================================
local winnerBackdrop = new("Frame", {
	Name = "WinnerBackdrop",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(10, 14, 28),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 60,
	Parent = screen,
})

local winnerModal = new("Frame", {
	Name = "WinnerModal",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0, 560, 0, 420),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	ClipsDescendants = false,
	Visible = false,
	ZIndex = 61,
	Parent = screen,
})
corner(winnerModal, 24)
stroke(winnerModal, 5.5, Color3.fromRGB(17, 17, 21))

local winnerModalScale = new("UIScale", {
	Scale = 0.5,
	Parent = winnerModal,
})

-- Winner Modal Header
local winnerHeader = new("Frame", {
	Name = "Header",
	Position = UDim2.fromOffset(7, 7),
	Size = UDim2.new(1, -14, 0, 76),
	BackgroundColor3 = Color3.fromRGB(255, 205, 30),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 62,
	Parent = winnerModal,
})
corner(winnerHeader, 18)
stroke(winnerHeader, 4, Color3.fromRGB(17, 17, 21))
gradient(winnerHeader, {
	{0, Color3.fromRGB(255, 235, 100)},
	{0.5, Color3.fromRGB(255, 200, 30)},
	{1, Color3.fromRGB(255, 160, 10)},
})
createRays(winnerHeader, Color3.fromRGB(255, 255, 255), 0.65, 18)

local winnerHeaderTitle = new("TextLabel", {
	Position = UDim2.fromOffset(0, 6),
	Size = UDim2.new(1, 0, 0, 38),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "ROUND VICTORY!",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 32,
	TextScaled = true,
	ZIndex = 63,
	Parent = winnerHeader,
})
textStroke(winnerHeaderTitle, 4.5, Color3.fromRGB(17, 17, 21))

local winnerHeaderSub = new("TextLabel", {
	Position = UDim2.fromOffset(0, 44),
	Size = UDim2.new(1, 0, 0, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "LAST PILLAR STANDING!",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 16,
	ZIndex = 63,
	Parent = winnerHeader,
})
textStroke(winnerHeaderSub, 3, Color3.fromRGB(17, 17, 21))

-- Winner Showcase Plate
local winnerShowcase = new("Frame", {
	Name = "Showcase",
	Position = UDim2.fromOffset(16, 94),
	Size = UDim2.new(1, -32, 0, 110),
	BackgroundColor3 = Color3.fromRGB(245, 248, 255),
	BorderSizePixel = 0,
	ZIndex = 62,
	Parent = winnerModal,
})
corner(winnerShowcase, 18)
stroke(winnerShowcase, 3.5, Color3.fromRGB(20, 22, 30))
gradient(winnerShowcase, {
	{0, Color3.fromRGB(255, 255, 255)},
	{1, Color3.fromRGB(230, 240, 255)},
})

local winnerCrownIcon = new("ImageLabel", {
	Name = "SopCrown",
	Position = UDim2.fromOffset(16, 15),
	Size = UDim2.fromOffset(80, 80),
	BackgroundTransparency = 1,
	ScaleType = Enum.ScaleType.Fit,
	Image = sopIcon("hud_crown"),
	Rotation = -8,
	ZIndex = 63,
	Parent = winnerShowcase,
})

local winnerNameLabel = new("TextLabel", {
	Name = "WinnerName",
	Position = UDim2.new(0, 105, 0, 16),
	Size = UDim2.new(1, -115, 0, 44),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "PlayerName",
	TextColor3 = Color3.fromRGB(25, 30, 45),
	TextSize = 32,
	TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 63,
	Parent = winnerShowcase,
})
textStroke(winnerNameLabel, 3, Color3.fromRGB(255, 255, 255))

local winnerDetailLabel = new("TextLabel", {
	Position = UDim2.new(0, 105, 0, 62),
	Size = UDim2.new(1, -115, 0, 32),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "Dominator of the Arena!",
	TextColor3 = Color3.fromRGB(110, 120, 145),
	TextSize = 18,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 63,
	Parent = winnerShowcase,
})

-- Reward Cards Container
local rewardsContainer = new("Frame", {
	Name = "RewardsRow",
	Position = UDim2.fromOffset(16, 216),
	Size = UDim2.new(1, -32, 0, 116),
	BackgroundTransparency = 1,
	ZIndex = 62,
	Parent = winnerModal,
})

local rewardsLayout = new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, 12),
	Parent = rewardsContainer,
})

local function createRewardCard(title, value, icon, rayColor)
	local card = new("Frame", {
		Name = "Reward_" .. title,
		Size = UDim2.new(0.31, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 63,
		Parent = rewardsContainer,
	})
	corner(card, 16)
	stroke(card, 3.5, Color3.fromRGB(17, 17, 21))
	
	local sun = createRays(card, rayColor, 0.45, 22)
	
	local cardIcon = new("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(48, 48),
		BackgroundTransparency = 1,
		Image = icon,
		ZIndex = 64,
		Parent = card,
	})
	
	local cardVal = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -26),
		Size = UDim2.new(1, -8, 0, 28),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = value,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextSize = 22,
		TextScaled = true,
		ZIndex = 65,
		Parent = card,
	})
	textStroke(cardVal, 3.5, Color3.fromRGB(17, 17, 21))
	
	local cardTitle = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.new(1, -8, 0, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = title,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextSize = 14,
		ZIndex = 65,
		Parent = card,
	})
	textStroke(cardTitle, 2.5, Color3.fromRGB(17, 17, 21))
	
	return card
end

local winCard = createRewardCard("VICTORY", "+1 WIN", "rbxassetid://86840153744187", Color3.fromRGB(255, 200, 40))
local coinCard = createRewardCard("COINS", "+100", "rbxassetid://106254793390209", Color3.fromRGB(120, 245, 60))
local xpCard = createRewardCard("PASS XP", "+250 XP", "rbxassetid://86840153744187", Color3.fromRGB(180, 120, 255))

-- Winner Claim / Close Button
local winnerCloseBtn = new("TextButton", {
	Name = "AwesomeBtn",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.new(0, 240, 0, 52),
	BackgroundColor3 = Color3.fromRGB(78, 225, 23),
	BorderSizePixel = 0,
	Font = Enum.Font.FredokaOne,
	Text = "AWESOME!",
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 26,
	AutoButtonColor = false,
	ZIndex = 65,
	Parent = winnerModal,
})
corner(winnerCloseBtn, 18)
stroke(winnerCloseBtn, 4.5, Color3.fromRGB(17, 17, 21))
textStroke(winnerCloseBtn, 4, Color3.fromRGB(17, 17, 21))
gradient(winnerCloseBtn, {
	{0, Color3.fromRGB(139, 255, 45)},
	{1, Color3.fromRGB(48, 205, 18)},
})
animateButton(winnerCloseBtn)

-- v55: a show/hide token so an old hide tween or an old 7 s timer can't close a newer modal; winnerShownAt lets
-- ResetToLobby (fired the same frame as Winner) leave the modal up instead of closing it instantly.
local winnerToken = 0
local winnerShownAt = -100
-- v80 (Tab): this script rebuilds RoundUI on every respawn (RespawnTime is 0.6 s, and Kangaroo/Tank/Seraph players are
-- respawned the moment a round ends or they die, to take the kit body off). The rebuild used to cut the ELIMINATED popup
-- off after 0.6 s and wipe the round-result card for a winner using one of those kits. A small memo in `shared`
-- (same client, survives the rebuild) lets the new build pick the popup / card up where it was.
local function roundMemo()
	local m = shared.SOP_RoundMemo
	if type(m) ~= "table" then m = {} shared.SOP_RoundMemo = m end
	return m
end
local function hideWinnerModal()
	if not winnerModal.Visible then return end
	pcall(function() roundMemo().winnerDismissedAt = os.clock() end)
	winnerToken += 1
	local my = winnerToken
	TweenService:Create(winnerBackdrop, TweenInfo.new(0.12), {BackgroundTransparency = 1}):Play()
	local tw = TweenService:Create(winnerModalScale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.5 * WF()})
	tw:Play()
	tw.Completed:Connect(function()
		if my ~= winnerToken then return end
		winnerModal.Visible = false
		winnerBackdrop.Visible = false
		winnerModalScale.Scale = 0.5 * WF()
	end)
end
winnerCloseBtn.MouseButton1Click:Connect(hideWinnerModal)

local function showWinnerModal(winnerNameText, carriedFrom)
	winnerToken += 1
	local my = winnerToken
	winnerShownAt = carriedFrom or os.clock()
	if not carriedFrom then
		pcall(function() local m = roundMemo() m.winnerAt = winnerShownAt m.winnerText = winnerNameText end)
	end
	-- v55: a draw gets its own header instead of "ROUND VICTORY / Dominator of the Arena!"
	local isDraw = type(winnerNameText) == "string" and string.find(string.upper(winnerNameText), "DRAW") ~= nil
	winnerHeaderTitle.Text = isDraw and "DRAW!" or "ROUND VICTORY!"
	winnerHeaderSub.Text = isDraw and "NOBODY WON THIS ROUND" or "LAST PILLAR STANDING!"
	winnerDetailLabel.Text = isDraw and "Too many survivors!" or "Dominator of the Arena!"
	winnerNameLabel.Text = isDraw and "DRAW!" or (winnerNameText or "No Winner")
	winnerBackdrop.Visible = true
	winnerBackdrop.BackgroundTransparency = 1
	winnerModal.Visible = true
	winnerModal.Position = UDim2.new(0.5, 0, 0.5, DP.panelOffsetY(420, WF(), screen))
	winnerModalScale.Scale = 0.5 * WF()

	if carriedFrom and os.clock() - carriedFrom > 0.4 then
		-- carried over a respawn after its pop-in: just show it settled
		winnerBackdrop.BackgroundTransparency = 0.45
		winnerModalScale.Scale = WF()
	else
		TweenService:Create(winnerBackdrop, TweenInfo.new(0.15), {BackgroundTransparency = 0.45}):Play()
		TweenService:Create(winnerModalScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = WF()}):Play()
	end
	-- v55: the reward cards pop in one after another (look-only)
	local cards = {}
	for _, c in ipairs(rewardsContainer:GetChildren()) do
		if c:IsA("GuiObject") then table.insert(cards, c) end
	end
	for i, c in ipairs(cards) do
		local sc = c:FindFirstChild("SopPopScale") or new("UIScale", { Name = "SopPopScale", Parent = c })
		sc.Scale = 0.4
		TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.08 + i * 0.06), {Scale = 1}):Play()
	end

	task.delay(math.max(1.5, 7 - (os.clock() - winnerShownAt)), function()
		if my == winnerToken and winnerModal.Visible then
			hideWinnerModal()
		end
	end)
end

-- =========================================================================
-- 7. EVENT CONNECTIONS & LOGIC
-- =========================================================================
local event = RS:WaitForChild("RoundUIEvent", 10)
if not event then return end

local skipEvent = RS:FindFirstChild("SkipVote")
skipBtn.MouseButton1Click:Connect(function()
	if skipEvent then skipEvent:FireServer() end
end)

local fighting = false
local lastInRoundAt = -100
local roundTotal, lastAlive = nil, nil -- v82: fighters at the start of the round / still in it, for your placing
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if player:GetAttribute("InRound") ~= true then lastInRoundAt = os.clock() end
end)

local function bindCharacter(char)
	local hum = char and char:WaitForChild("Humanoid", 5)
	if hum then
		hum.Died:Connect(function()
			-- v55: your own elimination gets a clear moment (look-only)
			if fighting and (player:GetAttribute("InRound") == true or os.clock() - lastInRoundAt < 2) then
				-- v82: your placing under it (the alive count still includes you here: the server's new count comes after)
				local sub, subCol = nil, nil
				if lastAlive and roundTotal and lastAlive >= 2 then
					local place = math.min(lastAlive, roundTotal)
					sub = "#" .. place .. " OF " .. roundTotal
					if place == 2 then sub = "SO CLOSE! #2 OF " .. roundTotal subCol = Color3.fromRGB(255, 215, 60)
					elseif place == 3 then subCol = Color3.fromRGB(255, 215, 60) end
				end
				pcall(triggerCenterPopup, "ELIMINATED!", Color3.fromRGB(255, 70, 85), Color3.fromRGB(17, 17, 21), 1.8, false, false, sub, subCol)
				pcall(function() local m = roundMemo() m.elimAt = os.clock() m.elimSub = sub m.elimSubCol = subCol end) -- v80: survives the 0.6 s respawn rebuild
				sfx("KO", 0.5)
			end
			fighting = false
			matchStatusContainer.Visible = false
			waterBarBg.Visible = false
		end)
	end
end
if player.Character then bindCharacter(player.Character) end
player.CharacterAdded:Connect(bindCharacter)

-- v229 (Nguyen 9:45 PM: the last person to hit you gets the kill, no time limit): the kill feed names who knocked them off.
-- Reads the server's LastHitBy on every fighter's body (players and bots), remembers it per name for this life, and turns
-- "<name> was eliminated! " into "<name> was knocked off by <hitter>!". Cleared when the server wipes the record, after
-- the toast, and on a new round / the lobby. Nobody hit them this life -> the original message, unchanged.
local v229Feed = {}
do
	local hits = {} -- [victim name as the kill feed writes it] = hitter name as the kill feed would write it
	local hooked = setmetatable({}, { __mode = "k" })
	local function feedName(model)
		local plr = Players:GetPlayerFromCharacter(model)
		if plr then return plr.Name end
		return model:GetAttribute("BotName") or model.Name
	end
	local function hitterName(n)
		if Players:FindFirstChild(n) then return n end
		local bots = workspace:FindFirstChild("Bots")
		local m = bots and bots:FindFirstChild(n)
		return (m and m:GetAttribute("BotName")) or n
	end
	local function hook(model)
		if hooked[model] or not model:IsA("Model") then return end
		hooked[model] = true
		local function read()
			local who = feedName(model)
			local n = model:GetAttribute("LastHitBy")
			if type(n) == "string" and n ~= "" then
				local hn = hitterName(n)
				if hn ~= who then hits[who] = hn end
			elseif model:GetAttribute("LastHitTime") == nil then
				hits[who] = nil -- the server wiped this life's record
			end
		end
		pcall(function() -- never let the kill-feed helper take the round UI down
			model:GetAttributeChangedSignal("LastHitTime"):Connect(read)
			if model:GetAttribute("LastHitBy") then read() end
		end)
	end
	local function hookPlayer(p)
		if p.Character then hook(p.Character) end
		p.CharacterAdded:Connect(hook)
	end
	pcall(function()
		Players.PlayerAdded:Connect(hookPlayer)
		for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
	end)
	local function hookBots(f)
		if f.Name ~= "Bots" then return end
		for _, b in ipairs(f:GetChildren()) do hook(b) end
		f.ChildAdded:Connect(hook)
	end
	pcall(function()
		if workspace:FindFirstChild("Bots") then hookBots(workspace.Bots) end
		workspace.ChildAdded:Connect(function(c) if c.Name == "Bots" then hookBots(c) end end)
	end)
	function v229Feed.rewrite(text)
		if type(text) ~= "string" then return text end
		local who, rest = string.match(text, "^(.-) was eliminated! (.*)$")
		if not who or rest ~= "" then return text end -- "left" etc.: as before
		local okB, by = pcall(function() return hits[who] end)
		if not okB then by = nil end
		hits[who] = nil
		if not by then return text end
		return who .. " was knocked off by " .. by .. "!"
	end
	function v229Feed.reset() table.clear(hits) end
end

event.OnClientEvent:Connect(function(action, text)
	if action == "Intermission" or action == "ResetToLobby" then v229Feed.reset() end -- v229: a new life for everyone
	if action == "Intermission" then
		fighting = false
		matchStatusContainer.Visible = false
		waterBarBg.Visible = false
		if os.clock() - winnerShownAt > 6 then hideWinnerModal() end -- v55: don't cut a just-shown result short
		
		barTitle.Text = "INTERMISSION"
		barMsg.Text = text or "Waiting for players..."
		bannerHeader.BackgroundColor3 = Color3.fromRGB(40, 180, 255)
		headerGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(110, 215, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 145, 245)),
		})
		showBanner(true)
		
	elseif action == "Countdown" then
		if not fighting then
			if text == "" then
				showBanner(false)
			elseif text == "GO!" or text == "3" or text == "2" or text == "1" then
				local col = text == "GO!" and Color3.fromRGB(60, 255, 100) or Color3.fromRGB(255, 210, 40)
				triggerCenterPopup(text, col, Color3.fromRGB(17, 17, 21), 0.85, true)
				if text == "GO!" then sfx("Success", 0.6) else sfx("Beep", 0.4) end
			else
				barTitle.Text = "ROUND STARTING!"
				barMsg.Text = text or ""
				bannerHeader.BackgroundColor3 = Color3.fromRGB(255, 160, 20)
				headerGrad.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 215, 60)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 140, 10)),
				})
				showBanner(true)
			end
		end
		
	elseif action == "RoundBanner" then
		triggerCenterPopup("FIGHT!", Color3.fromRGB(255, 75, 95), Color3.fromRGB(17, 17, 21), 1.6, true)
		sfx("Whoosh", 0.55)
		
	elseif action == "RoundStart" then
		fighting = true
		roundTotal, lastAlive = nil, nil
		showBanner(false)
		matchStatusContainer.Visible = true
		waterBarBg.Visible = false
		waterFill.Size = UDim2.new(0, 0, 1, 0)
		updateTimerVisual(60)
		
	elseif action == "TimerUpdate" then
		if fighting then
			matchStatusContainer.Visible = true
			updateTimerVisual(text)
		end
		
	elseif action == "AliveCount" then
		if text then
			local num = text:match("^(%d+)") or text
			local n = tonumber(num)
			if n and fighting then lastAlive = n if not roundTotal then roundTotal = n end end
			aliveLabel.Text = num .. " ALIVE"
			punchAliveCard()
		end
		
	elseif action == "SuddenDeath" then
		triggerCenterPopup("SUDDEN DEATH!", Color3.fromRGB(255, 45, 65), Color3.fromRGB(17, 17, 21), 2.2, true)
		sfx("Rare", 0.5)
		waterBarBg.Visible = (player:GetAttribute("InRound") == true) and fighting
		waterFill.Size = UDim2.new(1, 0, 0, 0)
		
	elseif action == "WaterRising" then
		triggerCenterPopup("WATER IS RISING!", Color3.fromRGB(40, 190, 255), Color3.fromRGB(17, 17, 21), 2.2, true)
		waterBarBg.Visible = (player:GetAttribute("InRound") == true) and fighting
		
	elseif action == "WaterLevel" then
		local pct = tonumber(text) or 0
		waterBarBg.Visible = (player:GetAttribute("InRound") == true) and fighting
		TweenService:Create(waterFill, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
			Size = UDim2.new(1, 0, math.clamp(pct / 100, 0, 1), 0),
		}):Play()
		waterText.Text = "WATER " .. pct .. "%"
		
	elseif action == "KillFeed" then
		if text then
			addKillFeedToast(v229Feed.rewrite(text), false) -- v229: "... was knocked off by <hitter>!"
			sfx("KO", 0.45)
		end
		
	elseif action == "WaterDeath" then
		if text then
			addKillFeedToast(text, true)
			sfx("Splash", 0.5)
		end
		
	elseif action == "ItemReceived" then
		if text then
			addKillFeedToast(text, false, "gift")
			sfx("Unlock", 0.4)
		end

	elseif action == "BackpackFull" then -- v60: 20-item cap
		if text then addKillFeedToast(text, false, "bag") end
		
	elseif action == "Winner" then
		fighting = false
		matchStatusContainer.Visible = false
		waterBarBg.Visible = false
		showWinnerModal(text or "Winner!")
		sfx("Victory", 0.6)
		
	elseif action == "ResetToLobby" then
		fighting = false
		matchStatusContainer.Visible = false
		waterBarBg.Visible = false
		showBanner(false)
		-- v55: the server fires ResetToLobby in the same frame as Winner; closing here made the modal flash for a frame.
		-- A modal shown in the last 6 s stays up (its own 7 s timer or AWESOME! closes it).
		if os.clock() - winnerShownAt > 6 then hideWinnerModal() end
		
	elseif action == "SkipVoteUpdate" then
		skipBtn.Text = "SKIP (" .. (text or "0") .. ")"
	end
end)

-- v80 (Tab): pick up a popup / result card the previous build (destroyed by the respawn above) was still showing.
-- RoundPopupSkin (StarterPlayerScripts, never rebuilt) also notes every "Winner" event in the memo, in case the old
-- build was removed before its own handler ran. (0.1 s later, so RoundPopupSkin has skinned this build first.)
task.delay(0.1, function()
	local ok, err = pcall(function()
		local m = shared.SOP_RoundMemo
		if type(m) ~= "table" then return end
		local now = os.clock()
		local wAt, wText = m.winnerAt, m.winnerText
		if m.evWinnerAt and (not wAt or m.evWinnerAt > wAt + 1) then wAt, wText = m.evWinnerAt, m.evWinnerText end
		local dismissed = m.winnerDismissedAt and wAt and m.winnerDismissedAt >= wAt
		if wAt and not dismissed and now - wAt < 5.5 and not winnerModal.Visible then
			showWinnerModal(wText or "Winner!", wAt)
		elseif m.elimAt and now - m.elimAt < 1.5 and not centerPopup.Visible then
			triggerCenterPopup("ELIMINATED!", Color3.fromRGB(255, 70, 85), Color3.fromRGB(17, 17, 21), math.max(0.4, 1.8 - (now - m.elimAt)), false, true, m.elimSub, m.elimSubCol)
		end
	end)
	if not ok then warn("[RoundUI] v80 carry-over: " .. tostring(err)) end
end)
