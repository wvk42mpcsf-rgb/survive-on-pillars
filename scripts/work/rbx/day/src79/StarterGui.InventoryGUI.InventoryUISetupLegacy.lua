-- InventoryUISetup v14 — Potions only, grid layout, Vide polish
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Vide = require(ReplicatedStorage:WaitForChild("Vide"))

local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 190

for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script")) then c:Destroy() end
end

local C = {
	White = Color3.fromRGB(255,255,255),
	NavBar = Color3.fromRGB(210,230,255),
	Panel = Color3.fromRGB(245,250,255),
	Card = Color3.fromRGB(235,245,255),
	CardHi = Color3.fromRGB(215,232,255),
	Navy = Color3.fromRGB(25,50,90),
	Sub = Color3.fromRGB(100,140,185),
	Blue = Color3.fromRGB(70,150,255),
	Sky = Color3.fromRGB(120,180,240),
	Green = Color3.fromRGB(46,200,110),
	GreenHi = Color3.fromRGB(80,230,140),
	Gold = Color3.fromRGB(245,185,45),
	GoldHi = Color3.fromRGB(255,215,80),
}

local function mk(className, props)
	local o = Instance.new(className)
	for k,v in pairs(props or {}) do o[k] = v end
	return o
end
local function corner(p, r) return mk("UICorner", {CornerRadius = UDim.new(0, r or 12), Parent = p}) end
local function stroke(p, t, col)
	return mk("UIStroke", {Thickness = t or 2, Color = col or C.Sky, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round, Parent = p})
end
local function grad(p, a, b, rot) return mk("UIGradient", {Color = ColorSequence.new(a, b or a), Rotation = rot or 90, Parent = p}) end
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

