local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end

-- hide Roblox's built-in SelfView (the blue eye button bottom-left)
task.spawn(function()
	local sg = game:GetService("StarterGui")
	pcall(function() sg:SetCoreGuiEnabled(Enum.CoreGuiType.SelfView, false) end)
end)

-- this LocalScript re-runs on every respawn; drop the ScreenGui the previous run left behind
-- (it is ResetOnSpawn=false), otherwise ITEM / "?" buttons stack up after each death (Tab)
for _, old in ipairs(pg:GetChildren()) do
	if old.Name == "ControlSystem" and old:IsA("ScreenGui") then old:Destroy() end
end
local screen = Instance.new("ScreenGui")
screen.Name = "ControlSystem"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = 220
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = pg
-- [lane C] SOPActionHUD owns the touch item button when it is installed (night/modules/ActionHUD)
local function hudOwnsTouch() return pg:FindFirstChild("SOPActionHUD") ~= nil end

local function corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 14)
	c.Parent = parent
	return c
end

local function stroke(parent, thickness, color, mode)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 3
	s.Color = color or Color3.new(0, 0, 0)
	s.ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function label(parent, text, size, color)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.Text = text
	l.TextSize = size or 14
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.Parent = parent
	return l
end

local function makeButton(name, pos, size, color, text, icon)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AnchorPoint = Vector2.new(1, 1)
	btn.Position = pos
	btn.Size = size
	btn.BackgroundColor3 = color
	btn.BackgroundTransparency = 0.15
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.FredokaOne
	btn.Text = ""
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.TextSize = 14
	btn.AutoButtonColor = false
	btn.Parent = screen
	corner(btn, 18)
	stroke(btn, 3, Color3.new(0, 0, 0))

	local glow = Instance.new("UIGradient")
	glow.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1, color:Lerp(Color3.new(1, 1, 1), 0.35)),
	})
	glow.Rotation = 45
	glow.Parent = btn

	if icon then
		local iconLabel = label(btn, icon, 26)
		iconLabel.Name = "ButtonIcon"
		iconLabel.Size = UDim2.fromScale(1, 0.5)
		iconLabel.Position = UDim2.fromScale(0, 0.36)
	end
	if text then
		local textLabel = label(btn, text, 12, Color3.new(1, 1, 1))
		textLabel.Name = "ButtonText"
		textLabel.Size = UDim2.fromScale(1, 0.22)
		textLabel.Position = UDim2.fromScale(0, 0.74)
	end

	btn.MouseButton1Down:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.08, Enum.EasingStyle.Quad), {Size = (function() local z = btn:GetAttribute("DP_Size") or size return UDim2.new(z.X.Scale, z.X.Offset * 0.92, z.Y.Scale, z.Y.Offset * 0.92) end)()}):Play()
	end)
	btn.MouseButton1Up:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = btn:GetAttribute("DP_Size") or size}):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {Size = btn:GetAttribute("DP_Size") or size}):Play()
	end)

	return btn
end

-- Touch item button (Roblox built-in still handles movement and jumping)
local itemBtn = makeButton("TouchItemButton", UDim2.new(1, -16, 1, -16), UDim2.fromOffset(72, 72), Color3.fromRGB(255, 130, 40), "ITEM", "✦")
itemBtn.Visible = false
local itemBtnText = itemBtn:FindFirstChild("ButtonText")

-- v227 (Tab, Oct 13 2026): the "?" CONTROLS button, its guide panel and the F1 key were removed at Nguyen's request
-- ("yeah make that gone too"). The original script is kept inert in ServerStorage.SOPv227_Removed.ControlSystem_v226.

-- Item use
local itemDebounce = false
local function useItem()
	if itemDebounce then return end
	itemDebounce = true
	task.delay(0.35, function() itemDebounce = false end)

	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not tool then
		local backpack = player:FindFirstChild("Backpack")
		tool = backpack and backpack:FindFirstChildOfClass("Tool")
		if tool and char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum:EquipTool(tool) end
		end
	end
	if tool then
		-- v97 (Tab, item overhaul): the new items (ItemId attribute) read this button as press / hold / release through
		-- ItemClient (_G.SOPItemInput), so a Bow can be drawn and aimed while you hold ITEM. tool:Activate() only fires
		-- "pressed" (never "released"), which left a draw stuck on screen.
		if tool:GetAttribute("ItemId") and _G.SOPItemInput then return end
		pcall(function() tool:Activate() end)
	end
end

itemBtn.Activated:Connect(useItem)

-- v97: press / hold / release on the ITEM button and the X key for the new items
local function heldItem()
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	return (tool and tool:GetAttribute("ItemId")) and tool or nil
end
local heldInput = nil
itemBtn.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	if heldItem() and _G.SOPItemInput then
		heldInput = input
		_G.SOPItemInput(true)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if heldInput and input == heldInput then
		heldInput = nil
		if _G.SOPItemInput then _G.SOPItemInput(false) end
	elseif input.KeyCode == Enum.KeyCode.X and _G.SOPItemInput and heldItem() then
		_G.SOPItemInput(false)
	end
end)

-- Dynamic tool display
local desktopHintText, gamepadHintText
local function getTool()
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not tool then
		local backpack = player:FindFirstChild("Backpack")
		tool = backpack and backpack:FindFirstChildOfClass("Tool")
	end
	return tool
end

