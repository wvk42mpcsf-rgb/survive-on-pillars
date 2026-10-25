-- MeterItemClient (StarterPlayer.StarterPlayerScripts LocalScript) — Tab, lane C, Oct 14 2026.
-- Input + the small % bar for meter items (Shield first). HOLD to use, release to stop:
--   PC: hold left mouse (the Tool's Activated/Deactivated) · controller: hold R2 (same) · touch: hold the action HUD's
--   ITEM button (_G.SOPItemInput, wrapped here for meter items only; every other item still goes to ItemClient).
-- The meter pill (GUI-SYSTEM 6.14): 220x34 above the hotbar centre; glyph chip + fill + "72%"; white flash on a blocked hit;
-- red pulse under 20 %; moving stripes + "RECHARGING" while refilling; red + "BROKEN 2.5" countdown when broken.
-- Shows only while a meter item is equipped. The server owns the numbers (Tool attributes MeterValue / MeterState ...).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local Meter = require(RS:WaitForChild("SOPMeterItem"))
local Icons = nil
pcall(function() Icons = require(RS:WaitForChild("SOPIcons", 5)) end)
local DP = nil
pcall(function() DP = require(RS:WaitForChild("DeviceProfile", 5)) end)
local ItemDefs = nil
pcall(function()
	local is = RS:FindFirstChild("ItemSystem")
	local m = is and is:WaitForChild("ItemDefs", 5)
	if m then ItemDefs = require(m) end
end)
local remote = RS:WaitForChild("SOPMeterItemAction", 30)
if not remote then warn("[MeterItemClient] no SOPMeterItemAction remote (is MeterItemServer installed?)") return end

local INK = Color3.fromRGB(21, 19, 31)
local RED = Color3.fromRGB(242, 66, 60)

local function meterTool()
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not tool then return nil end
	local id = tool:GetAttribute("ItemId")
	local cfg = Meter.config(id)
	if not cfg then return nil end
	if ItemDefs and ItemDefs.Items and ItemDefs.Items[id] and ItemDefs.Items[id].kind ~= "meter" then return nil end
	return tool, cfg
end

-- ===== input =====
local holding = nil
local function press(down)
	local tool = meterTool()
	if not tool then return false end
	if down then
		holding = tool
		remote:FireServer(tool, "start")
	elseif holding then
		remote:FireServer(holding, "stop")
		holding = nil
	end
	return true
end
-- touch (action HUD) and the X key: wrap ItemClient's entry point for meter items only
task.spawn(function()
	local t0 = os.clock()
	while _G.SOPItemInput == nil and os.clock() - t0 < 30 do task.wait(0.2) end
	local inner = _G.SOPItemInput
	if type(inner) == "function" and not (type(_G.SOPMeterItemWrapped) == "function" and _G.SOPMeterItemWrapped == inner) then
		local wrapped = function(down)
			if meterTool() or (not down and holding) then press(down) return end
			return inner(down)
		end
		_G.SOPItemInput = wrapped
		_G.SOPMeterItemWrapped = wrapped
	end
end)

-- ===== GUI: the meter pill =====
for _, g in ipairs(pg:GetChildren()) do if g.Name == "SOPMeterBar" then g:Destroy() end end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPMeterBar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 215
gui.Enabled = false
gui.Parent = pg

local pill = Instance.new("Frame")
pill.Name = "Pill"
pill.AnchorPoint = Vector2.new(0.5, 1)
pill.Position = UDim2.new(0.5, 0, 1, -118)
pill.Size = UDim2.fromOffset(220, 34)
pill.BackgroundColor3 = Color3.new(1, 1, 1)
pill.Parent = gui
local scale = Instance.new("UIScale") scale.Parent = pill
do
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 14) c.Parent = pill
	local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = pill
end
local drop = Instance.new("Frame") -- hard ink drop (3 px), never blur
drop.Name = "Drop"
drop.BackgroundColor3 = INK
drop.BackgroundTransparency = 0.45
drop.Size = UDim2.fromScale(1, 1)
drop.Position = UDim2.fromOffset(0, 3)
drop.ZIndex = 0
drop.Parent = pill
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 14) c.Parent = drop end
local track = Instance.new("Frame")
track.Name = "Track"
track.BackgroundColor3 = Color3.fromRGB(220, 225, 236)
track.Position = UDim2.fromOffset(40, 7)
track.Size = UDim2.new(1, -48, 1, -14)
track.ClipsDescendants = true
track.ZIndex = 2
track.Parent = pill
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 8) c.Parent = track end
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.BackgroundColor3 = Color3.fromRGB(59, 163, 255)
fill.Size = UDim2.fromScale(1, 1)
fill.ZIndex = 3
fill.Parent = track
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 8) c.Parent = fill end
local stripes = Instance.new("UIGradient") -- moving diagonal stripes while recharging
stripes.Name = "Stripes"
stripes.Rotation = 35
stripes.Enabled = false
do
	local kp = {}
	for i = 0, 10 do
		local x = i / 10
		table.insert(kp, NumberSequenceKeypoint.new(x, (i % 2 == 0) and 0 or 0.35))
	end
	stripes.Transparency = NumberSequence.new(kp)
