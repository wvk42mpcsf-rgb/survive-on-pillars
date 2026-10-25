--__UIWRAP__
local __ok, __err = pcall(function()
-- QuestsGUI Builder v12 — CandyTheme unified design system
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui"):WaitForChild("QuestsGUI", 10) or game:GetService("StarterGui"):WaitForChild("QuestsGUI")
if not gui:IsA("ScreenGui") then return end

gui.Enabled = true
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 20
for _, c in ipairs(gui:GetChildren()) do
	if c ~= script then c:Destroy() end
end

local T = require(RS:WaitForChild("CandyTheme"))

local PANEL_W = 360
local PANEL_H = 490
local TAB_W = 34
local TAB_H = 78
local CASH_ICON = T.Icons.Coin
local HIDDEN_X = PANEL_W
local SHOWN_X = 0

local DP = require(RS:WaitForChild("DeviceProfile")) -- device fit (Tab)
local container = T.new("Frame", {
	Name = "Container", AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, HIDDEN_X, 0.5, 0), Size = UDim2.new(0, PANEL_W + TAB_W, 0, PANEL_H),
	BackgroundTransparency = 1, ZIndex = 2, Parent = gui,
})
local qScale = Instance.new("UIScale")
qScale.Name = "DeviceScale"
qScale.Parent = container
local isOpen = false
local function qFit()
	-- phones (v9): the quest list scrolls, so make the panel shorter instead of shrinking it below HudScale
	local avail = DP.Viewport.Y - DP.TopInset - DP.Safe.Bottom - 2 * DP.Margin
	local ph = PANEL_H
	if DP.IsPhone then ph = math.floor(math.clamp(avail / DP.HudScale, 300, PANEL_H)) end
	container.Size = UDim2.new(0, PANEL_W + TAB_W, 0, ph)
	local s = math.min(DP.HudScale, avail / ph)
	qScale.Scale = s
	return s, ph
end
local function qPos(state)
	local s, ph = qFit()
	-- hidden: push the panel past the device safe-area strip too, or its edge peeks out on notched phones
	return UDim2.new(1, state and SHOWN_X or (HIDDEN_X * s + DP.Safe.Right + 8), 0.5, DP.panelOffsetY(ph, s, gui))
end
container.Position = qPos(false)
DP.Changed:Connect(function() container.Position = qPos(isOpen) end)

-- Tab handle
local tab = T.new("TextButton", {
	Name = "Tab", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
	Size = UDim2.new(0, TAB_W, 0, TAB_H), BackgroundColor3 = T.Purple, BorderSizePixel = 0,
	AutoButtonColor = false, Text = "", ZIndex = 3, Parent = container,
})
T.corner(tab, 10)
T.stroke(tab, 4)
T.gradient(tab, {T.PurpleHi, T.Purple}, 90)

local chevFrame = T.new("Frame", {
	BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(20, 22), ZIndex = 4, Parent = tab,
})
local function makeBar(name)
	return T.new("Frame", {
		Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(5, 16),
		BackgroundColor3 = T.TextLight, BorderSizePixel = 0, ZIndex = 5, Parent = chevFrame,
	})
end
local barTop = makeBar("Top")
local barBot = makeBar("Bot")
local function setChevron(pointLeft)
	if pointLeft then
		barTop.Position = UDim2.new(0.5, 2, 0.5, -5); barTop.Rotation = 40
		barBot.Position = UDim2.new(0.5, 2, 0.5, 5); barBot.Rotation = -40
	else
		barTop.Position = UDim2.new(0.5, -2, 0.5, -5); barTop.Rotation = -40
		barBot.Position = UDim2.new(0.5, -2, 0.5, 5); barBot.Rotation = 40
	end
end
setChevron(true)

-- Outer panel
local outer = T.new("Frame", {
	Name = "Outer", Position = UDim2.new(0, TAB_W, 0, 0), Size = UDim2.new(0, PANEL_W, 1, 0),
	BackgroundColor3 = T.Grape, BorderSizePixel = 0, ZIndex = 2, Parent = container,
})
T.corner(outer, 18)
T.stroke(outer, 4)
T.gradient(outer, {Color3.fromRGB(52, 40, 100), Color3.fromRGB(36, 26, 72)}, 90)

-- Title strip
local titleBar = T.new("Frame", {
	Name = "TitleBar", Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 52),
	BackgroundColor3 = T.Purple, BorderSizePixel = 0, ZIndex = 3, Parent = outer,
})
T.corner(titleBar, 10)
T.stroke(titleBar, 3)
T.gradient(titleBar, {T.PurpleHi, T.Purple}, 90)
local titleLbl = T.new("TextLabel", {
	Position = UDim2.new(0, 10, 0, 6), Size = UDim2.new(1, -20, 1, -12), BackgroundTransparency = 1,
	Font = T.FontTitle, Text = "DAILY QUESTS", TextColor3 = T.TextLight, TextScaled = true, ZIndex = 4, Parent = titleBar,
})
T.new("UITextSizeConstraint", {MaxTextSize = 26, MinTextSize = 8, Parent = titleLbl})
T.tstroke(titleLbl, 2.5)

-- Inner content
local inner = T.new("Frame", {
	Name = "Inner", Position = UDim2.fromOffset(10, 70), Size = UDim2.new(1, -20, 1, -80),
	BackgroundColor3 = Color3.fromRGB(46, 32, 90), BorderSizePixel = 0, ZIndex = 3, Parent = outer,
})
T.corner(inner, 10)
T.stroke(inner, 3)
T.gradient(inner, {Color3.fromRGB(70, 48, 130), Color3.fromRGB(46, 32, 90)}, 90)

