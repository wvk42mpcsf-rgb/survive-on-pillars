-- KitAbilityUI — shows the current kit's signature ability + Q keybind + cooldown.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local remote = RS:WaitForChild("UseKitAbility", 10)
local grappleRemote = RS:WaitForChild("GrappleStart", 10)

-- client-side grapple (runs locally on OUR character = smooth, no replication lag)
local GrappleMain = nil
pcall(function()
	local gs = workspace:WaitForChild("GrapplingSystem", 5)
	GrappleMain = require(gs:WaitForChild("grappleMain", 5))
end)
local activeGrapple = nil
local GRAPPLE_CONFIG = {
	Acceleration = 60,
	PullForce = 30,
	MaxSpeed = 220,
	ReelSpeed = 70,
	MinLength = 6,
	ArriveDistance = 5,
	InitialSlack = 4,
	RopeThickness = 0.35,
	LaunchBoost = 70,
	LaunchUp = 30,
}
grappleRemote.OnClientEvent:Connect(function(targetPos)
	if not GrappleMain then return end
	local lp = Players.LocalPlayer
	local char = lp.Character
	if not char then return end
	if activeGrapple then pcall(function() activeGrapple:Detach() end) activeGrapple = nil end
	activeGrapple = GrappleMain.new(char, GRAPPLE_CONFIG)
	activeGrapple:Attach(targetPos)
end)
-- v92: a swing still running when the round ended kept steering the player toward the arena web point for up to 4 s after
-- the server put them back in the lobby (a Web Shooter WINNER could be yanked off the lobby). End it when the round
-- ends for us or the body goes.
local function dropGrapple()
	if activeGrapple then pcall(function() activeGrapple:Detach() end) activeGrapple = nil end
end
Players.LocalPlayer:GetAttributeChangedSignal("InRound"):Connect(function()
	if Players.LocalPlayer:GetAttribute("InRound") ~= true then dropGrapple() end
end)
Players.LocalPlayer.CharacterRemoving:Connect(dropGrapple)

local pl = Players.LocalPlayer
local pg = pl:WaitForChild("PlayerGui")

local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local INK = rgb(30,24,54)
local WHITE = rgb(255,255,255)

local screen = Instance.new("ScreenGui")
screen.Name = "KitAbilityUI"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.DisplayOrder = 6
screen.Parent = pg

local btn = Instance.new("TextButton")
btn.Name = "AbilityBtn"
btn.AnchorPoint = Vector2.new(1, 1)
btn.Position = UDim2.new(1, -24, 1, -104)
btn.Size = UDim2.fromOffset(68, 68)
btn.BackgroundColor3 = rgb(90, 70, 160)
btn.BorderSizePixel = 0
btn.Text = ""
btn.AutoButtonColor = false
btn.Visible = false
btn.ZIndex = 10
btn.Parent = screen
local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 16) c.Parent = btn
local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = INK s.Parent = btn

local icon = Instance.new("TextLabel")
icon.BackgroundTransparency = 1
icon.Size = UDim2.fromScale(1,1)
icon.Font = Enum.Font.FredokaOne
icon.TextSize = 30
icon.TextColor3 = WHITE
icon.ZIndex = 11
icon.Parent = btn

local keyLbl = Instance.new("TextLabel")
keyLbl.BackgroundTransparency = 1
keyLbl.AnchorPoint = Vector2.new(1,0)
keyLbl.Position = UDim2.new(1,-4,0,3)
keyLbl.Size = UDim2.fromOffset(16,16)
keyLbl.Font = Enum.Font.FredokaOne
keyLbl.Text = "Q"
keyLbl.TextSize = 13
keyLbl.TextColor3 = WHITE
keyLbl.ZIndex = 12
keyLbl.Parent = btn

-- cooldown overlay (fills top-down)
local cd = Instance.new("Frame")
cd.Name = "Cooldown"
cd.AnchorPoint = Vector2.new(0.5, 0)
cd.Position = UDim2.new(0.5, 0, 0, 0)
cd.Size = UDim2.new(1, 0, 0, 0)
cd.BackgroundColor3 = INK
cd.BackgroundTransparency = 0.15
cd.BorderSizePixel = 0
cd.ZIndex = 13
cd.Visible = false
cd.Parent = btn
local cdCorner = Instance.new("UICorner") cdCorner.CornerRadius = UDim.new(0, 16) cdCorner.Parent = cd

