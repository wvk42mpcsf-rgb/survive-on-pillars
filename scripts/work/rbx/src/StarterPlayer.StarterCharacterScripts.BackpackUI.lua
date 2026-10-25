--[[
	BACKPACK / HOTBAR UI  —  pure black & white, transparent, sinks into the bottom.
	LOCATION: StarterPlayer > StarterCharacterScripts
	Items: angled 3D thumbnails (ViewportFrame).
	Features: pulsing RED edge on equipped item, draining cooldown overlay (blocks clicks),
	hover name tooltip. Logic preserved: strict overflow, relink, hotkeys.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = {
	MaxHotbarSlots = 6,
	BackpackKey = Enum.KeyCode.Backquote,
	SlotSize = 76,
}

local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0)
local RED = Color3.fromRGB(255, 60, 60)

-- Maps a tool's display name to its server cooldown key
local CD_ALIAS = { GrappleHook = "Grapple", Swapper = "Swap", MagnetPull = "Pull" }
local function cdKeyFor(toolName)
	local n = string.gsub(toolName, "%s+", "")
	return CD_ALIAS[n] or n
end

local player = Players.LocalPlayer
local character = script:FindFirstAncestorWhichIsA("Model")
if not character or not character:FindFirstChild("Humanoid") then
	error("[BackpackUI] Place this in StarterPlayer > StarterCharacterScripts")
end
local humanoid = character:WaitForChild("Humanoid", 10)
if not humanoid then return end

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local playerGui = player:WaitForChild("PlayerGui")
for _, gui in ipairs(playerGui:GetChildren()) do
	if gui.Name == "BackpackHUD" then gui:Destroy() end
end

local function mk(cls, props)
	local o = Instance.new(cls)
	for k, v in pairs(props or {}) do o[k] = v end
	return o
end
local function corner(p, r) return mk("UICorner", {CornerRadius = UDim.new(0, r), Parent = p}) end
local function stroke(p, t, col, trans, mode)
	return mk("UIStroke", {
		Thickness = t,
		Color = col or WHITE,
		Transparency = trans or 0,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = p,
	})
end

local screenGui = mk("ScreenGui", {
	Name = "BackpackHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 5,
	Parent = playerGui,
})

-- ===== BOTTOM FADE =====
local fade = mk("Frame", {
	Name = "BottomFade",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 150),
	BackgroundColor3 = BLACK,
	BorderSizePixel = 0,
	ZIndex = 1,
	Parent = screenGui,
})
mk("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.45),
	}),
	Parent = fade,
})

-- ===== HOTBAR CONTAINER =====
local hotbarContainer = mk("Frame", {
	Name = "Hotbar",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 12),
	Size = UDim2.new(0, 0, 0, Config.SlotSize),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 3,
	Parent = screenGui,
})

mk("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 12),
	Parent = hotbarContainer,
})

-- ===== TOGGLE ARROW =====
local toggleBtn = mk("TextButton", {
	Name = "Toggle",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -80),
	Size = UDim2.fromOffset(44, 18),
	BackgroundColor3 = BLACK,
	BackgroundTransparency = 0.7,
	BorderSizePixel = 0,
	Text = "^",
	Font = Enum.Font.FredokaOne,
	TextSize = 14,
	TextColor3 = WHITE,
	AutoButtonColor = false,
	Visible = false,
	ZIndex = 4,
	Parent = screenGui,
})
corner(toggleBtn, 9)
stroke(toggleBtn, 1.5, WHITE, 0.5)

-- ===== OVERFLOW PANEL =====
local invContainer = mk("Frame", {
	Name = "Overflow",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -96),
	Size = UDim2.fromOffset(460, 300),
	BackgroundColor3 = BLACK,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 2,
	Parent = screenGui,
})
corner(invContainer, 16)
stroke(invContainer, 2, WHITE, 0.55)
local invScale = mk("UIScale", { Scale = 1, Parent = invContainer })

mk("TextLabel", {
	Position = UDim2.fromOffset(18, 8),
	Size = UDim2.new(1, -36, 0, 22),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "INVENTORY",
	TextColor3 = WHITE,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTransparency = 0.15,
	ZIndex = 3,
	Parent = invContainer,
})

local scrollFrame = mk("ScrollingFrame", {
	Name = "Scroll",
	Position = UDim2.fromOffset(12, 36),
	Size = UDim2.new(1, -24, 1, -48),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = WHITE,
	ScrollBarImageTransparency = 0.5,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 3,
	Parent = invContainer,
})
mk("UIGridLayout", {
	CellSize = UDim2.fromOffset(78, 78),
	CellPadding = UDim2.fromOffset(12, 12),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = scrollFrame,
})

