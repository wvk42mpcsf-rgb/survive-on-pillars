--__UIWRAP__
local __ok, __err = pcall(function()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui"):WaitForChild("SettingsGUI", 10) or game:GetService("StarterGui"):WaitForChild("SettingsGUI")
local settingsFrame = gui:WaitForChild("Holder"):WaitForChild("Main"):WaitForChild("Settings")
local visualsRoot = settingsFrame:WaitForChild("Visuals"):WaitForChild("Settings")
local miscRoot = settingsFrame:WaitForChild("Misc"):WaitForChild("Settings")
local audioRoot = settingsFrame:WaitForChild("Audio"):WaitForChild("Settings")
local accessSec = settingsFrame:FindFirstChild("Accessibility")
local accessRoot = accessSec and accessSec:FindFirstChild("Settings")

local ON_BG = Color3.fromRGB(76, 200, 120)
local ON_BALL = Color3.fromRGB(255, 255, 255)
local OFF_BG = Color3.fromRGB(120, 132, 156)
local OFF_BALL = Color3.fromRGB(238, 242, 250)
local TWEEN_INFO = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function paintToggle(slider, on)
	if not slider then return end
	local ball = slider:FindFirstChild("Ball")
	if ball then ball.AnchorPoint = Vector2.new(0.5, 0.5) end
	TweenService:Create(slider, TWEEN_INFO, {BackgroundColor3 = on and ON_BG or OFF_BG}):Play()
	if ball then
		TweenService:Create(ball, TWEEN_INFO, {
			BackgroundColor3 = on and ON_BALL or OFF_BALL,
			Position = on and UDim2.new(0.82, 0, 0.5, 0) or UDim2.new(0.18, 0, 0.5, 0)
		}):Play()
	end
end

local function bindToggle(frame, attrName, onChange)
	if not frame then return end
	local slider = frame:FindFirstChild("Slider")
	local btn = slider and slider:FindFirstChild("Button")
	if not btn then return end
	local function refresh()
		local v = player:GetAttribute(attrName)
		if v == nil then v = false end
		paintToggle(slider, v)
		if onChange then onChange(v) end
	end
	btn.MouseButton1Click:Connect(function()
		local cur = player:GetAttribute(attrName) or false
		player:SetAttribute(attrName, not cur)
	end)
	player:GetAttributeChangedSignal(attrName):Connect(refresh)
	refresh()
end

local function bindCycle(frame, attrName, options, onChange)
	if not frame then return end
	local sb = frame:FindFirstChild("SettingButton")
	local btn = sb and sb:FindFirstChild("Button")
	local label = sb and sb:FindFirstChild("SettingValue")
	if not btn or not label then return end
	local function indexOf(v)
		for i, o in ipairs(options) do if o == v then return i end end
		return 1
	end
	local function refresh()
		local v = player:GetAttribute(attrName) or options[1]
		label.Text = tostring(v)
		if onChange then onChange(v) end
	end
	btn.MouseButton1Click:Connect(function()
		local cur = player:GetAttribute(attrName) or options[1]
		local i = indexOf(cur)
		local nextV = options[(i % #options) + 1]
		player:SetAttribute(attrName, nextV)
	end)
	player:GetAttributeChangedSignal(attrName):Connect(refresh)
	refresh()
end

local function bindVolumeSlider(frame, attrName, onChange)
	if not frame then return end
	local sc = frame:FindFirstChild("SliderContainer")
	local main = sc and sc:FindFirstChild("SliderMain")
	local bg = main and main:FindFirstChild("SliderBackground")
	local pivot = main and main:FindFirstChild("SliderPivot")
	local valueLabel = sc and sc:FindFirstChild("SliderValue")
	local muted = frame:FindFirstChild("MutedContainer")
	local iconContainer = frame:FindFirstChild("IconContainer")
	local muteBtn = iconContainer and iconContainer:FindFirstChild("Button")
	if not (main and bg and pivot) then return end
	local function paint()
		local v = player:GetAttribute(attrName)
		if v == nil then v = 1 end
		v = math.clamp(v, 0, 1)
		bg.Size = UDim2.new(v, 0, 1, 0)
		pivot.Position = UDim2.new(v, 0, 0.5, 0)
		if valueLabel then valueLabel.Text = tostring(math.floor(v * 100 + 0.5)) end
		if muted then muted.Visible = (v <= 0.001) end
		if onChange then onChange(v) end
	end
	local dragging = false
	local function setFromMouseX(mx)
		local absPos = main.AbsolutePosition.X
		local absSize = main.AbsoluteSize.X
		if absSize <= 0 then return end
		local rel = math.clamp((mx - absPos) / absSize, 0, 1)
		player:SetAttribute(attrName, rel)
	end
	local overlay = main:FindFirstChild("__DragOverlay")
	if not overlay then
		overlay = Instance.new("TextButton")
		overlay.Name = "__DragOverlay"
		overlay.BackgroundTransparency = 1
		overlay.Text = ""
		overlay.Size = UDim2.new(1, 20, 1, 20)
		overlay.Position = UDim2.new(0, -10, 0, -10)
		overlay.ZIndex = (pivot.ZIndex or 1) + 1
		overlay.AutoButtonColor = false
		overlay.Parent = main
	end
	overlay.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromMouseX(input.Position.X)
		end
	end)
	overlay.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromMouseX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	if muteBtn then
		muteBtn.MouseButton1Click:Connect(function()
			local cur = player:GetAttribute(attrName) or 1
			if cur > 0.001 then
				player:SetAttribute("__preMute_" .. attrName, cur)
				player:SetAttribute(attrName, 0)
			else
				local restore = player:GetAttribute("__preMute_" .. attrName) or 1
				player:SetAttribute(attrName, restore)
			end
		end)
	end
	player:GetAttributeChangedSignal(attrName):Connect(paint)
	paint()
end

local function bindSegmentedSlider(frame, attrName, minVal, maxVal, steps, onChange)
	if not frame then return end
	local sc = frame:FindFirstChild("SliderContainer")
	local main = sc and sc:FindFirstChild("SliderMain")
	local valueLabel = sc and sc:FindFirstChild("SliderValue")
	if not main then return end
	local ACTIVE_COLOR = Color3.fromRGB(60, 180, 60)
	local INACTIVE_COLOR = Color3.fromRGB(50, 55, 70)
	local function paint()
		local v = player:GetAttribute(attrName)
		if v == nil then v = 1 end
		local stepIndex = math.clamp(math.floor((v - minVal) / ((maxVal - minVal) / steps) + 0.5) + 1, 1, steps)
		for i = 1, steps do
			local cell = main:FindFirstChild(tostring(i))
			if cell then
				local color = (i <= stepIndex) and ACTIVE_COLOR or INACTIVE_COLOR
				if cell:IsA("Frame") then cell.BackgroundColor3 = color
				elseif cell:IsA("ImageLabel") then cell.BackgroundColor3 = color end
			end
		end
		if valueLabel then valueLabel.Text = string.format("%d%%", math.floor(v * 100 + 0.5)) end
		if onChange then onChange(v) end
	end
	for i = 1, steps do
		local cell = main:FindFirstChild(tostring(i))
		if cell then
			local btn = cell:FindFirstChild("Button")
			if btn then
				btn.MouseButton1Click:Connect(function()
					local newVal = minVal + (i - 1) * ((maxVal - minVal) / (steps - 1))
					player:SetAttribute(attrName, math.clamp(newVal, minVal, maxVal))
				end)
			end
		end
	end
	player:GetAttributeChangedSignal(attrName):Connect(paint)
	paint()
end

-- Effects
local savedLighting = {}
local function applyLowDetail(on)
	pcall(function()
		local ugs = UserSettings():GetService("UserGameSettings")
		ugs.SavedQualityLevel = on and Enum.SavedQualitySetting.QualityLevel1 or Enum.SavedQualitySetting.Automatic
	end)
	if on then
		if not savedLighting.GlobalShadows then
			savedLighting.GlobalShadows = Lighting.GlobalShadows
			savedLighting.Technology = Lighting.Technology
			savedLighting.EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale
			savedLighting.EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale
		end
		Lighting.GlobalShadows = false
		pcall(function() Lighting.Technology = Enum.Technology.Compatibility end)
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
	else
		if savedLighting.GlobalShadows ~= nil then
			Lighting.GlobalShadows = savedLighting.GlobalShadows
			pcall(function() Lighting.Technology = savedLighting.Technology end)
			Lighting.EnvironmentDiffuseScale = savedLighting.EnvironmentDiffuseScale
			Lighting.EnvironmentSpecularScale = savedLighting.EnvironmentSpecularScale
		end
	end
	local atmos = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmos then
		if on then
			if not savedLighting.AtmosDensity then savedLighting.AtmosDensity = atmos.Density; savedLighting.AtmosGlare = atmos.Glare; savedLighting.AtmosHaze = atmos.Haze end
			atmos.Density = 0; atmos.Glare = 0; atmos.Haze = 0
		else
			if savedLighting.AtmosDensity ~= nil then atmos.Density = savedLighting.AtmosDensity; atmos.Glare = savedLighting.AtmosGlare; atmos.Haze = savedLighting.AtmosHaze end
		end
	end
	for _, fx in ipairs(Lighting:GetChildren()) do
		if fx:IsA("PostEffect") then
			if on then
				if fx:GetAttribute("__origEnabled") == nil then fx:SetAttribute("__origEnabled", fx.Enabled) end
				fx.Enabled = false
			else
				local orig = fx:GetAttribute("__origEnabled")
				if orig ~= nil then fx.Enabled = orig end
			end
		end
	end
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
			if on then
				if d:GetAttribute("__origEnabled_LD") == nil then d:SetAttribute("__origEnabled_LD", d.Enabled) end
				pcall(function() d.Enabled = false end)
			else
				local orig = d:GetAttribute("__origEnabled_LD")
				if orig ~= nil then pcall(function() d.Enabled = orig end) end
			end
		elseif d:IsA("Decal") or d:IsA("Texture") then
			if on then
				if d:GetAttribute("__origTrans_LD") == nil then d:SetAttribute("__origTrans_LD", d.Transparency) end
				d.Transparency = 1
			else
				local orig = d:GetAttribute("__origTrans_LD")
				if orig ~= nil then d.Transparency = orig end
			end
		elseif d:IsA("SurfaceAppearance") then
			if on then
				if d:GetAttribute("__origParent_LD") == nil then d:SetAttribute("__origParent_LD", d.Parent:GetFullName()) end
				d.Parent = nil
			end
		end
	end
	pcall(function()
		local terrain = Workspace.Terrain
		if on then
			if not savedLighting.TerrainDecoration then savedLighting.TerrainDecoration = terrain.Decoration; savedLighting.TerrainWaterWaveSize = terrain.WaterWaveSize; savedLighting.TerrainWaterReflectance = terrain.WaterReflectance end
			terrain.Decoration = false; terrain.WaterWaveSize = 0; terrain.WaterReflectance = 0
		else
			if savedLighting.TerrainDecoration ~= nil then terrain.Decoration = savedLighting.TerrainDecoration; terrain.WaterWaveSize = savedLighting.TerrainWaterWaveSize; terrain.WaterReflectance = savedLighting.TerrainWaterReflectance end
		end
	end)
end

local function applyDisableFx(on)
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") or d:IsA("Explosion") then
			if on then
				if d:GetAttribute("__origEnabled") == nil then d:SetAttribute("__origEnabled", d.Enabled) end
				pcall(function() d.Enabled = false end)
			else
				local orig = d:GetAttribute("__origEnabled")
				if orig ~= nil then pcall(function() d.Enabled = orig end) end
			end
		end
	end
end

Workspace.DescendantAdded:Connect(function(d)
	if player:GetAttribute("DisableVisualEffects") or player:GetAttribute("LowDetailMode") then
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
			pcall(function() d.Enabled = false end)
		end
	end
end)

local function applyDisableChat(on)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, not on) end)
end