local cdText = Instance.new("TextLabel")
cdText.BackgroundTransparency = 1
cdText.Size = UDim2.fromScale(1,1)
cdText.Font = Enum.Font.FredokaOne
cdText.TextSize = 22
cdText.TextColor3 = WHITE
cdText.ZIndex = 14
cdText.Parent = cd

-- hover tooltip
local tooltip = Instance.new("Frame")
tooltip.Name = "Tooltip"
tooltip.AnchorPoint = Vector2.new(1, 1)
tooltip.Position = UDim2.new(1, -24, 1, -178)
tooltip.AutomaticSize = Enum.AutomaticSize.XY
tooltip.BackgroundColor3 = INK
tooltip.BackgroundTransparency = 0.1
tooltip.BorderSizePixel = 0
tooltip.Visible = false
tooltip.ZIndex = 20
tooltip.Parent = screen
local ttc = Instance.new("UICorner") ttc.CornerRadius = UDim.new(0, 10) ttc.Parent = tooltip
local ttp = Instance.new("UIPadding")
ttp.PaddingLeft = UDim.new(0, 12) ttp.PaddingRight = UDim.new(0, 12)
ttp.PaddingTop = UDim.new(0, 8) ttp.PaddingBottom = UDim.new(0, 8)
ttp.Parent = tooltip
local ttLabel = Instance.new("TextLabel")
ttLabel.BackgroundTransparency = 1
ttLabel.AutomaticSize = Enum.AutomaticSize.XY
ttLabel.Font = Enum.Font.FredokaOne
ttLabel.TextSize = 15
ttLabel.TextColor3 = WHITE
ttLabel.TextXAlignment = Enum.TextXAlignment.Right
ttLabel.RichText = true
ttLabel.ZIndex = 21
ttLabel.Parent = tooltip

-- ===== WATER METER (Swimmer etc.) — bold, centered, smooth =====
local meterMax = 5 -- v67: Swimmer water meter is 5 s (WaterImmune.METER_MAX)

local waterBar = Instance.new("Frame")
waterBar.Name = "WaterMeter"
waterBar.AnchorPoint = Vector2.new(0.5, 1)
waterBar.Position = UDim2.new(0.5, 0, 1, -98) -- a bit higher, above the hotbar
waterBar.Size = UDim2.fromOffset(360, 18)
waterBar.BackgroundColor3 = Color3.fromRGB(18, 14, 38)
waterBar.BackgroundTransparency = 0.15
waterBar.BorderSizePixel = 0
waterBar.Visible = false
waterBar.ClipsDescendants = true
waterBar.ZIndex = 15
waterBar.Parent = screen
local wc = Instance.new("UICorner") wc.CornerRadius = UDim.new(1, 0) wc.Parent = waterBar
local ws = Instance.new("UIStroke") ws.Thickness = 3 ws.Color = INK ws.Parent = waterBar

local waterFill = Instance.new("Frame")
waterFill.Name = "Fill"
waterFill.AnchorPoint = Vector2.new(0, 0.5)
waterFill.Position = UDim2.new(0, 0, 0.5, 0)
waterFill.Size = UDim2.fromScale(1, 1)
waterFill.BackgroundColor3 = Color3.fromRGB(70, 170, 255)
waterFill.BorderSizePixel = 0
waterFill.ZIndex = 16
waterFill.Parent = waterBar
-- match the bar's rounded shape so the blue never "cuts in" against the outline
local wfillCorner = Instance.new("UICorner")
wfillCorner.CornerRadius = UDim.new(1, 0)
wfillCorner.Parent = waterFill
local wgrad = Instance.new("UIGradient")
wgrad.Color = ColorSequence.new(Color3.fromRGB(150, 220, 255), Color3.fromRGB(40, 130, 240))
wgrad.Rotation = 90
wgrad.Parent = waterFill
-- top gloss for a bolder, juicier look
local wgloss = Instance.new("Frame")
wgloss.Size = UDim2.new(1, 0, 0.45, 0)
wgloss.BackgroundColor3 = WHITE
wgloss.BackgroundTransparency = 0.72
wgloss.BorderSizePixel = 0
wgloss.ZIndex = 17
wgloss.Parent = waterFill

-- Smooth the bar: the server only updates the attribute every ~0.3s, so we ease
-- the displayed value toward it each frame -> buttery continuous drain.
local shownMeter = 0
local hasMeter = false

