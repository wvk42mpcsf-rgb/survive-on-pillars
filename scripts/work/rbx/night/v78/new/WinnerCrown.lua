local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")

local RoundWon = SSS:FindFirstChild("RoundWon")
if not RoundWon then return end

-- v75/v76 (Tab night shift): the winner's crown is a real little crown (gold band + rim, 5 upright points, each 4 wedges
-- crossed so it reads the same from every angle, leaning slightly out, a small gem seated in each tip, a front gem) instead of a plain gold ball. Same rules as before: on the winner's head for 8 s, re-applied on a new body.
local CROWN_PARTS = { -- name, shape, size, offset from the crown centre (band centre), colour, material
	{ "Band", "Cylinder", Vector3.new(0.380, 1.360, 1.360), CFrame.new(0.000, 0.000, 0.000, 0.00000, -1.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Rim", "Cylinder", Vector3.new(0.080, 1.440, 1.440), CFrame.new(0.000, -0.170, 0.000, 0.00000, -1.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point1a", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(-0.110, 0.410, -0.600, 0.00000, 0.00000, 1.00000, -0.17365, 0.98481, 0.00000, -0.98481, -0.17365, 0.00000), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point1b", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(0.110, 0.410, -0.600, -0.00000, 0.00000, -1.00000, 0.17365, 0.98481, -0.00000, 0.98481, -0.17365, -0.00000), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point1c", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(0.000, 0.391, -0.708, 1.00000, 0.00000, -0.00000, 0.00000, 0.98481, 0.17365, 0.00000, -0.17365, 0.98481), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point1d", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(0.000, 0.429, -0.492, -1.00000, 0.00000, 0.00000, -0.00000, 0.98481, -0.17365, -0.00000, -0.17365, -0.98481), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem1", "Ball", Vector3.new(0.130, 0.130, 0.130), CFrame.new(0.000, 0.671, -0.646, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
	{ "Point2a", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(0.537, 0.410, -0.290, 0.93661, 0.16515, 0.30902, -0.17365, 0.98481, 0.00000, -0.30432, -0.05366, 0.95106), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point2b", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(0.605, 0.410, -0.081, -0.93661, 0.16515, -0.30902, 0.17365, 0.98481, -0.00000, 0.30432, -0.05366, -0.95106), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point2c", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(0.674, 0.391, -0.219, 0.30902, 0.16515, -0.93661, 0.00000, 0.98481, 0.17365, 0.95106, -0.05366, 0.30432), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point2d", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(0.468, 0.429, -0.152, -0.30902, 0.16515, 0.93661, -0.00000, 0.98481, -0.17365, -0.95106, -0.05366, -0.30432), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem2", "Ball", Vector3.new(0.130, 0.130, 0.130), CFrame.new(0.614, 0.671, -0.200, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(70, 160, 255), Enum.Material.Neon },
	{ "Point3a", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(0.442, 0.410, 0.421, 0.57886, 0.10207, -0.80902, -0.17365, 0.98481, 0.00000, 0.79673, 0.14048, 0.58779), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point3b", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(0.264, 0.410, 0.550, -0.57886, 0.10207, 0.80902, 0.17365, 0.98481, -0.00000, -0.79673, 0.14048, -0.58779), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point3c", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(0.416, 0.391, 0.573, -0.80902, 0.10207, -0.57886, 0.00000, 0.98481, 0.17365, 0.58779, 0.14048, -0.79673), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point3d", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(0.289, 0.429, 0.398, 0.80902, 0.10207, 0.57886, -0.00000, 0.98481, -0.17365, -0.58779, 0.14048, 0.79673), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem3", "Ball", Vector3.new(0.130, 0.130, 0.130), CFrame.new(0.380, 0.671, 0.523, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
	{ "Point4a", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(-0.264, 0.410, 0.550, -0.57886, -0.10207, -0.80902, -0.17365, 0.98481, 0.00000, 0.79673, 0.14048, -0.58779), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point4b", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(-0.442, 0.410, 0.421, 0.57886, -0.10207, 0.80902, 0.17365, 0.98481, -0.00000, -0.79673, 0.14048, 0.58779), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point4c", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(-0.416, 0.391, 0.573, -0.80902, -0.10207, 0.57886, 0.00000, 0.98481, 0.17365, -0.58779, 0.14048, -0.79673), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point4d", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(-0.289, 0.429, 0.398, 0.80902, -0.10207, -0.57886, -0.00000, 0.98481, -0.17365, 0.58779, 0.14048, 0.79673), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem4", "Ball", Vector3.new(0.130, 0.130, 0.130), CFrame.new(-0.380, 0.671, 0.523, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(70, 160, 255), Enum.Material.Neon },
	{ "Point5a", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(-0.605, 0.410, -0.081, -0.93661, -0.16515, 0.30902, -0.17365, 0.98481, 0.00000, -0.30432, -0.05366, -0.95106), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point5b", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(-0.537, 0.410, -0.290, 0.93661, -0.16515, -0.30902, 0.17365, 0.98481, -0.00000, 0.30432, -0.05366, 0.95106), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point5c", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(-0.674, 0.391, -0.219, 0.30902, -0.16515, 0.93661, 0.00000, 0.98481, 0.17365, -0.95106, -0.05366, 0.30432), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Point5d", "Wedge", Vector3.new(0.150, 0.560, 0.220), CFrame.new(-0.468, 0.429, -0.152, -0.30902, -0.16515, -0.93661, -0.00000, 0.98481, -0.17365, 0.95106, -0.05366, -0.30432), Color3.fromRGB(255, 196, 40), Enum.Material.SmoothPlastic },
	{ "Gem5", "Ball", Vector3.new(0.130, 0.130, 0.130), CFrame.new(-0.614, 0.671, -0.200, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
	{ "FrontGem", "Ball", Vector3.new(0.160, 0.160, 0.160), CFrame.new(0.000, 0.000, -0.690, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000, 0.00000, 0.00000, 0.00000, 1.00000), Color3.fromRGB(255, 70, 90), Enum.Material.Neon },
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