local function applyTradeRequest(v) end

local afkGui = nil
local function ensureAfkGui()
	local char = player.Character
	if not char then return end
	local head = char:FindFirstChild("Head")
	if not head then return end
	if afkGui and afkGui.Parent == head then return end
	if afkGui then pcall(function() afkGui:Destroy() end) end
	afkGui = Instance.new("BillboardGui")
	afkGui.Name = "AFKIndicator"
	afkGui.Adornee = head
	afkGui.Size = UDim2.new(0, 150, 0, 46)
	afkGui.StudsOffset = Vector3.new(0, 3.2, 0)
	afkGui.AlwaysOnTop = true
	afkGui.LightInfluence = 0
	-- pill badge background
	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.fromScale(0.86, 0.82)
	pill.BackgroundColor3 = Color3.fromRGB(28, 22, 48)
	pill.BackgroundTransparency = 0.1
	pill.BorderSizePixel = 0
	pill.Parent = afkGui
	local pillCorner = Instance.new("UICorner")
	pillCorner.CornerRadius = UDim.new(1, 0)
	pillCorner.Parent = pill
	local pillStroke = Instance.new("UIStroke")
	pillStroke.Thickness = 2.5
	pillStroke.Color = Color3.fromRGB(255, 210, 60)
	pillStroke.Parent = pill
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Text = "\u{1F319} AFK"
	lbl.TextColor3 = Color3.fromRGB(255, 224, 130)
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.Parent = pill
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = lbl
	local ts = Instance.new("UITextSizeConstraint")
	ts.MaxTextSize = 22
	ts.MinTextSize = 10
	ts.Parent = lbl
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = lbl
	afkGui.Parent = head
