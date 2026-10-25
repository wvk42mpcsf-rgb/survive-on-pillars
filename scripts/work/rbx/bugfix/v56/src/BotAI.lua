local BotAI = {}
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local ChatService = game:GetService("Chat")

local ARENA_MIN_Y = -10
local ARENA_MAX_Y = 300
local PROJECTILE_SPEED = 55
local BASE_WALKSPEED = 16

local activeThreats = {}

-- v44 (Tab, Oct 10 2026): bots' items use the shared speed system and respect Shield / Fortify / Sloth like players' items.
local CombatUtil = nil
pcall(function() CombatUtil = require(game:GetService("ServerScriptService"):WaitForChild("CombatUtil", 10)) end)
local function protected(model) return CombatUtil ~= nil and CombatUtil.isProtected(model) end

-- Send a chat message as the bot (fallback-safe).
local function botSay(model, message)
	pcall(function()
		local head = model and model:FindFirstChild("Head")
		if head then
			ChatService:Chat(head, message, Enum.ChatColor.White)
		end
	end)
end

local function getRoot(model)
	return model and model:FindFirstChild("HumanoidRootPart") or nil
end

local function getHumanoid(model)
	return model and model:FindFirstChildOfClass("Humanoid") or nil
end

local function getAllFighters(excludeModel)
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		if char and char ~= excludeModel then
			local root = getRoot(char)
			local hum = getHumanoid(char)
			if root and hum and hum.Health > 0 and root.Position.Y > ARENA_MIN_Y and root.Position.Y < ARENA_MAX_Y then
				table.insert(list, {model = char, root = root, hum = hum, isBot = false})
			end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, other in ipairs(bots:GetChildren()) do
			if other:IsA("Model") and other ~= excludeModel then
				local root = getRoot(other)
				local hum = getHumanoid(other)
				if root and hum and hum.Health > 0 and root.Position.Y > ARENA_MIN_Y and root.Position.Y < ARENA_MAX_Y then
					table.insert(list, {model = other, root = root, hum = hum, isBot = true})
				end
			end
		end
	end
	return list
end

local function getPreferredTarget(model, cachedFighters, currentTarget)
	local myRoot = getRoot(model)
	if not myRoot then return nil end

	local targets = {}
	local fighters = cachedFighters or getAllFighters(model)
	for _, fighter in ipairs(fighters) do
		local d = (fighter.root.Position - myRoot.Position).Magnitude
		-- v56: bots can't see a phased (invisible) Phantom
		if d <= 180 and not (fighter.model and fighter.model:GetAttribute("Phased")) then
			fighter.distance = d
			table.insert(targets, fighter)
		end
	end

	if #targets == 0 then return nil end

	-- Prefer real players, then low-health targets, then nearest.
	-- Add stickiness: keep current target unless a clearly better option appears.
	local function targetScore(f)
		local health = f.hum and f.hum.Health or 100
		local stickBonus = (currentTarget and f.model == currentTarget) and 15 or 0
		return f.distance - (100 - health) * 0.6 - stickBonus
	end
	table.sort(targets, function(a, b)
		if a.isBot ~= b.isBot then
			return not a.isBot
		end
		return targetScore(a) < targetScore(b)
	end)
	return targets[1]
end

local function getEdgeDanger(rootPos, centerX, centerZ, halfX, halfZ)
	local dx = math.abs(rootPos.X - centerX)
	local dz = math.abs(rootPos.Z - centerZ)
	local minDist = math.min(halfX - dx, halfZ - dz)
	return minDist
end

-- Returns true if the bot is in danger of falling off and should move toward center.
local function isNearEdge(rootPos, centerX, centerZ, halfX, halfZ, threshold)
	return getEdgeDanger(rootPos, centerX, centerZ, halfX, halfZ) < threshold
end
-- Direction from current position back toward the platform center.
local function towardCenterDir(rootPos, centerX, centerZ)
	local dir = Vector3.new(centerX - rootPos.X, 0, centerZ - rootPos.Z)
	if dir.Magnitude < 0.1 then
		dir = Vector3.new(1, 0, 0)
	else
		dir = dir.Unit
	end
	return dir
end


-- Anti-grouping: find nearest fighter and return a direction to spread away from them.
local function getSpreadDirection(root, fighters, myModel)
	local nearest = nil
	local nearestDist = math.huge
	for _, f in ipairs(fighters) do
		if f.model ~= myModel then
			local d = (f.root.Position - root.Position).Magnitude
			if d < nearestDist then
				nearestDist = d
				nearest = f
			end
		end
	end
	if not nearest then return nil end
	local away = root.Position - nearest.root.Position
	away = Vector3.new(away.X, 0, away.Z)
	if away.Magnitude < 0.1 then away = Vector3.new(math.random(-1,1), 0, math.random(-1,1)) end
	return away.Unit