-- ===== HOVER TOOLTIP (matches backpack scheme) =====
local tooltip = mk("Frame", {
	Name = "Tooltip",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromOffset(0, 0),
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundColor3 = BLACK,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 50,
	Parent = screenGui,
})
corner(tooltip, 8)
stroke(tooltip, 1.5, WHITE, 0.35)
mk("UIPadding", {
	PaddingLeft = UDim.new(0, 10),
	PaddingRight = UDim.new(0, 10),
	PaddingTop = UDim.new(0, 5),
	PaddingBottom = UDim.new(0, 5),
	Parent = tooltip,
})
local tooltipLabel = mk("TextLabel", {
	Name = "Label",
	BackgroundTransparency = 1,
	AutomaticSize = Enum.AutomaticSize.XY,
	Font = Enum.Font.FredokaOne,
	Text = "",
	TextColor3 = WHITE,
	TextSize = 14,
	ZIndex = 51,
	Parent = tooltip,
})

local function showTooltip(slot)
	if not slot.Tool then return end
	tooltipLabel.Text = string.upper(slot.Tool.Name)
	local absPos = slot.Button.AbsolutePosition
	local absSize = slot.Button.AbsoluteSize
	tooltip.Position = UDim2.fromOffset(absPos.X + absSize.X * 0.5, absPos.Y - 2)
	tooltip.Visible = true
end
local function hideTooltip()
	tooltip.Visible = false
end

-- ===== 3D THUMBNAIL RENDERER =====
local THUMB_DIR = Vector3.new(1.8, 1.4, -3.6).Unit
local THUMB_FOV = 26

-- world-axis-aligned bounding box. Model:GetBoundingBox() is pivot-aligned (it does
-- NOT change when you rotate the model), so we measure our own from all 8 part corners.
local function worldAABB(model)
	local min = Vector3.new(math.huge, math.huge, math.huge)
	local max = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local h = d.Size * 0.5
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local c = d.CFrame * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)
						min = Vector3.new(math.min(min.X, c.X), math.min(min.Y, c.Y), math.min(min.Z, c.Z))
						max = Vector3.new(math.max(max.X, c.X), math.max(max.Y, c.Y), math.max(max.Z, c.Z))
					end
				end
			end
		end
	end
	if min.X == math.huge then return Vector3.new(), Vector3.new() end
	return (min + max) * 0.5, max - min
end

local function renderThumb(view, tool)
	view:ClearAllChildren()

	-- build a clean Model from just the tool's parts (no scripts; safe to pivot)
	local model = Instance.new("Model")
	model.Name = tool.Name
	local hasPart = false
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") then
			local p = d:Clone()
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Parent = model
			hasPart = true
		end
	end
	if not hasPart then
		model:Destroy()
		return
	end
	model.Parent = view

	-- center the model's bounding box on the origin
	local center = worldAABB(model)
	model:PivotTo(model:GetPivot() + (Vector3.new() - center))

	-- if the longest axis points into the screen, rotate 90 so we see its full length
	-- instead of a tiny end-on view
	local _, size = worldAABB(model)
	if size.Z > size.X and size.Z > size.Y then
		model:PivotTo(CFrame.Angles(0, math.rad(90), 0) * model:GetPivot())
		local c2 = worldAABB(model)
		model:PivotTo(model:GetPivot() + (Vector3.new() - c2))
	end

	-- fit the camera distance to the item so every thumbnail reads the same size
	local _, size2 = worldAABB(model)
	local longest = math.max(size2.X, size2.Y, size2.Z)
	if longest <= 0 then longest = 1 end
	local dist = (longest * 0.5 * 1.3) / math.tan(math.rad(THUMB_FOV * 0.5))

	local cam = mk("Camera", { Parent = view })
	cam.FieldOfView = THUMB_FOV
	cam.CFrame = CFrame.lookAt(THUMB_DIR * dist, Vector3.new())
	view.CurrentCamera = cam
end

