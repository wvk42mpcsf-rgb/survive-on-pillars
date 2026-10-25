--!strict
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local screen = script.Parent
local main = screen:WaitForChild("Main", 5)
if not main then return end

local status = main:WaitForChild("Status", 5)
local targetLabel = main:WaitForChild("TargetName", 5)
local prevBtn = main:WaitForChild("PrevBtn", 5)
local nextBtn = main:WaitForChild("NextBtn", 5)
local exitBtn = main:WaitForChild("ExitBtn", 5)

local DUMMY_NAME_PATTERN = "^Dummy_"
local ARENA_MAX_Y = 300 -- Lobby is at Y=400, arena is at Y=143

local targets = {}
local spectatingIndex = 1
local currentTarget = nil
local spectating = false
local deathConnection = nil
local ancestryConnection = nil

-- Free camera control (right-click drag to look, WASD to move, Q/E up/down, scroll to zoom)
local camera = Workspace.CurrentCamera
local camYaw = 0
local camPitch = -0.35
local camDist = 20
local camFocus = Vector3.new(0, 0, 0)
local freeCamConnection = nil
local inputBeganConnection = nil
local inputChangedConnection = nil
local inputEndedConnection = nil
local isDragging = false
local pressedKeys = {}
local camMoveSpeed = 30

local function getTargetRoot(target)
	if not target or not target.character then return nil end
	return target.character:FindFirstChild("HumanoidRootPart")
		or target.character:FindFirstChild("Torso")
		or target.character:FindFirstChild("UpperTorso")
		or (target.character:IsA("Model") and target.character.PrimaryPart)
end

local function updateFreeCamera(dt)
	if not spectating then return end
	local cam = Workspace.CurrentCamera
	if not cam then return end

	-- Stay locked onto the current spectate target.
	local root = currentTarget and getTargetRoot(currentTarget)
	if root then
		camFocus = root.Position + Vector3.new(0, 1.5, 0)
	end

	local yawCF = CFrame.Angles(0, camYaw, 0)
	local pitchCF = CFrame.Angles(camPitch, 0, 0)
	local offset = yawCF * pitchCF * Vector3.new(0, 0, camDist)
	cam.CameraType = Enum.CameraType.Custom
	cam.CFrame = CFrame.lookAt(camFocus + offset, camFocus)
end

local function stopFreeCamera()
	if freeCamConnection then
		freeCamConnection:Disconnect()
		freeCamConnection = nil
	end
	if inputBeganConnection then
		inputBeganConnection:Disconnect()
		inputBeganConnection = nil
	end
	if inputChangedConnection then
		inputChangedConnection:Disconnect()
		inputChangedConnection = nil
	end
	if inputEndedConnection then
		inputEndedConnection:Disconnect()
		inputEndedConnection = nil
	end
	isDragging = false
	pressedKeys = {}
end

local function startFreeCamera()
	if freeCamConnection then return end

	local root = currentTarget and getTargetRoot(currentTarget)
	if root then
		camFocus = root.Position + Vector3.new(0, 1.5, 0)
	end

	camera = Workspace.CurrentCamera
	if not camera then return end

	camera.CameraType = Enum.CameraType.Custom
	freeCamConnection = RunService.RenderStepped:Connect(updateFreeCamera)

	inputBeganConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			isDragging = true
		elseif input.UserInputType == Enum.UserInputType.MouseWheel then
			camDist = math.clamp(camDist - input.Position.Z * 0.75, 4, 120)
		elseif input.KeyCode == Enum.KeyCode.Left then
			camYaw = camYaw + math.rad(10)
		elseif input.KeyCode == Enum.KeyCode.Right then
			camYaw = camYaw - math.rad(10)
		elseif input.KeyCode == Enum.KeyCode.Up then
			camPitch = math.clamp(camPitch + math.rad(10), -1.35, 1.35)
		elseif input.KeyCode == Enum.KeyCode.Down then
			camPitch = math.clamp(camPitch - math.rad(10), -1.35, 1.35)
		end
	end)

	inputChangedConnection = UserInputService.InputChanged:Connect(function(input, gameProcessed)
		if input.UserInputType == Enum.UserInputType.MouseMovement and isDragging then
			camYaw = camYaw - math.rad(input.Delta.X) * 0.4
			camPitch = math.clamp(camPitch - math.rad(input.Delta.Y) * 0.4, -1.35, 1.35)
		end
	end)

	inputEndedConnection = UserInputService.InputEnded:Connect(function(input, gameProcessed)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			isDragging = false
		end
	end)
