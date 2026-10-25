local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local SSS = game:GetService("ServerScriptService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KnockTag = require(SSS:WaitForChild("KnockTag", 5))

local useEvent = RS:FindFirstChild("UseItem")
if not useEvent then return end

local cooldownEvent = RS:FindFirstChild("ItemCooldown")
if not cooldownEvent then
	cooldownEvent = Instance.new("RemoteEvent")
	cooldownEvent.Name = "ItemCooldown"
	cooldownEvent.Parent = RS
end

local cooldowns = {
	WindBlower = 6,
	FreezeGun = 8,
	SpeedBoost = 10,
	Pull = 7,
	Grapple = 7,
	Swap = 9,
	Shield = 12,
	BombLauncher = 8,
	BounceTrap = 10,
	LaserSword = 5,
	BlackHole = 12,
}
local lastUse = {}

local itemEffectEvent = RS:FindFirstChild("ItemUsed")
if not itemEffectEvent then
	itemEffectEvent = Instance.new("RemoteEvent")
	itemEffectEvent.Name = "ItemUsed"
	itemEffectEvent.Parent = RS
end

local function makeFxPart(pos, color, material, size, shape, transparency)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.Size = size
	p.Shape = shape or Enum.PartType.Ball
	p.Material = material or Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency or 0
	p.CFrame = CFrame.new(pos)
	p.Parent = Workspace
	return p
end

local function spawnShockwave(pos, color, startSize, endSize, duration)
	local p = makeFxPart(pos, color, Enum.Material.Neon, startSize, Enum.PartType.Ball, 0.15)
	TweenService:Create(p, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = endSize,
		Transparency = 1,
	}):Play()
	Debris:AddItem(p, duration + 0.2)
end

local function spawnRing(pos, color, startSize, endSize, duration)
	local p = makeFxPart(pos, color, Enum.Material.Neon, startSize, Enum.PartType.Cylinder, 0.25)
	p.CFrame = CFrame.new(pos)
	TweenService:Create(p, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = endSize,
		Transparency = 1,
	}):Play()
	Debris:AddItem(p, duration + 0.2)
end

local function spawnBeam(fromPos, toPos, color, width, duration)
	local dist = (toPos - fromPos).Magnitude
	if dist < 0.1 then return nil end
	local mid = (fromPos + toPos) / 2
	local p = makeFxPart(mid, color, Enum.Material.Neon, Vector3.new(width, width, dist), Enum.PartType.Cylinder, 0.25)
	p.CFrame = CFrame.lookAt(mid, toPos)
	TweenService:Create(p, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transparency = 1,
	}):Play()
	Debris:AddItem(p, duration + 0.2)
	return p
end

local function spawnGlow(pos, color, radius, duration)
	local p = makeFxPart(pos, color, Enum.Material.Neon, Vector3.new(1,1,1), Enum.PartType.Ball, 0.5)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = radius
	light.Brightness = 3
	light.Parent = p
	TweenService:Create(p, TweenInfo.new(duration), {Transparency = 1}):Play()
	Debris:AddItem(p, duration + 0.2)
end

local function spawnBurst(pos, color, count)
	for i = 1, count do
		local p = makeFxPart(pos, color, Enum.Material.Neon, Vector3.new(0.6,0.6,0.6), Enum.PartType.Ball, 0.2)
		local dir = CFrame.Angles(0, math.rad(i * (360/count)), 0).LookVector
		local bv = Instance.new("BodyVelocity")
		bv.Velocity = dir * 25 + Vector3.new(0, 10, 0)
		bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
		bv.P = 3000
		bv.Parent = p
		Debris:AddItem(p, 0.7)
		Debris:AddItem(bv, 0.4)
	end
end

local function knockback(targetRoot, fromPos, power, knocker)
	if not targetRoot then return end
	if knocker then KnockTag:tag(targetRoot.Parent, knocker) end
	local dir = targetRoot.Position - fromPos
	if dir.Magnitude < 0.1 then dir = Vector3.new(math.random(-1,1),0,math.random(-1,1)) end
	dir = dir.Unit
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = dir * math.abs(power) + Vector3.new(0, math.abs(power) * 0.35, 0)
	bv.MaxForce = Vector3.new(1e5,1e5,1e5)
	bv.P = 3000
	bv.Parent = targetRoot
	Debris:AddItem(bv, 0.4)