local function label(parent, props)
	local l = mk("TextLabel", {
		BackgroundTransparency = 1,
		Font = props.Font or Enum.Font.FredokaOne,
		Text = props.Text or "",
		TextColor3 = props.Color or C.Navy,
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
		mk("UIStroke", {Thickness = props.Stroke, Color = props.StrokeColor or C.Navy, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = l})
	end
	return l
end

local backdrop = mk("TextButton", {
	Name = "Backdrop", Size = UDim2.fromScale(1,1),
	BackgroundColor3 = Color3.fromRGB(0,0,0), BackgroundTransparency = 1,
	BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 1, Parent = gui,
})

local DP = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile")) -- device fit (Tab)
local main = mk("Frame", {
	Name = "Main", AnchorPoint = Vector2.new(0.5,0.5), Position = UDim2.fromScale(0.5,0.5),
	Size = UDim2.fromOffset(660, 500), BackgroundColor3 = C.White, BorderSizePixel = 0, ZIndex = 3, Parent = gui,
})
corner(main, 18)
stroke(main, 4, C.Sky)
local mainScale = mk("UIScale", {Scale = 0.8, Parent = main})
mk("UISizeConstraint", {MinSize=Vector2.new(0,0), MaxSize = Vector2.new(900, 650), Parent = main})

local header = mk("Frame", {
	Name = "Header", Size = UDim2.new(1,0,0,56), BackgroundColor3 = C.NavBar,
	BorderSizePixel = 0, ZIndex = 5, Parent = main,
})
corner(header, 18)
mk("Frame", {Position = UDim2.new(0,0,1,-12), Size = UDim2.new(1,0,0,12), BackgroundColor3 = C.NavBar, BorderSizePixel = 0, ZIndex = 5, Parent = header})
label(header, {Text = "Potions", Size = 22, Pos = UDim2.fromOffset(18,0), Dim = UDim2.new(0.5,0,1,0), X = Enum.TextXAlignment.Left, Z = 6})

local closeBtn = mk("TextButton", {
	Name = "Close", AnchorPoint = Vector2.new(1,0.5), Position = UDim2.new(1,-14,0.5,0),
	Size = UDim2.fromOffset(30,30), BackgroundColor3 = C.White, BorderSizePixel = 0,
	Text = "X", Font = Enum.Font.FredokaOne, TextSize = 16, TextColor3 = C.Navy,
	AutoButtonColor = false, ZIndex = 7, Parent = header,
})
corner(closeBtn, 8)
stroke(closeBtn, 2, C.Sky)

local scroll = mk("ScrollingFrame", {
	Name = "Scroll", Position = UDim2.fromOffset(14, 68), Size = UDim2.new(1, -28, 1, -78),
	BackgroundColor3 = C.Panel, BorderSizePixel = 0, ScrollBarThickness = 5, ScrollBarImageColor3 = C.Sky,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 6, Parent = main,
})
corner(scroll, 12)
stroke(scroll, 2.5, C.Sky)
mk("UIPadding", {PaddingTop = UDim.new(0,10), PaddingBottom = UDim.new(0,16), PaddingLeft = UDim.new(0,10), PaddingRight = UDim.new(0,10), Parent = scroll})

local potionDefs = {
	CashPotion = {name="Cash Potion", desc="Instantly grants 500 coins.", icon="💰"},
	XPPotion = {name="XP Potion", desc="Instantly grants 300 BP XP.", icon="⚡"},
	LuckPotion = {name="Luck Potion", desc="Next roll: guaranteed EPIC or better.", icon="🍀"},
	MythicLuckPotion = {name="Mythic Potion", desc="Next roll: guaranteed MYTHICAL or better.", icon="💎"},
	CelestialPotion = {name="Celestial Potion", desc="Next roll: GUARANTEED CELESTIAL blessing.", icon="👑"},
}
local potionCounts = {}

local function populate()
	for _, c in ipairs(scroll:GetChildren()) do
		if not c:IsA("UIPadding") then c:Destroy() end
	end
	local grid = mk("Frame", {
		Name = "PotionGrid", Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, ZIndex = 6, Parent = scroll,
	})
	mk("UIGridLayout", {CellSize = UDim2.new(0.32, -8, 0, 150), CellPadding = UDim2.new(0, 8, 0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid})
	local hasAny = false
	for _, potion in ipairs({"CashPotion","XPPotion","LuckPotion","MythicLuckPotion","CelestialPotion"}) do
		local def = potionDefs[potion]
		local count = potionCounts[potion] or 0
		if count > 0 then
			hasAny = true
			local card = mk("Frame", {
				Name = "Potion_" .. potion, BackgroundColor3 = C.Card, BorderSizePixel = 0, ZIndex = 7, Parent = grid,
			})
			corner(card, 12)
			stroke(card, 2, C.Sky)
			local iconPlate = mk("Frame", {
				AnchorPoint = Vector2.new(0.5,0), Position = UDim2.new(0.5,0,0,10),
				Size = UDim2.fromOffset(46,46), BackgroundColor3 = C.Blue, BorderSizePixel = 0, ZIndex = 8, Parent = card,
			})
			corner(iconPlate, 23)
			label(iconPlate, {Text = def.icon, Size = 26, Dim = UDim2.fromScale(1,1), Z = 9, Color = C.White})
			label(card, {Text = def.name, Size = 14, Pos = UDim2.fromOffset(6,60), Dim = UDim2.new(1,-12,0,20), Z = 9})
			label(card, {Text = def.desc, Size = 10, Color = C.Sub, Font = Enum.Font.FredokaOne, Pos = UDim2.fromOffset(6,82), Dim = UDim2.new(1,-12,0,34), X = Enum.TextXAlignment.Left, Y = Enum.TextYAlignment.Top, Wrap = true, Z = 9})
			local countLbl = label(card, {Text = "x" .. count, Size = 13, Color = C.Gold, Pos = UDim2.fromOffset(6,118), Dim = UDim2.fromOffset(40,18), X = Enum.TextXAlignment.Left, Z = 9})
			local useBtn = mk("TextButton", {
				Name = "Use", AnchorPoint = Vector2.new(1,1), Position = UDim2.new(1,-6,1,-6),
				Size = UDim2.fromOffset(48,26), BackgroundColor3 = C.Green, BorderSizePixel = 0,
				Text = "USE", Font = Enum.Font.FredokaOne, TextSize = 12, TextColor3 = C.White, AutoButtonColor = false, ZIndex = 10, Parent = card,
			})
			corner(useBtn, 8)
			stroke(useBtn, 1.5, C.Navy)
			grad(useBtn, C.GreenHi, C.Green, 90)
			useBtn.MouseButton1Click:Connect(function()
				local ev = ReplicatedStorage:FindFirstChild("UsePotion")
				if ev then ev:FireServer(potion) end
			end)
			animateHover(useBtn, 1, 1.08)
		end
	end
	if not hasAny then
		label(scroll, {Text = "No potions owned — find them in rounds!", Size = 13, Color = C.Sub, Font = Enum.Font.FredokaOne, Dim = UDim2.new(1,0,0,50), Z = 7})
	end
end

local potionUpdateEvent = ReplicatedStorage:WaitForChild("PotionUpdate", 5)
if potionUpdateEvent then
	potionUpdateEvent.OnClientEvent:Connect(function(data)
		if type(data) == "table" then
			for _, potion in ipairs(data or {}) do
				potionCounts[potion.id] = potion.count
			end
		end
		populate()
	end)
end

populate()

local scaleTarget = Vide.source(0.8)
local scaleSp
Vide.root(function()
	scaleSp = Vide.spring(function() return scaleTarget() end, 0.45, 0.7)
	scaleTarget(0.8)
end)
RunService.Heartbeat:Connect(function()
	-- phone: wider + shorter (the grid scrolls), so text is bigger (Tab)
	local fit, PH, PW = DP.panelFit(660, 500, 300, 820)
	main.Size = UDim2.fromOffset(PW, PH)
	mainScale.Scale = scaleSp() * fit
	main.Position = UDim2.new(0.5, 0, 0.5, DP.panelOffsetY(PH, fit, gui))
end)

local function hide()
	scaleTarget(0.8)
	task.delay(0.2, function() gui.Enabled = false end)
end

closeBtn.MouseButton1Click:Connect(hide)
-- console (Tab, v11): DeviceLayout fires DP_Close when B is pressed, so B gets the same animated close as the X
gui:SetAttribute("DP_CloseHook", true)
gui:GetAttributeChangedSignal("DP_Close"):Connect(hide)

backdrop.MouseButton1Click:Connect(hide)

gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled then
		populate()
		scaleTarget(1)
	end
end)