local function refreshWater()
	local m = pl:GetAttribute("WaterMeter")
	local wasVisible = hasMeter
	hasMeter = (type(m) == "number" and m > 0)
	if hasMeter then
		waterBar.Visible = true
		if not wasVisible then shownMeter = m end -- snap to full when the meter (re)appears (no fill-up glitch)
	else
		waterBar.Visible = false
		shownMeter = 0
		waterFill.Size = UDim2.new(0, 0, 1, 0)
	end
end
pl:GetAttributeChangedSignal("WaterMeter"):Connect(refreshWater)
refreshWater()

-- ===== AIR-WALK METER (Keyboard Warrior) — same style, keyboard vibe =====
local airMax = 4
local airBar = Instance.new("Frame")
airBar.Name = "AirMeter"
airBar.AnchorPoint = Vector2.new(0.5, 1)
airBar.Position = UDim2.new(0.5, 0, 1, -98)
airBar.Size = UDim2.fromOffset(360, 18)
airBar.BackgroundColor3 = Color3.fromRGB(18, 14, 38)
airBar.BackgroundTransparency = 0.15
airBar.BorderSizePixel = 0
airBar.Visible = false
airBar.ClipsDescendants = true
airBar.ZIndex = 15
airBar.Parent = screen
local ac = Instance.new("UICorner") ac.CornerRadius = UDim.new(1, 0) ac.Parent = airBar
local as = Instance.new("UIStroke") as.Thickness = 3 as.Color = INK as.Parent = airBar

local airFill = Instance.new("Frame")
airFill.Name = "Fill"
airFill.AnchorPoint = Vector2.new(0, 0.5)
airFill.Position = UDim2.new(0, 0, 0.5, 0)
airFill.Size = UDim2.fromScale(1, 1)
airFill.BackgroundColor3 = Color3.fromRGB(120, 230, 190)
airFill.BorderSizePixel = 0
airFill.ZIndex = 16
airFill.Parent = airBar
local afc = Instance.new("UICorner") afc.CornerRadius = UDim.new(1, 0) afc.Parent = airFill
local agrad = Instance.new("UIGradient")
agrad.Color = ColorSequence.new(Color3.fromRGB(170, 250, 210), Color3.fromRGB(40, 190, 150))
agrad.Rotation = 90
agrad.Parent = airFill
local agloss = Instance.new("Frame")
agloss.Size = UDim2.new(1, 0, 0.45, 0)
agloss.BackgroundColor3 = WHITE
agloss.BackgroundTransparency = 0.72
agloss.BorderSizePixel = 0
agloss.ZIndex = 17
agloss.Parent = airFill

local shownAir = 0
local hasAir = false
local function refreshAir()
	local m = pl:GetAttribute("AirMeter")
	local walking = pl:GetAttribute("AirWalking") == true
	local kit = pl:GetAttribute("CurrentKit") or "Default"
	local isKw = (kit == "Keyboard Warrior")

	-- Update button active highlight when toggled
	if isKw and btn.Visible then
		if walking then
			btn.BackgroundColor3 = rgb(40, 180, 140)
			s.Color = rgb(150, 255, 220)
		else
			btn.BackgroundColor3 = rgb(90, 70, 160)
			s.Color = INK
		end
	end

	-- Show only while air-walking, or while refilling until full
	local shouldShow = isKw and (walking or (type(m) == "number" and m > 0 and m < airMax - 0.05))
	local wasVisible = hasAir
	hasAir = shouldShow
	if shouldShow then
		airBar.Visible = true
		if not wasVisible then shownAir = type(m) == "number" and m or airMax end
	else
		airBar.Visible = false
		shownAir = 0
		airFill.Size = UDim2.new(0, 0, 1, 0)
	end
end
pl:GetAttributeChangedSignal("AirWalking"):Connect(refreshAir)
pl:GetAttributeChangedSignal("AirMeter"):Connect(refreshAir)
refreshAir()

local cooldownUntil = 0
local cooldownDur = 1
local currentKit = nil

local function refreshKit()
	local kit = pl:GetAttribute("CurrentKit") or "Default"
	currentKit = kit
	local def = KitAbilities[kit]
	local inRound = pl:GetAttribute("InRound") == true
	if def then
		icon.Text = def.emoji
		-- [lane C] SOPActionHUD: on touch the HUD's BLESSING button replaces this square
		btn.Visible = inRound and not (UIS.TouchEnabled and pg:FindFirstChild("SOPActionHUD") ~= nil)
		ttLabel.Text = "<b>"..def.name.."</b>\n"..(def.desc or "")
	else
		btn.Visible = false
	end
