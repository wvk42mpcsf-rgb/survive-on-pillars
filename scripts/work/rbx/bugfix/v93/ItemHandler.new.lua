local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local SSS = game:GetService("ServerScriptService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KnockTag = require(SSS:WaitForChild("KnockTag", 5))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 5))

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

-- v43 (Tab, Oct 10 2026): the client fires an item id ("WindBlower"), but the Tools are named "Wind Blower" etc.
-- AntiCheat:ownsTool compared the id with the Tool name and dropped 10 of the 11 items. Map id -> real Tool name.
local ITEM_TOOL = {
	WindBlower = "Wind Blower",
	FreezeGun = "Freeze Gun",
	SpeedBoost = "Speed Boost",
	Pull = "Magnet Pull",
	Grapple = "Grapple Hook",
	Swap = "Swapper",
	Shield = "Shield",
	BombLauncher = "Bomb Launcher",
	BounceTrap = "Bounce Trap",
	LaserSword = "Laser Sword",
	BlackHole = "Black Hole",
}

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
	if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end -- v90: both randoms can be 0 -> .Unit of a zero vector = NaN velocity (flings the target into nowhere)
	dir = dir.Unit
	local s = CombatUtil.knockbackScale(targetRoot.Parent) -- v67: Tank takes 35% less
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = (dir * math.abs(power) + Vector3.new(0, math.abs(power) * 0.35, 0)) * s
	bv.MaxForce = Vector3.new(1e5,1e5,1e5)
	bv.P = 3000
	bv.Parent = targetRoot
	Debris:AddItem(bv, 0.4)
end

-- v91 (Nguyen OK'd 4:50 PM Oct 11, "fix both of them"): Magnet Pull really PULLS the target toward the user (it used
-- knockback, which pushed them away). Same speed (power 70, Tank 35% less via knockbackScale), same lift, same range and
-- cooldown. It flies the target straight at the user and stops it PULL_GAP studs in front of them (then brakes its
-- sideways speed), so nobody can be pulled through the user or flung past/behind them.
local PULL_GAP, PULL_MAX_TIME, PULL_BRAKE = 4, 0.55, 0.15
local function pullToward(targetRoot, toPos, power, knocker)
	if not targetRoot then return end
	if knocker then KnockTag:tag(targetRoot.Parent, knocker) end
	local flat = Vector3.new(toPos.X - targetRoot.Position.X, 0, toPos.Z - targetRoot.Position.Z)
	local dist = flat.Magnitude
	local dir = flat
	if dir.Magnitude < 0.1 then dir = Vector3.new(math.random(-1,1),0,math.random(-1,1)) end
	if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end -- same zero-vector guard as v90's push (no NaN)
	dir = dir.Unit
	local s = CombatUtil.knockbackScale(targetRoot.Parent)
	local speed = math.abs(power) * s
	local travel = dist - PULL_GAP
	if speed <= 0 or travel <= 0 then return end -- already right next to the user: nothing to pull
	local t = math.min(PULL_MAX_TIME, travel / speed)
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = dir * speed + Vector3.new(0, math.abs(power) * 0.35 * s, 0)
	bv.MaxForce = Vector3.new(1e5,1e5,1e5)
	bv.P = 3000
	bv.Parent = targetRoot
	task.delay(t, function()
		if bv.Parent then
			bv.Velocity = Vector3.new(0, 0, 0)
			bv.MaxForce = Vector3.new(1e5, 0, 1e5) -- stop the sideways flight at the user, let them drop normally
		end
	end)
	Debris:AddItem(bv, t + PULL_BRAKE)
end

-- v61 (Tab, Oct 10 2026): ONE item code path for players AND bots. performItem runs the item exactly as a player's use
-- does (same ranges, knockback, cooldowns, effects); `player` is nil for a bot and `knocker` is the bot's model
-- (KnockTag gives nobody credit for a bot's push). Bots call it through the ServerScriptService.BotUseItem
-- BindableFunction, which checks the same things the remote checks (in round, after GO!, really holds the Tool).
local function performItem(key, player, char, knocker, itemName)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local hum = char:FindFirstChildWhichIsA("Humanoid")
	local now = os.clock()
	local cd = cooldowns[itemName] or 5
	lastUse[key] = lastUse[key] or {}
	if lastUse[key][itemName] and now - lastUse[key][itemName] < cd then
		return false
	end
	local prevUse = lastUse[key][itemName]
	lastUse[key][itemName] = now
	if player then cooldownEvent:FireClient(player, itemName, cd) end
	-- v44: a targeted item with nothing to hit refunds its cooldown
	local function refund()
		lastUse[key][itemName] = prevUse
		if player then cooldownEvent:FireClient(player, itemName, 0) end
	end
	local NP = CombatUtil.notProtected -- v44: Shield / Fortify / Sloth make a fighter immune

	itemEffectEvent:FireAllClients(itemName, root.Position)

	if itemName == "WindBlower" then
		for _, e in ipairs(CombatUtil.inRadius(root.Position, char, 30, NP)) do
			knockback(e.root, root.Position, 60, knocker)
		end
		spawnShockwave(root.Position + Vector3.new(0,2,0), Color3.fromRGB(150,220,255), Vector3.new(1,1,1), Vector3.new(12,3,12), 0.4)
		spawnRing(root.Position + Vector3.new(0,1,0), Color3.fromRGB(255,255,255), Vector3.new(2,0.2,2), Vector3.new(8,0.2,8), 0.3)
	elseif itemName == "FreezeGun" then
		local closest = CombatUtil.nearest(root.Position, char, 150, NP)
		if not closest then refund() end
		if closest then
			local oroot = closest.root
			local ohum = closest.hum
			spawnBeam(root.Position + Vector3.new(0,2,0), oroot.Position + Vector3.new(0,2,0), Color3.fromRGB(100,180,255), 0.4, 0.4)
			spawnGlow(oroot.Position + Vector3.new(0,2,0), Color3.fromRGB(120,180,255), 8, 0.6)
			spawnRing(oroot.Position + Vector3.new(0,1,0), Color3.fromRGB(120,180,255), Vector3.new(1,0.2,1), Vector3.new(6,0.2,6), 0.5)
			-- v44: one speed system; a second freeze can't extend the first or "save" a frozen speed
			CombatUtil.freeze(ohum, oroot, 2)
		end
	elseif itemName == "SpeedBoost" then
		if hum then
			CombatUtil.setMod(hum, "item_speed", { add = 40 }, 4) -- v44 (re-use refreshes the 4 s, no stacking)
			spawnRing(root.Position + Vector3.new(0,1,0), Color3.fromRGB(255,220,50), Vector3.new(1,0.2,1), Vector3.new(7,0.2,7), 0.4)
			spawnGlow(root.Position + Vector3.new(0,2,0), Color3.fromRGB(255,220,50), 8, 0.6)
		end
	elseif itemName == "Pull" then
		local closest = CombatUtil.nearest(root.Position, char, 40, NP)
		if not closest then refund() end
		if closest then
			local oroot = closest.root
			spawnBeam(root.Position + Vector3.new(0,2,0), oroot.Position + Vector3.new(0,2,0), Color3.fromRGB(255,120,220), 0.4, 0.4)
			spawnShockwave(oroot.Position + Vector3.new(0,2,0), Color3.fromRGB(255,120,220), Vector3.new(1,1,1), Vector3.new(6,6,6), 0.3)
			pullToward(oroot, root.Position, 70, knocker) -- v91: was knockback (pushed away)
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
		local closestE = CombatUtil.nearest(root.Position, char, 80, NP)
		if not closestE then refund() end
		if closestE then
			local oroot = closestE.root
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
		CombatUtil.addShield(char, 3) -- v44: now really blocks knockback/pull/swap/freeze/slow/Judas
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
			for _, e in ipairs(CombatUtil.inRadius(pos, char, 18, NP)) do
				knockback(e.root, pos, 80, knocker)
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
			-- v92: a hat / hair / held-item handle has an Accessory or Tool as its parent (not a Model), and reading .PrimaryPart
			-- on those threw an error every time one touched the pad. Use the character model that owns the touching part.
			local tm = hit.Parent
			if tm and not tm:IsA("Model") then tm = tm.Parent end
			if not (tm and tm:IsA("Model")) then return end
			local targetRoot = tm:FindFirstChild("HumanoidRootPart") or tm.PrimaryPart
			if not targetRoot or touched[targetRoot] then return end
			if CombatUtil.isProtected(tm) then return end
			touched[targetRoot] = true
			spawnRing(pad.Position, Color3.fromRGB(255,220,40), Vector3.new(1,0.2,1), Vector3.new(6,0.2,6), 0.3)
			local bv = Instance.new("BodyVelocity")
			bv.Velocity = Vector3.new(0,120,0) * CombatUtil.knockbackScale(tm) -- v67: Tank 35% less
			bv.MaxForce = Vector3.new(1e5,1e5,1e5)
			bv.P = 3000
			bv.Parent = targetRoot
			Debris:AddItem(bv, 0.3)
		end)
		task.delay(8, function() if conn then conn:Disconnect() end if pad.Parent then pad:Destroy() end if glow and glow.Parent then glow:Destroy() end end) -- v43: spawnGlow returns nothing
	elseif itemName == "LaserSword" then
		local origin = root.Position
		local forward = root.CFrame.LookVector
		local swordBeam = makeFxPart(root.Position + forward * 4, Color3.fromRGB(255,80,40), Enum.Material.Neon, Vector3.new(0.4,0.4,8), Enum.PartType.Block, 0)
		swordBeam.CFrame = root.CFrame * CFrame.new(0,2,-4)
		local swingEnd = root.CFrame * CFrame.new(0,2,-4) * CFrame.Angles(0, math.rad(120), 0)
		TweenService:Create(swordBeam, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = swingEnd}):Play()
		spawnShockwave(origin + forward * 6, Color3.fromRGB(255,80,40), Vector3.new(1,1,1), Vector3.new(8,3,8), 0.3)
		Debris:AddItem(swordBeam, 0.4)
		for _, e in ipairs(CombatUtil.inRadius(origin, char, 10, NP)) do
			local offset = e.root.Position - origin
			if offset.Magnitude > 0.01 and forward:Dot(offset.Unit) > 0.3 then
				knockback(e.root, origin, 60, knocker)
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
				for _, e in ipairs(CombatUtil.inRadius(orb.Position, char, 40, NP)) do
					local off = orb.Position - e.root.Position
					if off.Magnitude > 0.5 then
						if e.root.Anchored == false then
							local vel = off.Unit * 50 * CombatUtil.knockbackScale(e.model) -- v67: Tank 35% less
							if e.isBot then
								e.root.AssemblyLinearVelocity = vel -- bots are server-owned, so this takes (unchanged)
							else
								-- v93 (Nguyen OK'd 5:17 PM Oct 11): a real player's character is simulated by their own client, which
								-- overwrites a server AssemblyLinearVelocity write, so the Black Hole never moved real players.
								-- Use a BodyVelocity like every knockback/pull item (it replicates to the owning client). Same
								-- speed 50 toward the orb, re-aimed each 0.3 s tick; it only runs until the player reaches the
								-- orb (no slingshot past it) and is replaced, not stacked, on the next tick.
								local old = e.root:FindFirstChild("SOPBlackHolePull")
								if old then old:Destroy() end
								local bv = Instance.new("BodyVelocity")
								bv.Name = "SOPBlackHolePull"
								bv.Velocity = vel
								bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
								bv.P = 3000
								bv.Parent = e.root
								local spd = vel.Magnitude
								Debris:AddItem(bv, spd > 0 and math.min(0.3, off.Magnitude / spd) or 0)
							end
						end
						KnockTag:tag(e.model, knocker)
					end
				end
				task.wait(0.3)
			end
			if orb.Parent then orb:Destroy() end
		end)
	end
	return true