end

local function getRootPart(model: Instance?)
	if not model then return nil end
	return model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or (model:IsA("Model") and model.PrimaryPart)
end

local function isAliveModel(model)
	if not model or not model.Parent then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	local root = getRootPart(model)
	if not root or not root:IsA("BasePart") then return false end
	-- Must be in the arena area (below lobby)
	if root.Position.Y > ARENA_MAX_Y or root.Position.Y < -10 then return false end
	return true
end

local function getDummyCandidates()
	local candidates = Workspace:GetChildren()
	local dummyFolder = Workspace:FindFirstChild("Dummies")
	if dummyFolder then
		local children = dummyFolder:GetChildren()
		if #children > 0 then candidates = children end
	end
	local botsFolder = Workspace:FindFirstChild("Bots")
	if botsFolder then
		local children = botsFolder:GetChildren()
		for _, child in ipairs(children) do
			table.insert(candidates, child)
		end
	end
	return candidates
end

local function getAliveTargets()
	local list = {}

	-- Real players currently fighting in the arena
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			local char = plr.Character
			if isAliveModel(char) then
				table.insert(list, {
					name = plr.DisplayName or plr.Name,
					character = char,
					isPlayer = true,
					player = plr,
				})
			end
		end
	end

	-- Dummy NPCs and smart bots in Arena
	local myChar = player.Character
	for _, model in ipairs(getDummyCandidates()) do
		if model:IsA("Model")
			and model ~= myChar
			and (model:GetAttribute("IsBot") or model.Name:match(DUMMY_NAME_PATTERN) or model.Name:lower():find("dummy"))
			and isAliveModel(model)
			and not Players:GetPlayerFromCharacter(model) then
			local cleanName
			if model:GetAttribute("IsBot") then
				cleanName = model:GetAttribute("BotDisplayName") or model:GetAttribute("BotName") or model.Name -- v63: shown like a player's display name
			else
				cleanName = model.Name:gsub("^Dummy_", "Dummy ")
			end
			table.insert(list, {
				name = cleanName,
				character = model,
				isPlayer = false,
				player = nil,
			})
		end
	end

	table.sort(list, function(a, b) return a.name < b.name end)
	return list
end

local function updateTargetLabel()
	if currentTarget and currentTarget.character and isAliveModel(currentTarget.character) then
		targetLabel.Text = currentTarget.name
		status.Text = "SPECTATING (" .. spectatingIndex .. "/" .. #targets .. ")"
	else
		targetLabel.Text = "No Active Fighters"
		status.Text = "LOOKING FOR MATCH..."
	end
end

local function resetCamera()
	local camera = Workspace.CurrentCamera
	if not camera then return end
	local subject: Instance? = nil
	if player.Character then
		subject = player.Character:FindFirstChildOfClass("Humanoid") or player.Character
	else
		subject = player
	end
	camera.CameraSubject = subject
	camera.CameraType = Enum.CameraType.Custom
end

local function unwatchTarget()
	if deathConnection then
		deathConnection:Disconnect()
		deathConnection = nil
	end
	if ancestryConnection then
		ancestryConnection:Disconnect()
		ancestryConnection = nil
	end
end

local setTargetByIndex