local mobileItemHint -- created further down
local function refreshToolUI()
	local tool = getTool()
	local toolName = tool and tool.Name or ""
	-- touch: the ITEM button (and its hint) only show while there is an item to use; with no Tool,
	-- pressing it did nothing anyway (lobby). Layout-only change (Tab)
	local showItem = UserInputService.TouchEnabled and tool ~= nil and not hudOwnsTouch()
	itemBtn.Visible = showItem
	if mobileItemHint then mobileItemHint.Visible = showItem end
	if itemBtnText then
		itemBtnText.Text = toolName ~= "" and toolName or "ITEM"
	end
	local desktopUse = toolName ~= "" and ("Click / X Use " .. toolName) or "Click / X Use Item"
	local gamepadUse = toolName ~= "" and ("X Use " .. toolName) or "X Use Item"
	if desktopHintText then desktopHintText.Text = desktopUse end
	if gamepadHintText then gamepadHintText.Text = gamepadUse end
end

-- v199 (Tab, iPad perf): this script now runs ONCE per session (it used to restart on every respawn); each body and each
-- Backpack is bound exactly once (no doubled connections).
local boundTool = setmetatable({}, { __mode = "k" })
local function bindToolEvents()
	local char = player.Character
	if char and not boundTool[char] then
		boundTool[char] = true
		char.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then refreshToolUI() end
		end)
		char.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") then refreshToolUI() end
		end)
	end
	local backpack = player:FindFirstChild("Backpack")
	if backpack and not boundTool[backpack] then
		boundTool[backpack] = true
		backpack.ChildAdded:Connect(function(child)
			if child:IsA("Tool") then refreshToolUI() end
		end)
		backpack.ChildRemoved:Connect(function(child)
			if child:IsA("Tool") then refreshToolUI() end
		end)
	end
end
player.CharacterAdded:Connect(function()
	task.defer(bindToolEvents)
	task.defer(refreshToolUI)
end)
if player.Character then
	bindToolEvents()
	refreshToolUI()
end
-- v199: a new Backpack can arrive after the new body, so bind it when it lands. A respawn still closes the help panel and
-- drops a held ITEM press, as when this script restarted on every respawn.
player.ChildAdded:Connect(function(c)
	if c:IsA("Backpack") then
		task.defer(bindToolEvents)
		task.defer(refreshToolUI)
	end
end)
player.CharacterAdded:Connect(function()
	heldInput = nil
end)

-- Desktop hints
local desktopHints = Instance.new("Frame")
desktopHints.Name = "DesktopHints"
desktopHints.AnchorPoint = Vector2.new(0.5, 1)
desktopHints.Position = UDim2.new(0.5, 0, 1, -16)
desktopHints.Size = UDim2.new(0, 380, 0, 36)
desktopHints.BackgroundColor3 = Color3.fromRGB(15, 17, 26)
desktopHints.BackgroundTransparency = 0.2
corner(desktopHints, 14)
stroke(desktopHints, 2, Color3.new(0, 0, 0))
desktopHintText = label(desktopHints, "", 14)
desktopHintText.Size = UDim2.fromScale(1, 1)
desktopHints.Visible = false
desktopHints.Parent = screen

-- Gamepad hints
local gamepadHints = Instance.new("Frame")
gamepadHints.Name = "GamepadHints"
gamepadHints.AnchorPoint = Vector2.new(0.5, 1)
gamepadHints.Position = UDim2.new(0.5, 0, 1, -16)
gamepadHints.Size = UDim2.new(0, 280, 0, 36)
gamepadHints.BackgroundColor3 = Color3.fromRGB(15, 17, 26)
gamepadHints.BackgroundTransparency = 0.2
corner(gamepadHints, 14)
stroke(gamepadHints, 2, Color3.new(0, 0, 0))
gamepadHintText = label(gamepadHints, "", 14)
gamepadHintText.Size = UDim2.fromScale(1, 1)
gamepadHints.Visible = false
gamepadHints.Parent = screen

-- Mobile contextual help text (above item button)
mobileItemHint = label(screen, "USE ITEM", 12, Color3.new(1, 1, 1))
mobileItemHint.Name = "MobileItemHint"
mobileItemHint.AnchorPoint = Vector2.new(1, 1)
mobileItemHint.Position = UDim2.new(1, -14, 1, -96)
mobileItemHint.Size = UDim2.new(0, 76, 0, 18)
mobileItemHint.Visible = false
mobileItemHint.Parent = screen


UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.X and not UserInputService.TouchEnabled and not UserInputService.GamepadEnabled then
		if heldItem() and _G.SOPItemInput then _G.SOPItemInput(true) else useItem() end
	end
end)

local function refresh()
	local touch = UserInputService.TouchEnabled
	local gamepad = UserInputService.GamepadEnabled
	local hasTool = getTool() ~= nil
	itemBtn.Visible = touch and hasTool and not hudOwnsTouch()
	mobileItemHint.Visible = touch and hasTool and not hudOwnsTouch()
	if touch then
		desktopHints.Visible = false
		gamepadHints.Visible = false
	elseif gamepad then
		desktopHints.Visible = false
		gamepadHints.Visible = true
	else
		desktopHints.Visible = false
		gamepadHints.Visible = false
	end
	refreshToolUI()
end

task.spawn(function()
	while screen.Parent do
		task.wait(0.5)
		if UserInputService.TouchEnabled and itemBtn.Visible ~= (getTool() ~= nil and not hudOwnsTouch()) then refreshToolUI() end
	end
end)

UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(refresh)
UserInputService:GetPropertyChangedSignal("GamepadEnabled"):Connect(refresh)
refresh()