end

local function clampToSafeZone(pos, centerX, centerZ, halfX, halfZ, margin)
	local minX = centerX - halfX + margin
	local maxX = centerX + halfX - margin
	local minZ = centerZ - halfZ + margin
	local maxZ = centerZ + halfZ - margin
	if minX > maxX then
		local midX = centerX
		minX, maxX = midX, midX
	end
	if minZ > maxZ then
		local midZ = centerZ
		minZ, maxZ = midZ, midZ
	end
	return Vector3.new(
		math.clamp(pos.X, minX, maxX),
		0,
		math.clamp(pos.Z, minZ, maxZ)
	)
end

local function registerThreat(entry)
	table.insert(activeThreats, entry)
end

local function unregisterThreat(entry)
	for i, v in ipairs(activeThreats) do
		if v == entry then
			table.remove(activeThreats, i)
			break
		end
	end
end

local function getActiveThreatsNear(root, excludeModel, radius)
	local result = {}
	for _, entry in ipairs(activeThreats) do
		if entry.part and entry.part.Parent and entry.owner ~= excludeModel then
			local d = (entry.part.Position - root.Position).Magnitude
			if d < radius then
				table.insert(result, {
					part = entry.part,
					owner = entry.owner,
					pos = entry.part.Position,
					vel = entry.vel,
					distance = d,
				})
			end
		end
	end
	return result
end

local function scanPhysicalThreats(root, excludeModel, radius)
	local result = {}
	for _, obj in ipairs(Workspace:GetChildren()) do
		if obj:IsA("BasePart") and not obj.Anchored and obj.Parent ~= excludeModel then
			local vel = obj.AssemblyLinearVelocity
			local speed = vel.Magnitude
			if speed > 25 then
				local d = (obj.Position - root.Position).Magnitude
				if d < radius then
					table.insert(result, {
						part = obj,
						owner = nil,
						pos = obj.Position,
						vel = vel,
						distance = d,
					})
				end
			end
		end
	end
	return result
end

local function knockback(targetRoot, fromPos, power)
	if not targetRoot then return end
	if protected(targetRoot.Parent) then return end
	local dir = targetRoot.Position - fromPos
	if dir.Magnitude < 0.1 then
		dir = Vector3.new(math.random(-1, 1), 0, math.random(-1, 1))
	end
	dir = dir.Unit
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = dir * math.abs(power) + Vector3.new(0, math.abs(power) * 0.35, 0)
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Parent = targetRoot
	Debris:AddItem(bv, 0.4)
end

local function damage(hum, amount)
	if hum and hum.Parent and hum.Health > 0 then
		hum:TakeDamage(amount)
	end
end

local function predictTargetPosition(targetRoot, targetVel, myRoot)
	local startPos = myRoot.Position + Vector3.new(0, 2, 0)
	local targetPos = targetRoot.Position + Vector3.new(0, 2, 0)
	local toTarget = targetPos - startPos
	local dist = toTarget.Magnitude
	if dist < 0.1 then return targetPos end
	local time = dist / PROJECTILE_SPEED
	return targetPos + Vector3.new(targetVel.X * time, 0, targetVel.Z * time)
end

local function applyAccuracy(aimPos, skill)
	local miss = math.max(0, 1 - skill) * 5
	return aimPos + Vector3.new((math.random() * 2 - 1) * miss, 0, (math.random() * 2 - 1) * miss)
end

local function basicShoot(model, targetRoot, targetVel, aimSkill)
	local myRoot = getRoot(model)
	if not myRoot then return end

	local predicted = predictTargetPosition(targetRoot, targetVel, myRoot)
	predicted = applyAccuracy(predicted, aimSkill)

	local startPos = myRoot.Position + Vector3.new(0, 2, 0)
	local dir = predicted - startPos
	if dir.Magnitude < 1 then return end
	dir = dir.Unit

	local projectile = Instance.new("Part")
	projectile.Shape = Enum.PartType.Ball
	projectile.Size = Vector3.new(0.9, 0.9, 0.9)
	projectile.Material = Enum.Material.Neon
	projectile.Color = Color3.fromRGB(255, 170, 40)
	projectile.CanCollide = false
	projectile.Anchored = true
	projectile.Position = startPos
	projectile.Parent = Workspace
	Debris:AddItem(projectile, 6)

	local threat = {
		part = projectile,
		owner = model,
		pos = startPos,
		vel = dir * PROJECTILE_SPEED,
	}
	registerThreat(threat)

	task.spawn(function()
		local speed = PROJECTILE_SPEED
		local life = 0
		while life < 2.4 and projectile.Parent do
			projectile.Position = startPos + dir * (life * speed)
			projectile.Orientation += Vector3.new(8, 8, 8)
			life += 0.05
			task.wait(0.05)
		end

		if projectile.Parent then
			local impactPos = projectile.Position
			for _, fighter in ipairs(getAllFighters(model)) do
				if (fighter.root.Position - impactPos).Magnitude <= 11 then
					knockback(fighter.root, impactPos, 60)
				end
			end
		end

		unregisterThreat(threat)
		projectile:Destroy()
	end)