end

local cam = workspace.CurrentCamera
local tryGrappleAtScreen -- defined below
local showFail -- defined below
-- v56: Judas teleports behind the player you're AIMING at (mouse on PC, screen centre on touch/console); the server
-- already checked range and falls back to the nearest. The client used to send no target, so it was always the nearest.
local function aimedUserId()
	local char = pl.Character
	local vs = cam.ViewportSize
	local x, y = vs.X / 2, vs.Y * 0.42
	if UIS.MouseEnabled and not UIS.TouchEnabled then
		local mp = UIS:GetMouseLocation()
		x, y = mp.X, mp.Y
	end
	local ray = cam:ViewportPointToRay(x, y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 300, params)
	local m = hit and hit.Instance and hit.Instance:FindFirstAncestorOfClass("Model")
	local p = m and Players:GetPlayerFromCharacter(m)
	return (p and p ~= pl) and p.UserId or nil
end

local function tryUse()
	if not currentKit or not KitAbilities[currentKit] then return end
	if os.clock() < cooldownUntil then return end
	local kind = KitAbilities[currentKit].kind
	if kind == "grapple" then
		-- v56: the on-screen button (phones) swings at where the camera looks; it used to send no target and nothing happened
		local vs = cam.ViewportSize
		if tryGrappleAtScreen and not tryGrappleAtScreen(vs.X / 2, vs.Y * 0.42) and showFail then showFail("Aim at a surface!") end
		return
	end
	if kind == "judas" then
		local ok, uid = pcall(aimedUserId)
		remote:FireServer(ok and uid or nil)
		return
	end
	remote:FireServer()
end

-- [lane C] the mobile action HUD's BLESSING button uses this exact path (grapple aim, Judas target, cooldown gate)
_G.SOPKitAbility = { use = function() tryUse() end, kit = function() return currentKit end }
pg.ChildAdded:Connect(function(c) if c.Name == "SOPActionHUD" then task.defer(refreshKit) end end)

-- ===== WEB SWINGER (Web Shooter) — click a surface within range to swing =====
function tryGrappleAtScreen(sx, sy)
	if not currentKit or not KitAbilities[currentKit] then return end
	if KitAbilities[currentKit].kind ~= "grapple" then return false end
	if os.clock() < cooldownUntil then return false end
	local char = pl.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local range = KitAbilities[currentKit].range or 160
	local ray = cam:ViewportPointToRay(sx, sy)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local result = workspace:Raycast(ray.Origin, ray.Direction * range, params)
	if not result then return false end
	if (result.Position - root.Position).Magnitude > range then return false end
	remote:FireServer(nil, result.Position)
	return true
end

-- v80 (Tab): the tooltip used to stay up on its own after the button hid (round over / eliminated while hovering), and on
-- phones a tap fires MouseEnter with no MouseLeave, so it stuck there. It now hides with the button and, on touch, after 2.5 s.
local ttSeq = 0
btn.MouseEnter:Connect(function()
	if not btn.Visible then return end
	tooltip.Visible = true
	ttSeq += 1
	local my = ttSeq
	if UIS.TouchEnabled then
		task.delay(2.5, function() if my == ttSeq then tooltip.Visible = false end end)
	end
end)
btn.MouseLeave:Connect(function() ttSeq += 1 tooltip.Visible = false end)
btn:GetPropertyChangedSignal("Visible"):Connect(function()
	if not btn.Visible then ttSeq += 1 tooltip.Visible = false end
end)
btn.MouseButton1Click:Connect(tryUse)
-- v56: on touch screens, a tap on the world swings (Web Shooter); taps on buttons / the thumbstick are "processed"
UIS.TouchTap:Connect(function(positions, processed)
	if processed or not positions or not positions[1] then return end
	if currentKit and KitAbilities[currentKit] and KitAbilities[currentKit].kind == "grapple" then
		local p = positions[1]
		tryGrappleAtScreen(p.X, p.Y)
	end
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Q then
		-- For Seraph, Q is the FLIGHT toggle (Flight system), not the kit ability.
		if currentKit == "Seraph" then return end
		-- Web Shooter is click-to-swing, not a Q ability.
		if currentKit and KitAbilities[currentKit] and KitAbilities[currentKit].kind == "grapple" then return end
		tryUse()
	end
	-- left click = swing (Web Shooter) when not clicking the GUI
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if currentKit and KitAbilities[currentKit] and KitAbilities[currentKit].kind == "grapple" then
			local mp = UIS:GetMouseLocation()
			tryGrappleAtScreen(mp.X, mp.Y)
		end
	end
end)