local scroll = T.new("ScrollingFrame", {
	Name = "Scroll", Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
	ScrollBarImageColor3 = T.Sky, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
	ZIndex = 4, Parent = inner,
})
T.new("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll})
T.new("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingRight = UDim.new(0, 2), Parent = scroll})

local function scaledLabel(parent, text, maxSize)
	local l = T.new("TextLabel", {
		BackgroundTransparency = 1, Font = T.FontTitle, Text = text, TextColor3 = T.TextLight,
		TextScaled = true, ZIndex = 7, Parent = parent,
	})
	T.new("UITextSizeConstraint", {MaxTextSize = maxSize or 20, MinTextSize = 6, Parent = l})
	return l
end

local function buildQuests(data)
	for _, c in ipairs(scroll:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	if not data or #data == 0 then
		local empty = scaledLabel(scroll, "No quests available", 18)
		empty.Size = UDim2.new(1, -8, 0, 30)
		return
	end
	for _, q in ipairs(data) do
		local claimed = q.claimed
		local done = (q.progress or 0) >= q.goal

		local cardOuter = T.new("Frame", {
			Name = "Quest_" .. q.id, Size = UDim2.new(1, -6, 0, 64),
			BackgroundColor3 = Color3.fromRGB(36, 26, 72), BorderSizePixel = 0, ZIndex = 5, Parent = scroll,
		})
		T.corner(cardOuter, 10)
		T.stroke(cardOuter, 3)
		T.gradient(cardOuter, {Color3.fromRGB(52, 40, 100), Color3.fromRGB(36, 26, 72)}, 90)

		-- Progress badge
		local badge = T.new("Frame", {
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0),
			Size = UDim2.fromOffset(66, 50), BorderSizePixel = 0, ZIndex = 6, Parent = cardOuter,
		})
		T.corner(badge, 8)
		T.stroke(badge, 3)
		local bHi, bBase
		if claimed then bHi, bBase = T.GrayHi, T.Gray
		elseif done then bHi, bBase = T.GreenHi, T.Green
		else bHi, bBase = T.RedHi, T.Red end
		badge.BackgroundColor3 = bBase
		T.gradient(badge, {bHi, bBase}, 90)
		local pText = scaledLabel(badge, (q.progress or 0) .. "/" .. q.goal, 22)
		pText.Size = UDim2.new(1, -8, 1, -8)
		pText.Position = UDim2.new(0, 4, 0, 4)
		T.tstroke(pText, 2.5)

		-- Task strip
		local taskStrip = T.new("Frame", {
			Position = UDim2.new(0, 76, 0.5, -25), Size = UDim2.new(1, -84, 0, 50),
			BackgroundColor3 = Color3.fromRGB(46, 32, 90), BorderSizePixel = 0, ZIndex = 6, Parent = cardOuter,
		})
		T.corner(taskStrip, 8)
		T.stroke(taskStrip, 3)
		T.gradient(taskStrip, {Color3.fromRGB(70, 48, 130), Color3.fromRGB(46, 32, 90)}, 90)

		local taskText = (q.desc and #q.desc > 0) and q.desc or q.name
		local descLbl = scaledLabel(taskStrip, taskText, 18)
		descLbl.Position = UDim2.new(0, 8, 0, 3)
		descLbl.Size = UDim2.new(1, -16, 0, 26)
		T.tstroke(descLbl, 2.5)

		-- Reward row
		local rRow = T.new("Frame", {
			BackgroundTransparency = 1, Position = UDim2.new(0, 8, 1, -19),
			Size = UDim2.new(1, -16, 0, 17), ZIndex = 7, Parent = taskStrip,
		})
		T.new("ImageLabel", {
			BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(17, 17), Image = CASH_ICON, ZIndex = 8, Parent = rRow,
		})
		local rewardStr = tostring(q.rewardCash) .. "   " .. q.rewardXP .. " XP   " .. q.rewardRolls .. " Rolls"
		local rText = scaledLabel(rRow, rewardStr, 13)
		rText.AnchorPoint = Vector2.new(0, 0.5)
		rText.Position = UDim2.new(0, 21, 0.5, 0)
		rText.Size = UDim2.new(1, -21, 1, 0)
		rText.TextColor3 = T.Gold
		rText.TextXAlignment = Enum.TextXAlignment.Left
		T.tstroke(rText, 2)

		if done and not claimed then
			local btn = T.new("TextButton", {
				BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 10, Parent = cardOuter,
			})
			btn.MouseButton1Click:Connect(function()
				local ev = RS:FindFirstChild("ClaimDailyQuest")
				if ev then ev:FireServer(q.id) end
			end)
		end
	end
end

local function setOpen(state)
	isOpen = state
	setChevron(not state)
	TweenService:Create(container,
		TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{Position = qPos(state)}):Play()
end
tab.MouseButton1Click:Connect(function() setOpen(not isOpen) end)

gui:SetAttribute("ToggleQuests", 0)
gui:GetAttributeChangedSignal("ToggleQuests"):Connect(function()
	setOpen(not isOpen)
end)

local updateEvent = RS:WaitForChild("DailyQuestUpdate", 5)
if updateEvent then
	updateEvent.OnClientEvent:Connect(function(data)
		buildQuests(data)
	end)
end

end)
if not __ok then game.ReplicatedStorage:SetAttribute('UIError', tostring(__err)) end