-- ===== SLOTS =====
local function createSlotUI(parentFrame, index, isHotbar)
	local button = mk("ImageButton", {
		Name = "Slot" .. index,
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(Config.SlotSize, Config.SlotSize),
		AutoButtonColor = false,
		LayoutOrder = index,
		ZIndex = 3,
		Parent = parentFrame,
	})
	corner(button, 12)
	local st = stroke(button, 1.5, WHITE, 0.45)

	local view = mk("ViewportFrame", {
		Name = "Thumb",
		Size = UDim2.fromScale(0.92, 0.92),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(255, 255, 255),
		LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(-0.4, -1, -0.6),
		ZIndex = 4,
		Parent = button,
	})

	-- Cooldown overlay: anchored at bottom, shrinks downward as cooldown drains
	local cdOverlay = mk("Frame", {
		Name = "Cooldown",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 8,
		Parent = button,
	})

	-- Countdown number shown over the cooldown fill
	local cdLabel = mk("TextLabel", {
		Name = "CooldownLabel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "",
		TextColor3 = WHITE,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Visible = false,
		ZIndex = 9,
		Parent = button,
	})
	mk("UIStroke", {Thickness = 2, Color = BLACK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = cdLabel})

	if isHotbar then
		mk("TextLabel", {
			Name = "Key",
			Position = UDim2.fromOffset(4, 2),
			Size = UDim2.fromOffset(14, 14),
			BackgroundTransparency = 1,
			Font = Enum.Font.FredokaOne,
			Text = tostring(index),
			TextColor3 = WHITE,
			TextSize = 11,
			TextTransparency = 0.25,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 5,
			Parent = button,
		})
	end

	local slotData = {Button = button, Stroke = st, View = view, Cooldown = cdOverlay, CooldownLabel = cdLabel, Tool = nil, onCooldown = false}

	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {BackgroundTransparency = 0.35}):Play()
		showTooltip(slotData)
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {BackgroundTransparency = 0.6}):Play()
		hideTooltip()
	end)

	button.MouseButton1Click:Connect(function()
		if slotData.onCooldown then return end
		if slotData.Tool then
			if slotData.Tool.Parent == character then
				humanoid:UnequipTools()
			else
				humanoid:EquipTool(slotData.Tool)
			end
		end
	end)
	return slotData
end

local hotbarSlots = {}
local invSlots = {}
local InventoryData = {}
local isInvOpen = false
local cooldowns = {}

for i = 1, Config.MaxHotbarSlots do
	hotbarSlots[i] = createSlotUI(hotbarContainer, i, true)
	hotbarSlots[i].Button.Visible = false
end

local function toggleInventory()
	isInvOpen = not isInvOpen
	toggleBtn.Text = isInvOpen and "v" or "^"
	if isInvOpen then
		invContainer.Visible = true
		local dps = invContainer:GetAttribute("DP_Scale") or 1 -- device fit (Tab)
		invScale.Scale = 0.9 * dps
		TweenService:Create(invScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = dps}):Play()
	else
		invContainer.Visible = false
		hideTooltip()
	end
end
toggleBtn.MouseButton1Click:Connect(toggleInventory)

local function applySlotVisual(slot, data)
	if data and data.Tool then
		local tool = data.Tool
		slot.Button.Visible = true
		slot.Tool = tool
		if not slot._renderedFor or slot._renderedFor ~= tool.Name then
			slot._renderedFor = tool.Name
			pcall(renderThumb, slot.View, tool)
		end
		if tool.Parent == character then
			slot.Button.BackgroundTransparency = 0.4
		else
			slot.Button.BackgroundTransparency = 0.6
		end
	else
		slot.Button.Visible = false
		slot.Tool = nil
		slot._renderedFor = nil
		slot.View:ClearAllChildren()
		slot.Cooldown.Visible = false
		slot.CooldownLabel.Visible = false
		slot.onCooldown = false
	end
end