end

local function useLaserSword(bot, root, enemyRoot)
	knockback(enemyRoot, root.Position, 60)
end

local function useWindBlower(bot, root)
	for _, fighter in ipairs(getAllFighters(bot)) do
		if (fighter.root.Position - root.Position).Magnitude <= 30 then
			knockback(fighter.root, root.Position, 65)
		end
	end
end

local function useSpeedBoost(bot, hum)
	if CombatUtil then CombatUtil.setMod(hum, "item_speed", { add = 40 }, 4) return end
	if hum.WalkSpeed > 30 then return end
	hum.WalkSpeed = BASE_WALKSPEED + 40
	task.delay(4, function()
		if hum.Parent then hum.WalkSpeed = BASE_WALKSPEED end
	end)
end

local function useFreezeSniper(bot, enemy)
	if not enemy then return end
	local root = enemy.root
	local hum = enemy.hum
	if protected(enemy.model) then return end
	if CombatUtil then CombatUtil.freeze(hum, root, 2) return end
	root.Anchored = true
	local oldSpeed = hum.WalkSpeed
	hum.WalkSpeed = 0
	task.delay(2, function()
		if root.Parent then root.Anchored = false end
		if hum.Parent then hum.WalkSpeed = oldSpeed end
	end)
end

local function useSwapper(bot, enemy)
	if not enemy then return end
	local myRoot = getRoot(bot)
	if not myRoot then return end
	if protected(enemy.model) then return end
	local myPos = myRoot.Position
	local enemyPos = enemy.root.Position
	myRoot.CFrame = CFrame.new(enemyPos + Vector3.new(0, 3, 0))
	enemy.root.CFrame = CFrame.new(myPos + Vector3.new(0, 3, 0))
end

local function useShield(bot)
	if CombatUtil then CombatUtil.addShield(bot, 3) return end
	local existing = bot:FindFirstChildOfClass("ForceField")
	if existing then return end
	local ff = Instance.new("ForceField")
	ff.Visible = true
	ff.Parent = bot
	task.delay(3, function()
		if ff.Parent then ff:Destroy() end
	end)
end

local function useMagnetPull(bot, enemy)
	if not enemy then return end
	local myRoot = getRoot(bot)
	if not myRoot then return end
	if protected(enemy.model) then return end
	local dir = (myRoot.Position - enemy.root.Position).Unit
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = dir * 70 + Vector3.new(0, 10, 0)
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Parent = enemy.root
	Debris:AddItem(bv, 0.5)
end

local function useGrappleHook(bot, enemy)
	if not enemy then return end
	local myRoot = getRoot(bot)
	if not myRoot then return end
	local dir = (enemy.root.Position - myRoot.Position).Unit
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = dir * 75 + Vector3.new(0, 25, 0)
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Parent = myRoot
	Debris:AddItem(bv, 0.5)
end

local function useBombLauncher(bot, targetRoot)
	local root = getRoot(bot)
	if not root then return end
	local startPos = root.Position + Vector3.new(0, 1, 0)
	local targetPos = targetRoot.Position + Vector3.new(0, 1, 0)
	local dir = targetPos - startPos
	if dir.Magnitude < 1 then return end
	dir = dir.Unit

	local bomb = Instance.new("Part")
	bomb.Shape = Enum.PartType.Ball
	bomb.Size = Vector3.new(1.5, 1.5, 1.5)
	bomb.Material = Enum.Material.Neon
	bomb.Color = Color3.fromRGB(255, 80, 30)
	bomb.CFrame = root.CFrame * CFrame.new(0, 1, -3)
	bomb.CanCollide = true
	bomb.Parent = Workspace
	bomb.AssemblyLinearVelocity = dir * 70 + Vector3.new(0, 22, 0)
	Debris:AddItem(bomb, 4)

	task.spawn(function()
		task.wait(1.6)
		if not bomb.Parent then return end
		local impactPos = bomb.Position

		for _, fighter in ipairs(getAllFighters(bot)) do
			if (fighter.root.Position - impactPos).Magnitude <= 16 then
				knockback(fighter.root, impactPos, 70)
			end
		end
		bomb:Destroy()
	end)