end

useEvent.OnServerEvent:Connect(function(player, itemName)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "UseItem", 4, 1) then return end
	if not AntiCheat:ownsTool(player, itemName) then return end

	local char = player.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local hum = char:FindFirstChildWhichIsA("Humanoid")

	local now = os.clock()
	local cd = cooldowns[itemName] or 5
	lastUse[player.UserId] = lastUse[player.UserId] or {}
	if lastUse[player.UserId][itemName] and now - lastUse[player.UserId][itemName] < cd then
		return
	end
	lastUse[player.UserId][itemName] = now
	cooldownEvent:FireClient(player, itemName, cd)

	itemEffectEvent:FireAllClients(itemName, root.Position)

	if itemName == "WindBlower" then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local oroot = other.Character:FindFirstChild("HumanoidRootPart")
				if oroot and (oroot.Position - root.Position).Magnitude <= 30 then
					knockback(oroot, root.Position, 60, player)
				end
			end
		end
		spawnShockwave(root.Position + Vector3.new(0,2,0), Color3.fromRGB(150,220,255), Vector3.new(1,1,1), Vector3.new(12,3,12), 0.4)
		spawnRing(root.Position + Vector3.new(0,1,0), Color3.fromRGB(255,255,255), Vector3.new(2,0.2,2), Vector3.new(8,0.2,8), 0.3)
	elseif itemName == "FreezeGun" then
		local closest, closestDist = nil, 150
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local oroot = other.Character:FindFirstChild("HumanoidRootPart")
				if oroot then
					local d = (oroot.Position - root.Position).Magnitude
					if d < closestDist then closest, closestDist = other, d end
				end
			end
		end
		if closest and closest.Character then
			local oroot = closest.Character:FindFirstChild("HumanoidRootPart")
			local ohum = closest.Character:FindFirstChildWhichIsA("Humanoid")
			spawnBeam(root.Position + Vector3.new(0,2,0), oroot.Position + Vector3.new(0,2,0), Color3.fromRGB(100,180,255), 0.4, 0.4)
			spawnGlow(oroot.Position + Vector3.new(0,2,0), Color3.fromRGB(120,180,255), 8, 0.6)
			spawnRing(oroot.Position + Vector3.new(0,1,0), Color3.fromRGB(120,180,255), Vector3.new(1,0.2,1), Vector3.new(6,0.2,6), 0.5)
			local origSpeed = ohum and ohum.WalkSpeed
			if oroot then oroot.Anchored = true end
			if ohum then ohum.WalkSpeed = 0 end
			task.delay(2, function()
				if oroot and oroot.Parent then oroot.Anchored = false end
				if ohum and ohum.Parent then ohum.WalkSpeed = origSpeed or 16 end
			end)
		end
	elseif itemName == "SpeedBoost" then
		if hum then
			hum.WalkSpeed = hum.WalkSpeed + 40
			spawnRing(root.Position + Vector3.new(0,1,0), Color3.fromRGB(255,220,50), Vector3.new(1,0.2,1), Vector3.new(7,0.2,7), 0.4)
			spawnGlow(root.Position + Vector3.new(0,2,0), Color3.fromRGB(255,220,50), 8, 0.6)
			task.delay(4, function() if hum and hum.Parent then hum.WalkSpeed = math.max(16, hum.WalkSpeed - 40) end end)
		end
	elseif itemName == "Pull" then
		local closest, closestDist = nil, 40
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local oroot = other.Character:FindFirstChild("HumanoidRootPart")
				if oroot then
					local d = (oroot.Position - root.Position).Magnitude
					if d < closestDist then closest, closestDist = other, d end
				end
			end
		end
		if closest and closest.Character then
			local oroot = closest.Character:FindFirstChild("HumanoidRootPart")
			spawnBeam(root.Position + Vector3.new(0,2,0), oroot.Position + Vector3.new(0,2,0), Color3.fromRGB(255,120,220), 0.4, 0.4)
			spawnShockwave(oroot.Position + Vector3.new(0,2,0), Color3.fromRGB(255,120,220), Vector3.new(1,1,1), Vector3.new(6,6,6), 0.3)
			knockback(oroot, root.Position, 70, player)
		end
	elseif itemName == "Grapple" then
		local lookDir = root.CFrame.LookVector
		spawnBeam(root.Position + Vector3.new(0,2,0), root.Position + lookDir * 15 + Vector3.new(0,2,0), Color3.fromRGB(255,180,40), 0.4, 0.4)
		spawnRing(root.Position + Vector3.new(0,1,0), Color3.fromRGB(255,180,40), Vector3.new(1,0.2,1), Vector3.new(6,0.2,6), 0.3)
		local bv = Instance.new("BodyVelocity")
		bv.Velocity = lookDir * 80 + Vector3.new(0, 30, 0)
		bv.MaxForce = Vector3.new(1e5,1e5,1e5)
		bv.P = 3000
		bv.Parent = root
		Debris:AddItem(bv, 0.5)
	elseif itemName == "Swap" then
		local targets = {}
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then table.insert(targets, other.Character) end
		end
		local botsFolder = Workspace:FindFirstChild("Bots")
		if botsFolder then for _, bot in ipairs(botsFolder:GetChildren()) do if bot:IsA("Model") then table.insert(targets, bot) end end end
		local closest, closestDist = nil, 80
		for _, target in ipairs(targets) do
			local oroot = target:FindFirstChild("HumanoidRootPart") or target.PrimaryPart
			if oroot then
				local d = (oroot.Position - root.Position).Magnitude
				if d < closestDist then closest, closestDist = target, d end
			end
		end
		if closest then
			local oroot = closest:FindFirstChild("HumanoidRootPart") or closest.PrimaryPart
			if oroot then
				local myPos = root.Position
				spawnBeam(myPos + Vector3.new(0,2,0), oroot.Position + Vector3.new(0,2,0), Color3.fromRGB(200,120,255), 0.6, 0.5)
				spawnBurst(myPos + Vector3.new(0,2,0), Color3.fromRGB(200,120,255), 8)
				spawnBurst(oroot.Position + Vector3.new(0,2,0), Color3.fromRGB(200,120,255), 8)
				root.CFrame = CFrame.new(oroot.Position + Vector3.new(0,3,0))
				oroot.CFrame = CFrame.new(myPos + Vector3.new(0,3,0))
			end
		end
	elseif itemName == "Shield" then
		spawnGlow(root.Position + Vector3.new(0,2,0), Color3.fromRGB(80,200,255), 8, 0.6)
		spawnShockwave(root.Position + Vector3.new(0,2,0), Color3.fromRGB(80,200,255), Vector3.new(1,1,1), Vector3.new(8,8,8), 0.4)
		local ff = Instance.new("ForceField")
		ff.Visible = true
		ff.Parent = char
		task.delay(3, function() if ff.Parent then ff:Destroy() end end)
	elseif itemName == "BombLauncher" then
		local lookDir = root.CFrame.LookVector
		spawnRing(root.Position + Vector3.new(0,1,0), Color3.fromRGB(255,80,30), Vector3.new(1,0.2,1), Vector3.new(5,0.2,5), 0.3)
		local bomb = Instance.new("Part")
		bomb.Shape = Enum.PartType.Ball
		bomb.Size = Vector3.new(1.5,1.5,1.5)
		bomb.Material = Enum.Material.Neon
		bomb.Color = Color3.fromRGB(255,80,30)
		bomb.CFrame = root.CFrame * CFrame.new(0,1,-3)
		bomb.CanCollide = true
		bomb.Parent = Workspace
		bomb.AssemblyLinearVelocity = lookDir * 90 + Vector3.new(0,20,0)
		Debris:AddItem(bomb, 4)
		task.delay(1.6, function()
			if not bomb.Parent then return end
			local pos = bomb.Position
			spawnShockwave(pos, Color3.fromRGB(255,80,30), Vector3.new(1,1,1), Vector3.new(18,18,18), 0.5)
			spawnGlow(pos, Color3.fromRGB(255,160,60), 15, 0.6)
			spawnBurst(pos, Color3.fromRGB(255,160,60), 12)
			for _, other in ipairs(Players:GetPlayers()) do
				if other ~= player and other.Character then
					local oroot = other.Character:FindFirstChild("HumanoidRootPart")
					if oroot and (oroot.Position - pos).Magnitude <= 18 then
						knockback(oroot, pos, 80, player)
					end
				end
			end
			bomb:Destroy()
		end)
	elseif itemName == "BounceTrap" then
		local pad = Instance.new("Part")
		pad.Shape = Enum.PartType.Cylinder
		pad.Size = Vector3.new(1,6,6)
		pad.Orientation = Vector3.new(0,0,90)
		pad.Material = Enum.Material.Neon
		pad.Color = Color3.fromRGB(255,220,40)
		pad.Anchored = true
		pad.CanCollide = false
		pad.CFrame = root.CFrame * CFrame.new(0,-2.5,-6)
		pad.Parent = Workspace
		local glow = spawnGlow(pad.Position, Color3.fromRGB(255,220,40), 10, 0.6)
		Debris:AddItem(pad, 8)
		local touched = {}
		local conn
		conn = pad.Touched:Connect(function(hit)
			local targetRoot = hit.Parent and (hit.Parent:FindFirstChild("HumanoidRootPart") or hit.Parent.PrimaryPart)
			if not targetRoot or touched[targetRoot] then return end
			touched[targetRoot] = true
			spawnRing(pad.Position, Color3.fromRGB(255,220,40), Vector3.new(1,0.2,1), Vector3.new(6,0.2,6), 0.3)
			local bv = Instance.new("BodyVelocity")
			bv.Velocity = Vector3.new(0,120,0)
			bv.MaxForce = Vector3.new(1e5,1e5,1e5)
			bv.P = 3000
			bv.Parent = targetRoot
			Debris:AddItem(bv, 0.3)
		end)
		task.delay(8, function() if conn then conn:Disconnect() end if pad.Parent then pad:Destroy() end if glow.Parent then glow:Destroy() end end)
	elseif itemName == "LaserSword" then
		local origin = root.Position
		local forward = root.CFrame.LookVector
		local swordBeam = makeFxPart(root.Position + forward * 4, Color3.fromRGB(255,80,40), Enum.Material.Neon, Vector3.new(0.4,0.4,8), Enum.PartType.Block, 0)
		swordBeam.CFrame = root.CFrame * CFrame.new(0,2,-4)
		local swingEnd = root.CFrame * CFrame.new(0,2,-4) * CFrame.Angles(0, math.rad(120), 0)
		TweenService:Create(swordBeam, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = swingEnd}):Play()
		spawnShockwave(origin + forward * 6, Color3.fromRGB(255,80,40), Vector3.new(1,1,1), Vector3.new(8,3,8), 0.3)
		Debris:AddItem(swordBeam, 0.4)
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local oroot = other.Character:FindFirstChild("HumanoidRootPart")
				if oroot then
					local offset = oroot.Position - origin
					local dist = offset.Magnitude
					if dist <= 10 and forward:Dot(offset.Unit) > 0.3 then
						knockback(oroot, origin, 60, player)
					end
				end
			end
		end
	elseif itemName == "BlackHole" then
		local orb = Instance.new("Part")
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(3,3,3)
		orb.Material = Enum.Material.Neon
		orb.Color = Color3.fromRGB(120,40,220)
		orb.Anchored = true
		orb.CanCollide = false
		orb.Transparency = 0.1
		orb.CFrame = root.CFrame * CFrame.new(0,3,-12)
		orb.Parent = Workspace
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(180,80,255)
		light.Range = 20
		light.Brightness = 4
		light.Parent = orb
		Debris:AddItem(orb, 3)
		local endTime = os.clock() + 3
		task.spawn(function()
			while os.clock() < endTime and orb.Parent do
				spawnRing(orb.Position, Color3.fromRGB(120,40,220), Vector3.new(1,0.2,1), Vector3.new(6,0.2,6), 0.3)
				for _, other in ipairs(Players:GetPlayers()) do
					if other ~= player and other.Character then
						local oroot = other.Character:FindFirstChild("HumanoidRootPart")
						if oroot and (oroot.Position - orb.Position).Magnitude <= 40 then
							oroot.AssemblyLinearVelocity = (orb.Position - oroot.Position).Unit * 50
						end
					end
				end
				task.wait(0.3)
			end
			if orb.Parent then orb:Destroy() end
		end)
	end
end)
