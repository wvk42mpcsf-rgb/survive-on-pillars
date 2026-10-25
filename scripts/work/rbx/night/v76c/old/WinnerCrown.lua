local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")

local RoundWon = SSS:FindFirstChild("RoundWon")
if not RoundWon then return end

-- v75 (Tab night shift): the winner's crown is a real little crown (gold band + rim, 5 diamond points with gems, a front
-- gem) instead of a plain gold ball. Same rules as before: on the winner's head for 8 s, re-applied on a new body.
local CROWN_PARTS = { -- name, shape, size, offset from the crown centre (band centre), colour, material
	{ "Band", "Cylinder", Vector3.new(0.38, 1.36, 1.36), CFrame.new(0.000, 0.000, 0.000, 0.00000, -1.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Rim", "Cylinder", Vector3.new(0.08, 1.46, 1.46), CFrame.new(0.000, -0.170, 0.000, 0.00000, -1.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(235, 160, 20), Enum.Material.SmoothPlastic },
	{ "Spike1", "Block", Vector3.new(0.30, 0.30, 0.30), CFrame.new(0.000, 0.360, -0.550, 0.78868, -0.57735, -0.21132, 0.57735, 0.57735, 0.57735, -0.21132, -0.57735, 0.78868), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem1", "Ball", Vector3.new(0.20, 0.20, 0.20), CFrame.new(0.000, 0.660, -0.550, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
	{ "Spike2", "Block", Vector3.new(0.30, 0.30, 0.30), CFrame.new(0.523, 0.360, -0.170, 0.44470, 0.37068, -0.81538, 0.57735, 0.57735, 0.57735, 0.68477, -0.72750, 0.04273), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem2", "Ball", Vector3.new(0.20, 0.20, 0.20), CFrame.new(0.523, 0.660, -0.170, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(70, 160, 255), Enum.Material.Neon },
	{ "Spike3", "Block", Vector3.new(0.30, 0.30, 0.30), CFrame.new(0.323, 0.360, 0.445, -0.51384, 0.80644, -0.29261, 0.57735, 0.57735, 0.57735, 0.63454, 0.12773, -0.76227), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem3", "Ball", Vector3.new(0.20, 0.20, 0.20), CFrame.new(0.323, 0.660, 0.445, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
	{ "Spike4", "Block", Vector3.new(0.30, 0.30, 0.30), CFrame.new(-0.323, 0.360, 0.445, -0.76227, 0.12773, 0.63454, 0.57735, 0.57735, 0.57735, -0.29261, 0.80644, -0.51384), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem4", "Ball", Vector3.new(0.20, 0.20, 0.20), CFrame.new(-0.323, 0.660, 0.445, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(70, 160, 255), Enum.Material.Neon },
	{ "Spike5", "Block", Vector3.new(0.30, 0.30, 0.30), CFrame.new(-0.523, 0.360, -0.170, 0.04273, -0.72750, 0.68477, 0.57735, 0.57735, 0.57735, -0.81538, 0.37068, 0.44470), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem5", "Ball", Vector3.new(0.20, 0.20, 0.20), CFrame.new(-0.523, 0.660, -0.170, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
	{ "FrontGem", "Ball", Vector3.new(0.24, 0.24, 0.24), CFrame.new(0.000, 0.000, -0.690, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
}

local function spawnCrown(player, life)
	local char = player and player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return end

	local existing = head:FindFirstChild("Crown")
	if existing then existing:Destroy() end

	local crown = Instance.new("Model")
	crown.Name = "Crown"
	local center
	for _, d in ipairs(CROWN_PARTS) do
		local p = Instance.new("Part")
		p.Name = d[1]
		p.Shape = Enum.PartType[d[2]]
		p.Size = d[3]
		p.Color = d[5]
		p.Material = d[6]
		p.Reflectance = (d[6] == Enum.Material.SmoothPlastic) and 0.12 or 0
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.CFrame = head.CFrame * CFrame.new(0, head.Size.Y / 2 + 0.22, 0) * d[4]
		if not center then
			center = p
		else
			local wc = Instance.new("WeldConstraint")
			wc.Part0 = center
			wc.Part1 = p
			wc.Parent = p
		end
		p.Parent = crown
	end
	crown.PrimaryPart = center

	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = center
	weld.C0 = CFrame.new(0, head.Size.Y / 2 + 0.22, 0) * CROWN_PARTS[1][4]
	weld.Parent = center

	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Name = "Shine"
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120))
	sparkle.LightEmission = 0.6
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Lifetime = NumberRange.new(0.5, 0.9)
	sparkle.Rate = 8
	sparkle.Speed = NumberRange.new(0.5, 1.2)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Parent = center

	crown.Parent = head

	Debris:AddItem(crown, life or 8)
end

-- v45: the round ends right after RoundWon, and Kangaroo/Tank winners get a NEW body (un-morph), which destroyed the crown.
-- Re-apply it on any new body during the crown's 8 s.
local CROWN_TIME = 8
RoundWon.Event:Connect(function(player)
	if player and player:IsA("Player") then
		local t0 = os.clock()
		spawnCrown(player, CROWN_TIME)
		local conn
		conn = player.CharacterAdded:Connect(function(char)
			local left = CROWN_TIME - (os.clock() - t0)
			if left <= 0.5 then return end
			char:WaitForChild("Head", 5)
			left = CROWN_TIME - (os.clock() - t0)
			if left > 0.5 and player.Character == char then spawnCrown(player, left) end
		end)
		task.delay(CROWN_TIME, function() if conn then conn:Disconnect() end end)
	end
end)