end

local function applyAFK(on)
	if on then ensureAfkGui()
	else if afkGui then pcall(function() afkGui:Destroy() end); afkGui = nil end end
	task.spawn(function()
		local ev = ReplicatedStorage:WaitForChild("SettingsUpdate", 5)
		if ev then ev:FireServer("AFKMode", on and true or false) end
	end)
end

player.CharacterAdded:Connect(function()
	task.wait(0.5)
	if player:GetAttribute("AFKMode") then ensureAfkGui() end
end)

local function applyUIScale(v)
	local uiScale = gui:FindFirstChild("UIScale")
	if uiScale and uiScale:IsA("UIScale") then uiScale.Scale = v end
end

local function applyGameVolume(v)
	pcall(function()
		SoundService.Volume = v
	end)
end

local function applyMusicVolume(v)
	local group = SoundService:FindFirstChild("Music") or SoundService:FindFirstChild("MusicGroup")
	if group and (group:IsA("SoundGroup") or group:IsA("Sound")) then
		group.Volume = v
	else
		for _, s in ipairs(SoundService:GetDescendants()) do
			if s:IsA("Sound") and (s.Looped or s.Name:lower():find("music")) then s.Volume = v end
		end
	end
end

-- Wire everything
bindToggle(visualsRoot:FindFirstChild("LowDetailMode"), "LowDetailMode", applyLowDetail)
bindToggle(visualsRoot:FindFirstChild("DisableVisualEffects"), "DisableVisualEffects", applyDisableFx)
bindToggle(visualsRoot:FindFirstChild("CameraShake"), "CameraShake", function(on) end)
bindToggle(visualsRoot:FindFirstChild("ReducedMotion"), "ReducedMotion", function(on) end)
bindToggle(miscRoot:FindFirstChild("DisableGlobalMessages"), "DisableGlobalMessages", applyDisableChat)
bindToggle(miscRoot:FindFirstChild("AFKMode"), "AFKMode", applyAFK)
bindCycle(miscRoot:FindFirstChild("TradeRequest"), "TradeRequest", {"All", "Friends", "None"}, applyTradeRequest)
bindVolumeSlider(audioRoot:FindFirstChild("GameVolume"), "GameVolume", applyGameVolume)
bindVolumeSlider(audioRoot:FindFirstChild("MusicVolume"), "MusicVolume", applyMusicVolume)
if accessRoot then
	bindSegmentedSlider(accessRoot:FindFirstChild("UIScale"), "UIScaleSetting", 0.5, 1.5, 9, applyUIScale)