local function stopSpectating()
	spectating = false
	stopFreeCamera()
	unwatchTarget()
	currentTarget = nil
	targets = {}
	spectatingIndex = 1
	status.Text = "SPECTATE"
	targetLabel.Text = "—"
	resetCamera()
end

local function focusTarget()
	if not spectating then return end
	if not (currentTarget and currentTarget.character and isAliveModel(currentTarget.character)) then
		targets = getAliveTargets()
		if #targets == 0 then
			stopSpectating()
			status.Text = "NO PLAYERS IN ARENA"
			targetLabel.Text = "Waiting for round..."
			return
		end
		setTargetByIndex(spectatingIndex)
		return
	end

	startFreeCamera()
	updateTargetLabel()
end

local function watchTarget(target)
	unwatchTarget()
	if not target or not target.character then return end
	local hum = target.character:FindFirstChildOfClass("Humanoid")
	if hum then
		deathConnection = hum.Died:Connect(function()
			unwatchTarget()
			status.Text = "TARGET ELIMINATED — SWITCHING..."
			task.wait(0.7)
			targets = getAliveTargets()
			if #targets == 0 then
				stopSpectating()
				status.Text = "NO PLAYERS IN ARENA"
				targetLabel.Text = "Waiting for round..."
			else
				spectatingIndex = math.clamp(spectatingIndex, 1, #targets)
				setTargetByIndex(spectatingIndex)
			end
		end)
	end
	ancestryConnection = target.character.AncestryChanged:Connect(function(_, parent)
		if not parent then
			unwatchTarget()
			task.wait(0.2)
			targets = getAliveTargets()
			if #targets == 0 then
				stopSpectating()
				status.Text = "NO PLAYERS IN ARENA"
				targetLabel.Text = "Waiting for round..."
			else
				setTargetByIndex(spectatingIndex)
			end
		end
	end)
end

setTargetByIndex = function(idx)
	if #targets == 0 then
		stopSpectating()
		return
	end
	if idx < 1 then idx = #targets end
	if idx > #targets then idx = 1 end
	spectatingIndex = idx
	currentTarget = targets[spectatingIndex]
	focusTarget()
	watchTarget(currentTarget)
end

local function refreshAndStart()
	targets = getAliveTargets()
	if #targets == 0 then
		spectating = true
		status.Text = "NO PLAYERS IN ARENA"
		targetLabel.Text = "Waiting for round..."
		resetCamera()
		return
	end

	spectating = true
	setTargetByIndex(1)
end

screen:GetPropertyChangedSignal("Enabled"):Connect(function()
	if screen.Enabled then
		refreshAndStart()
	else
		stopSpectating()
	end
end)

prevBtn.MouseButton1Click:Connect(function()
	if not screen.Enabled then return end
	targets = getAliveTargets()
	setTargetByIndex(spectatingIndex - 1)
end)

nextBtn.MouseButton1Click:Connect(function()
	if not screen.Enabled then return end
	targets = getAliveTargets()
	setTargetByIndex(spectatingIndex + 1)
end)

exitBtn.MouseButton1Click:Connect(function()
	screen.Enabled = false
end)

-- Reset spectate if local player is teleported/respawned for a new round
player.CharacterAdded:Connect(function()
	if not player:GetAttribute("AFKMode") and screen.Enabled then
		screen.Enabled = false
	end
end)

-- AFK no longer auto-opens spectate. The player can open it manually.

-- Removed auto-open on RoundStart for AFK players.

-- v80 (Tab): when the last fighter went out, spectate said "Waiting for round..." and stayed on it: nothing picked the next
-- round's fighters up until you pressed a side arrow. While the panel is open with nobody to watch, look again every second.
task.spawn(function()
	while true do
		task.wait(1)
		if screen.Enabled and not (currentTarget and currentTarget.character and isAliveModel(currentTarget.character)) then
			local ok, list = pcall(getAliveTargets)
			if ok and #list > 0 then
				targets = list
				spectating = true
				pcall(setTargetByIndex, 1)
			end
		end
	end
end)