end
stripes.Parent = fill
local flash = Instance.new("Frame")
flash.Name = "Flash"
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.Size = UDim2.fromScale(1, 1)
flash.ZIndex = 4
flash.Parent = track
local label = Instance.new("TextLabel")
label.Name = "Pct"
label.BackgroundTransparency = 1
label.Size = UDim2.fromScale(1, 1)
label.Font = Enum.Font.FredokaOne
label.TextScaled = true
label.TextColor3 = Color3.new(1, 1, 1)
label.ZIndex = 5
label.Parent = track
do local s = Instance.new("UIStroke") s.Thickness = 2 s.Color = INK s.Parent = label end
local chip = Instance.new("ImageLabel")
chip.Name = "Glyph"
chip.BackgroundTransparency = 1
chip.Position = UDim2.fromOffset(4, 1)
chip.Size = UDim2.fromOffset(32, 32)
chip.ScaleType = Enum.ScaleType.Fit
chip.ZIndex = 5
chip.Parent = pill

pcall(function()
	if DP and DP.onChange then DP.onChange(function() scale.Scale = DP.HudScale or 1 end) end
end)

local shown, cfgShown, lastSeq, brokenAt, brokenLeft0 = nil, nil, nil, 0, 0
local function setTool(tool, cfg)
	shown, cfgShown = tool, cfg
	gui.Enabled = tool ~= nil
	if not tool then return end
	lastSeq = tool:GetAttribute("MeterBlockSeq")
	fill.BackgroundColor3 = cfg.color or fill.BackgroundColor3
	chip.Image = (Icons and Icons.get(cfg.icon)) or ""
	pill.Position = UDim2.new(0.5, 0, 1, -118 - ((DP and DP.Safe and DP.Safe.Bottom) or 0))
	-- slide up 0.1 s
	scale.Scale = (DP and DP.HudScale or 1) * 0.85
	TweenService:Create(scale, TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = DP and DP.HudScale or 1 }):Play()
end

local function render()
	local tool = shown
	if not tool then return end
	local pct = tool:GetAttribute("MeterValue") or 100
	local st = tool:GetAttribute("MeterState") or "ready"
	if st == "broken" and brokenAt == 0 then brokenAt, brokenLeft0 = os.clock(), tool:GetAttribute("MeterBrokenLeft") or 0 end
	if st ~= "broken" then brokenAt = 0 end
	local left = brokenAt > 0 and (brokenLeft0 - (os.clock() - brokenAt)) or 0
	fill.Size = UDim2.fromScale(math.clamp(pct / 100, 0, 1), 1)
	label.Text = Meter.text(st, pct, left)
	stripes.Enabled = st == "recharging" or st == "waiting"
	if stripes.Enabled then stripes.Offset = Vector2.new((os.clock() * 0.6) % 0.2, 0) end
	local low = pct < 20 and st == "active"
	if st == "broken" then
		fill.BackgroundColor3 = RED
		track.BackgroundColor3 = Color3.fromRGB(255, 205, 200)
	else
		track.BackgroundColor3 = Color3.fromRGB(220, 225, 236)
		fill.BackgroundColor3 = low and ((math.floor(os.clock() * 4) % 2 == 0) and RED or cfgShown.color) or cfgShown.color
	end
	local seq = tool:GetAttribute("MeterBlockSeq")
	if seq ~= lastSeq then
		lastSeq = seq
		flash.BackgroundTransparency = 0.1
		TweenService:Create(flash, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
	end
end

local function refresh()
	local tool, cfg = meterTool()
	if tool ~= shown then
		if holding and holding ~= tool then remote:FireServer(holding, "stop") holding = nil end
		setTool(tool, cfg)
	end
	render()
end

local bound = setmetatable({}, { __mode = "k" })
local function bindTool(t)
	if bound[t] then return end
	bound[t] = true
	t.Activated:Connect(function() if meterTool() == t then press(true) end end) -- PC hold mouse / controller R2
	t.Deactivated:Connect(function() if holding == t then press(false) end end)
end
local function bindChar(char)
	if not char or bound[char] then return end
	bound[char] = true
	char.ChildAdded:Connect(function(ch) if ch:IsA("Tool") then bindTool(ch) task.defer(refresh) end end)
	char.ChildRemoved:Connect(function(ch) if ch:IsA("Tool") then task.defer(refresh) end end)
	for _, ch in ipairs(char:GetChildren()) do if ch:IsA("Tool") then bindTool(ch) end end
end
player.CharacterAdded:Connect(function(ch) holding = nil bindChar(ch) task.defer(refresh) end)
if player.Character then bindChar(player.Character) end
RunService.RenderStepped:Connect(function() if shown then render() end end)
task.spawn(function() while gui.Parent do task.wait(0.5) refresh() end end)
refresh()