end

local function useBlackHole(bot, enemy)
	if not enemy then return end
	local orb = Instance.new("Part")
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(3, 3, 3)
	orb.Material = Enum.Material.Neon
	orb.Color = Color3.fromRGB(120, 40, 220)
	orb.Anchored = true
	orb.CanCollide = false
	orb.Transparency = 0.1
	orb.CFrame = enemy.root.CFrame * CFrame.new(0, 3, 0)
	orb.Parent = Workspace

	local endTime = os.clock() + 3
	task.spawn(function()
		while os.clock() < endTime and orb.Parent do
			for _, fighter in ipairs(getAllFighters(bot)) do
				if (fighter.root.Position - orb.Position).Magnitude <= 40 and not protected(fighter.model) then
					local dir = (orb.Position - fighter.root.Position).Unit
					fighter.root.AssemblyLinearVelocity = dir * 50
				end
			end
			task.wait(0.1)
		end
		if orb.Parent then orb:Destroy() end
	end)
end

local function useBounceTrap(bot, root)
	local pad = Instance.new("Part")
	pad.Shape = Enum.PartType.Cylinder
	pad.Size = Vector3.new(1, 6, 6)
	pad.Orientation = Vector3.new(0, 0, 90)
	pad.Material = Enum.Material.Neon
	pad.Color = Color3.fromRGB(255, 220, 40)
	pad.Anchored = true
	pad.CanCollide = false
	pad.CFrame = root.CFrame * CFrame.new(0, -2.5, -4)
	pad.Parent = Workspace

	local touched = {}
	local conn
	conn = pad.Touched:Connect(function(hit)
		local targetModel = hit.Parent
		if not targetModel then return end
		local targetRoot = getRoot(targetModel)
		local targetHum = getHumanoid(targetModel)
		if not targetRoot or not targetHum then return end
		if touched[targetRoot] then return end
		touched[targetRoot] = true
		task.delay(0.3, function() touched[targetRoot] = nil end)
		knockback(targetRoot, pad.Position, 120)
	end)
	task.delay(8, function()
		if conn then conn:Disconnect() end
		if pad.Parent then pad:Destroy() end
	end)
end

local function canUse(toolName, lastUse, now, cooldown)
	if not lastUse[toolName] then return true end
	return now - lastUse[toolName] >= cooldown
end

local function getTool(bot)
	for _, child in ipairs(bot:GetChildren()) do
		if child:IsA("Tool") then return child end
	end
	return nil
end

local function useHeldItem(bot, hum, enemy, lastItemUse, now, root, centerX, centerZ, personality, nearestThreatDist)
	if not enemy then return false end
	if math.random() > personality.itemSkill then return false end
	local tool = getTool(bot)
	if not tool then return false end

	local name = tool.Name
	local dist = (enemy.root.Position - root.Position).Magnitude
	local used = false
	local cooldown = 4

	if name == "Laser Sword" then
		if dist <= 11 and canUse(name, lastItemUse, now, cooldown) then
			useLaserSword(bot, root, enemy.root)
			used = true
		end
	elseif name == "Wind Blower" then
		if dist <= 30 and canUse(name, lastItemUse, now, cooldown) then
			useWindBlower(bot, root)
			used = true
		end
	elseif name == "Speed Boost" then
		if (hum.Health < 60 or dist < 22) and canUse(name, lastItemUse, now, 8) then
			useSpeedBoost(bot, hum)
			used = true
		end
	elseif name == "Freeze Gun" then
		if dist >= 35 and canUse(name, lastItemUse, now, cooldown) then
			useFreezeSniper(bot, enemy)
			used = true
		end
	elseif name == "Swapper" then
		local enemyCenterDist = Vector2.new(enemy.root.Position.X - centerX, enemy.root.Position.Z - centerZ).Magnitude
		local myCenterDist = Vector2.new(root.Position.X - centerX, root.Position.Z - centerZ).Magnitude
		if dist <= 60 and enemyCenterDist > myCenterDist + 6 and canUse(name, lastItemUse, now, 6) then
			useSwapper(bot, enemy)
			used = true
		end
	elseif name == "Shield" then
		if (hum.Health <= 60 or dist <= 12 or (nearestThreatDist and nearestThreatDist < 10)) and canUse(name, lastItemUse, now, 10) then
			useShield(bot)
			used = true
		end
	elseif name == "Magnet Pull" then
		if dist <= 50 and canUse(name, lastItemUse, now, cooldown) then
			useMagnetPull(bot, enemy)
			used = true
		end
	elseif name == "Grapple Hook" then
		if dist > 20 and canUse(name, lastItemUse, now, 6) then
			useGrappleHook(bot, enemy)
			used = true
		end
	elseif name == "Bomb Launcher" then
		if dist <= 55 and canUse(name, lastItemUse, now, 5) then
			useBombLauncher(bot, enemy.root)
			used = true
		end
	elseif name == "Black Hole" then
		if dist <= 55 and canUse(name, lastItemUse, now, 7) then
			useBlackHole(bot, enemy)
			used = true
		end
	elseif name == "Bounce Trap" then
		if dist <= 10 and canUse(name, lastItemUse, now, 10) then
			useBounceTrap(bot, root)
			used = true
		end
	end

	if used then
		lastItemUse[name] = now
	end
	return used