local TweenService = game:GetService("TweenService")
-- v44: when an ability fails the server refunds the cooldown (duration 0) and sends a reason, shown above the button
local failToast = Instance.new("TextLabel")
failToast.Name = "AbilityFailToast"
failToast.AnchorPoint = Vector2.new(0.5, 1)
failToast.Position = UDim2.new(0.5, 0, 0, -10)
failToast.Size = UDim2.fromOffset(190, 30)
failToast.BackgroundTransparency = 1
failToast.Font = Enum.Font.FredokaOne
failToast.TextSize = 20
failToast.TextColor3 = rgb(255, 90, 90)
failToast.TextStrokeColor3 = INK
failToast.TextStrokeTransparency = 0
failToast.Text = ""
failToast.Visible = false
failToast.ZIndex = 20
failToast.Parent = btn
local toastSeq = 0
function showFail(msg)
	toastSeq += 1
	local my = toastSeq
	failToast.Text = msg
	failToast.TextTransparency = 0
	failToast.TextStrokeTransparency = 0
	failToast.Visible = true
	task.delay(1.4, function()
		if my ~= toastSeq then return end
		TweenService:Create(failToast, TweenInfo.new(0.15), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.32, function() if my == toastSeq then failToast.Visible = false end end)
	end)
end

-- v56: Glide (Seraph's button) runs here, on the client that owns the character. The server's old velocity writes on a
-- player-owned character didn't apply. Same rule as before: falling is capped at -2 studs/s for the glide's duration.
local glideUntil = 0
local function startGlide(dur)
	glideUntil = os.clock() + dur
	task.spawn(function()
		while os.clock() < glideUntil do
			local char = pl.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root or pl:GetAttribute("InRound") ~= true then break end
			local v = root.AssemblyLinearVelocity
			if v.Y < -2 then root.AssemblyLinearVelocity = Vector3.new(v.X, -2, v.Z) end
			RunService.Heartbeat:Wait()
		end
	end)
end
remote.OnClientEvent:Connect(function(kitName, duration, failMsg)
	if (duration or 0) > 0 and kitName and KitAbilities[kitName] and KitAbilities[kitName].kind == "glide" then
		startGlide(KitAbilities[kitName].duration or 4)
	end
	cooldownUntil = os.clock() + (duration or 1)
	cooldownDur = math.max(duration or 1, 0.05) -- v55: never divide by a 0 s cooldown
	if type(failMsg) == "string" and failMsg ~= "" then showFail(failMsg) end
end)

RunService.RenderStepped:Connect(function(dt)
	-- smooth water meter (server updates the attribute in steps; we ease it)
	if hasMeter then
		local target = pl:GetAttribute("WaterMeter") or 0
		-- ease toward the target quickly but visibly smoothly
		shownMeter = shownMeter + (target - shownMeter) * math.clamp(dt * 12, 0, 1)
		if math.abs(shownMeter - target) < 0.005 then shownMeter = target end
		waterFill.Size = UDim2.new(math.clamp(shownMeter / meterMax, 0, 1), 0, 1, 0)
	end

	if hasAir then
		local target = pl:GetAttribute("AirMeter") or 0
		shownAir = shownAir + (target - shownAir) * math.clamp(dt * 12, 0, 1)
		if math.abs(shownAir - target) < 0.005 then shownAir = target end
		airFill.Size = UDim2.new(math.clamp(shownAir / airMax, 0, 1), 0, 1, 0)
	end

	local remain = cooldownUntil - os.clock()
	if remain > 0 then
		cd.Visible = true
		local f = math.clamp(remain / cooldownDur, 0.02, 1)
		cd.Size = UDim2.new(1, 0, f, 0)
		-- v55: keep the countdown number centred on the button (it used to ride the shrinking overlay up to the top edge)
		cdText.Size = UDim2.new(1, 0, 1 / f, 0)
		cdText.Text = string.format("%.0f", math.ceil(remain))
	else
		cd.Visible = false
	end
end)

pl:GetAttributeChangedSignal("CurrentKit"):Connect(refreshKit)
pl:GetAttributeChangedSignal("InRound"):Connect(refreshKit)
pl.ChildAdded:Connect(function(ch)
	if ch.Name == "leaderstats" then task.defer(refreshKit) end
end)
task.defer(refreshKit)