local function refreshVisuals()
	if #InventoryData == 0 then
		hotbarContainer.Visible = false
		if isInvOpen then toggleInventory() end
		return
	end
	hotbarContainer.Visible = true

	for i = 1, Config.MaxHotbarSlots do
		applySlotVisual(hotbarSlots[i], InventoryData[i])
	end

	local overflowCount = math.max(0, #InventoryData - Config.MaxHotbarSlots)
	while #invSlots < overflowCount do
		table.insert(invSlots, createSlotUI(scrollFrame, Config.MaxHotbarSlots + #invSlots + 1, false))
	end
	for i, slot in ipairs(invSlots) do
		applySlotVisual(slot, InventoryData[Config.MaxHotbarSlots + i])
	end

	toggleBtn.Visible = (#InventoryData > Config.MaxHotbarSlots)
	if not toggleBtn.Visible and isInvOpen then toggleInventory() end
end

local function triggerSync()
	task.defer(function()
		local allTools = {}
		local backpack = player:FindFirstChild("Backpack")
		if backpack then
			for _, child in ipairs(backpack:GetChildren()) do
				if child:IsA("Tool") then table.insert(allTools, child) end
			end
		end
		for _, child in ipairs(character:GetChildren()) do
			if child:IsA("Tool") then table.insert(allTools, child) end
		end

		local assignedTools = {}
		for _, slot in ipairs(InventoryData) do
			if slot.Tool and not table.find(allTools, slot.Tool) then
				local found = false
				for _, liveTool in ipairs(allTools) do
					if liveTool.Name == slot.Name and not assignedTools[liveTool] then
						slot.Tool = liveTool
						assignedTools[liveTool] = true
						found = true
						break
					end
				end
				if not found then slot.Tool = nil end
			elseif slot.Tool then
				assignedTools[slot.Tool] = true
			end
		end

		for _, liveTool in ipairs(allTools) do
			if not assignedTools[liveTool] then
				table.insert(InventoryData, {Tool = liveTool, Name = liveTool.Name})
			end
		end

		local compressed = {}
		for _, slot in ipairs(InventoryData) do
			if slot.Tool then table.insert(compressed, slot) end
		end
		InventoryData = compressed

		refreshVisuals()
	end)
end

character.ChildAdded:Connect(function(c) if c:IsA("Tool") then triggerSync() end end)
character.ChildRemoved:Connect(function(c) if c:IsA("Tool") then triggerSync() end end)

local function hookBackpack(bp)
	bp.ChildAdded:Connect(function(c) if c:IsA("Tool") then triggerSync() end end)
	bp.ChildRemoved:Connect(function(c) if c:IsA("Tool") then triggerSync() end end)
	triggerSync()
end

if player:FindFirstChild("Backpack") then hookBackpack(player.Backpack) end
player.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then hookBackpack(child) end
end)

triggerSync()

-- ===== COOLDOWN EVENT =====
local cdEvent = ReplicatedStorage:WaitForChild("ItemCooldown", 8)
if cdEvent then
	cdEvent.OnClientEvent:Connect(function(itemName, duration)
		cooldowns[itemName] = { start = os.clock(), duration = duration or 5 }
	end)
end

-- ===== PER-FRAME UPDATE (cooldown overlays + equipped pulse) =====
local function updateSlotDynamic(slot, pulseAlpha)
	if not slot.Tool then return end
	local equipped = (slot.Tool.Parent == character)

	-- Equipped: pulsing red edge
	if equipped then
		slot.Stroke.Color = RED
		slot.Stroke.Thickness = 2.5
		slot.Stroke.Transparency = 0.1 + pulseAlpha * 0.55
	else
		slot.Stroke.Color = WHITE
		slot.Stroke.Thickness = 1.5
		slot.Stroke.Transparency = 0.45
	end

	-- Cooldown overlay
	local key = cdKeyFor(slot.Tool.Name)
	local cd = cooldowns[key]
	if cd then
		local elapsed = os.clock() - cd.start
		local remaining = cd.duration - elapsed
		if remaining > 0 then
			local frac = math.clamp(remaining / cd.duration, 0, 1)
			slot.Cooldown.Visible = true
			slot.Cooldown.Size = UDim2.new(1, 0, frac, 0)
			-- countdown in decimals, one place (e.g. 2, 1.9, 1.8)
			local shown = math.ceil(remaining * 10) / 10
			slot.CooldownLabel.Text = string.format("%.1f", shown)
			slot.CooldownLabel.Visible = true
			slot.onCooldown = true
		else
			slot.Cooldown.Visible = false
			slot.CooldownLabel.Visible = false
			slot.onCooldown = false
		end
	else
		slot.Cooldown.Visible = false
		slot.CooldownLabel.Visible = false
		slot.onCooldown = false
	end
end

RunService.RenderStepped:Connect(function()
	local pulseAlpha = (math.sin(os.clock() * 5) + 1) * 0.5
	for _, slot in ipairs(hotbarSlots) do
		if slot.Button.Visible then updateSlotDynamic(slot, pulseAlpha) end
	end
	if isInvOpen then
		for _, slot in ipairs(invSlots) do
			if slot.Button.Visible then updateSlotDynamic(slot, pulseAlpha) end
		end
	end
end)

-- ===== KEYBINDS =====
local keybinds = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6,
}

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Config.BackpackKey and #InventoryData > Config.MaxHotbarSlots then
		toggleInventory()
		return
	end
	local slotIndex = keybinds[input.KeyCode]
	if slotIndex and slotIndex <= Config.MaxHotbarSlots then
		local targetSlot = hotbarSlots[slotIndex]
		if targetSlot and targetSlot.Tool and not targetSlot.onCooldown then
			if targetSlot.Tool.Parent == character then
				humanoid:UnequipTools()
			else
				humanoid:EquipTool(targetSlot.Tool)
			end
		end
	end
end)

humanoid.Died:Connect(function()
	screenGui:Destroy()
end)