end

local function randomPoint(centerX, centerZ, halfX, halfZ)
	local x = math.clamp(centerX + (math.random() * 2 - 1) * halfX, centerX - halfX, centerX + halfX)
	local z = math.clamp(centerZ + (math.random() * 2 - 1) * halfZ, centerZ - halfZ, centerZ + halfZ)
	return Vector3.new(x, 0, z)
end

local function createAnimator(hum)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	return animator
end

local ANIM_IDS = {
	idle = "rbxassetid://507766388",
	walk = "rbxassetid://507777826",
	run = "rbxassetid://507767714",
	jump = "rbxassetid://507765000",
	fall = "rbxassetid://507767968",
}

local function loadTrack(animator, id)
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	return animator:LoadAnimation(anim)
end

local ANIM_PRIORITY = {
	idle = Enum.AnimationPriority.Idle,
	walk = Enum.AnimationPriority.Movement,
	run  = Enum.AnimationPriority.Movement,
	jump = Enum.AnimationPriority.Movement,
	fall = Enum.AnimationPriority.Movement,
}
-- idle/walk/run loop continuously; jump/fall are one-shot poses.
local ANIM_LOOPED = { idle = true, walk = true, run = true, jump = false, fall = true }

local function setupAnimations(hum)
	local animator = createAnimator(hum)
	local tracks = {}
	for name, id in pairs(ANIM_IDS) do
		local ok, track = pcall(function() return loadTrack(animator, id) end)
		if ok and track then
			track.Looped = ANIM_LOOPED[name] == true
			track.Priority = ANIM_PRIORITY[name] or Enum.AnimationPriority.Movement
			tracks[name] = track
		end
	end
	return tracks
end

-- Smooth crossfade between animation states instead of hard play/stop pops.
-- Only re-issues work when the requested state actually changes.
local function playAnimation(tracks, name, fadeTime)
	fadeTime = fadeTime or 0.2
	local target = tracks[name]
	if not target then return end
	if tracks.__active == name then return end
	tracks.__active = name
	for key, track in pairs(tracks) do
		if type(key) == "string" and key:sub(1, 2) ~= "__"
			and typeof(track) == "Instance" and track:IsA("AnimationTrack") then
			if key == name then
				if not track.IsPlaying then track:Play(fadeTime) end
				track:AdjustWeight(1, fadeTime)
			elseif track.IsPlaying then
				track:Stop(fadeTime)
			end
		end
	end
end