end

-- Close button
local closeBtn = gui:WaitForChild("Holder"):WaitForChild("CloseButton")
if closeBtn and closeBtn:IsA("GuiButton") then
	closeBtn.MouseButton1Click:Connect(function()
		gui.Enabled = false
	end)
end

-- Set defaults
if player:GetAttribute("GameVolume") == nil then player:SetAttribute("GameVolume", 1) end
if player:GetAttribute("MusicVolume") == nil then player:SetAttribute("MusicVolume", 1) end
if player:GetAttribute("TradeRequest") == nil then player:SetAttribute("TradeRequest", "All") end
if player:GetAttribute("UIScaleSetting") == nil then player:SetAttribute("UIScaleSetting", 1) end
if player:GetAttribute("CameraShake") == nil then player:SetAttribute("CameraShake", true) end
if player:GetAttribute("ReducedMotion") == nil then player:SetAttribute("ReducedMotion", false) end

-- v47: settings are saved now. Once the save has loaded (the server sets the saved values as attributes, which re-apply through
-- the bindings above), every change is sent to the server (debounced) and kept in the player's save.
task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("SettingsUpdate", 30)
	if not ev then return end
	local t0 = os.clock()
	while not player:GetAttribute("DataLoaded") and os.clock() - t0 < 60 do task.wait(0.5) end
	task.wait(1.5)
	local SAVED = { "GameVolume", "MusicVolume", "UIScaleSetting", "CameraShake", "ReducedMotion", "LowDetailMode", "DisableVisualEffects", "DisableGlobalMessages", "TradeRequest" }
	for _, k in ipairs(SAVED) do
		local seq = 0
		player:GetAttributeChangedSignal(k):Connect(function()
			seq += 1
			local my = seq
			task.delay(0.6, function()
				if my == seq then ev:FireServer(k, player:GetAttribute(k)) end
			end)
		end)
	end
end)

end)
if not __ok then game.ReplicatedStorage:SetAttribute('UIError', tostring(__err)) end