end

useEvent.OnServerEvent:Connect(function(player, itemName)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "UseItem", 4, 1) then return end
	if type(itemName) ~= "string" or not ITEM_TOOL[itemName] then return end
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end -- v58: nothing before GO!
	if not AntiCheat:ownsTool(player, ITEM_TOOL[itemName]) then return end
	local char = player.Character
	if not char then return end
	performItem(player.UserId, player, char, player, itemName)
end)

-- v61: bots use their held items through the same performItem
local BotBackpack = nil
pcall(function() BotBackpack = require(SSS:WaitForChild("BotBackpack", 5)) end)
local function botHolds(model, toolName)
	for _, c in ipairs({ model, BotBackpack and BotBackpack.get(model, false) or false }) do
		if c then
			local t = c:FindFirstChild(toolName)
			if t and t:IsA("Tool") then return true end
		end
	end
	return false
end
local botUse = SSS:FindFirstChild("BotUseItem")
if not botUse then
	botUse = Instance.new("BindableFunction")
	botUse.Name = "BotUseItem"
	botUse.Parent = SSS
end
botUse.OnInvoke = function(model, itemName)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or not model:GetAttribute("IsBot") then return false end
	local bots = Workspace:FindFirstChild("Bots")
	if not bots or model.Parent ~= bots or model:GetAttribute("Frozen") then return false end -- nothing before GO!
	if type(itemName) ~= "string" or not ITEM_TOOL[itemName] then return false end
	if not botHolds(model, ITEM_TOOL[itemName]) then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	local ok, used = pcall(performItem, model, nil, model, model, itemName)
	return ok and used == true
end

-- v59: item cooldowns start fresh each round (a Shield used at the end of a round was silently still on cooldown at the
-- start of the next one) and are dropped when a player leaves.
task.spawn(function()
	local rse = game:GetService("ServerScriptService"):WaitForChild("RoundStateEvent", 30)
	if rse then rse.Event:Connect(function(s) if s == "RoundStart" then table.clear(lastUse) end end) end
end)
game:GetService("Players").PlayerRemoving:Connect(function(p) lastUse[p.UserId] = nil end)
-- v61: drop a bot's cooldowns when its body goes
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 600)
	if bots then bots.ChildRemoved:Connect(function(m) lastUse[m] = nil end) end
end)
