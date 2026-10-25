local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local script = script
local enabled = true

-- Save original sky state so we can restore it if the polish is turned off.
local saved = {
	ClockTime = Lighting.ClockTime,
}

local function restore()
	pcall(function()
		Lighting.ClockTime = saved.ClockTime
	end)
end

-- Toggle off (set script.Enabled = false) or call restore via command to undo all dynamic visuals.
local function buildClouds()
	local cloudFolder = Workspace:FindFirstChild("PolishClouds")
	if cloudFolder then cloudFolder:Destroy() end
	cloudFolder = Instance.new("Folder")
	cloudFolder.Name = "PolishClouds"
	cloudFolder.Parent = Workspace

	local cloudData = {
		{pos = Vector3.new(-150, 650, -200), scale = 24},
		{pos = Vector3.new(200, 620, -350), scale = 30},
		{pos = Vector3.new(400, 680, 100), scale = 26},
		{pos = Vector3.new(-400, 600, 300), scale = 32},
		{pos = Vector3.new(100, 710, 500), scale = 28},
		{pos = Vector3.new(-300, 660, -450), scale = 25},
		{pos = Vector3.new(500, 630, -200), scale = 22},
		{pos = Vector3.new(-500, 700, 150), scale = 35},
	}

	for _, data in ipairs(cloudData) do
		local cloud = Instance.new("Model")
		cloud.Name = "Cloud"
		cloud.Parent = cloudFolder
		cloud:PivotTo(CFrame.new(data.pos))

		for i = 1, math.random(4, 6) do
			local part = Instance.new("Part")
			part.Name = "Puff"
			part.Shape = Enum.PartType.Ball
			part.Size = Vector3.new(data.scale, data.scale * 0.45, data.scale) * (0.55 + math.random() * 0.6)
			part.Color = Color3.fromRGB(255, 255, 255)
			part.Material = Enum.Material.SmoothPlastic
			part.Transparency = 0.25
			part.Anchored = true
			part.CanCollide = false
			part.CastShadow = false
			part.CFrame = CFrame.new(data.pos + Vector3.new((i - 3) * data.scale * 0.45, math.sin(i) * 7, (i % 2 == 0 and 1 or -1) * data.scale * 0.3))
			part.Parent = cloud
		end
	end
end

local function animateSky()
	-- REMOVED: used to tween Lighting.ClockTime (auto-changed the game's lighting look).
	-- ClockTime is now fixed at 14 for the clean Bedwars-style look.
end

buildClouds()

local drifting = {}
local cloudFolder = Workspace:FindFirstChild("PolishClouds")
if cloudFolder then
	for _, cloud in ipairs(cloudFolder:GetChildren()) do
		if cloud:IsA("Model") then
			drifting[cloud] = {
				start = cloud:GetPivot().Position,
				speed = Vector3.new((math.random() - 0.5) * 5, 0, (math.random() - 0.5) * 5),
				baseY = cloud:GetPivot().Position.Y,
			}
		end
	end
end

RunService.Heartbeat:Connect(function(dt)
	if not enabled then return end
	for cloud, data in pairs(drifting) do
		if cloud and cloud.Parent then
			local cf = cloud:GetPivot()
			local pos = cf.Position + data.speed * dt
			pos = Vector3.new(pos.X, data.baseY + math.sin(os.clock() * 0.4 + pos.X) * 10, pos.Z)
			cloud:PivotTo(CFrame.new(pos))
		end
	end
end)

animateSky()

script:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not script.Enabled then
		restore()
	end
end)