function BotAI.start(model)
	task.spawn(function()
		local root = getRoot(model)
		local hum = getHumanoid(model)
		if not root or not hum then return end

		local centerX = model:GetAttribute("CenterX") or root.Position.X
		local centerZ = model:GetAttribute("CenterZ") or root.Position.Z
		local halfX = model:GetAttribute("HalfSizeX") or 20
		local halfZ = model:GetAttribute("HalfSizeZ") or 20

		-- Distinct playstyle archetypes so every bot has a recognizable human feel.
		local playstyles = {"rusher", "zoner", "trickster", "tactician", "balanced"}
		local playstyle = playstyles[math.random(1, #playstyles)]
		local difficulty = model:GetAttribute("Difficulty") or math.random(1, 5)

		-- Unique personality for every bot.
		local personality = {
			aggression = 0.3 + math.random() * 0.7,
			courage = 0.35 + math.random() * 0.65,
			aimSkill = 0.58 + math.random() * 0.37,
			reaction = 0.06 + math.random() * 0.22,
			preferredRange = 12 + math.random() * 16,
			strafeDir = math.random(1, 2) == 1 and 1 or -1,
			decisionInterval = 0.45 + math.random() * 0.55,
			edgeSafety = 0.55 + math.random() * 0.45,
			itemSkill = 0.45 + math.random() * 0.55,
			dodgeSkill = 0.35 + math.random() * 0.65,
			baseWalkSpeed = 13 + math.random() * 7,
			burstSize = 1 + math.random(3),
			burstCooldown = 0.10 + math.random() * 0.15,
			burstDelay = 0.12,
			jumpiness = 0.02 + math.random() * 0.10,
		}

		if playstyle == "rusher" then
			personality.preferredRange = 8 + math.random() * 7
			personality.aggression = 0.85 + math.random() * 0.15
			personality.courage = 0.8 + math.random() * 0.2
			personality.edgeSafety = 0.35 + math.random() * 0.25
			personality.baseWalkSpeed = 15 + math.random() * 4
		elseif playstyle == "zoner" then
			personality.preferredRange = 22 + math.random() * 10
			personality.aggression = 0.2 + math.random() * 0.2
			personality.courage = 0.3 + math.random() * 0.25
			personality.edgeSafety = 0.75 + math.random() * 0.25
			personality.aimSkill = 0.7 + math.random() * 0.25
			personality.baseWalkSpeed = 13 + math.random() * 3
		elseif playstyle == "trickster" then
			personality.preferredRange = 12 + math.random() * 10
			personality.dodgeSkill = 0.8 + math.random() * 0.2
			personality.itemSkill = 0.7 + math.random() * 0.3
			personality.edgeSafety = 0.5 + math.random() * 0.35
			personality.baseWalkSpeed = 15 + math.random() * 5
		elseif playstyle == "tactician" then
			personality.preferredRange = 16 + math.random() * 10
			personality.aimSkill = 0.82 + math.random() * 0.18
			personality.reaction = 0.06 + math.random() * 0.12
			personality.itemSkill = 0.75 + math.random() * 0.25
			personality.decisionInterval = 0.7 + math.random() * 0.4
			personality.edgeSafety = 0.7 + math.random() * 0.25
			personality.baseWalkSpeed = 15 + math.random() * 4
		end

		-- Hidden difficulty scaling: 1 is weakest, 5 is strongest.
		local diff = math.clamp(difficulty, 1, 5)
		local skillBoost = (diff - 3) * 0.04
		personality.aimSkill = math.clamp(personality.aimSkill + skillBoost, 0.55, 0.96)
		personality.dodgeSkill = math.clamp(personality.dodgeSkill + (diff - 3) * 0.04, 0.3, 0.95)
		personality.itemSkill = math.clamp(personality.itemSkill + (diff - 3) * 0.05, 0.4, 0.95)
		personality.baseWalkSpeed = personality.baseWalkSpeed + (diff - 3) * 0.6
		personality.burstSize = 1 + (diff >= 4 and math.random(2, 3) or math.random(1, 2))
		personality.decisionInterval = math.max(0.25, personality.decisionInterval - (diff - 3) * 0.05)

		hum.WalkSpeed = personality.baseWalkSpeed

		local moveTarget = root.Position
		local lastMoveTarget = moveTarget
		local targetChanged = false
		local currentTarget = nil
		local nextDecisionTime = os.clock()
		local nextAttack = os.clock() + personality.reaction + math.random(1, 2)
		local nextItemCheck = os.clock() + math.random(0.8, 1.8)
		local lastItemUse = {}
		local lastEnemyPos = nil
		local lastEnemyTime = os.clock()
		local enemyVel = Vector3.new(0, 0, 0)
		local nearbyThreats = {}
		local nextThreatScan = os.clock()
		local lastDodgeTime = -100
		local nextChatTime = os.clock() + math.random(8, 20)
		local burstRemaining = 0
		local lastBurstShot = -100
		local lastJumpTime = -100
		local lastHealth = hum.Health
		local nextSpeedUpdate = os.clock() + math.random(2, 5)
		local nextSpreadScan = os.clock()
		local cachedFighters = {}

		local tracks = setupAnimations(hum)

		while root.Parent and hum.Parent and hum.Health > 0 do
			if model:GetAttribute("Frozen") then
				playAnimation(tracks, "idle")
				task.wait(0.3)
				continue
			end

			local now = os.clock()

			-- Refresh cached fighter list before choosing a target.
			if now >= nextSpreadScan then
				cachedFighters = getAllFighters(model)
				nextSpreadScan = now + 0.4 + math.random() * 0.25
			end

			local enemy = getPreferredTarget(model, cachedFighters, currentTarget)
			if enemy and enemy.model ~= currentTarget then
				currentTarget = enemy.model
			end

			-- Contextual human-like chat messages.
			if now >= nextChatTime then
				nextChatTime = now + math.random(12, 30)
				local phrases = {"let's go", "ez", "gg", "watch this", "lol", "come here", "try me", "I'm cracked", "stay mad", "outplayed"}
				if hum.Health < 30 then
					phrases = {"I'm dead", "help", "run", "lag", "no way", "where he at"}
				elseif enemy and (enemy.root.Position - root.Position).Magnitude < 10 then
					phrases = {"get off me", "back up", "1v1 me", "stop", "lol"}
				end
				botSay(model, phrases[math.random(1, #phrases)])
			end

			if enemy then
				if lastEnemyPos then
					local dt = math.max(now - lastEnemyTime, 0.05)
					enemyVel = (enemy.root.Position - lastEnemyPos) / dt
				end
				lastEnemyPos = enemy.root.Position
				lastEnemyTime = now

				local dirToEnemy = enemy.root.Position - root.Position
				dirToEnemy = Vector3.new(dirToEnemy.X, 0, dirToEnemy.Z)
				local dist = dirToEnemy.Magnitude
				if dist > 0.1 then dirToEnemy = dirToEnemy.Unit else dirToEnemy = Vector3.new(1, 0, 0) end

				-- Flinch and jump when taking a big hit.
				if hum.Health < lastHealth - 8 then
					if math.random() < personality.dodgeSkill then
						hum.Jump = true
					end
				end
				lastHealth = hum.Health

				local edgeDanger = getEdgeDanger(root.Position, centerX, centerZ, halfX, halfZ)
				local towardCenter = towardCenterDir(root.Position, centerX, centerZ)


				-- Refresh nearby threats occasionally.
				if now >= nextThreatScan then
					local activeNear = getActiveThreatsNear(root, model, 15)
					local physicalNear = scanPhysicalThreats(root, model, 15)
					nearbyThreats = {}
					for _, t in ipairs(activeNear) do table.insert(nearbyThreats, t) end
					for _, t in ipairs(physicalNear) do table.insert(nearbyThreats, t) end
					nextThreatScan = now + 0.28 + math.random() * 0.25
				end

				local nearestThreat = nil
				local nearestThreatDist = math.huge
				for _, threat in ipairs(nearbyThreats) do
					if threat.distance < nearestThreatDist then
						nearestThreat = threat
						nearestThreatDist = threat.distance
					end
				end

				local desiredDir = nil
				local action = "strafe"

				if nearestThreat and nearestThreatDist < 10 and now - lastDodgeTime > 0.9 and math.random() < personality.dodgeSkill then
					-- Dodge perpendicular to incoming threat.
					local threatDir = nearestThreat.vel
					if threatDir.Magnitude < 0.1 then threatDir = Vector3.new(1, 0, 0) else threatDir = threatDir.Unit end
					local side = math.random(1, 2) == 1 and 1 or -1
					local dodgeDir = Vector3.new(-threatDir.Z, 0, threatDir.X) * side
					if dodgeDir.Magnitude > 1 then dodgeDir = dodgeDir.Unit end
					desiredDir = dodgeDir
					action = "dodge"
					lastDodgeTime = now
				elseif hum.Health < 28 and dist < 14 * personality.courage then
					-- Retreat away from enemy.
					desiredDir = (-dirToEnemy + towardCenter * 1.2).Unit
					action = "retreat"
				elseif dist > personality.preferredRange * 1.2 then
					desiredDir = dirToEnemy
					action = "advance"
				elseif dist < personality.preferredRange * 0.7 then
					desiredDir = -dirToEnemy
					action = "back"
				else
					local tangent = Vector3.new(-dirToEnemy.Z, 0, dirToEnemy.X) * personality.strafeDir
					desiredDir = tangent
					action = "strafe"
				end

				-- Edge correction overrides everything if too close to the rim.
				if edgeDanger < (6 + (1 - personality.edgeSafety) * 4) then
					desiredDir = (desiredDir + towardCenter * 1.8).Unit
				end

				-- Anti-grouping: if several bots crowd together, drift apart a little.
				local spreadDir = getSpreadDirection(root, cachedFighters, model)
				if spreadDir and action ~= "dodge" and math.random() < 0.4 then
					desiredDir = (desiredDir + spreadDir * 0.7).Unit
				end

				-- Vary walk speed based on combat situation to feel more human.
				if now >= nextSpeedUpdate then
					nextSpeedUpdate = now + math.random(2, 4)
					local desiredSpeed = personality.baseWalkSpeed
					if action == "dodge" then
						desiredSpeed += 3
					elseif action == "retreat" then
						desiredSpeed += 2
					elseif action == "advance" then
						desiredSpeed += 1
					end
					if hum.Health < 35 then desiredSpeed += 1 end
					-- v44: while a speed effect (slow, freeze, boost) is on this bot, the speed system owns WalkSpeed
					if not (CombatUtil and CombatUtil.hasAnyMod(hum)) then
						hum.WalkSpeed = math.clamp(desiredSpeed, 11, 22)
					end
				end

				local step = (action == "dodge") and 10 or (action == "retreat") and 9 or 8

				-- Only update move target at personality-based intervals so bots move
				-- in committed bursts instead of jittering every heartbeat.
				if now >= nextDecisionTime then
					nextDecisionTime = now + personality.decisionInterval
					local newTarget = clampToSafeZone(
						root.Position + desiredDir * step,
						centerX,
						centerZ,
						halfX,
						halfZ,
						4 + (1 - personality.edgeSafety) * 4
					)
					if (Vector3.new(newTarget.X, 0, newTarget.Z) - Vector3.new(lastMoveTarget.X, 0, lastMoveTarget.Z)).Magnitude > 1.5 then
						lastMoveTarget = newTarget
						targetChanged = true
					end
					moveTarget = lastMoveTarget
				end

				if targetChanged then
					hum:MoveTo(Vector3.new(moveTarget.X, root.Position.Y, moveTarget.Z))
					targetChanged = false
				end

				-- Occasional human-style hop.
				if hum.FloorMaterial ~= Enum.Material.Air and now - lastJumpTime > 1.2 and math.random() < personality.jumpiness then
					hum.Jump = true
					lastJumpTime = now
				end

				-- Use equipped items first whenever possible, like a real player.
				local itemUsed = false
				if now >= nextItemCheck then
					itemUsed = useHeldItem(model, hum, enemy, lastItemUse, now, root, centerX, centerZ, personality, nearestThreatDist)
					nextItemCheck = now + math.random(0.5, 1.4)
				end

				-- Only fall back to yellow orb shots if no item was usable.
				if not itemUsed and (now >= nextAttack or (burstRemaining > 0 and now - lastBurstShot >= personality.burstDelay)) then
					local lookPos = Vector3.new(enemy.root.Position.X, root.Position.Y, enemy.root.Position.Z)
					root.CFrame = CFrame.lookAt(root.Position, lookPos)
					basicShoot(model, enemy.root, enemyVel, personality.aimSkill)
					lastBurstShot = now
					if burstRemaining <= 0 then
						burstRemaining = personality.burstSize
					else
						burstRemaining -= 1
					end
					if burstRemaining <= 0 then
						nextAttack = now + math.random(2.0, 4.5) * (1.4 - personality.aimSkill * 0.7)
					end
				end

				if math.random(1, 40) == 1 then
					personality.strafeDir = -personality.strafeDir
				end
			else
				if now >= nextDecisionTime then
					local newTarget = randomPoint(centerX, centerZ, halfX, halfZ)
					if (Vector3.new(newTarget.X, 0, newTarget.Z) - Vector3.new(lastMoveTarget.X, 0, lastMoveTarget.Z)).Magnitude > 2 then
						lastMoveTarget = newTarget
						targetChanged = true
					end
					moveTarget = lastMoveTarget
					nextDecisionTime = now + personality.decisionInterval * 2
				end
				if targetChanged then
					hum:MoveTo(Vector3.new(moveTarget.X, root.Position.Y, moveTarget.Z))
					targetChanged = false
				end
				enemyVel = Vector3.new(0, 0, 0)
				lastEnemyPos = nil
			end

			local state = hum:GetState()
			if state == Enum.HumanoidStateType.Freefall then
				playAnimation(tracks, "fall", 0.12)
			elseif state == Enum.HumanoidStateType.Jumping then
				playAnimation(tracks, "jump", 0.1)
			elseif hum.MoveDirection.Magnitude > 0.1 then
				local hSpeed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
				playAnimation(tracks, hSpeed > 16 and "run" or "walk", 0.18)
			else
				playAnimation(tracks, "idle", 0.25)
			end

			lastHealth = hum.Health
			task.wait(0.08)
		end
	end)
end

return BotAI
